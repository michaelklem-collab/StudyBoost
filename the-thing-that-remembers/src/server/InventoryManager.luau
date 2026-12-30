--!nonstrict
-- What the group carries (keys, reels, cards) and what each player carries (batteries).
local Rules = require(game:GetService("ReplicatedStorage").Shared.Rules)
local G = require(script.Parent.Game)
local I = {}
I.NAMES = {
	card = "ID card, Site 09", cassette = "Cassette, no label", torch = "Torch", carkeys = "Car keys", fuse = "Fuse", cards = "Name cards", medkey = "Key, green cross",
	obskey = "Key: OBSERVATION", liftkey = "Lift key", reel = "Reel of tape", tape000 = "Tape: SUBJECT 000",
}
function I.give(id: string)
	G.items[id] = (G.items[id] or 0) + 1
	G.show()
end
function I.has(id: string): boolean
	return (G.items[id] or 0) > 0
end
function I.take(id: string)
	G.items[id] = if (G.items[id] or 0) > 1 then G.items[id] - 1 else nil
	G.show()
end
function I.battery(player): boolean -- picks one up
	local s = G.who[player]
	if s.spares >= Rules.SPARES then
		G.tell(player, "toast", "You cannot carry more batteries.")
		return false
	end
	s.spares += 1
	player:SetAttribute("Spares", s.spares)
	return true
end
function I.reload(player): boolean
	local s = G.who[player]
	if not s or s.spares < 1 or s.battery > 0.95 then
		return false
	end
	s.spares -= 1
	s.battery = 1
	player:SetAttribute("Spares", s.spares)
	player:SetAttribute("Battery", 1)
	return true
end
return I
