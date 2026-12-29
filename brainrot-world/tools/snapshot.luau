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
local FAMILY = { LuckiestGuy = "Luckiest Guy", FredokaOne = "Fredoka", Nunito = "Nunito", RobotoMono = "Roboto Mono" }
-- letter size for TextSize 1: Roblox gives the height of a line, a browser that of the letters
local EM = { LuckiestGuy = 1, FredokaOne = 0.826, Nunito = 0.733, RobotoMono = 0.758 }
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
	local scale, list, grad, corner, stroke, border
	for _, c in o._ch do
		if c._c == "UIScale" then
			scale = c.Scale
		elseif c._c == "UIListLayout" then
			list = c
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
		local stops = {}
		for _, k in grad.Color.Keypoints do -- a gradient multiplies the colour underneath
			local b, c = o.BackgroundColor3, k.Value
			table.insert(stops, css({ R = b.R * c.R, G = b.G * c.G, B = b.B * c.B }, alpha) .. " " .. n(k.Time * 100) .. "%")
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
		local fam = string.match(f.Family, "([%w]+)%.json") or "sans"
		add("font-family", "'" .. (FAMILY[fam] or fam) .. "'")
		add("font-weight", tostring(({ Regular = 400, Medium = 500, SemiBold = 600, Bold = 700 })[named(f.Weight, "Regular")] or 400))
		add("font-size", n(o.TextSize * (EM[fam] or 0.86)) .. "px")
		add("line-height", n(if o.TextWrapped or string.find(o.Text, "\n") then 1.15 * o.LineHeight else 1))
		add("color", css(o.TextColor3, 1 - o.TextTransparency))
		add("display", "flex")
		add("white-space", if o.TextWrapped then "pre-wrap" else "pre")
		local x, y = named(o.TextXAlignment, "Center"), named(o.TextYAlignment, "Center")
		add("justify-content", if x == "Left" then "flex-start" elseif x == "Right" then "flex-end" else "center")
		add("align-items", if y == "Top" then "flex-start" elseif y == "Bottom" then "flex-end" else "center")
		local say = if o._c == "TextBox" and o.Text == "" then o.PlaceholderText else o.Text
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
		gui(c, out, list ~= nil)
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

function S.scene(E, path, range: number?)
	local cam = E.workspace.CurrentCamera
	local at = cam.CFrame.Position
	local R = range or 900
	local parts, signs = {}, {}
	for _, o in E.workspace:GetDescendants() do
		if o._i.ancestors.BasePart and o._c ~= "Terrain" then
			local far = (o.CFrame.Position - at).Magnitude - o.Size.Magnitude / 2
			if o.Transparency < 0.98 and far < R then
				table.insert(parts, piece(o))
			end
		elseif o._c == "SurfaceGui" and (o.Parent.CFrame.Position - at).Magnitude < 500 then
			local t = o:FindFirstChildOfClass("TextLabel")
			if t and named(o.Face, "") == "Back" then
				local p = o.Parent
				table.insert(signs, { m = { p.CFrame:GetComponents() }, w = p.Size.X, h = p.Size.Y, d = p.Size.Z, t = t.Text, z = t.TextSize / o.PixelsPerStud, c = css(t.TextColor3, 1), e = t.UIStroke.Thickness / o.PixelsPerStud })
			end
		end
	end
	for _, q in E.water or {} do
		local c = E.workspace.Terrain.WaterColor
		table.insert(parts, { m = { q.cf:GetComponents() }, s = { q.size.X, q.size.Y, q.size.Z }, c = { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }, t = 0.45, k = "Water", h = "b" })
	end
	local L = E.game:GetService("Lighting")
	local function c3(c)
		return { c.R, c.G, c.B }
	end
	local haze = L:FindFirstChildOfClass("Atmosphere")
	local env = { hour = L.ClockTime, ambient = c3(L.OutdoorAmbient), bright = L.Brightness, air = haze and c3(haze.Color), decay = haze and c3(haze.Decay) }
	local lights = {}
	for _, l in E.game:GetService("CollectionService"):GetTagged("Lamp") do
		if l.Enabled and (l.Parent.CFrame.Position - E.workspace.CurrentCamera.CFrame.Position).Magnitude < 260 then
			local p = l.Parent.CFrame.Position
			table.insert(lights, { p.X, p.Y, p.Z, l.Color.R, l.Color.G, l.Color.B, l.Range })
		end
	end
	fs.writeFile(path, serde.encode("json", { env = env, lights = lights, cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, parts = parts, signs = signs, views = views, w = E.guiSize.X, h = E.guiSize.Y }))
	return #parts
end

return S
