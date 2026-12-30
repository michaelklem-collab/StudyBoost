-- THE BLACK ROOM: it asks four questions first
local rooms = { start = { 5, 0, 3, 2, "black", decor = {} } }
local doors, things = {}, {}
local Q = {
	{ "home", "WHO SAT BESIDE\nDR. VOSS?", { "MIRIAM", "NOBODY", "JONAS" }, 2, { sofa = 1, lampstand = 1, window = 1, photo = 1 } },
	{ "canteen", "WHAT TIME DID\nTHE CLOCKS STOP?", { "02:13", "12:30", "17:10" }, 1, { vending = 1, chair = 3, clock = 1 } },
	{ "medical", "WHO SPEAKS\nIN THE PIPES?", { "ELIAS", "EMIL", "NOAH" }, 3, { gurney = 1, drip = 1, vent = 1 } },
	{ "lab", "WHAT WERE ITS\nFIRST THREE WORDS?", { "WHO AM I", "I REMEMBER YOU", "LET ME OUT" }, 2, { rack = 1, pipes = 1 } },
}
for i, q in Q do
	local z = 2 + (i - 1) * 9
	rooms["q" .. i] = { 1, z, 11, 7, q[1], lit = 2, decor = q[5] }
	rooms["c" .. i] = { 1, z + 7, 11, 2, "black", decor = {} }
	table.insert(doors, { if i == 1 then "start" else "c" .. (i - 1), "q" .. i, kind = "open", wide = if i == 1 then 3 else 1, at = if i == 1 then nil else 5 })
	for k, answer in q[3] do
		table.insert(doors, { "q" .. i, "c" .. i, id = "a" .. i .. k, at = 1 + (k - 1) * 4, label = answer, lock = { answer = k == q[4], stage = i, text = "" } })
	end
	table.insert(things, { id = "ask" .. i, kind = "read", room = "q" .. i, at = { 10, 3, 90 }, prop = "scrawl", arg = q[2], label = "Read", what = "Writing on the wall", title = "IT ASKS", text = string.gsub(q[2], "\n", " ") .. "\n\nThree doors. Take the one that is true.", keep = true })
end
rooms.black = { 0, 38, 13, 11, "black", decor = {} }
table.insert(doors, { "c4", "black", id = "nohandle", kind = "door" })
for _, t in {
	{ id = "chair", kind = "read", room = "black", at = { 6, 5, 0 }, prop = "blackchair", label = "Look", what = "A chair", title = "One chair", text = "It stands exactly in the middle. The seat is worn, on the left side more than on the right.\n\nYou always sit like that.", side = "chair" },
	{ id = "tapeplayer", kind = "use", room = "black", at = { 8, 5, 0 }, prop = "player", label = "Insert the tape", what = "SUBJECT 000", needs = "tape000", from = "tape", fx = { { "cut", "revelation" } } },
	{ id = "screen", kind = "read", room = "black", at = { 6, 9, 0 }, prop = "tv", label = "Look", what = "Monitor", title = "The monitor", text = "SUBJECT 000\nNO SIGNAL\n\nIn the dark glass you see the room behind you. You see the chair. You see yourself standing here.\n\nYou count again." },
	{ id = "T6", kind = "doc", look = "tape", room = "black" }, { id = "R10", kind = "doc", room = "c3" }, { id = "C5", kind = "doc", room = "c1" },
	{ id = "b1", kind = "battery", room = "q2" }, { id = "b2", kind = "battery", room = "q4" },
} do
	table.insert(things, t)
end
return {
	n = 11, title = "THE BLACK ROOM", place = "Somewhere in its memory", fear = 3, rooms = rooms, doors = doors, things = things, spawn = "start", spawnYaw = 180,
	steps = {
		{ id = "ask", text = "Answer its four questions", hint = "What you have read decides. The canteen book, the clocks, the pipes, the voice of 1982.", done = { reach = "c4" } },
		{ id = "room", text = "Go through the door without a handle", hint = "Straight on.", done = { reach = "black" } },
		{ id = "tape", text = "Insert the tape of SUBJECT 000", hint = "The tape player stands beside the chair.", first = { { "hush", 12 } }, done = "tapeplayer" },
	},
	side = { { id = "chair", text = "Look at the chair" } },
}
