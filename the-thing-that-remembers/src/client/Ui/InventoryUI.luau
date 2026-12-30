--!nonstrict
-- The bag: what one carries, what one has read, what is still to do.
local Shared = game:GetService("ReplicatedStorage").Shared
local Lore = require(Shared.Story.Lore)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local HUD = require(script.Parent.GameplayHUD)
local Viewer = require(script.Parent.DocumentViewer)
local I: any = {}
local NAMES = {
	card = "ID card, Site 09. The photograph is yours.", cassette = "Cassette, no label", torch = "Torch", carkeys = "Car keys", fuse = "Fuse", cards = "Name cards for a table", medkey = "Key with a green cross",
	obskey = "Key: OBSERVATION", liftkey = "Lift key", reel = "Reels of tape", tape000 = "Tape: SUBJECT 000",
}
I.NAMES = NAMES
local gui = K.screen("Bag", 46)
local sheet = K.sheet(gui, "bag", "WHAT YOU CARRY", 940, 620)
local left = K.new("Frame", { Position = UDim2.fromOffset(26, 74), Size = UDim2.fromOffset(410, 520), BackgroundTransparency = 1, Parent = sheet })
local right = K.new("Frame", { Position = UDim2.fromOffset(466, 74), Size = UDim2.fromOffset(448, 520), BackgroundTransparency = 1, Parent = sheet })
-- the documents, also used by the menu
function I.documents(parent, after)
	K.clear(parent)
	local have = U.data and U.data.docs or {}
	local n = 0
	for _ in have do
		n += 1
	end
	K.label(parent, string.format("DOCUMENTS   %d of %d", n, #Lore.ORDER), 14, K.DIM, { Font = K.MONO })
	local s = K.scroll(parent, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26) })
	K.list(s, 4)
	local order = 0
	for _, k in Lore.KINDS do
		order += 1
		K.label(s, string.format("%s  %d/%d", k[2], Lore.count(have, k[1]), k[3]), 15, K.RED, { LayoutOrder = order, Size = UDim2.new(1, -14, 0, 24), TextYAlignment = Enum.TextYAlignment.Bottom })
		for _, id in Lore.ORDER do
			if string.sub(id, 1, 1) == k[1] then
				order += 1
				if have[id] then
					K.button(s, "   " .. Lore.DOC[id].title, 15, "box", function()
						Viewer.doc(id, after)
					end, { LayoutOrder = order, Size = UDim2.new(1, -14, 0, 32), TextXAlignment = Enum.TextXAlignment.Left })
				else
					K.label(s, "   . . .", 15, K.LINE, { LayoutOrder = order, Size = UDim2.new(1, -14, 0, 22) })
				end
			end
		end
	end
end
function I.open()
	K.clear(left)
	local y = 0
	local function line(text, size, color, h, props)
		local l = K.label(left, text, size, color, props)
		l.Position, l.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
		y += h + 4
		return l
	end
	line("NOW", 14, K.DIM, 18, { Font = K.MONO })
	line(U.session:GetAttribute("Goal") or "", 19, K.BONE, 46)
	local hint = line("", 15, K.DIM, 60)
	K.button(left, "SHOW A HINT", 14, "box", function(b)
		b.Visible = false
		hint.Text = U.session:GetAttribute("Hint") or ""
	end, { Position = UDim2.fromOffset(0, y - 62), Size = UDim2.fromOffset(150, 34) })
	local side = HUD.side()
	if #side > 0 then
		line("BESIDE THE WAY", 14, K.DIM, 18, { Font = K.MONO })
		for _, s in side do
			line((if s[2] then "x  " else "-  ") .. s[1], 15, if s[2] then K.DIM else K.BONE, 22)
		end
	end
	y += 8
	line("IN YOUR POCKETS", 14, K.DIM, 18, { Font = K.MONO })
	local ids = {}
	for id in HUD.items() do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local n = HUD.items()[id]
		line((NAMES[id] or id) .. (if n > 1 then "  x" .. n else ""), 15, K.BONE, 22)
	end
	line("Batteries: " .. (U.me:GetAttribute("Spares") or 0), 15, K.BONE, 22)
	if HUD.items().torch then
		K.button(left, "CHANGE BATTERY", 14, "box", function()
			K.close()
			U.fire("key", "battery")
		end, { Position = UDim2.fromOffset(0, y + 6), Size = UDim2.fromOffset(190, 34) })
	end
	I.documents(right, I.open)
	K.open("bag")
end
return I
