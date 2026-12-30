-- BELOW THE FOREST
local fence = {}
for x = 0, 13 do
	if x ~= 6 and x ~= 7 then
		table.insert(fence, { "fence", x, 7, 0 })
	end
end
table.insert(fence, { "bunker", 5, 1, 180 })
table.insert(fence, { "lamppost", 11, 3, 180 })
return {
	n = 2, title = "BELOW THE FOREST", place = "Northern Norway, SITE 09", fear = 1, outside = true,
	rooms = {
		road = { 0, 20, 16, 6, "yard", decor = { rock = 2 }, put = { { "car", 8, 4, 0 }, { "lamppost", 13, 2, 180 } } },
		wood = { 0, 8, 16, 12, "forest" },
		yard = { 1, 0, 14, 8, "yard", put = fence },
		hut = { 16, 12, 5, 4, "security", decor = { desk = 1, locker = 1, camera = 1 }, lit = 2 },
		lift = { 6, 40, 3, 3, "lift" },
		reception = { 3, 43, 9, 7, "hall", lit = 2, decor = { desk = 2, sofa = 1, plant = 2, sign = 1, clock = 1, chair = 2, board = 1 } },
		corridor = { 6, 50, 3, 16, "hall", lit = 0 },
		maint = { 0, 51, 6, 6, "concrete", lit = 2, decor = { pipes = 2, crates = 1, barrel = 1, shelf = 1, locker = 1 } },
		records = { 9, 51, 8, 6, "office", lit = 0, decor = { cabinet = 4, desk = 2, chair = 2, clock = 1 } },
		staff = { 0, 58, 6, 6, "office", lit = 0, decor = { locker = 3, sofa = 1, chair = 1, board = 1 } },
		guard = { 9, 58, 8, 6, "security", lit = 2, decor = { locker = 1, desk = 1, cabinet = 1, chair = 1, camera = 1 } },
		way = { 6, 66, 3, 3, "hall", lit = 2, decor = {} },
	},
	doors = {
		{ "road", "wood", kind = "open", wide = 0 }, { "wood", "yard", id = "gate", kind = "gate", wide = 2, at = 5, lock = { text = "The gate has no power." } }, { "wood", "hut" },
		{ "lift", "reception", kind = "open", wide = 1 }, { "reception", "corridor", kind = "open" }, { "corridor", "maint", label = "PLANT" }, { "corridor", "records", label = "RECORDS" }, { "corridor", "staff", label = "STAFF" },
		{ "corridor", "guard", id = "guard", lock = { code = "1710", text = "Four digits." }, label = "SECURITY" }, { "corridor", "way", id = "exit", kind = "slide", lock = { text = "Locked from the security room." }, label = "ADMINISTRATION" },
	},
	spawn = "road", spawnAt = { 10, 3 },
	things = {
		{ id = "fuse", kind = "item", item = "fuse", look = "fuse", room = "hut", what = "Fuse" },
		{ id = "gatebox", kind = "use", room = "wood", at = { 4, 0, 180 }, prop = "breaker", label = "Insert the fuse", what = "Gate supply", needs = "fuse", eat = true, fx = { { "sound", "power", "wood" }, { "unlock", "gate" }, { "open", "gate" }, { "scare", "treeman" } } },
		{ id = "terminal", kind = "use", room = "yard", at = { 9, 3, 180 }, prop = "terminal", label = "Show the card", what = "Terminal", needs = "card", from = "card", fx = { { "cut", "lift" }, { "go", "reception" }, { "checkpoint" } } },
		{ id = "panel", kind = "puzzle", type = "route", size = 4, seed = 11, room = "maint", prop = "breaker", label = "Open", what = "Distribution box", from = "power", title = "LEVEL 1 LIGHTING", fx = { { "sound", "power", "maint" }, { "wave" } } },
		{ id = "notice", kind = "read", room = "records", look = "doc", from = "notice", what = "Evacuation notice", title = "EVACUATION NOTICE", text = "To all staff on duty.\n\nThe silence of 17 October is to be explained to relatives as a fault in the telephone line.\n\nThe security room has been given a new code so that nobody forgets the day: day first, then the month. Four digits.\n\nPlease do not use the lifts. Please do not speak to the lifts." },
		{ id = "cams", kind = "use", room = "guard", prop = "monitors", label = "Switch on the monitors", what = "Security system", from = "cams", hold = 0.6, fx = { { "cut", "firstcamera" }, { "unlock", "exit" }, { "scare", "bang" } } },
		{ id = "R1", kind = "doc", room = "records" }, { id = "S1", kind = "doc", look = "tape", room = "guard" }, { id = "D1", kind = "doc", room = "reception" },
		{ id = "warn", kind = "read", room = "hut", look = "doc", what = "Guard's note", title = "Taped to the desk", text = "If the gate trips again: the spare fuse is somewhere in this hut. I'm not going out there after dark.\n\nSomebody stands between the trees. He's been standing there since Tuesday. I've waved to him. He waves back, but only when I've stopped looking.", side = "warn" },
		{ id = "vous", kind = "read", room = "staff", look = "picture", what = "Photograph of Dr. Voss", title = "Dr. Elias Voss, 1974", text = "A thin man with friendly eyes. Someone has scratched the background away, all of it, very patiently, down to the paper.\n\nWhat was in the background?", side = "voss" },
		{ id = "b1", kind = "battery", room = "hut" }, { id = "b2", kind = "battery", room = "reception" }, { id = "b3", kind = "battery", room = "staff" },
	},
	steps = {
		{ id = "gate", text = "Get the gate open", hint = "The supply box by the gate needs a fuse. There is a guard's hut to the right, in the wood.", done = "gatebox" },
		{ id = "card", text = "Show your card to the terminal by the bunker", hint = "Past the gate, to the left of the bunker door.", done = "terminal" },
		{ id = "power", text = "Bring back the light on this floor", hint = "The distribution box is in the plant room, first door on the left.", done = "panel", fx = { { "lit", "corridor", 1 }, { "lit", "records", 1 }, { "lit", "staff", 1 }, { "lit", "reception", 1 } } },
		{ id = "notice", text = "Find out what happened to the staff", hint = "The records room keeps the evacuation notice.", done = "notice" },
		{ id = "code", text = "Get into the security room", hint = "The day of the silence: 17 October. Day, then month.", done = { reach = "guard" } },
		{ id = "cams", text = "Switch on the security monitors", hint = "The big wall of screens.", done = "cams" },
		{ id = "exit", text = "Go on to the administration", hint = "The sliding door at the end of the corridor is open now.", done = { reach = "way" } },
	},
	side = { { id = "warn", text = "Read what the guard wrote" }, { id = "voss", text = "Find a picture of Dr. Voss" } },
}
