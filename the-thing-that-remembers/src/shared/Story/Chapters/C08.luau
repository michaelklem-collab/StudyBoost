-- THE LOWER LEVEL: a corridor that is remembered again and again
return {
	n = 8, title = "THE LOWER LEVEL", place = "Floor: UNKNOWN", fear = 3,
	rooms = {
		lift = { 2, 0, 3, 3, "lift", decor = {} },
		loop = { 2, 3, 3, 15, "dream", decor = {}, put = {
			{ "photo", 0, 2, -90 }, { "clock", 2, 3, 90 }, { "chair", 0, 5, -90 }, { "sign", 2, 6, 90, "SITE 09\nFLOOR 9" }, { "plant", 2, 9, 90 }, { "phone", 0, 8, -90 }, { "vent", 0, 11, -90 }, { "board", 2, 12, 90 } } },
		screens = { 0, 18, 9, 7, "security", lit = 2, decor = { rack = 2, chair = 1, monitors = 1 } },
		home = { 9, 18, 8, 8, "home", decor = { sofa = 1, tv = 1, sideboard = 1, lampstand = 1, window = 1, clock = 1 } },
		study = { 17, 18, 5, 5, "home", lit = 2, decor = { shelf = 2, desk = 1 } },
		way = { 3, 25, 3, 3, "lift", decor = {} },
	},
	doors = {
		{ "lift", "loop", id = "back", lock = { loop = "back", text = "" }, label = "BACK" }, { "loop", "screens", id = "on", lock = { loop = "on", text = "" }, label = "ON" },
		{ "screens", "home", id = "home", lock = { text = "Number 14. Your own front door." }, label = "14" }, { "home", "study" }, { "screens", "way", id = "exit", kind = "slide", lock = { needs = "liftkey", text = "The lift wants a key." }, label = "LIFT" },
	},
	spawn = "loop", spawnAt = { 1, 1 }, spawnYaw = 180,
	things = {
		{ id = "rules", kind = "read", room = "loop", look = "doc", what = "Chalk on the floor", label = "Read", title = "Chalk on the floor", text = "REMEMBER THE CORRIDOR.\n\nIf nothing has changed: go ON.\nIf something has changed: go BACK.\n\nFive times right and it lets you through. It is not testing you. It is asking you whether it got it right.", keep = true },
		{ id = "wall", kind = "use", room = "screens", prop = "monitors", label = "Look at the screens", what = "Hundreds of monitors", from = "wall", fx = { { "cut", "otherfacility" }, { "unlock", "home" }, { "open", "home" }, { "ring", "phone" } } },
		{ id = "phone", kind = "use", room = "home", prop = "phone", label = "Answer", what = "Your telephone", from = "phone", fx = { { "hush", 6 }, { "talk", { { "SELF", "Have you ever dreamed about a place you've never visited?" }, { "SELF", "Look on the table. It came while you were asleep." } } } } },
		{ id = "liftkey", kind = "item", item = "liftkey", look = "key", room = "study", from = "key", what = "Lift key" },
		{ id = "S7", kind = "doc", look = "tape", room = "screens" }, { id = "R7", kind = "doc", room = "study" }, { id = "D8", kind = "doc", room = "home" },
		{ id = "mirrorphoto", kind = "read", room = "home", look = "picture", what = "Photograph", title = "The photograph from the package", text = "You left it in the car.\n\nHere it lies on your sideboard, and it has been here for a long time: under it the wood is darker.\n\nIn this one you are looking at the camera.", side = "photo" },
		{ id = "b1", kind = "battery", room = "screens" }, { id = "b2", kind = "battery", room = "home" }, { id = "b3", kind = "battery", room = "study" },
	},
	steps = {
		{ id = "loop", text = "Remember the corridor", hint = "Look at everything once. If something changes, take the door BACK. If nothing has changed, take the door ON. Five in a row.", done = "loop" },
		{ id = "wall", text = "Look at the monitors", hint = "The wall of screens.", done = "wall" },
		{ id = "phone", text = "Your telephone is ringing", hint = "Your apartment is behind the door marked 14.", done = "phone" },
		{ id = "key", text = "Find the lift key", hint = "In your study.", done = "liftkey" },
		{ id = "exit", text = "Take the lift", hint = "The sliding door in the room with the monitors.", done = { reach = "way" }, fx = { { "cut", "passenger" } } },
	},
	side = { { id = "photo", text = "Something of yours is lying around" } },
}
