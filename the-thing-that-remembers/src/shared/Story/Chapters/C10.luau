-- THE FINAL EXPERIMENT
return {
	n = 10, title = "THE FINAL EXPERIMENT", place = "Project Recall, control centre", fear = 4,
	rooms = {
		start = { 8, 0, 3, 3, "lift", decor = {} },
		gallery = { 4, 3, 11, 5, "lab", lit = 2, decor = { rack = 1, sign = 1, speaker = 1, locker = 1, pipes = 2 } },
		control = { 2, 8, 15, 11, "lab", high = 16, lit = 2, decor = { rack = 3, chair = 3, locker = 2, pipes = 2, clock = 1 }, put = { { "monitors", 6, 8, 0 }, { "console", 3, 5, 0 }, { "console", 10, 5, 0 } } },
		miriam = { 17, 8, 6, 5, "office", decor = { desk = 1, cabinet = 1, chair = 1, plant = 1, sofa = 1 } },
		pumps = { 17, 13, 7, 6, "tunnel", lit = 3, decor = { barrel = 2, pipes = 2, locker = 1 } },
		sleepers = { 2, 19, 15, 9, "lab", high = 16, lit = 0, decor = { rack = 2, drip = 3 }, put = { { "pod", 1, 3, 180 }, { "pod", 3, 3, 180 }, { "pod", 5, 3, 180 }, { "pod", 9, 3, 180 }, { "pod", 11, 3, 180 }, { "pod", 13, 3, 180 }, { "pod", 1, 7, 180 }, { "pod", 3, 7, 180 }, { "pod", 5, 7, 180 }, { "pod", 9, 7, 180 }, { "pod", 11, 7, 180 }, { "pod", 13, 7, 180 } } },
		way = { 8, 28, 3, 3, "black", decor = {} },
	},
	doors = {
		{ "start", "gallery", kind = "open", wide = 3 }, { "gallery", "control", kind = "slide", wide = 2, label = "RECALL" }, { "control", "miriam", label = "DR. HALE" }, { "control", "pumps", label = "PUMPS" },
		{ "control", "sleepers", id = "glass", kind = "window", wide = 10, at = 0 }, { "control", "sleepers", id = "sleep", kind = "slide", at = 12, lock = { text = "Opens when the experiment runs." } }, { "sleepers", "way", id = "exit", kind = "door" },
	},
	spawn = "start",
	things = {
		{ id = "pump1", kind = "lever", group = "pumps", need = 3, secs = 24, room = "pumps", at = { 0, 5, -90 }, prop = "lever", label = "Pull", what = "Pump 1" },
		{ id = "pump2", kind = "lever", group = "pumps", need = 3, secs = 24, room = "pumps", at = { 6, 1, 90 }, prop = "lever", label = "Pull", what = "Pump 2" },
		{ id = "pump3", kind = "lever", group = "pumps", need = 3, secs = 24, room = "control", at = { 14, 9, 90 }, prop = "lever", label = "Pull", what = "Pump 3" },
		{ id = "list", kind = "read", look = "doc", room = "miriam", what = "Checklist", title = "RECALL: start sequence", text = "Memorise. Do not carry this sheet into the control room, it copies whatever is written down.\n\nFirst the PUMPS must run. Then:\n\nLay the sleepers down before you open the line. Open the line before you give it a voice. Give it a voice before you ask it to recall. And before all of these: light, so that you see who is standing there." },
		{ id = "console", kind = "puzzle", type = "order", room = "control", at = { 7, 2, 180 }, prop = "terminal", label = "Start Project Recall", what = "Main console", from = "console", title = "START SEQUENCE", ends = { "FIRST", "LAST" }, items = { "LIGHT", "SLEEPERS", "LINE", "VOICE", "RECALL" }, fx = { { "cut", "transmission" }, { "lit", "*", 3 }, { "unlock", "sleep" }, { "open", "sleep" }, { "checkpoint" }, { "hunt", "gallery", 60 } } },
		{ id = "C4", kind = "doc", room = "miriam" }, { id = "R9", kind = "doc", room = "control", on = "console" }, { id = "S8", kind = "doc", look = "tape", room = "pumps" },
		{ id = "cup", kind = "read", room = "miriam", look = "box", what = "Coffee cup", label = "Touch", title = "A coffee cup", text = "SITE 09, 25 YEARS.\n\nIt is thirty-two years since anyone sat here. The coffee is still warm. On the rim, somebody has just stopped drinking.", side = "cup" },
		{ id = "b1", kind = "battery", room = "gallery" }, { id = "b2", kind = "battery", room = "pumps" }, { id = "b3", kind = "battery", room = "miriam" },
	},
	steps = {
		{ id = "list", text = "Find out how the experiment was started", hint = "Miriam Hale's office is beside the control room.", done = "list" },
		{ id = "pumps", text = "Start the three pumps", hint = "Two levers in the pump room, one in the control room beside its door. All within a short time.", done = "pumps" },
		{ id = "console", text = "Start the sequence at the main console", hint = "Light, sleepers, line, voice, recall.", done = "console" },
		{ id = "run", text = "Get out through the sleepers' hall", hint = "The door in the corner of the control room, then straight across the hall.", done = { reach = "way" }, fx = { { "calm" } } },
	},
	side = { { id = "cup", text = "Miriam's desk is tidy" } },
}
