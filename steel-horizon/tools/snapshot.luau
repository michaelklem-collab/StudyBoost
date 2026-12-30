-- Writes what the camera would see in the stand-in engine: the interface as HTML and the
-- scene (parts, meshes, liveries, terrain heights) as JSON for a browser renderer.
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
local FAMILY = { LuckiestGuy = "Luckiest Guy", FredokaOne = "Fredoka", Nunito = "Nunito", RobotoMono = "Roboto Mono" }
-- letter size for TextSize 1: Roblox gives the height of a line, a browser that of the letters
local EM = { LuckiestGuy = 1, FredokaOne = 0.826, Nunito = 0.733, RobotoMono = 0.758 }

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
		for _, k in grad.Transparency.Keypoints do
			table.insert(stops, css(if #grad.Color.Keypoints > 2 then grad.Color.Keypoints[1].Value else o.BackgroundColor3, alpha * (1 - k.Value)) .. " " .. n(k.Time * 100) .. "%")
		end
		if #grad.Color.Keypoints > 2 then
			stops = {}
			for _, k in grad.Color.Keypoints do
				table.insert(stops, css(k.Value, alpha) .. " " .. n(k.Time * 100) .. "%")
			end
		end
		add("background", string.format("linear-gradient(%sdeg,%s)", n(90 + grad.Rotation), table.concat(stops, ",")))
	elseif alpha > 0 then
		add("background", css(o.BackgroundColor3, alpha))
	end
	if corner then
		add("border-radius", if corner.CornerRadius.Scale > 0 then "50%" else n(corner.CornerRadius.Offset) .. "px")
	end
	local text = ""
	if o._i.ancestors.TextLabel or o._i.ancestors.TextButton then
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
		text = if o.RichText then "<div>" .. o.Text .. "</div>" else "<div>" .. esc(o.Text) .. "</div>"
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
	if o._c == "ImageLabel" and o.ImageContent and o.ImageContent.obj then
		table.insert(out, '<canvas width=256 height=256 style="position:absolute;width:100%;height:100%" data-raw=""></canvas>')
	end
	for _, c in o._ch do
		gui(c, out, list ~= nil)
	end
	table.insert(out, "</div>")
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function base64(b)
	local len = buffer.len(b)
	local out = buffer.create((len + 2) // 3 * 4)
	local o = 0
	for i = 0, len - 1, 3 do
		local x = buffer.readu8(b, i) * 65536 + (if i + 1 < len then buffer.readu8(b, i + 1) * 256 else 0) + (if i + 2 < len then buffer.readu8(b, i + 2) else 0)
		for k = 3, 0, -1 do
			buffer.writeu8(out, o, string.byte(B64, bit32.band(bit32.rshift(x, k * 6), 63) + 1))
			o += 1
		end
	end
	return buffer.tostring(out)
end

function S.gui(E, path, surface: boolean?)
	local out = {}
	local list = {}
	for _, g in E.player:FindFirstChild("PlayerGui")._ch do
		if g.Enabled ~= false and (g._c == "SurfaceGui") == (surface == true) then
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
	-- fill in image pixels
	local html = table.concat(out)
	for _, g in list do
		for _, o in g:GetDescendants() do
			if o._c == "ImageLabel" and type(o.ImageContent) == "table" and o.ImageContent.obj and o.Visible then
				html = string.gsub(html, 'data%-raw=""', function()
					return 'data-raw="' .. base64(o.ImageContent.obj.data) .. '"'
				end, 1)
			end
		end
	end
	fs.writeFile(path, html)
end

function S.scene(E, path, range: number?)
	local cam = E.workspace.CurrentCamera
	local at = cam.CFrame.Position
	local R = range or 2600
	local parts, meshes, seen, skins, skinSeen = {}, {}, {}, {}, {}
	local function comps(cf)
		return { cf:GetComponents() }
	end
	local lights, signs = {}, {}
	for _, o in E.workspace:GetDescendants() do
		if o._c == "PointLight" and (o.Parent.CFrame.Position - at).Magnitude < 600 then
			local q = o.Parent.CFrame.Position
			table.insert(lights, { q.X, q.Y, q.Z, o.Color.R, o.Color.G, o.Color.B, o.Range, o.Brightness })
		elseif o._c == "SurfaceGui" and o.Parent and o.Parent._i.ancestors.BasePart and (o.Parent.CFrame.Position - at).Magnitude < 600 then
			local t = o:FindFirstChildOfClass("TextLabel")
			if t and named(o.Face, "") == "Back" then
				table.insert(signs, { m = comps(o.Parent.CFrame), w = o.Parent.Size.X, h = o.Parent.Size.Y, d = o.Parent.Size.Z, t = t.Text, z = t.TextSize / 24, c = css(t.TextColor3, 1) })
			end
		end
		if o._i.ancestors.BasePart and o._c ~= "Terrain" then
			local tr = o.Transparency
			local lt = o._p.LocalTransparencyModifier or 0
			local cf = o.CFrame
			if tr < 0.98 and lt < 1 and (cf.Position - at).Magnitude < R + o.Size.Magnitude / 2 then
				local e = { m = comps(cf), s = { o.Size.X, o.Size.Y, o.Size.Z }, c = { math.floor(o.Color.R * 255), math.floor(o.Color.G * 255), math.floor(o.Color.B * 255) }, t = tr, r = o.Reflectance, k = named(o.Material, "Plastic") }
				local mesh = rawget(o, "_mesh")
				if mesh then
					local id = seen[mesh.em]
					if not id then
						id = #meshes
						seen[mesh.em] = id
						local pos, nrm, uv, idx = {}, {}, {}, {}
						local function xyz(q)
							if type(q) == "vector" then
								return q.x, q.y, q.z
							end
							return q.X, q.Y, q.Z
						end
						local cx, cy, cz = xyz(mesh.center)
						for i, q in mesh.em.Vertex do
							local x, y, z = xyz(q)
							table.insert(pos, math.floor((x - cx) * 1000) / 1000)
							table.insert(pos, math.floor((y - cy) * 1000) / 1000)
							table.insert(pos, math.floor((z - cz) * 1000) / 1000)
							local a, b, c = xyz(mesh.em.Normal[i])
							table.insert(nrm, math.floor(a * 1000) / 1000)
							table.insert(nrm, math.floor(b * 1000) / 1000)
							table.insert(nrm, math.floor(c * 1000) / 1000)
							local u = mesh.em.UV and mesh.em.UV[i]
							table.insert(uv, if u then math.floor(u.X * 1e4) / 1e4 else 0)
							table.insert(uv, if u then math.floor(u.Y * 1e4) / 1e4 else 0)
						end
						for _, f in mesh.em.Face do
							table.insert(idx, f[1] - 1)
							table.insert(idx, f[2] - 1)
							table.insert(idx, f[3] - 1)
						end
						table.insert(meshes, { p = pos, n = nrm, u = uv, i = idx })
					end
					e.g = id
					local sa = o:FindFirstChildOfClass("SurfaceAppearance")
					local maps = sa and rawget(sa, "_maps")
					if maps then
						local im = maps.ColorMap.obj
						if not skinSeen[im] then
							skinSeen[im] = #skins + 1
							table.insert(skins, { n = im.size.X, d = base64(im.data) })
						end
						e.x = skinSeen[im] - 1
					end
				else
					e.h = if o:FindFirstChildOfClass("SpecialMesh") then "s" elseif o._c == "WedgePart" then "w" elseif o._c == "Part" and named(o.Shape, "Block") == "Cylinder" then "c" elseif o._c == "Part" and named(o.Shape, "Block") == "Ball" then "s" else "b"
				end
				table.insert(parts, e)
			end
		end
	end
	local w = E.world() or { voxel = true, sea = -60, def = { biome = "steppe" }, height = function()
		return -40
	end } -- a lobby server has no map
	local N, span = 220, 5200
	local near = {}
	local TONE = require("../src/shared/Style").ground(w.def.biome)
	local hs, cs = {}, {}
	for j = 0, N do
		for i = 0, N do
			-- denser near the camera
			local fx, fz = (i / N * 2 - 1), (j / N * 2 - 1)
			local x, z = at.X + fx * math.abs(fx) ^ 1.4 * span, at.Z + fz * math.abs(fz) ^ 1.4 * span
			local h, pad, road = w:height(x, z)
			if w.voxel then -- the blocks are parts
				h = -40
			end
			local h2, h3 = if w.voxel then h else (w:height(x + 4, z)), if w.voxel then h else (w:height(x, z + 4))
			local c = if w.voxel then { 70, 160, 214 } else TONE[w:material(x, z, h, math.sqrt((h2 - h) ^ 2 + (h3 - h) ^ 2) / 4, pad, road)] or TONE.Grass
			table.insert(hs, math.floor(h * 100) / 100)
			for q = 1, 3 do
				table.insert(cs, c[q])
			end
			table.insert(near, math.floor(x * 10) / 10)
			table.insert(near, math.floor(z * 10) / 10)
		end
	end
	local L = E.game:GetService("Lighting")
	local cl = cam.CFrame
	fs.writeFile(path, serde.encode("json", { cam = comps(cl), fov = cam.FieldOfView, parts = parts, meshes = meshes, skins = skins, terrain = { n = N + 1, h = hs, c = cs, xz = near }, sea = w.sea, clock = L.ClockTime, lights = lights, signs = signs, inside = cam.CFrame.Position.Y > 3900 }))
	return #parts
end

return S
