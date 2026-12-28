--!nonstrict
--!native
-- Tiny immediate-mode drawing layer over pooled GuiObjects. HUDs redraw every frame, but
-- only properties that changed are written, so a full jet HUD costs very little.
local Canvas = {}
Canvas.__index = Canvas
Canvas.MONO = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium)
Canvas.BOLD = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Bold)
Canvas.HEAD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
Canvas.BODY = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Regular)

function Canvas.new(parent)
	return setmetatable({ parent = parent, pools = { line = {}, text = {}, ring = {}, rect = {} }, used = { line = 0, text = 0, ring = 0, rect = 0 }, last = { line = 0, text = 0, ring = 0, rect = 0 }, scale = 1, w = 0, h = 0 }, Canvas)
end

function Canvas:begin()
	for k in self.used do
		self.used[k] = 0
	end
end

function Canvas:finish()
	for k, n in self.used do
		local pool = self.pools[k]
		for i = n + 1, self.last[k] do
			pool[i].obj.Visible = false
			pool[i].on = false
		end
		self.last[k] = n
	end
end

local function frame(parent)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Parent = parent
	return f
end

function Canvas:get(kind: string)
	local n = self.used[kind] + 1
	self.used[kind] = n
	local e = self.pools[kind][n]
	if not e then
		local o
		if kind == "text" then
			o = Instance.new("TextLabel")
			o.BackgroundTransparency = 1
			o.BorderSizePixel = 0
			o.Size = UDim2.fromOffset(4, 4)
			o.TextWrapped = false
			o.Parent = self.parent
			e = { obj = o, p = {} }
			local st = Instance.new("UIStroke")
			st.Thickness = 1
			st.Color = Color3.new()
			st.Transparency = 0.55
			st.Parent = o
			e.stroke = st
		else
			o = frame(self.parent)
			e = { obj = o, p = {} }
			if kind == "ring" then
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(1, 0)
				c.Parent = o
				local s = Instance.new("UIStroke")
				s.Parent = o
				e.stroke = s
			end
		end
		self.pools[kind][n] = e
		e.on = true
	elseif not e.on then
		e.obj.Visible = true
		e.on = true
	end
	return e
end

local function set(e, k, v)
	if e.p[k] ~= v then
		e.p[k] = v
		e.obj[k] = v
	end
end

function Canvas:line(x1: number, y1: number, x2: number, y2: number, th: number, color: Color3, alpha: number?)
	local e = self:get("line")
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	set(e, "Position", UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2))
	set(e, "Size", UDim2.fromOffset(len, th))
	set(e, "Rotation", math.deg(math.atan2(dy, dx)))
	set(e, "BackgroundColor3", color)
	set(e, "BackgroundTransparency", alpha or 0)
end

function Canvas:rect(x: number, y: number, w: number, h: number, color: Color3, alpha: number?)
	local e = self:get("rect")
	set(e, "Position", UDim2.fromOffset(x + w / 2, y + h / 2))
	set(e, "Size", UDim2.fromOffset(w, h))
	set(e, "BackgroundColor3", color)
	set(e, "BackgroundTransparency", alpha or 0)
end

function Canvas:box(x: number, y: number, w: number, h: number, th: number, color: Color3, alpha: number?)
	self:line(x, y, x + w, y, th, color, alpha)
	self:line(x, y + h, x + w, y + h, th, color, alpha)
	self:line(x, y, x, y + h, th, color, alpha)
	self:line(x + w, y, x + w, y + h, th, color, alpha)
end

-- corner brackets read as "target" without boxing the target in
function Canvas:bracket(x: number, y: number, s: number, th: number, color: Color3, alpha: number?)
	local k = s * 0.42
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			self:line(x + sx * s, y + sy * s, x + sx * (s - k), y + sy * s, th, color, alpha)
			self:line(x + sx * s, y + sy * s, x + sx * s, y + sy * (s - k), th, color, alpha)
		end
	end
end

function Canvas:diamond(x: number, y: number, s: number, th: number, color: Color3, alpha: number?)
	self:line(x, y - s, x + s, y, th, color, alpha)
	self:line(x + s, y, x, y + s, th, color, alpha)
	self:line(x, y + s, x - s, y, th, color, alpha)
	self:line(x - s, y, x, y - s, th, color, alpha)
end

function Canvas:ring(x: number, y: number, r: number, th: number, color: Color3, alpha: number?, fill: number?)
	local e = self:get("ring")
	set(e, "Position", UDim2.fromOffset(x, y))
	set(e, "Size", UDim2.fromOffset(r * 2, r * 2))
	set(e, "BackgroundColor3", color)
	set(e, "BackgroundTransparency", fill or 1)
	if e.p.th ~= th then
		e.p.th = th
		e.stroke.Thickness = th
	end
	if e.p.sc ~= color then
		e.p.sc = color
		e.stroke.Color = color
	end
	if e.p.sa ~= alpha then
		e.p.sa = alpha
		e.stroke.Transparency = alpha or 0
	end
end

function Canvas:dot(x: number, y: number, r: number, color: Color3, alpha: number?)
	self:ring(x, y, r, 0, color, 1, alpha or 0)
end

-- align: 0 left, 0.5 centre, 1 right
function Canvas:text(x: number, y: number, s: string, size: number, color: Color3, align: number?, font, alpha: number?)
	local e = self:get("text")
	local a = align or 0
	set(e, "Position", UDim2.fromOffset(x, y))
	set(e, "Text", s)
	set(e, "TextSize", size)
	set(e, "TextColor3", color)
	set(e, "TextTransparency", alpha or 0)
	set(e, "FontFace", font or Canvas.MONO)
	set(e, "AnchorPoint", Vector2.new(a, 0.5))
	set(e, "TextXAlignment", if a == 0 then Enum.TextXAlignment.Left elseif a == 1 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center)
	if e.p.sa ~= alpha then
		e.p.sa = alpha
		e.stroke.Transparency = 0.55 + (alpha or 0) * 0.45
	end
end

return Canvas
