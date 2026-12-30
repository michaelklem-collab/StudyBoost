-- THE RESIDENTIAL BLOCK: three homes with one mistake each
local function home(z)
	return { decor = { sofa = 1, sideboard = 1, chair = 2, window = 1 }, z = z }
end
local function apt(x, z, extra)
	local h = home(z)
	return { x, z, 8, 7, "home", decor = extra or h.decor }
end
local things = {
	{ id = "D6", kind = "doc", room = "apt2" }, { id = "D7", kind = "doc", room = "apt4" }, { id = "P2", kind = "doc", look = "picture", room = "apt4" }, { id = "S6", kind = "doc", look = "tape", room = "closet" },
	{ id = "tv", kind = "use", room = "apt1", prop = "tv", label = "Switch on", what = "Television", fx = { { "talk", { { "", "The picture shows a forest road in the rain. A car stops. You get out of it." }, { "YOU", "That was tonight." } }, true }, { "side", "tv" } } },
	{ id = "voice", kind = "voice", room = "hall", at = { 2, 12, 90 }, prop = "sign", arg = "STORE", label = "Listen at the wall", what = "Someone is in there" },
	{ id = "b1", kind = "battery", room = "apt1" }, { id = "b2", kind = "battery", room = "apt2" }, { id = "b3", kind = "battery", room = "apt3" },
}
-- in every apartment four things are described; the server changes one of them each time
local FACTS = {
	apt1 = { "THE BERG FAMILY", { "clock", "clock", "Clock", "The clock stopped at 02:13.", "It shows 02:13.", "It shows twenty to six." }, { "photo", "thirteenth", "Family photograph", "Six people in the photograph.", "Six people. They are squinting into the sun.", "Six people, and one more at the edge, very tall." }, { "lampstand", "dark", "Lamp", "The lamp is always left on.", "It is on. The shade is warm.", "It is off. The bulb is cold." }, { "plant", "gone", "Plant", "One dead plant by the wall.", "Dead for years.", "" } },
	apt2 = { "THE REED FAMILY", { "photo", "thirteenth", "Family photograph", "Six people at Emil's birthday.", "Six people. One child blows out candles.", "Six people. The seventh has no candle to look at, so it looks at you." }, { "tv", "flip", "Television", "The television faces the room.", "It faces the room.", "It faces the wall, like a child who has to be ashamed." }, { "clock", "clock", "Clock", "The clock stopped at 02:13.", "It shows 02:13.", "It shows twenty to six." }, { "board", "high", "Emil's drawings", "The drawings hang at a child's height.", "House, sun, dog. The dog is called Bamse.", "They hang just under the ceiling. Every one shows the same tall man." } },
	apt3 = { "THE LIND FAMILY", { "phone", "flip", "Telephone", "The telephone hangs with the dial to the room.", "The line is dead.", "It hangs back to front. The dial faces the wall. Somebody is speaking in there." }, { "lampstand", "dark", "Lamp", "The lamp is always left on.", "It is on. The shade is warm.", "It is off. The bulb is cold." }, { "photo", "thirteenth", "Family photograph", "Six people. No children yet.", "Six people. None of them is a child.", "Six people, and one more. It has put its hand on somebody's shoulder." }, { "clock", "clock", "Clock", "The clock stopped at 02:13.", "It shows 02:13.", "It shows twenty to six." } },
}
for room, list in FACTS do
	local lines = {}
	for i = 2, 5 do
		local q = list[i]
		table.insert(lines, "- " .. q[4])
		table.insert(things, { id = room .. "_" .. (i - 1), kind = "suspect", set = room, room = room, prop = q[1], mut = q[2], label = "Compare", what = q[3], right = q[5], wrong = q[6] })
	end
	table.insert(things, { id = room .. "_list", kind = "read", room = room, look = "doc", what = "Memory record", title = "MEMORY RECORD: " .. list[1], text = "This is how the home was at the time of recording:\n\n" .. table.concat(lines, "\n") .. "\n\nOne thing has been remembered wrongly. Find it and mark it." })
end
return {
	n = 7, title = "THE RESIDENTIAL BLOCK", place = "Floor 7, staff apartments", fear = 3,
	rooms = {
		way = { 8, 0, 3, 3, "lift", decor = {} },
		hall = { 8, 3, 3, 22, "quarters", decor = { photo = 1, plant = 1, vent = 1 } },
		apt1 = apt(0, 5, { sofa = 1, bed = 1, chair = 1, window = 1 }), apt2 = apt(11, 5, { bed = 1, sideboard = 1, chair = 2, window = 1 }), apt3 = apt(0, 16, { sofa = 1, bed = 1, chair = 1 }),
		apt4 = apt(11, 16, { sofa = 1, bed = 1, sideboard = 1, kitchen = 1, window = 1, clock = 1 }),
		closet = { 11, 13, 4, 3, "concrete", lit = 0, decor = { shelf = 1 } },
		start = { 8, 25, 3, 3, "tunnel", decor = {} },
	},
	doors = {
		{ "start", "hall", kind = "open", wide = 3 }, { "hall", "apt1", label = "701 BERG" }, { "hall", "apt2", label = "702 REED" }, { "hall", "apt3", label = "703 LIND" }, { "hall", "apt4", id = "apt4", lock = { text = "No name on the door. Behind it, plates and voices." }, label = "704" },
		{ "hall", "closet", id = "closet", lock = { text = "" , hidden = true } }, { "hall", "way", id = "exit", kind = "slide", lock = { text = "The lift is not here. Not yet." }, label = "LIFT" },
	},
	spawn = "start", things = things,
	steps = {
		{ id = "wrong", text = "Find what is remembered wrongly in each home (3)", hint = "Every apartment has a memory record. Compare the four things in it with the room and mark the one that does not fit.", done = { "apt1", "apt2", "apt3" }, fx = { { "unlock", "apt4" }, { "scare", "plates" } } },
		{ id = "home", text = "Apartment 704 is open", hint = "The last door on the right, seen from the railway.", done = { reach = "apt4" }, fx = { { "cut", "wrongmemory" }, { "lit", "apt4", 0 }, { "unlock", "exit" }, { "scare", "scrawl" } } },
		{ id = "exit", text = "Take the lift", hint = "At the other end of the corridor.", done = { reach = "way" } },
	},
	side = { { id = "tv", text = "Watch television with the Bergs" }, { id = "voice", text = "Somebody is calling from the store room" } },
}
