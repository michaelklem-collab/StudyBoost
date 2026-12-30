--!nonstrict
-- Small tools every built thing is made with.
local Kit = {}
local CollectionService = game:GetService("CollectionService")
local M = Enum.Material
local SHAPE = { c = Enum.PartType.Cylinder, s = Enum.PartType.Ball }

function Kit.rgb(hex: number): Color3
	return Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end
-- shape: nil = block, "c" = cylinder (its length is X), "s" = ball, "w" = wedge
function Kit.part(parent, size: Vector3, cf: CFrame, color: number, material: Enum.Material?, shape: string?)
	local p = Instance.new(if shape == "w" then "WedgePart" else "Part")
	if shape and SHAPE[shape] then
		p.Shape = SHAPE[shape]
	end
	p.Anchored = true
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = Kit.rgb(color)
	p.Material = material or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- a pen that draws in the space of one thing: x, y, z is the middle of the box
function Kit.pen(parent, at: CFrame, solid: boolean?)
	return function(w, h, d, x, y, z, color, material, shape, turn: CFrame?)
		local cf = at * CFrame.new(x, y, z)
		if turn then
			cf *= turn
		end
		local p = Kit.part(parent, Vector3.new(w, h, d), cf, color, material, shape)
		if solid == false or math.min(w, h, d) < 0.2 then
			p.CanCollide = false
			p.CastShadow = math.max(w, h, d) > 1.5
		end
		return p
	end
end
-- writing on a part. The front of a thing is -Z
function Kit.text(part, text: string, color: number, height: number, font: Enum.Font?, face: Enum.NormalId?, glow: boolean?)
	local g = Instance.new("SurfaceGui")
	g.Face = face or Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = if glow then 0 else 1
	g.MaxDistance = 90
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = font or Enum.Font.SpecialElite
	t.Text = text
	t.TextColor3 = Kit.rgb(color)
	t.TextSize = height * 40
	t.TextWrapped = true
	t.Parent = g
	g.Parent = part
	return t
end
function Kit.lamp(part, color: number, range: number, power: number, down: boolean?)
	local l
	if down then
		l = Instance.new("SurfaceLight")
		l.Face = Enum.NormalId.Bottom
		l.Angle = 165
	else
		l = Instance.new("PointLight")
	end
	l.Color = Kit.rgb(color)
	l.Range, l.Brightness, l.Shadows = range, power, true
	l:SetAttribute("Power", power)
	l.Parent = part
	CollectionService:AddTag(l, "Lamp")
	return l
end
function Kit.model(parent, name: string)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
-- our own random numbers: the same seed builds the same place everywhere
function Kit.dice(seed: number)
	local s = seed % 2147483646 + 1
	return function(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + s % (b - a + 1)
	end
end
return Kit
