-- THE SECURITY WING: the first pursuit
local rails = {}
for x = 0, 13 do
	if x < 9 or x > 11 then
		table.insert(rails, { "rails", x, 5, 90 })
	end
end
table.insert(rails, { "railcar", 9, 5, 90 })
return {
	n = 6, title = "THE SECURITY WING", place = "Floor 6, security headquarters", fear = 3,
	rooms = {
		start = { 10, 0, 3, 2, "tunnel", decor = {} },
		hall = { 10, 2, 3, 12, "security", lit = 2, decor = { sign = 1, camera = 2, board = 1, speaker = 1 } },
		hq = { 0, 3, 10, 7, "security", decor = { rack = 1, desk = 2, chair = 2, locker = 2, cabinet = 1 } },
		lockers = { 13, 2, 7, 6, "security", decor = { locker = 5, sofa = 1, sink = 1 } },
		jonas = { 13, 8, 7, 6, "security", lit = 2, decor = { desk = 1, bed = 1, cabinet = 1, photo = 1 } },
		cell = { 0, 11, 5, 4, "concrete", lit = 2, isolated = true, decor = { chair = 1, sink = 1 }, put = { { "scrawl", 2, 0, 180, "4 0 7 3" } } },
		tunnel = { 10, 14, 3, 14, "tunnel", lit = 3 },
		sideA = { 13, 17, 5, 5, "tunnel", lit = 2, decor = { locker = 2, crates = 1 } },
		sideB = { 5, 21, 5, 5, "tunnel", lit = 2, decor = { locker = 2, barrel = 1 } },
		platform = { 4, 28, 14, 7, "tunnel", decor = { crates = 2, barrel = 2, sign = 1 }, put = rails },
	},
	doors = {
		{ "start", "hall", kind = "open", wide = 3 }, { "hall", "hq", label = "HEADQUARTERS" }, { "hall", "lockers", label = "LOCKERS" }, { "hall", "jonas", id = "jonas", lock = { code = "4073", text = "J. REED. Four digits." }, label = "J. REED" },
		{ "hall", "tunnel", id = "tunnel", kind = "slide", lock = { text = "It opens only in an emergency." }, label = "RAILWAY" }, { "tunnel", "sideA", kind = "open" }, { "tunnel", "sideB", kind = "open" }, { "tunnel", "platform", id = "gate", kind = "slide", label = "PLATFORM" },
	},
	spawn = "start",
	things = {
		{ id = "S3", kind = "doc", look = "tape", room = "hq" }, { id = "S4", kind = "doc", look = "tape", room = "lockers" }, { id = "S5", kind = "doc", look = "tape", room = "hq" }, { id = "T3", kind = "doc", look = "tape", room = "sideB" },
		{ id = "cams", kind = "cams", room = "hq", prop = "monitors", label = "Watch the cameras", what = "Monitor wall", feeds = { { "CAMERA 06", "hall" }, { "CAMERA 07", "lockers" }, { "CAMERA 08", "tunnel" }, { "CAMERA 09", "cell" }, { "CAMERA 10", "platform" }, { "CAMERA 11", "hq" } } },
		{ id = "last", kind = "use", room = "jonas", prop = "player", label = "Play the last recording", what = "Tape recorder", from = "last", fx = { { "cut", "jonas" }, { "checkpoint" }, { "lit", "*", 3 }, { "unlock", "tunnel" }, { "open", "tunnel" }, { "hunt", "hq", 75 } } },
		{ id = "brake", kind = "use", room = "platform", prop = "lever", label = "Release the brake", what = "Track lever", from = "car", fx = { { "sound", "power", "platform" } } },
		{ id = "car", kind = "use", room = "platform", at = { 10, 1, 0 }, prop = "terminal", label = "Start the rail car", what = "Track 1: RESIDENTIAL", from = "ride", fx = { { "cut", "railway" } } },
		{ id = "S0", kind = "read", room = "lockers", look = "doc", what = "Rota", title = "Night rota", text = "Mon: Reed\nTue: Reed\nWed: Reed\nThu: Reed\nFri: Reed\n\nUnderneath, in the same hand:\n\"I have been on leave since Monday.\"", side = "rota" },
		{ id = "b1", kind = "battery", room = "hq" }, { id = "b2", kind = "battery", room = "lockers" }, { id = "b3", kind = "battery", room = "jonas" }, { id = "b4", kind = "battery", room = "platform" },
	},
	steps = {
		{ id = "tapes", text = "Find Jonas Reed's recordings (3)", hint = "Two in the headquarters, one in the locker room.", done = { "S3", "S4", "S5" } },
		{ id = "code", text = "Find the code to Jonas Reed's room", hint = "He painted it on a wall that only camera nine can see. Use the monitor wall.", done = { reach = "jonas" } },
		{ id = "last", text = "Play Jonas's last recording", hint = "It is still in his tape recorder.", done = "last" },
		{ id = "run", text = "RUN. Get to the railway platform", hint = "Through the emergency door, straight down the tunnel. Lockers in the side rooms can hide you.", done = { reach = "platform" }, fx = { { "close", "gate" }, { "lock", "gate" }, { "calm" }, { "gather", "platform" } } },
		{ id = "car", text = "Release the brake of the rail car", hint = "A red lever on the wall of the platform.", done = "brake" },
		{ id = "ride", text = "Take the rail car to the residential block", hint = "The terminal beside the car.", done = "car" },
	},
	side = { { id = "rota", text = "Who was on duty?" } },
}
