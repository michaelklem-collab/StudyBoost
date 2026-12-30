--!nonstrict
-- One creature as a card: a picture on its rarity colour, its name, and small badges.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local Preview = require(script.Parent.Parent.Preview)
local Ui = require(script.Parent.Parent.Ui)
local C = { W = 118, H = 132 }

-- opts: skin (finish), sub (second line), badge (text), badgeColor, shadow (unknown), dim, picked
function C.new(parent, x: number, y: number, id: string, opts, onClick)
	opts = opts or {}
	local info = CreatureConfig[id]
	local color = CreatureConfig.COLOR[info.Rarity]
	local b = Ui.button({ Name = "Card", Position = Ui.at(x, y), Size = Ui.at(C.W, C.H), Parent = parent }, "", if opts.shadow then Ui.GREY else color, onClick)
	b.Face.UIStroke:Destroy()
	local back = Ui.frame({ Position = Ui.at(6, 6), Size = Ui.at(C.W - 12, 82), BackgroundColor3 = if opts.shadow then Ui.SOFT else color:Lerp(Ui.WHITE, 0.62), Parent = b.Face }, 9)
	Ui.shine(back, 0.84)
	local v = Preview.new({ Position = Ui.at(8, 4), Size = Ui.at(C.W - 16, 84), Parent = b.Face })
	v.set(id, opts.shadow, opts.skin)
	if opts.skin then
		local m = MutationConfig[opts.skin]
		Ui.chip(b.Face, C.W / 2 - 38, 70, 76, string.upper(m.Name), m.Color, 11)
	end
	Ui.text({ Text = if opts.shadow then "???" else info.Name, TextSize = if not opts.shadow and #info.Name > 15 then math.max(10, 14 * 15.5 / #info.Name) else 14, TextXAlignment = Enum.TextXAlignment.Center, Position = Ui.at(2, 89), Size = Ui.at(C.W - 4, 18), Parent = b.Face, outline = true })
	Ui.text({ Text = opts.sub or if opts.shadow then info.Rarity else "+" .. info.Coins .. "/s", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, Position = Ui.at(2, 106), Size = Ui.at(C.W - 4, 17), Parent = b.Face, outline = true })
	if opts.badge then
		Ui.chip(b.Face, -5, -5, 8 + #opts.badge * 9, opts.badge, opts.badgeColor or Ui.GREEN, 12)
	end
	if opts.lock then
		Ui.chip(b.Face, C.W - 48, -5, 52, "LOCK", Ui.ORANGE, 11)
	end
	if opts.dim then
		Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.DEEP, BackgroundTransparency = 0.45, ZIndex = 5, Parent = b.Face }, 12)
	end
	if opts.picked then
		b.UIStroke.Color, b.UIStroke.Thickness = Ui.YELLOW, 5
	end
	return b
end
-- lays cards out in rows; returns the height used
function C.place(i: number, cols: number, gap: number): (number, number)
	return ((i - 1) % cols) * (C.W + gap), ((i - 1) // cols) * (C.H + 10)
end

return C
