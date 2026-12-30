-- THE MEMORY ARCHIVE: shelves, and somebody between them
local function stacks(letter)
	local put = {}
	for i, z in { 2, 5, 8, 11 } do
		for x = 1, 7 do
			if x ~= (if i % 2 == 0 then 3 else 5) then
				table.insert(put, { "tapes", x, z, 0 })
			end
		end
		table.insert(put, { "shelfsign", if i % 2 == 0 then 3 else 5, z, 0, letter .. i })
	end
	return put
end
return {
	n = 9, title = "THE MEMORY ARCHIVE", place = "Floor: UNKNOWN, 41 million metres of tape", fear = 3, stalk = true,
	rooms = {
		start = { 0, 8, 3, 3, "lift", decor = {} },
		desk = { 3, 6, 6, 7, "archive", decor = { desk = 1, cabinet = 2, locker = 1, chair = 1, clock = 1 } },
		A = { 9, 2, 9, 14, "archive", lit = 2, put = stacks("A"), decor = { locker = 1 } },
		B = { 18, 2, 9, 14, "archive", lit = 2, put = stacks("B"), decor = { locker = 1 } },
		reading = { 27, 5, 7, 7, "archive", decor = { desk = 2, sofa = 1, locker = 1, lampstand = 1 } },
		hidden = { 27, 12, 5, 4, "concrete", lit = 0, decor = { shelf = 1, crates = 1 } },
		way = { 34, 7, 3, 3, "lift", decor = {} },
	},
	doors = {
		{ "start", "desk", kind = "open", wide = 1 }, { "desk", "A", kind = "open", wide = 1 }, { "A", "B", kind = "open", at = 6 }, { "A", "B", kind = "open", at = 0 }, { "A", "B", kind = "open", at = 12 }, { "B", "reading", label = "READING ROOM" },
		{ "reading", "hidden", id = "secret", kind = "secret", lock = { text = "Behind the wall somebody hums a tune your mother hummed." } }, { "reading", "way", id = "exit", kind = "slide", lock = { text = "It opens for someone who knows who they are." }, label = "RECALL" },
	},
	spawn = "start",
	things = {
		{ id = "catalog", kind = "puzzle", type = "catalog", room = "desk", prop = "console", label = "Search", what = "Catalogue", title = "CATALOGUE OF PERSONS", reels = { "reel1", "reel2", "reel3" }, names = { "KELLER, NOAH", "LIND, ANNA", "(NO NAME)" }, others = { "BERG, SOLVEIG", "DAHL, PER", "HALE, MIRIAM", "LUND, OLAV", "REED, EMIL", "REED, JONAS", "SOLHEIM, INGRID", "VOSS, ELIAS" } },
		{ id = "reel1", kind = "item", item = "reel", look = "tape", room = "A", shelf = true, from = "reels", what = "Reel: KELLER" },
		{ id = "reel2", kind = "item", item = "reel", look = "tape", room = "A", shelf = true, from = "reels", what = "Reel: LIND" },
		{ id = "reel3", kind = "item", item = "reel", look = "tape", room = "B", shelf = true, from = "reels", what = "Reel without a name" },
		{ id = "machine", kind = "use", room = "reading", prop = "player", label = "Play the three reels", what = "Tape machine", from = "play", fx = { { "cut", "firstcopy" }, { "give", "tape000" }, { "unlock", "exit" }, { "lit", "*", 2 } } },
		{ id = "lamp", kind = "use", room = "reading", prop = "vent", label = "Reach into the grille", what = "Loose grille", fx = { { "unlock", "secret" }, { "open", "secret" }, { "sound", "stone", "reading" }, { "side", "secret" } } },
		{ id = "T4", kind = "doc", look = "tape", room = "B" }, { id = "T5", kind = "doc", look = "tape", room = "A" }, { id = "R8", kind = "doc", room = "desk" }, { id = "C2", kind = "doc", room = "reading" }, { id = "C3", kind = "doc", room = "hidden" }, { id = "P3", kind = "doc", look = "picture", room = "hidden" },
		{ id = "order", kind = "read", look = "doc", room = "desk", what = "Order slip", title = "Order slip, 16 October 1994", text = "For Dr. Hale, please bring to the reading room:\n\n- KELLER, NOAH\n- LIND, ANNA\n- the reel without a name\n\nThe catalogue says which shelf. Go one at a time, walk quietly, and do not run between the shelves. He likes to come and see who is running.", side = "slip" },
		{ id = "b1", kind = "battery", room = "desk" }, { id = "b2", kind = "battery", room = "A" }, { id = "b3", kind = "battery", room = "B" }, { id = "b4", kind = "battery", room = "reading" },
	},
	steps = {
		{ id = "catalog", text = "Look up the three reels in the catalogue", hint = "Noah Keller, Anna Lind, and the one without a name.", done = "catalog" },
		{ id = "reels", text = "Fetch the three reels from the shelves", hint = "Each shelf row has a sign: A1 to B4. The catalogue shows them again. Walk, do not run.", done = { "reel1", "reel2", "reel3" } },
		{ id = "play", text = "Play the reels in the reading room", hint = "At the far end, behind the B shelves.", done = "machine" },
		{ id = "exit", text = "Go down to Project Recall", hint = "The lift beside the reading room.", done = { reach = "way" } },
	},
	side = { { id = "slip", text = "Read the order slip" }, { id = "secret", text = "Someone is humming behind a wall" } },
}
