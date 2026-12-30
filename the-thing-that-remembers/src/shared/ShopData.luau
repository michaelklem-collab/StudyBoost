-- What can be bought. Looks only: nothing here gives more light, more time, more safety or more story.
-- robux: the price the owner should set for the developer product of this name. earn: free for playing.
local S = {}
S.FREE_ACCESS = { michaplay15 = true } -- owns everything here without paying
S.SLOTS = { { "torch", "TORCH" }, { "jacket", "JACKET" }, { "film", "SCREEN LOOK" }, { "menu", "MENU" }, { "badge", "NAME TAG" } }
S.ITEMS = {
	{ id = "torch_std", slot = "torch", name = "Standard torch", text = "The one from your kitchen.", free = true, color = 0xfff1d6 },
	{ id = "torch_amber", slot = "torch", name = "Amber lens", text = "Old, warm light. Exactly as bright as the standard torch.", robux = 49, color = 0xffc887 },
	{ id = "torch_cold", slot = "torch", name = "Surgical lens", text = "Clean and cold. Exactly as bright.", robux = 49, color = 0xd4ecff },
	{ id = "torch_green", slot = "torch", name = "Echo lens", text = "The green of the old monitors. Exactly as bright.", robux = 49, color = 0xd0ffd2 },
	{ id = "torch_red", slot = "torch", name = "Darkroom lens", text = "For people who develop their own photographs. Exactly as bright.", earn = "ending", need = 1, how = "Reach any ending", color = 0xffb9a8 },
	{ id = "jacket_std", slot = "jacket", name = "Your own clothes", text = "Whatever your avatar wears.", free = true },
	{ id = "jacket_guard", slot = "jacket", name = "Site 09 security", text = "Dark blue, with somebody else's name tag.", robux = 79, color = 0x24303f, trim = 0xb08a2c },
	{ id = "jacket_lab", slot = "jacket", name = "Laboratory coat", text = "White. It was washed on 16 October 1994.", robux = 79, color = 0xd9dad2, trim = 0x7a8a86 },
	{ id = "jacket_rain", slot = "jacket", name = "Yellow raincoat", text = "Dry in the pouring rain.", robux = 79, color = 0xc9a227, trim = 0x3b3a30 },
	{ id = "jacket_patient", slot = "jacket", name = "Sleeper's gown", text = "Number 000 on the back.", earn = "docs", need = 40, how = "Find all 40 documents", color = 0xb9c9c4, trim = 0x7a2a22 },
	{ id = "film_std", slot = "film", name = "Clean", text = "No filter.", free = true },
	{ id = "film_vhs", slot = "film", name = "VHS 1994", text = "Tape noise and soft colours. Never brighter than the clean picture.", robux = 59, tint = 0xf2efff, sat = -0.18, noise = 0.05 },
	{ id = "film_sepia", slot = "film", name = "Photograph 1968", text = "Brown and faded. Never brighter than the clean picture.", robux = 59, tint = 0xffe9c4, sat = -0.55, noise = 0.03 },
	{ id = "film_mono", slot = "film", name = "Black and white", text = "Never brighter than the clean picture.", earn = "chapter", need = 9, how = "Reach chapter 9", tint = 0xffffff, sat = -1, noise = 0.03 },
	{ id = "menu_std", slot = "menu", name = "The corridor", text = "It changes as you go on.", free = true, set = "corridor" },
	{ id = "menu_home", slot = "menu", name = "Apartment 14", text = "Your own living room as the menu background.", robux = 49, set = "home" },
	{ id = "menu_forest", slot = "menu", name = "The forest at dawn", text = "Quiet. Mostly.", robux = 49, set = "dawn" },
	{ id = "badge_none", slot = "badge", name = "No tag", text = "Nobody needs to know.", free = true },
	{ id = "badge_supporter", slot = "badge", name = "Supporter", text = "A small line under your name when you play with others. Thank you.", robux = 99, tag = "SUPPORTER" },
	{ id = "badge_000", slot = "badge", name = "Subject 000", text = "For those who sat down in the chair.", earn = "forgotten", need = 1, how = "Reach the ending The Forgotten", tag = "SUBJECT 000" },
	{ id = "pack", name = "Archivist's pack", text = "Every look above that costs Robux, together.", robux = 299, pack = true },
}
S.ITEM, S.DEFAULT = {}, {}
for _, i in S.ITEMS do
	S.ITEM[i.id] = i
	if i.free then
		S.DEFAULT[i.slot] = i.id
	end
end
-- the name of the developer product on the dashboard
function S.product(i): string
	return "TTR " .. i.name
end
local function count(t)
	local n = 0
	for _ in t or {} do
		n += 1
	end
	return n
end
function S.earned(i, d): boolean
	if i.earn == "ending" then
		return count(d.endings) >= i.need
	elseif i.earn == "docs" then
		return count(d.docs) >= i.need
	elseif i.earn == "chapter" then
		return (d.best or 1) >= i.need
	elseif i.earn == "forgotten" then
		return d.endings.forgotten == true
	end
	return false
end
function S.owns(i, d, name: string?): boolean
	return i.free == true or (name ~= nil and S.FREE_ACCESS[string.lower(name)] == true) or d.owned[i.id] == true or (i.robux ~= nil and d.owned.pack == true) or S.earned(i, d)
end
return S
