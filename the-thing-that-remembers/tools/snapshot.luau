-- Writes what the camera would see in the stand-in engine: the interface as HTML and the
-- scene (parts, signs, preview windows) as JSON for a browser renderer.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local S = {}

local function named(e, d)
	return if e then e.Name else d
end
local function n(v)
	return string.format("%.4g", v)
end
local function css(c, a)
	return string.format("rgba(%d,%d,%d,%s)", c.R * 255, c.G * 255, c.B * 255, n(a))
end
local function esc(s)
	return (string.gsub(string.gsub(string.gsub(s, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end
local function dim(u)
	return string.format("calc(%s%% + %spx)", n(u.Scale * 100), n(u.Offset))
end
local views = {} -- preview windows of the current picture
local FAMILY = { SpecialElite = "Special Elite", RobotoMono = "Roboto Mono" }
-- letter size for TextSize 1: Roblox gives the height of a line, a browser that of the letters
local EM = { SpecialElite = 0.98, RobotoMono = 0.758 }
local function piece(o, t)
	return { m = { o.CFrame:GetComponents() }, s = { o.Size.X, o.Size.Y, o.Size.Z }, c = { math.floor(o.Color.R * 255), math.floor(o.Color.G * 255), math.floor(o.Color.B * 255) }, t = t or o.Transparency, k = named(o.Material, "Plastic"), h = if o:FindFirstChildOfClass("SpecialMesh") then "s" elseif o._c == "WedgePart" then "w" elseif o._c == "Part" and named(o.Shape, "Block") == "Cylinder" then "c" elseif o._c == "Part" and named(o.Shape, "Block") == "Ball" then "s" else "b" }
end

local function gui(o, out, flow)
	if not o._i.ancestors.GuiObject or o.Visible == false then
		return
	end
	local st = {}
	local function add(k, v)
		table.insert(st, k .. ":" .. v)
	end
	local p, s, a = o.Position, o.Size, o.AnchorPoint
	if flow then
		add("position", "relative")
		add("flex", "none")
		add("order", tostring(o.LayoutOrder))
	else
		add("position", "absolute")
		add("left", dim(p.X))
		add("top", dim(p.Y))
	end
	local auto = named(o.AutomaticSize, "None")
	add("width", if auto == "X" or auto == "XY" then "max-content" else dim(s.X))
	add("height", dim(s.Y))
	add("box-sizing", "border-box")
	add("z-index", tostring(o.ZIndex))
	local tf = {}
	if (a.X ~= 0 or a.Y ~= 0) and not flow then
		table.insert(tf, string.format("translate(%s%%,%s%%)", n(-a.X * 100), n(-a.Y * 100)))
	end
	if o.Rotation ~= 0 then
		table.insert(tf, "rotate(" .. n(o.Rotation) .. "deg)")
	end
	local scale, list, grad, corner, stroke, border, cells
	for _, c in o._ch do
		if c._c == "UIScale" then
			scale = c.Scale
		elseif c._c == "UIListLayout" then
			list = c
		elseif c._c == "UIGridLayout" then
			cells = c
		elseif c._c == "UIGradient" then
			grad = c
		elseif c._c == "UICorner" then
			corner = c
		elseif c._c == "UIStroke" then
			if named(c.ApplyStrokeMode, "Contextual") == "Border" then
				border = c
			else
				stroke = c
			end
		end
	end
	if scale then
		table.insert(tf, "scale(" .. n(scale) .. ")")
		add("transform-origin", "0 0")
	end
	if #tf > 0 then
		add("transform", table.concat(tf, " "))
	end
	local alpha = 1 - o.BackgroundTransparency
	if grad and alpha > 0 then
		local stops, at = {}, {}
		for _, k in grad.Color.Keypoints do
			at[k.Time] = true
		end
		for _, k in grad.Transparency.Keypoints do
			at[k.Time] = true
		end
		local times = {}
		for k in at do
			table.insert(times, k)
		end
		table.sort(times)
		local function value(list, x, mix)
			for i = 2, #list do
				if x <= list[i].Time then
					return mix(list[i - 1].Value, list[i].Value, (x - list[i - 1].Time) / (list[i].Time - list[i - 1].Time))
				end
			end
			return list[#list].Value
		end
		for _, x in times do -- a gradient multiplies the colour underneath
			local b = o.BackgroundColor3
			local c = value(grad.Color.Keypoints, x, function(p, q, k)
				return p:Lerp(q, k)
			end)
			local clear = value(grad.Transparency.Keypoints, x, function(p, q, k)
				return p + (q - p) * k
			end)
			table.insert(stops, css({ R = b.R * c.R, G = b.G * c.G, B = b.B * c.B }, alpha * (1 - clear)) .. " " .. n(x * 100) .. "%")
		end
		add("background", string.format("linear-gradient(%sdeg,%s)", n(90 + grad.Rotation), table.concat(stops, ",")))
	elseif alpha > 0 then
		add("background", css(o.BackgroundColor3, alpha))
	end
	if corner then
		add("border-radius", if corner.CornerRadius.Scale > 0 then "50%" else n(corner.CornerRadius.Offset) .. "px")
	end
	local text = ""
	if o._i.ancestors.TextLabel or o._i.ancestors.TextButton or o._c == "TextBox" then
		local f = o.FontFace
		local fam = named(o.Font, "RobotoMono")
		add("font-family", "'" .. (FAMILY[fam] or fam) .. "'")
		add("font-weight", tostring(({ Regular = 400, Medium = 500, SemiBold = 600, Bold = 700 })[named(f.Weight, "Regular")] or 400))
		add("font-size", n(o.TextSize * (EM[fam] or 0.86)) .. "px")
		add("line-height", n(if o.TextWrapped or string.find(o.Text, "\n") then 1.15 * o.LineHeight else 1))
		add("color", css(o.TextColor3, 1 - o.TextTransparency))
		add("display", "flex")
		add("white-space", if o.TextWrapped then "pre-wrap" else "pre")
		local x, y = named(o.TextXAlignment, "Center"), named(o.TextYAlignment, "Center")
		add("justify-content", if x == "Left" then "flex-start" elseif x == "Right" then "flex-end" else "center")
		add("text-align", string.lower(x))
		add("align-items", if y == "Top" then "flex-start" elseif y == "Bottom" then "flex-end" else "center")
		local say = if o._c == "TextBox" and o.Text == "" then o.PlaceholderText else o.Text
		if o.TextStrokeTransparency < 1 then
			add("text-shadow", "0 0 3px " .. css({ R = 0, G = 0, B = 0 }, 1 - o.TextStrokeTransparency) .. ",0 0 3px " .. css({ R = 0, G = 0, B = 0 }, 1 - o.TextStrokeTransparency))
		end
		text = if o.RichText then "<div>" .. o.Text .. "</div>" else "<div>" .. esc(say) .. "</div>"
		if stroke and stroke.Transparency < 1 then
			add("-webkit-text-stroke", n(stroke.Thickness * 2) .. "px " .. css(stroke.Color, 1 - stroke.Transparency))
			add("paint-order", "stroke fill")
		end
	else
		border = border or stroke
	end
	if border and border.Thickness > 0 then
		add("box-shadow", "0 0 0 " .. n(border.Thickness) .. "px " .. css(border.Color, 1 - border.Transparency))
	end
	if o.ClipsDescendants or o._c == "ScrollingFrame" then
		add("overflow", "hidden")
	end
	if list then
		add("display", "flex")
		add("flex-direction", if named(list.FillDirection, "Vertical") == "Vertical" then "column" else "row")
		add("gap", n(list.Padding.Offset) .. "px")
		if named(list.HorizontalAlignment, "Left") == "Right" then
			add("justify-content", "flex-end")
		end
	end
	if cells then
		add("display", "flex")
		add("flex-wrap", "wrap")
		add("align-content", "flex-start")
		add("gap", n(cells.CellPadding.Y.Offset) .. "px " .. n(cells.CellPadding.X.Offset) .. "px")
		for _, c in o._ch do
			if c._i.ancestors.GuiObject then
				c._p.Size = cells.CellSize
			end
		end
	end
	table.insert(out, '<div title="' .. esc(o.Name) .. '" style="' .. string.gsub(table.concat(st, ";"), '"', "") .. '">' .. text)
	if o._c == "ViewportFrame" and o.CurrentCamera then
		local cam, parts = o.CurrentCamera, {}
		for _, q in o:GetDescendants() do
			if q._i.ancestors.BasePart and q.Transparency < 0.98 then
				table.insert(parts, piece(q))
			end
		end
		table.insert(views, { cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, parts = parts })
		table.insert(out, '<canvas data-view="' .. #views - 1 .. '" style="position:absolute;left:0;top:0;width:100%;height:100%"></canvas>')
	end
	for _, c in o._ch do
		gui(c, out, list ~= nil or cells ~= nil)
	end
	table.insert(out, "</div>")
end


-- the interface, with name tags that hang in the world drawn where the camera sees them
function S.gui(E, path)
	views = {}
	local out, list = {}, {}
	local cam = E.workspace.CurrentCamera
	local size = E.guiSize
	local function bill(g)
		local host = g.Adornee or g.Parent
		if g.Enabled == false or not host or not host._i.ancestors.BasePart then
			return
		end
		local at = host.CFrame.Position + g.StudsOffsetWorldSpace
		local far = (at - cam.CFrame.Position).Magnitude
		local p, front = cam:WorldToViewportPoint(at)
		if not front or (g.MaxDistance > 0 and far > g.MaxDistance) or p.X < -100 or p.X > size.X + 100 then
			return
		end
		table.insert(out, string.format('<div style="position:absolute;z-index:0;left:%dpx;top:%dpx;width:%dpx;height:%dpx">', p.X - g.Size.X.Offset / 2, p.Y - g.Size.Y.Offset / 2, g.Size.X.Offset, g.Size.Y.Offset))
		for _, c in g._ch do
			gui(c, out, false)
		end
		table.insert(out, "</div>")
	end
	for _, g in E.workspace:GetDescendants() do
		if g._c == "BillboardGui" then
			bill(g)
		end
	end
	for _, g in E.player:FindFirstChild("PlayerGui")._ch do
		if g._c == "BillboardGui" then
			bill(g)
		elseif g.Enabled ~= false and g._c == "ScreenGui" then
			table.insert(list, g)
		end
	end
	table.sort(list, function(a, b)
		return (a.DisplayOrder or 0) < (b.DisplayOrder or 0)
	end)
	for i, g in list do
		table.insert(out, string.format('<div style="position:absolute;inset:0;z-index:%d;isolation:isolate">', i))
		for _, c in g._ch do
			gui(c, out, false)
		end
		table.insert(out, "</div>")
	end
	fs.writeFile(path, table.concat(out))
end

local FACE = { Front = { 0, 0, -1 }, Back = { 0, 0, 1 }, Left = { -1, 0, 0 }, Right = { 1, 0, 0 }, Top = { 0, 1, 0 }, Bottom = { 0, -1, 0 } }
function S.scene(E, path, range: number?)
	local cam = E.workspace.CurrentCamera
	local at = cam.CFrame.Position
	local R = range or 260
	local parts, signs, lights = {}, {}, {}
	for _, o in E.workspace:GetDescendants() do
		if o._i.ancestors.BasePart and o._c ~= "Terrain" then
			local far = (o.CFrame.Position - at).Magnitude - o.Size.Magnitude / 2
			local clear = math.max(o.Transparency, o.LocalTransparencyModifier)
			if clear < 0.98 and far < R then
				table.insert(parts, piece(o, clear))
			end
		elseif o._c == "SurfaceGui" and o.Enabled ~= false and o.Parent and o.Parent._i.ancestors.BasePart and (o.Parent.CFrame.Position - at).Magnitude < 90 then
			local t, p = o:FindFirstChildOfClass("TextLabel"), o.Parent
			if t and t.Visible then
				table.insert(signs, { m = { p.CFrame:GetComponents() }, s = { p.Size.X, p.Size.Y, p.Size.Z }, f = FACE[named(o.Face, "Front")], t = t.Text, z = t.TextSize / o.PixelsPerStud, c = css(t.TextColor3, 1), font = named(t.Font, "SpecialElite"), glow = o.LightInfluence < 0.5, x = named(t.TextXAlignment, "Center"), y = named(t.TextYAlignment, "Center"), bold = nil })
			end
		elseif o._i.ancestors.Light and o.Enabled and o.Brightness > 0.01 and o.Parent._i.ancestors.BasePart and (o.Parent.CFrame.Position - at).Magnitude < 130 then
			local q = o.Parent.CFrame
			local d = if o._c == "PointLight" then { 0, 0, 0 } else FACE[named(o.Face, "Front")]
			local w = q:VectorToWorldSpace(require("@lune/roblox").Vector3.new(d[1], d[2], d[3]))
			table.insert(lights, { p = { q.X, q.Y, q.Z }, d = { w.X, w.Y, w.Z }, k = o._c, c = { o.Color.R, o.Color.G, o.Color.B }, r = o.Range, b = o.Brightness, a = if o._c == "PointLight" then 0 else o.Angle, sh = o.Shadows, far = (q.Position - at).Magnitude })
		end
	end
	table.sort(lights, function(a, b)
		return a.far < b.far
	end)
	local L = E.game:GetService("Lighting")
	local cc = L:FindFirstChildOfClass("ColorCorrectionEffect")
	local air = L:FindFirstChildOfClass("Atmosphere")
	local env = { ambient = { L.Ambient.R, L.Ambient.G, L.Ambient.B }, sun = L.Brightness, sat = cc and cc.Saturation or 0, contrast = cc and cc.Contrast or 0, tint = cc and { cc.TintColor.R, cc.TintColor.G, cc.TintColor.B } or { 1, 1, 1 }, air = air and { air.Color.R, air.Color.G, air.Color.B } or { 0, 0, 0 }, dense = air and air.Density or 0 }
	fs.writeFile(path, serde.encode("json", { env = env, lights = lights, cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, parts = parts, signs = signs, w = E.guiSize.X, h = E.guiSize.Y }))
	return #parts
end

return S
