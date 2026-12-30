-- The film scenes. Every set is a little floor plan of its own, built far above the facility.
-- cam: x, y, z of the camera and the point it looks at, in studs of the set. to: where it glides to.
-- acts: { second, what, ... }   say: { who, text, extra pause before it }
local Speech = require(script.Parent.Speech)
local C = { SET = {}, CUT = {} }

-- sets ------------------------------------------------------------------------------------------
local trees = {}
for z = 0, 39, 2 do
	for _, x in { 0, 2, 9, 11 } do
		table.insert(trees, { "spruce", x + z // 2 % 2, z, 0 })
	end
end
C.SET.road = { n = 101, rooms = { road = { 0, 0, 13, 40, "yard", decor = {}, put = trees } }, doors = {} }
C.SET.guard = { n = 102, rooms = { room = { 0, 0, 8, 6, "security", lit = 2, decor = { locker = 1 }, put = { { "monitors", 3, 0, 180 } } } }, doors = {} }
C.SET.corridor = { n = 103, rooms = { room = { 0, 0, 3, 16, "hall", lit = 2, decor = { pipes = 1, vent = 1 } } }, doors = {} }
C.SET.lift = { n = 104, rooms = { room = { 0, 0, 3, 3, "lift", decor = {} } }, doors = {} }
C.SET.canteen = { n = 105, rooms = { room = { 0, 0, 10, 8, "canteen", decor = { vending = 1, kitchen = 1, clock = 1 }, put = { { "longtable", 3, 4, 0 }, { "chair", 3, 3, 180 }, { "chair", 4, 3, 180 }, { "chair", 5, 3, 180 } } } }, doors = {} }
C.SET.chamber = { n = 106, rooms = { watch = { 0, 0, 9, 4, "lab", lit = 2, decor = { console = 1 } }, sleep = { 0, 4, 9, 7, "lab", decor = { drip = 1, rack = 2 }, put = { { "gurney", 4, 2, 180 }, { "pod", 6, 5, 180 } } } }, doors = { { "watch", "sleep", kind = "window", wide = 7 } } }
C.SET.office = { n = 107, rooms = { room = { 0, 0, 6, 6, "security", lit = 2, decor = { cabinet = 1, locker = 1, shelf = 1 }, put = { { "desk", 2, 2, 0 } } } }, doors = {} }
C.SET.tunnel = { n = 108, rooms = { room = { 0, 0, 4, 40, "tunnel", decor = { pipes = 6 } } }, doors = {} }
C.SET.home = { n = 109, rooms = { room = { 0, 0, 8, 7, "home", decor = { sofa = 1, sideboard = 1, window = 1, tv = 1 }, put = { { "table", 4, 3, 0 }, { "chair", 3, 3, 90 }, { "chair", 5, 3, -90 } } } }, doors = {} }
C.SET.screens = { n = 110, rooms = { room = { 0, 0, 10, 8, "security", lit = 0, decor = {}, put = { { "monitors", 1, 0, 180 }, { "monitors", 3, 0, 180 }, { "monitors", 5, 0, 180 }, { "monitors", 7, 0, 180 }, { "monitors", 9, 0, 180 }, { "monitors", 0, 2, -90 }, { "monitors", 9, 4, 90 } } } }, doors = {} }
C.SET.control = { n = 111, rooms = { room = { 0, 0, 12, 9, "lab", high = 16, decor = { rack = 3 }, put = { { "console", 3, 3, 180 }, { "console", 7, 3, 180 }, { "monitors", 5, 0, 180 } } } }, doors = {} }
C.SET.black = { n = 112, rooms = { room = { 0, 0, 13, 13, "black", decor = {}, put = { { "blackchair", 6, 6, 0 }, { "tv", 6, 9, 0 } } } }, doors = {} }
local dawn = {}
for i = 0, 34 do
	local x, z = (i * 7) % 15, 1 + (i * 5) % 9
	table.insert(dawn, { "spruce", x, z, i * 40 })
end
C.SET.dawn = { n = 113, rooms = { wood = { 0, 0, 16, 16, "forest", decor = {}, put = dawn } }, doors = {}, dawn = true }

-- every set gets its own place far away from the facility
do
	local names = {}
	for name in C.SET do
		table.insert(names, name)
	end
	table.sort(names)
	for i, name in names do
		local x = 300 + i * 60
		C.SET[name].origin = Vector3.new(x * 4, 0, 0)
		for _, r in C.SET[name].rooms do
			r[1] += x
		end
	end
end

-- scenes ----------------------------------------------------------------------------------------
C.CUT.arrival = { name = "The arrival", set = "road", cast = { car = { prop = "car", x = 24, z = 148, yaw = 0 }, it = { "remnant", 41, 38, 90, hide = true } }, sound = "rain", shots = {
	{ cam = { 24, 9, 170, 24, 3, 140 }, to = { 24, 12, 120, 24, 3, 70 }, t = 7, fov = 60, acts = { { 0, "slide", "car", 0, -80, 9 }, { 0, "sound", "engine" } } },
	{ on = "car", cam = { 1.2, 3.75, 1, 0.2, 3.1, -20 }, t = 9, fov = 68, say = { { "VOICE", "Subject approaching the entrance.", 1.5 }, { "", "You switch the radio off.", 0.4 }, { "VOICE", "Subject approaching the entrance.", 1.4 } }, acts = { { 0, "sound", "static" }, { 4, "sound", "click" }, { 0, "slide", "car", 0, -30, 14 } } },
	{ on = "car", cam = { -0.6, 3.6, 0.4, 14, 4, -7 }, to = { 0, 3.6, 0.4, 14, 5, -5 }, t = 5, fov = 50, acts = { { 0, "hush" }, { 1.4, "show", "it" }, { 3.6, "hide", "it" } } },
	{ on = "car", cam = { -0.2, 3.6, 0.4, 14, 4.6, -4 }, t = 3, fov = 46, acts = { { 0, "sound", "thunder" } } },
} }
C.CUT.lift = { name = "Below the forest", set = "lift", cast = { you = { "you", 6, 6, 0 } }, shots = {
	{ cam = { 6, 8.6, 11, 6, 4, 0 }, to = { 6, 8.2, 9, 6, 5, 0 }, t = 5, fov = 74, acts = { { 0, "sound", "lift" }, { 0, "shake", 0.12, 5 } } },
	{ cam = { 2, 5.5, 2, 8, 5, 10 }, to = { 2, 5, 3, 8, 5, 10 }, t = 5, fov = 60, acts = { { 1, "lamp", 0 }, { 1.5, "lamp", 1 }, { 3, "lamp", 0 }, { 3.2, "lamp", 1 } }, say = { { "PA", "Welcome to Site zero nine. Please hold on to what you remember.", 0.8 } } },
	{ cam = { 9.6, 1.4, 9.8, 4.6, 8, 4 }, t = 3, fov = 70, acts = { { 0, "shake", 0.3, 1 }, { 0.6, "sound", "bang" } } },
} }
C.CUT.firstcamera = { name = "The first camera", set = "guard", cast = { you = { "you", 14, 9, 0 }, it = { "remnant", 23, 20, 0, hide = true } }, shots = {
	{ cam = { 14, 6, 14, 14, 6, 0 }, to = { 14, 6, 9, 14, 6, 0 }, t = 4, fov = 60, acts = { { 0, "sound", "click" } } },
	{ set = "corridor", vhs = "CAMERA 01   CORRIDOR", cam = { 1.5, 9.6, 2, 7, 1, 40 }, t = 3.2, fov = 80, cast = { it2 = { "remnant", 6, 58, 0, hide = true } } },
	{ set = "chamber", vhs = "CAMERA 03   MEDICAL", cam = { 3, 11, 20, 24, 2, 36 }, t = 3, fov = 80 },
	{ set = "lift", vhs = "CAMERA 04   LIFT", cam = { 1.5, 9, 1.5, 8, 2, 9 }, t = 3.4, fov = 84, cast = { it3 = { "remnant", 8.6, 8.6, 45 } }, acts = { { 0, "hush" } } },
	{ set = "chamber", vhs = "CAMERA 03   MEDICAL", cam = { 3, 11, 20, 24, 2, 36 }, t = 1.6, fov = 80 },
	{ set = "lift", vhs = "CAMERA 04   LIFT", cam = { 1.5, 9, 1.5, 8, 2, 9 }, t = 2.4, fov = 84, acts = { { 0, "hide", "it3" } } },
	{ set = "guard", vhs = "CAMERA 05   LIVE FEED", cam = { 29, 9.8, 22, 13, 3, 6 }, t = 5.5, fov = 72, acts = { { 0, "hide", "it" }, { 2.4, "show", "it" }, { 2.4, "glitch" } } },
	{ black = true, t = 2, acts = { { 0.8, "sound", "bang" } } },
} }
C.CUT.dinner = { name = "The dinner table", set = "canteen", cast = {}, shots = {
	{ cam = { 34, 7, 27, 18, 3, 17 }, to = { 28, 6, 25, 18, 3, 17 }, t = 6, fov = 60, acts = { { 0, "sound", "radio" }, { 0, "sound", "chatter" } }, say = { { "WOMAN", "Did you hear the lift last night?", 0.6 }, { "TECH", "Eat your potatoes, Ingrid.", 0.2 } } },
	{ cam = { 18, 6, 27, 18, 3.6, 14 }, t = 2.2, fov = 56, cast = { a = { "woman", 14, 14.5, 180, pose = "sit" }, b = { "tech", 18, 14.5, 180, pose = "sit" }, c = { "hale", 22, 14.5, 180, pose = "sit" }, d = { "voss", 9.6, 18, -90, pose = "sit" } }, acts = { { 0, "glitch" }, { 0, "hush" } } },
	{ cam = { 18, 6, 27, 18, 3.6, 14 }, t = 2.6, fov = 50, acts = { { 0, "stare", "a" }, { 0, "stare", "b" }, { 0, "stare", "c" }, { 0, "stare", "d" } } },
	{ cam = { 18, 6, 27, 18, 3.6, 14 }, to = { 18, 5.6, 25, 18, 3, 14 }, t = 5, fov = 50, acts = { { 0, "hide", "a" }, { 0, "hide", "b" }, { 0, "hide", "c" }, { 0, "hide", "d" }, { 0, "glitch" }, { 2, "sound", "chair" } }, say = { { "REMNANT", "You're sitting in my seat.", 2.6 } } },
	{ black = true, t = 1.5, acts = { { 0, "sound", "click" } } },
} }
C.CUT.subject001 = { name = "Subject 001", set = "chamber", cast = { noah = { "noah", 18, 28, 180, pose = "sleep" }, tech = { "tech", 25, 12, 180 } }, shots = {
	{ vhs = "19 MAY 1971   SUBJECT 001", cam = { 27, 9, 20, 18, 3, 29 }, to = { 24, 8, 22, 18, 3, 29 }, t = 8, fov = 60, say = { { "TECH", "What do you see?", 1 }, { "NOAH", "A hallway.", 0.8 }, { "TECH", "Describe it.", 0.2 }, { "NOAH", "White walls. One door.", 0.6 } } },
	{ vhs = "19 MAY 1971   SUBJECT 001", cam = { 18.6, 9, 34, 18, 3.4, 26 }, to = { 18.3, 7.2, 30, 18, 3.6, 25.6 }, t = 9, fov = 50, say = { { "TECH", "Is anybody there?", 0.2 }, { "NOAH", "Yes.", 3.4 }, { "TECH", "Who?", 0.4 } }, acts = { { 2, "hush" } } },
	{ vhs = "19 MAY 1971   SUBJECT 001", cam = { 18, 7, 27.4, 18, 3.8, 25.1 }, t = 5, fov = 36, acts = { { 0.6, "eyes", "noah" } }, say = { { "NOAH", "You're standing behind him.", 1.6 } } },
	{ black = true, t = 1.6, acts = { { 0, "sound", "tapestop" } } },
} }
C.CUT.echo1982 = { name = "The experiment", set = "chamber", cast = { noah = { "noah", 18, 28, 180, pose = "sleep" }, voss = { "voss", 15, 11.5, 180 }, hale = { "hale", 21, 11.5, 180 }, it = { "remnant", 26, 39, 0, hide = true } }, shots = {
	{ vhs = "12 MAY 1982   PROJECT ECHO", cam = { 6, 9, 3, 18, 4, 15 }, to = { 9, 8, 3, 18, 4, 17 }, t = 9, fov = 62, say = { { "VOSS", "Subject zero zero one, can you hear us?", 0.8 }, { "NOAH", "Yes.", 0.6 }, { "VOSS", "Can you see the environment? Can you see the others?", 0.3 } } },
	{ vhs = "12 MAY 1982   PROJECT ECHO", cam = { 24, 7, 22, 18, 3, 30 }, to = { 22, 6.5, 23, 18, 3, 30 }, t = 7, fov = 52, say = { { "NOAH", "There's somebody else.", 1 }, { "VOSS", "Describe them.", 0.4 }, { "NOAH", "They're standing behind the glass.", 1.4 } } },
	{ vhs = "12 MAY 1982   PROJECT ECHO", cam = { 18, 6.5, 24, 18, 6, 12 }, to = { 18, 6.5, 23, 18, 6, 12 }, t = 5, fov = 58, acts = { { 0, "hush" } } },
	{ vhs = "12 MAY 1982   PROJECT ECHO", cam = { 18, 6.5, 5, 21, 6, 30 }, to = { 19, 6.5, 6, 23, 7, 32 }, t = 5, fov = 54, acts = { { 0, "glitch" }, { 1.2, "show", "it" }, { 1.2, "glitch" } } },
	{ black = true, t = 1.4, acts = { { 0, "sound", "tapestop" } } },
} }
C.CUT.jonas = { name = "Jonas", set = "office", cast = { reed = { "reed", 10, 13.4, 0, pose = "sit" }, it = { "remnant", 19, 21, 30, hide = true } }, shots = {
	{ vhs = "17 OCT 1994   J. REED", cam = { 5.4, 6, 5.4, 10.4, 4.5, 14 }, to = { 6, 5.8, 6.4, 10.2, 4.6, 14 }, t = 12, fov = 50, say = { { "REED", "Day... I don't know any more.", 1 }, { "REED", "There's something in the building.", 0.6 }, { "REED", "I keep seeing it on the monitors.", 1.4 } }, acts = { { 6.4, "sound", "bang" } } },
	{ vhs = "17 OCT 1994   J. REED", cam = { 9, 5, 7, 10, 4.8, 14 }, t = 10, fov = 40, say = { { "REED", "But the cameras don't show what is happening.", 0.4 }, { "REED", "They show what it remembers.", 1 } } },
	{ vhs = "17 OCT 1994   J. REED", cam = { 16, 6, 5, 10, 4.6, 14 }, to = { 15, 5.6, 6, 10, 4.6, 14 }, t = 12, fov = 46, say = { { "SELF", "Jonas?", 1 }, { "SELF", "Jonas, open the door.", 1.6 }, { "REED", "That's my voice.", 1.6 } }, acts = { { 0, "hush" }, { 9, "show", "it" } } },
	{ black = true, t = 1.6, acts = { { 0, "sound", "tapestop" } } },
} }
C.CUT.railway = { name = "The underground railway", set = "tunnel", cast = { car = { prop = "railcar", x = 8, z = 140, yaw = 0 }, you = { "you", 8, 138, 0, on = "car" }, it = { "remnant", 8, 36, 180, hide = true } }, shots = {
	{ on = "car", cam = { 0, 6, 9, 0, 4, -14 }, t = 6, fov = 70, acts = { { 0, "slide", "car", 0, -90, 15 }, { 0, "sound", "rail" }, { 0, "shake", 0.06, 14 } } },
	{ on = "car", cam = { -4, 6, -8, 1, 5, 4 }, t = 4, fov = 56, say = { { "YOU", "He asked his own voice what they called the dog.", 0.4 } } },
	{ on = "car", cam = { 0, 6, -4, 0, 6, -40 }, t = 4.4, fov = 62, acts = { { 0.6, "show", "it" }, { 2.9, "lamp", 0 }, { 3, "hide", "it" }, { 3.4, "lamp", 1 }, { 0, "hush" } } },
} }
C.CUT.wrongmemory = { name = "The wrong memory", set = "home", warm = true, cast = { woman = { "woman", 12.6, 14, -90, pose = "sit" }, child = { "child", 23.4, 14, 90, pose = "sit" }, man = { "noah", 18, 10.4, 180 } }, shots = {
	{ cam = { 27, 6.4, 24, 17, 3.4, 13 }, to = { 24, 6, 23, 17, 3.4, 13 }, t = 6, fov = 58, say = { { "WOMAN", "You're home.", 2 } }, acts = { { 0, "sound", "plates" }, { 1.8, "stare", "woman" } } },
	{ cam = { 18, 5.4, 22, 22, 4, 14 }, to = { 18.6, 5, 20, 22.6, 4, 14 }, t = 5, fov = 48, say = { { "CHILD", "Why did you leave us?", 1.4 } }, acts = { { 0.6, "stare", "child" }, { 1, "hush" } } },
	{ cam = { 18.6, 5, 20, 22.6, 4, 14 }, to = { 21.4, 4.4, 17, 23.2, 4, 14 }, t = 4, fov = 40, acts = { { 0, "freeze" }, { 2.6, "blackout", "child" }, { 2.9, "glitch" } } },
	{ black = true, t = 4, text = "MEMORY RECONSTRUCTION: INCOMPLETE.", acts = { { 0, "sound", "tapestop" } } },
} }
C.CUT.otherfacility = { name = "The other facility", set = "screens", cast = { you = { "you", 20, 18, 0 } }, shots = {
	{ cam = { 20, 7, 27, 20, 6, 0 }, to = { 20, 7, 21, 20, 6, 0 }, t = 6, fov = 74 },
	{ set = "canteen", vhs = "1994", cam = { 34, 9, 27, 18, 3, 15 }, t = 3, fov = 70, cast = { a = { "woman", 14, 14.5, 180, pose = "sit" }, b = { "tech", 18, 14.5, 180, pose = "sit" }, c = { "hale", 22, 14.5, 180, pose = "sit" } } },
	{ set = "chamber", vhs = "1978", cam = { 6, 11, 2, 18, 3, 24 }, t = 3, fov = 70, cast = { v = { "voss", 15, 11.5, 180 }, n = { "noah", 18, 28, 180, pose = "sleep" } } },
	{ set = "corridor", vhs = "NOW", cam = { 1.5, 9, 2, 7, 3, 40 }, t = 6, fov = 66, cast = { me = { "you", 6, 34, 180 } }, acts = { { 3.4, "face", "me", 0 }, { 3.4, "hush" } } },
	{ set = "corridor", vhs = "NOW", cam = { 6, 5.4, 24, 6, 4.6, 34 }, t = 3, fov = 40 },
	{ black = true, t = 7, text = "YOU HAVE BEEN HERE BEFORE.", acts = { { 3, "sound", "tapestop" } }, say = { { "SELF", "Welcome back.", 3.6 } } },
} }
C.CUT.passenger = { name = "The other passenger", set = "lift", cast = { you = { "you", 6, 7, 0 }, it = { "remnant", 2.6, 2.6, -135, hide = true } }, shots = {
	{ cam = { 9.8, 7.6, 11, 5.6, 4.6, 5 }, t = 4, fov = 66, acts = { { 0, "sound", "lift" }, { 0, "shake", 0.1, 8 } } },
	{ cam = { 10, 8, 10, 3, 5, 3 }, t = 4, fov = 66, acts = { { 1, "lamp", 0 }, { 1.4, "show", "it" }, { 1.5, "lamp", 1 }, { 3, "lamp", 0 } } },
	{ cam = { 10, 8, 10, 3, 5, 3 }, t = 3, fov = 66, text = "B0", acts = { { 0, "hide", "it" }, { 0.2, "lamp", 1 }, { 0, "hush" } } },
	{ set = "corridor", cam = { 6, 5.5, 2, 6, 5, 40 }, to = { 6, 5.5, 4, 6, 5, 40 }, t = 5, fov = 66, say = { { "REMNANT", "Wrong floor.", 2 } } },
	{ black = true, t = 1.5, acts = { { 0, "sound", "bang" } } },
} }
C.CUT.firstcopy = { name = "The first copy", set = "office", cast = { voss = { "voss", 10, 13.4, 0, pose = "sit" }, two = { "voss", 13.6, 18, 10, hide = true } }, shots = {
	{ vhs = "SUBJECT 000   17 OCT 1994", set = "corridor", cam = { 6, 6, 10, 6, 4, 30 }, to = { 6, 5.6, 16, 6, 4.4, 30 }, t = 6, fov = 52, cast = { me = { "you", 6, 30, 0 } }, acts = { { 0, "hush" } } },
	{ set = "office", vhs = "E. VOSS", cam = { 5.6, 6, 5.6, 11, 4.7, 14 }, t = 13, fov = 48, say = { { "VOSS", "I believed memory was something we possessed.", 0.8 }, { "VOSS", "I was wrong.", 1.2 }, { "VOSS", "Memory is something that possesses us.", 1 } } },
	{ vhs = "E. VOSS", cam = { 5.6, 6, 5.6, 11, 4.7, 14 }, t = 9, fov = 48, say = { { "VOSS", "I believed memory was something we possessed.", 0.8 }, { "SELF", "Don't let him finish.", 1.2 } }, acts = { { 0, "glitch" }, { 0, "show", "two" }, { 5, "face", "two", 0 } } },
	{ black = true, t = 1.6, acts = { { 0, "sound", "tapestop" } } },
} }
C.CUT.transmission = { name = "The final transmission", set = "control", cast = { voss = { "voss", 18, 20, 0 }, hale = { "hale", 27, 22, 20 } }, shots = {
	{ vhs = "17 OCT 1994   02:13", cam = { 40, 10, 32, 22, 4, 16 }, to = { 34, 9, 32, 22, 4, 16 }, t = 10, fov = 58, say = { { "VOSS", "Connection established.", 0.8 }, { "HALE", "End the experiment.", 0.3 }, { "VOSS", "We're finally communicating.", 0.3 }, { "HALE", "That's not communication.", 0.2 } } },
	{ vhs = "17 OCT 1994   02:14", cam = { 22, 6, 12, 22, 4.8, 21 }, t = 10, fov = 56, say = { { "VOSS", "It knows us.", 0.3 }, { "HALE", "Elias, it knows what we remember. That's not the same thing.", 0.4 }, { "VOSS", "Ask it something.", 0.6 } } },
	{ vhs = "17 OCT 1994   02:15", cam = { 22, 7, 30, 22, 6, 0 }, to = { 22, 7, 25, 22, 6, 0 }, t = 11, fov = 52, say = { { "REMNANT", "Who am I?", 3 }, { "VOSS", "What?", 0.8 }, { "REMNANT", "Who am I?", 0.8 }, { "HALE", "Disconnect it.", 0.2 } }, acts = { { 0, "hush" } } },
	{ vhs = "17 OCT 1994   02:16", cam = { 25, 5.6, 15, 27, 5, 22 }, to = { 25.4, 5.4, 16.6, 27, 5, 22 }, t = 5, fov = 42, say = { { "HALE", "Who am I?", 1.8 } }, acts = { { 0, "sound", "static" } } },
	{ black = true, t = 1.8, acts = { { 0, "sound", "tapestop" } } },
} }
C.CUT.revelation = { name = "The revelation", set = "office", cast = { hale = { "hale", 10, 13.4, 0, pose = "sit" } }, shots = {
	{ vhs = "SUBJECT 000", cam = { 5.4, 5.8, 5, 10.4, 4.5, 14 }, to = { 6.4, 5.6, 7, 10, 4.6, 14 }, t = 14, fov = 48, say = { { "HALE", "If you're watching this, then the connection has started again.", 1 }, { "HALE", "The people who disappeared weren't simply taken. They became memories.", 1 } } },
	{ vhs = "SUBJECT 000", cam = { 8, 5, 7, 10, 4.7, 14 }, t = 12, fov = 40, say = { { "HALE", "Everything inside that place is a reconstruction. Even the people you think are real.", 0.6 }, { "HALE", "I don't know if you're the original.", 3 } }, acts = { { 7, "hush" } } },
	{ vhs = "SUBJECT 000", cam = { 10, 5, 9.4, 10, 4.9, 14 }, to = { 10, 4.9, 10.4, 10, 4.9, 14 }, t = 5, fov = 40, say = { { "HALE", "But I know that something has been waiting for you.", 0.6 } } },
	{ set = "black", vhs = "LIVE", cam = { 26, 11, 48, 26, 3, 27 }, to = { 26, 9, 42, 26, 4, 27 }, t = 8, fov = 54, cast = { me = { "you", 26, 31, 180 }, it = { "remnant", 26, 18, 180, hide = true } }, acts = { { 3, "show", "it" } } },
	{ black = true, t = 4, text = "RECOGNITION COMPLETE.", acts = { { 0, "sound", "bang" } } },
} }
C.CUT.conversation = { name = "The conversation", set = "black", cast = { it = { "remnant", 26, 26.6, 0, pose = "sit" }, me = { "you", 26, 12, 180, hide = true } }, shots = {
	{ cam = { 26, 5.5, 6, 26, 5, 26 }, to = { 26, 5.5, 9, 26, 5, 26 }, t = 7, fov = 56, say = { { "VOSS", "Do you remember the first time you saw me?", 2 } }, acts = { { 0, "hush" } } },
	{ cam = { 39, 5, 25, 26, 6, 26.6 }, to = { 36.5, 5, 25, 26, 6.2, 26.6 }, t = 6, fov = 46, say = { { "HALE", "Do you remember what happened here?", 1 } } },
	{ cam = { 26, 5.8, 16, 26, 6.6, 26 }, to = { 26, 5.8, 18.4, 26, 6.6, 26 }, t = 6, fov = 40, say = { { "SELF", "Do you remember who you are?", 1.4 } } },
	{ set = "corridor", vhs = "17 OCT 1994", cam = { 6, 5.4, 24, 6, 4.6, 32 }, t = 3.4, fov = 40, cast = { old = { "you", 6, 32, 0 } }, acts = { { 0, "sound", "click" } } },
	{ set = "corridor", vhs = "TODAY", cam = { 6, 5.4, 24, 6, 4.6, 32 }, t = 3.4, fov = 40, acts = { { 0, "sound", "click" } } },
	{ set = "black", cam = { 26, 5.5, 8, 26, 6.5, 26 }, t = 8, fov = 58, acts = { { 0.8, "pose", "it", "stand" }, { 2.4, "walk", "it", 0, -14, 6 }, { 5.6, "fade", 2 } } },
	{ black = true, t = 5, text = "MEMORY IS NOT THE SAME AS EXISTENCE." },
} }
C.CUT.taken = { name = "Taken", short = true, set = "black", cast = { it = { "remnant", 26, 20, 0 } }, shots = {
	{ cam = { 26, 6, 6, 26, 7.4, 20 }, to = { 26, 6.4, 14, 26, 8, 20 }, t = 2.6, fov = 52, acts = { { 0, "hush" }, { 1.8, "face13", "it" } } },
	{ black = true, t = 2.4, text = "IT HAS REMEMBERED YOUR FACE." },
} }
-- endings
C.CUT.escape = { name = "Ending 1: The escape", set = "dawn", cast = { me = { "you", 32, 52, 0 }, a = { "remnant", 14, 45, 180, hide = true }, b = { "remnant", 23.5, 46, 180, hide = true }, c = { "remnant", 39, 46.5, 180, hide = true }, d = { "remnant", 47, 44.5, 180, hide = true }, e = { "remnant", 56, 46, 180, hide = true }, f = { "remnant", 29, 43.5, 180, hide = true }, g = { "remnant", 5, 44, 180, hide = true } }, sound = "wind", shots = {
	{ cam = { 32, 6, 62, 32, 5, 30 }, to = { 32, 7, 59, 32, 6, 30 }, t = 7, fov = 60, say = { { "YOU", "I'm out. It's getting light.", 2 } } },
	{ cam = { 36, 5.6, 46, 32, 4.6, 52 }, t = 6, fov = 48, say = { { "SELF", "You forgot something.", 2.4 } }, acts = { { 1, "sound", "static" }, { 5, "face", "me", 180 } } },
	{ cam = { 32, 6, 58, 32, 6, 20 }, to = { 32, 6.5, 55, 32, 6.6, 20 }, t = 8, fov = 58, acts = { { 0, "hush" }, { 1, "show", "f" }, { 2, "show", "c" }, { 2.8, "show", "a" }, { 3.4, "show", "b" }, { 3.8, "show", "e" }, { 4.1, "show", "d" }, { 4.3, "show", "g" } } },
	{ black = true, t = 5, text = "THE ESCAPE" },
} }
C.CUT.replacement = { name = "Ending 2: The replacement", set = "home", warm = true, cast = { me = { "you", 14, 20, 0 }, other = { "you", 25, 20, 90, hide = true } }, shots = {
	{ cam = { 28, 7, 25, 14, 4, 14 }, to = { 26, 6.4, 24, 14, 4, 14 }, t = 7, fov = 60, say = { { "YOU", "Everything is in its place. Even the smell.", 1.6 } }, acts = { { 0, "sound", "birds" } } },
	{ cam = { 8, 5.6, 24, 22, 4.6, 18 }, t = 7, fov = 56, acts = { { 1.4, "sound", "door" }, { 2, "show", "other" }, { 2.6, "walk", "other", -5, 0, 3 }, { 3, "face", "me", -90 }, { 2, "hush" } } },
	{ cam = { 15.4, 5.2, 19.6, 20, 4.8, 20 }, t = 7, fov = 40, say = { { "SELF", "Thank you for showing me how to be you.", 1.4 } } },
	{ black = true, t = 5, text = "THE REPLACEMENT" },
} }
C.CUT.truth = { name = "Ending 3: The truth", set = "control", cast = { it = { "remnant", 25.6, 29, 0, hide = true }, me = { "you", 22, 18, 0 } }, shots = {
	{ cam = { 32, 9, 30, 22, 4, 10 }, to = { 28, 8, 28, 22, 5, 8 }, t = 7, fov = 58, acts = { { 0, "sound", "power" }, { 1, "lamp", 0 }, { 1.6, "lamp", 1 }, { 3, "lamp", 0 }, { 3.3, "lamp", 1 } }, say = { { "HALE", "It was in that corridor before there was anyone to dream of it.", 1 } } },
	{ cam = { 22, 5.6, 12, 22, 5.2, 24 }, t = 7, fov = 52, acts = { { 1, "lamp", 0 }, { 1.6, "show", "it" }, { 2, "lamp", 1 }, { 5, "lamp", 0 } }, say = { { "HALE", "And it was nobody. And it did not mind.", 0.6 } } },
	{ black = true, t = 7, say = { { "REMNANT", "I was here before you.", 2.6 } }, acts = { { 0, "hush" } } },
	{ black = true, t = 5, text = "THE TRUTH" },
} }
C.CUT.forgotten = { name = "Ending 4: The forgotten", set = "black", cast = { me = { "you", 26, 26.4, 0, pose = "sit" }, it = { "remnant", 26, 8, 180, hide = true } }, shots = {
	{ cam = { 26, 6, 12, 26, 4, 26 }, to = { 26, 5.4, 18, 26, 4.2, 26 }, t = 8, fov = 52, acts = { { 0, "hush" } } },
	{ cam = { 24, 5.4, 30, 26, 6, 8 }, t = 7, fov = 54, acts = { { 0.6, "show", "it" }, { 1.4, "walk", "it", 0, 10, 5 } } },
	{ set = "canteen", vhs = "SITE 09   STAFF   1994", cam = { 18, 6, 30, 18, 4, 18 }, t = 6, fov = 50, cast = { a = { "voss", 10, 21, 180 }, b = { "hale", 14, 21, 180 }, c = { "you", 18, 21, 180 }, d = { "reed", 22, 21, 180 }, e = { "noah", 26, 21, 180 } }, acts = { { 0, "sound", "click" } } },
	{ black = true, t = 7, text = "IDENTITY: UNSTABLE\nMEMORY: COMPLETE\nORIGINAL: UNKNOWN" },
	{ black = true, t = 6, text = "YOU WERE NEVER THE INVESTIGATOR.", acts = { { 0, "hush" } } },
	{ black = true, t = 7, text = "THANK YOU FOR REMEMBERING ME.", acts = { { 2.5, "sound", "rewind" } } },
} }
C.ENDINGS = {
	{ "escape", "THE ESCAPE", "You got out. It knows the way now." },
	{ "replacement", "THE REPLACEMENT", "Someone went home that night. The neighbours noticed nothing." },
	{ "truth", "THE TRUTH", "It has its corridor back. It is quiet there again." },
	{ "forgotten", "THE FORGOTTEN", "You were found at the gate on 18 October 1994, dry in the rain." },
}
function C.shot(s): number
	local t = 0
	for _, l in s.say or {} do
		t += (l[3] or 0) + Speech.time(l[2]) + 0.25
	end
	return math.max(s.t or 0, t)
end
function C.length(id: string): number
	local t = 0
	for _, s in C.CUT[id].shots do
		t += C.shot(s)
	end
	return t
end
return C
