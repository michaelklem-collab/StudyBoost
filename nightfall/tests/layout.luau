-- Lays out a GUI tree the way Roblox does, for the handful of layout classes this game uses.
-- Text widths are estimates (a little generous), so overflow checks err on the safe side.

local Layout = {}

export type Placed = { node: any, x: number, y: number, w: number, h: number, scale: number, children: { Placed }, contentH: number? }

local function component(node: any, class: string): any
	for _, child in node:GetChildren() do
		if child.ClassName == class then
			return child
		end
	end
	return nil
end

local NARROW = "[ijlItf1%.,:;!'|%(%)]"
function Layout.textWidth(text: string, size: number): number
	local widest = 0
	for _, line in string.split(text, "\n") do
		local _, narrow = string.gsub(line, NARROW, "")
		local _, wide = string.gsub(line, "[mwMWA-HK-Z]", "")
		local count = utf8.len(line) or #line
		widest = math.max(widest, (count * 0.47 - narrow * 0.2 + wide * 0.1) * size)
	end
	return widest
end

function Layout.textLines(text: string, size: number, width: number): number
	local lines = 0
	for _, paragraph in string.split(text, "\n") do
		local used = 0
		lines += 1
		for _, word in string.split(paragraph, " ") do
			local w = Layout.textWidth(word .. " ", size)
			if used > 0 and used + w > width + size * 0.25 then
				lines += 1
				used = 0
			end
			used += w
		end
	end
	return lines
end

local place

-- Lays out the children inside a content box; returns them and how far they reach.
local function placeChildren(node: any, x: number, y: number, w: number, h: number, scale: number): ({ Placed }, number, number)
	local padding = component(node, "UIPadding")
	if padding then
		local l, r = padding.PaddingLeft.Offset * scale, padding.PaddingRight.Offset * scale
		local t, b = padding.PaddingTop.Offset * scale, padding.PaddingBottom.Offset * scale
		local kids, reachX, reachY
		x, y, w, h = x + l, y + t, w - l - r, h - t - b
		kids, reachX, reachY = Layout.flow(node, x, y, w, h, scale)
		return kids, reachX + l + r, reachY + t + b
	end
	return Layout.flow(node, x, y, w, h, scale)
end

function Layout.flow(node: any, x: number, y: number, w: number, h: number, scale: number): ({ Placed }, number, number)
	local items = {}
	for i, child in node:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			table.insert(items, { node = child, i = i, order = child.LayoutOrder })
		end
	end
	local placed: { Placed } = {}
	local reachX, reachY = 0, 0
	local list, grid = component(node, "UIListLayout"), component(node, "UIGridLayout")
	if list or grid then
		table.sort(items, function(a, b)
			return if a.order == b.order then a.i < b.i else a.order < b.order
		end)
	end
	if grid then
		local cw, ch = grid.CellSize.X.Offset * scale, grid.CellSize.Y.Offset * scale
		local gx, gy = grid.CellPadding.X.Offset * scale, grid.CellPadding.Y.Offset * scale
		local across = math.max(1, math.floor((w + gx + 0.01) / (cw + gx)))
		for i, item in items do
			local column, row = (i - 1) % across, (i - 1) // across
			table.insert(placed, place(item.node, x + column * (cw + gx), y + row * (ch + gy), w, h, scale, cw, ch))
			reachX = math.max(reachX, column * (cw + gx) + cw)
			reachY = math.max(reachY, row * (ch + gy) + ch)
		end
	elseif list then
		local across = tostring(list.FillDirection):find("Horizontal") ~= nil
		local gap = list.Padding.Offset * scale
		local total = 0
		for _, item in items do
			local one = place(item.node, x, y, w, h, scale, nil, nil, true)
			table.insert(placed, one)
			total += (if across then one.w else one.h) + gap
			reachX, reachY = math.max(reachX, one.w), math.max(reachY, one.h)
		end
		total = math.max(0, total - gap)
		if across then
			reachX = total
		else
			reachY = total
		end
		local ha, va = tostring(list.HorizontalAlignment), tostring(list.VerticalAlignment)
		local at = 0
		if across then
			at = if ha:find("Center") then (w - total) / 2 elseif ha:find("Right") then w - total else 0
		else
			at = if va:find("Center") then (h - total) / 2 elseif va:find("Bottom") then h - total else 0
		end
		for _, one in placed do
			local px, py = x, y
			if across then
				px += at
				py += if va:find("Center") then (h - one.h) / 2 elseif va:find("Bottom") then h - one.h else 0
				at += one.w + gap
			else
				py += at
				px += if ha:find("Center") then (w - one.w) / 2 elseif ha:find("Right") then w - one.w else 0
				at += one.h + gap
			end
			Layout.shift(one, px - one.x, py - one.y)
		end
	else
		for _, item in items do
			local one = place(item.node, x, y, w, h, scale)
			table.insert(placed, one)
			reachX, reachY = math.max(reachX, one.x + one.w - x), math.max(reachY, one.y + one.h - y)
		end
	end
	return placed, reachX, reachY
end

function Layout.shift(one: Placed, dx: number, dy: number)
	one.x += dx
	one.y += dy
	for _, child in one.children do
		Layout.shift(child, dx, dy)
	end
end

function place(node: any, x: number, y: number, pw: number, ph: number, scale: number, cellW: number?, cellH: number?, flow: boolean?): Placed
	local own = component(node, "UIScale")
	local grow = if own then own.Scale else 1
	local size, position, anchor = node.Size, node.Position, node.AnchorPoint
	local w = (cellW or size.X.Scale * pw + size.X.Offset * scale) * grow
	local h = (cellH or size.Y.Scale * ph + size.Y.Offset * scale) * grow
	local inner = scale * grow
	local auto = tostring(node.AutomaticSize)
	local isText = node:IsA("TextLabel") or node:IsA("TextButton")
	if auto:find("X") and not cellW then
		local _, reach = placeChildren(node, 0, 0, w, h, inner)
		w = math.max(w, reach, if isText then Layout.textWidth(node.Text, node.TextSize * inner) else 0)
	end
	if auto:find("Y") and not cellH then
		local _, _, reach = placeChildren(node, 0, 0, w, h, inner)
		h = math.max(h, reach, if isText and node.Text ~= "" then Layout.textLines(node.Text, node.TextSize * inner, w) * node.TextSize * inner * 1.2 else 0)
	end
	local cap = component(node, "UISizeConstraint")
	if cap then
		w, h = math.min(w, cap.MaxSize.X * scale), math.min(h, cap.MaxSize.Y * scale)
	end
	local px, py = x, y
	if not cellW and not flow then
		px += position.X.Scale * pw + position.X.Offset * scale - anchor.X * w
		py += position.Y.Scale * ph + position.Y.Offset * scale - anchor.Y * h
	end
	local children, _, reachY = placeChildren(node, px, py, w, h, inner)
	return { node = node, x = px, y = py, w = w, h = h, scale = inner, children = children, contentH = reachY }
end

-- Lays out a ScreenGui on a screen of the given size.
function Layout.screen(gui: any, width: number, height: number): Placed
	local children = Layout.flow(gui, 0, 0, width, height, 1)
	return { node = gui, x = 0, y = 0, w = width, h = height, scale = 1, children = children }
end

-- Where one top-level frame of a ScreenGui sits, without laying out what is inside it.
function Layout.top(node: any, width: number, height: number): (number, number, number, number)
	local own = component(node, "UIScale")
	local grow = if own then own.Scale else 1
	local size, position, anchor = node.Size, node.Position, node.AnchorPoint
	local w, h = (size.X.Scale * width + size.X.Offset) * grow, (size.Y.Scale * height + size.Y.Offset) * grow
	return position.X.Scale * width + position.X.Offset - anchor.X * w, position.Y.Scale * height + position.Y.Offset - anchor.Y * h, w, h
end

return Layout
