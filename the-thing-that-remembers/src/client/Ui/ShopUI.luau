--!nonstrict
-- Looks for Robux, and looks one earns by playing. Nothing here helps in the game.
local Shared = game:GetService("ReplicatedStorage").Shared
local ShopData = require(Shared.ShopData)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local S = {}
local gui = K.screen("Shop", 46)
local sheet = K.sheet(gui, "shop", "WARDROBE", 980, 640)
K.label(sheet, "Looks only. Nothing here gives more light, more time or more safety. Everything can be finished without buying anything.", 14, K.DIM, { Position = UDim2.fromOffset(26, 66), Size = UDim2.new(1, -52, 0, 20) })
local tabs = K.new("Frame", { Position = UDim2.fromOffset(26, 94), Size = UDim2.fromOffset(180, 520), BackgroundTransparency = 1, Parent = sheet })
K.list(tabs, 6)
local grid = K.scroll(sheet, { Position = UDim2.fromOffset(226, 94), Size = UDim2.fromOffset(736, 490) })
K.new("UIGridLayout", { CellSize = UDim2.fromOffset(350, 158), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
local note = K.label(sheet, "", 16, K.RED, { Position = UDim2.new(0, 226, 1, -40), Size = UDim2.fromOffset(730, 22) })
local current = "torch"
function S.paint()
	K.clear(tabs)
	K.clear(grid)
	for i, q in ShopData.SLOTS do
		K.button(tabs, q[2], 16, if current == q[1] then "red" else "box", function()
			current = q[1]
			S.paint()
		end, { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 42) })
	end
	K.button(tabs, "PACK", 16, if current == "pack" then "red" else "box", function()
		current = "pack"
		S.paint()
	end, { LayoutOrder = 9, Size = UDim2.new(1, 0, 0, 42) })
	local d = U.data
	if not d then
		return
	end
	for i, q in ShopData.ITEMS do
		if q.slot == current or q.pack and current == "pack" then
			local own = ShopData.owns(q, d, U.me.Name)
			local worn = q.slot and d.wear[q.slot] == q.id
			local f = K.new("Frame", { LayoutOrder = i, BackgroundColor3 = K.rgb(0x131413), BorderSizePixel = 0, Parent = grid })
			K.stroke(f, if worn then K.RED else K.LINE)
			K.new("Frame", { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = K.rgb(q.color or q.tint or 0x2c2d29), BorderSizePixel = 0, Parent = f })
			K.label(f, q.name, 18, K.BONE, { Position = UDim2.fromOffset(66, 14), Size = UDim2.new(1, -80, 0, 24) })
			K.label(f, q.text, 14, K.DIM, { Position = UDim2.fromOffset(66, 40), Size = UDim2.new(1, -80, 0, 62) })
			if worn then
				K.label(f, "WORN", 15, K.RED, { Position = UDim2.fromOffset(66, 118), Font = K.MONO })
			elseif own and not q.pack then
				K.button(f, "WEAR", 15, "box", function()
					local ok, why = U.ask("wear", q.id)
					note.Text = if ok then "" else why or ""
				end, { Position = UDim2.fromOffset(66, 110), Size = UDim2.fromOffset(120, 34) })
			elseif own then
				K.label(f, "YOURS. THANK YOU.", 15, K.DIM, { Position = UDim2.fromOffset(66, 118), Font = K.MONO })
			elseif q.earn then
				K.label(f, q.how, 15, K.GREEN, { Position = UDim2.fromOffset(66, 116), Size = UDim2.new(1, -80, 0, 34) })
			else
				K.button(f, (U.session:GetAttribute("Price_" .. q.id) or q.robux) .. " ROBUX", 15, "red", function()
					local ok, why = U.ask("buy", q.id)
					note.Text = if ok then "" else why or ""
				end, { Position = UDim2.fromOffset(66, 110), Size = UDim2.fromOffset(150, 34) })
			end
		end
	end
end
function S.open(tab)
	current = tab or current
	note.Text = ""
	S.paint()
	K.open("shop")
end
U.on("profile", function()
	if U.modal == "shop" then
		S.paint()
	end
end)
return S
