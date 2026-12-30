-- THE THING THAT REMEMBERS: the last conversation and four ways to end it
return {
	n = 12, title = "THE THING THAT REMEMBERS", place = "02:13", fear = 4,
	rooms = {
		black = { 14, 20, 11, 9, "black", decor = {} },
		genway = { 18, 11, 3, 9, "tunnel", lit = 2, decor = { pipes = 2, locker = 1 } },
		gen = { 15, 3, 9, 8, "tunnel", lit = 0, decor = { barrel = 2, crates = 2, pipes = 2, locker = 1 }, put = { { "generator", 3, 3, 0 } } },
		climb = { 24, 5, 16, 3, "tunnel", lit = 0, decor = { pipes = 2 } },
		niche = { 30, 8, 4, 4, "tunnel", lit = 0, decor = { locker = 2 } },
		surface = { 40, 0, 12, 14, "forest" },
		homeway = { 25, 23, 5, 3, "dream", decor = {} },
		home = { 30, 20, 8, 8, "home", decor = { sofa = 1, tv = 1, sideboard = 1, lampstand = 1, window = 1 } },
		truthway = { 9, 23, 5, 3, "archive", decor = {} },
		truth = { 0, 19, 9, 10, "lab", lit = 2, decor = { rack = 3, console = 1, cabinet = 2, desk = 1, tapes = 2 } },
	},
	doors = {
		{ "black", "genway", id = "escape", kind = "slide", lock = { text = "" , hidden = true }, label = "SURFACE" }, { "genway", "gen", kind = "open", wide = 1 }, { "gen", "climb", id = "climb", kind = "slide", lock = { text = "No power." }, label = "EXIT" }, { "climb", "niche", kind = "open", wide = 1 }, { "climb", "surface", kind = "open", wide = 3 },
		{ "black", "homeway", id = "replace", lock = { text = "", hidden = true }, label = "14" }, { "homeway", "home", kind = "open", wide = 1 },
		{ "black", "truthway", id = "truth", lock = { docs = "C", need = 5, text = "A lock with five slots, each as wide as a classified document." }, label = "HALE" }, { "truthway", "truth", kind = "open", wide = 1 },
	},
	spawn = "black", spawnAt = { 5, 7 },
	things = {
		{ id = "talk", kind = "use", room = "black", at = { 5, 2, 180 }, prop = "terminal", label = "Speak to it", what = "The monitor is waiting", from = "talk", fx = { { "cut", "conversation" }, { "unlock", "escape" }, { "unlock", "replace" }, { "checkpoint" } } },
		{ id = "chair", kind = "ending", ending = "forgotten", room = "black", at = { 5, 4, 0 }, prop = "blackchair", label = "Sit down", what = "The chair", from = "choice", hold = 1.5, lore = { T = 6, S = 8, P = 3 }, refuse = "Not yet. It does not know enough about you, and neither do you. (All audio tapes, security recordings and photographs are needed.)" },
		{ id = "power", kind = "puzzle", type = "route", size = 5, seed = 77, room = "gen", prop = "breaker", label = "Open", what = "Emergency generator", from = "choice", title = "SURFACE EXIT", fx = { { "sound", "power", "gen" }, { "lit", "climb", 3 }, { "lit", "gen", 3 }, { "unlock", "climb" }, { "open", "climb" }, { "goal", "RUN. Up, and out", "Through the tunnel to the forest. There are lockers half way." }, { "hunt", "genway", 60 } } },
		{ id = "surface", kind = "zone", room = "surface", from = "choice", ending = "escape" },
		{ id = "copy", kind = "ending", ending = "replacement", room = "home", prop = "console", label = "Start the reconstruction", what = "Your memory, complete", from = "choice", hold = 1.5 },
		{ id = "cable1", kind = "lever", group = "line", need = 3, secs = 30, room = "truth", at = { 0, 2, -90 }, prop = "lever", label = "Cut", what = "Line 1966", from = "choice" },
		{ id = "cable2", kind = "lever", group = "line", need = 3, secs = 30, room = "truth", at = { 0, 7, -90 }, prop = "lever", label = "Cut", what = "Line 1978", from = "choice" },
		{ id = "cable3", kind = "lever", group = "line", need = 3, secs = 30, room = "truth", at = { 5, 9, 0 }, prop = "lever", label = "Cut", what = "Line 1994", from = "choice", ending = "truth" },
		{ id = "arch", kind = "read", room = "truth", look = "doc", what = "Miriam's archive", title = "Miriam Hale: What I believe", text = "First I thought: a visitor from elsewhere. Then: a sum of all of us, a crowd that dreams it is one person.\n\nNow I think it is older than both. It stood in that corridor before there was anyone to dream of it, and it was nobody, and it did not mind, because there was no one to tell it so.\n\nThen we looked at it.\n\nCut the three lines of 1966, 1978 and 1994, quickly, one after the other. It will not be free. But it will be left in peace." },
		{ id = "b1", kind = "battery", room = "gen" }, { id = "b2", kind = "battery", room = "homeway" }, { id = "b3", kind = "battery", room = "niche" },
	},
	steps = {
		{ id = "talk", text = "Speak to it", hint = "The screen in front of the chair.", first = { { "hush", 8 } }, done = "talk" },
		{ id = "choice", text = "Decide how you will be remembered", hint = "SURFACE: start the generator and run. 14: let it finish your memory. HALE: cut the old line (5 classified documents). Or sit down in the chair (all tapes, recordings and photographs).", done = "ending" },
	},
	side = {},
}
