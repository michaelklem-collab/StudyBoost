-- THE PACKAGE: the apartment
return {
	n = 1, title = "THE PACKAGE", place = "Your apartment, 02:11 at night", fear = 0,
	rooms = {
		living = { 0, 0, 6, 6, "home", decor = { sofa = 1, tv = 1, sideboard = 1, lampstand = 1, plant = 1, window = 2, photo = 1 } },
		kitchen = { 0, 6, 6, 5, "home", decor = { kitchen = 1, fridge = 1, chair = 2, window = 1 }, put = { { "table", 3, 2, 0 } } },
		hall = { 6, 0, 2, 12, "home", decor = { photo = 1 } },
		bedroom = { 8, 0, 6, 6, "home", decor = { bed = 1, sideboard = 1, window = 1, lampstand = 1 } },
		study = { 8, 6, 5, 5, "home", decor = { shelf = 2, desk = 1, board = 1 } },
		stairs = { 6, 12, 2, 3, "concrete", lit = 2, decor = {} },
	},
	doors = {
		{ "living", "hall", kind = "open", wide = 2 }, { "kitchen", "hall", kind = "open" }, { "hall", "bedroom" }, { "hall", "study" },
		{ "hall", "stairs", id = "front", lock = { text = "Not in the middle of the night. Not without a reason." }, label = "14" },
	},
	spawn = "living", spawnAt = { 3, 3 }, spawnYaw = 180,
	things = {
		{ id = "phone", kind = "use", room = "hall", prop = "phone", label = "Answer", what = "Telephone", from = "phone", fx = { { "talk", { { "VOICE", "Have you ever dreamed about a place you've never visited?" }, { "YOU", "Who is this?" }, { "VOICE", "Look on the table. It came while you were asleep." } } } } },
		{ id = "parcel", kind = "use", room = "living", at = { 2, 3, 0 }, prop = "table", label = "Open", what = "Parcel without a sender", from = "parcel", fx = { { "give", "card" }, { "give", "cassette" }, { "doc", "P1" }, { "note", "The note", "THE FACILITY HAS STARTED REMEMBERING AGAIN.\n\nFIND THE BLACK ROOM.\n\nDO NOT TRUST THE VOICE THAT SOUNDS LIKE YOU." } } },
		{ id = "player", kind = "use", room = "study", prop = "player", label = "Play the cassette", what = "Tape recorder", needs = "cassette", from = "player", fx = { { "talk", { { "HALE", "To whoever finds this. I don't know how much time we have. The facility isn't abandoned. Something has started again." }, { "HALE", "If you find the black room, don't enter it. Whatever happens, don't answer when it calls your name." } }, true }, { "wait", 1.5 }, { "sound", "ring", "hall" } } },
		{ id = "phone2", kind = "use", room = "hall", prop = "phone", label = "Answer", what = "Telephone", from = "phone2", fx = { { "hush", 5 }, { "talk", { { "", "..." }, { "SELF", "You're late." } } } } },
		{ id = "torch", kind = "item", room = "kitchen", item = "torch", look = "torch", label = "Take", what = "Torch" },
		{ id = "keys", kind = "item", room = "bedroom", item = "carkeys", look = "key", label = "Take", what = "Car keys", from = "torch" },
		{ id = "tv", kind = "use", room = "living", prop = "clock", label = "Look closer", what = "Clock", fx = { { "talk", { { "YOU", "Eleven minutes past two. It was eleven minutes past two when I went to bed." } } }, { "side", "clock" } } },
		{ id = "machine", kind = "read", room = "study", look = "box", label = "Listen", what = "Answering machine", title = "Answering machine", text = "FOUR NEW MESSAGES\n\n1. (Silence.)\n2. (Silence. Somebody is breathing in time with you.)\n3. \"Hello, it's me. I'm at the door.\"\n4. \"Hello, it's me. I'm inside.\"\n\nAll four are from your own number.", side = "machine" },
		{ id = "b1", kind = "battery", room = "kitchen" }, { id = "b2", kind = "battery", room = "bedroom" },
	},
	steps = {
		{ id = "phone", text = "Answer the telephone", hint = "It is ringing in the hall.", first = { { "ring", "phone" } }, done = "phone" },
		{ id = "parcel", text = "Open the parcel in the living room", hint = "It lies on the table.", done = "parcel" },
		{ id = "player", text = "Find something that plays cassettes", hint = "The old tape recorder is in the study.", done = "player" },
		{ id = "phone2", text = "The telephone is ringing again", hint = "In the hall.", first = { { "ring", "phone2" } }, done = "phone2" },
		{ id = "torch", text = "Take your torch and the car keys", hint = "The torch is in the kitchen, the keys are in the bedroom.", done = { "torch", "keys" }, fx = { { "unlock", "front" }, { "scare", "windowman" } } },
		{ id = "leave", text = "Leave the apartment", hint = "The front door is at the end of the hall.", done = { reach = "stairs" }, fx = { { "cut", "arrival" } } },
	},
	side = { { id = "clock", text = "Something is wrong with the clock" }, { id = "machine", text = "Listen to the answering machine" } },
}
