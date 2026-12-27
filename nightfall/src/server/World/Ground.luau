--!strict
-- The ground floor of Blackwater Station and the yard in front of it. The first chapter,
-- the last one and the night shift all happen here.

local rgb = Color3.fromRGB

local Ground = {}

-- `o.look` is "" or "97"; `o.lamps` is what the lights start as; `o.yard` builds outside.
function Ground.build(b: any, o: any)
	local look = o.look or ""
	b:room("reception", -20, 31, 40, 28, "lobby" .. look, { h = 14, name = "Reception" })
	b:room("hall", -20, 22, 60, 8, "hall" .. look, { h = 10, name = "Corridor" })
	b:room("records", -20, 1, 18, 20, "office" .. look, { name = "General Office" })
	b:room("marrow", -1, 1, 18, 20, "office" .. look, { name = "Dr. Marrow" })
	b:room("breakroom", 18, 1, 22, 20, "office" .. look, { name = "Staff Room" })
	b:room("security", -37, 31, 16, 16, "hall" .. look, { name = "Security", bare = true })
	b:room("cloaks", 21, 31, 18, 16, "hall" .. look, { name = "Cloakroom", bare = true })
	b:room("utility", 41, 22, 14, 18, "service", { h = 12, name = "Plant Room" })
	b:room("stairs", -37, 14, 16, 16, "service", { h = 12, name = "Stairwell", pit = true, bare = true })
	if o.yard then
		b:room("yard", -45, 60, 90, 74, "yard", { open = true, h = 30, name = "The Yard" })
		b:door("front", "yard", "reception", 0, "steel", { w = 8, h = 9, locked = true, label = "Locked. There was a guard booth by the gate." })
		b:window("reception", "yard", -12, 9, 3, 10)
		b:window("reception", "yard", 12, 9, 3, 10)
	end
	b:door("lobbyhall", "reception", "hall", 0, "open", { w = 9, h = 9, frame = "wood" })
	b:door("security", "reception", "security", 39, "office")
	b:door("cloakslobby", "reception", "cloaks", 39, "office")
	b:door("cloakshall", "hall", "cloaks", 30, "office")
	b:door("records", "hall", "records", -11, "office")
	b:door("marrow", "hall", "marrow", 8, "wood", { locked = o.locked ~= false, label = "There's a keypad. Four digits." })
	b:door("breakroom", "hall", "breakroom", 29, "office")
	b:door("utility", "hall", "utility", 26, "steel")
	b:door("stairs", "hall", "stairs", 26, "steel", { locked = o.locked ~= false, label = "STAFF PASS ONLY." })

	-- Reception
	b:put("reception", "reception", 29, 18, -90)
	b:put("bench", "reception", 2.2, 21, 90, { w = 8 })
	b:put("bench", "reception", 10, 26.4, 180, { w = 6 })
	b:put("plant", "reception", 2.5, 26, 0, { loose = true })
	b:put("plant", "reception", 37.5, 2.6, 0, { loose = true })
	b:put("plant", "reception", 2.5, 2.6, 0, { loose = true })
	b:put("swivel", "reception", 33, 17, -80, { loose = true })
	b:put("chair", "reception", 11, 6, 160, { loose = true })
	b:put("chair", "reception", 14, 6, 200, { loose = true })
	b:put("clock", "reception", 0, 0, 0, { at = b:onWall("reception", "n", 8, 9.4) })
	b:put("sign", "reception", 0, 0, 0, { at = b:onWall("reception", "n", 20, 11.6), words = "BLACKWATER STATION\nHUMAN MEMORY RESEARCH", w = 13, h = 2.2, size = 34 })
	b:put("photo", "reception", 0, 0, 0, { at = b:onWall("reception", "w", 21, 6), w = 4, h = 2.4 })
	b:put("camera", "reception", 0, 0, 0, { at = b:onWall("reception", "e", 26, 11.6), id = "reception", name = "CAM 1  RECEPTION" })
	b:use("bell", b:at("reception", 28, 14.4, 0, 4), "Ring", { reach = 5 })

	-- Corridor
	b:put("bench", "hall", 14, 6.9, 180, { w = 5 })
	b:put("cabinet", "hall", 33, 6.8, 180, { n = 4 })
	b:put("vending", "hall", 54.2, 1.7, 0)
	b:put("notices", "hall", 0, 0, 0, { at = b:onWall("hall", "n", 18.5, 5.6) })
	b:put("clock", "hall", 0, 0, 0, { at = b:onWall("hall", "s", 42, 8) })
	b:put("sign", "hall", 0, 0, 0, { at = b:onWall("hall", "w", 1.4, 8.3), words = "STAIRS", w = 2.4, h = 0.9, size = 26 })
	b:put("sign", "hall", 0, 0, 0, { at = b:onWall("hall", "e", 6.4, 8.3), words = "PLANT", w = 2.4, h = 0.9, size = 26 })
	b:put("camera", "hall", 0, 0, 0, { at = b:onWall("hall", "e", 2, 9) * CFrame.Angles(0, 0.12, 0), id = "hall", name = "CAM 2  CORRIDOR", down = -10 })
	b:put("trolley", "hall", 24, 6.6, 90, { loose = true })

	-- General office
	b:put("desk", "records", 4, 6, 90, { crt = "FILE NOT FOUND\n\nFILE NOT FOUND\n\nFILE NOT F" })
	b:put("desk", "records", 14, 6, -90)
	b:put("desk", "records", 4, 14, 90)
	b:put("swivel", "records", 7, 6, -90, { loose = true })
	b:put("swivel", "records", 11, 6.5, 100, { loose = true })
	b:put("chair", "records", 7, 14, -70, { loose = true })
	b:put("cabinet", "records", 5.5, 1.4, 0, { n = 5 })
	b:put("shelf", "records", 16.6, 14.5, -90, { w = 6 })
	b:put("clock", "records", 0, 0, 0, { at = b:onWall("records", "s", 15, 8) })
	b:put("plant", "records", 16, 1.8, 0, { loose = true })

	-- Dr. Marrow
	b:put("desk", "marrow", 9, 6.5, 180, { lamp = true, crt = false })
	b:put("swivel", "marrow", 9, 4, 0, { loose = true })
	b:put("chair", "marrow", 7, 10.5, 170, { loose = true })
	b:put("chair", "marrow", 11.5, 10.5, 195, { loose = true })
	b:put("shelf", "marrow", 4, 1.2, 0, { w = 6, tapes = true })
	b:put("shelf", "marrow", 14, 1.2, 0, { w = 6 })
	b:put("board", "marrow", 0, 0, 0, { at = b:onWall("marrow", "e", 10, 5.6), words = "what it hears it keeps\nwhat it keeps we lose\n\n41 = 41 = 42 ?" })
	b:put("photo", "marrow", 0, 0, 0, { at = b:onWall("marrow", "w", 8, 5.6), w = 2, h = 2.4 })
	b:put("clock", "marrow", 0, 0, 0, { at = b:onWall("marrow", "s", 14, 8) })
	b:put("plant", "marrow", 1.8, 17.8, 0, { loose = true })

	-- Staff room
	b:put("counter", "breakroom", 7, 1.5, 0, { w = 10, sink = 2 })
	b:put("fridge", "breakroom", 14, 1.6, 0)
	b:put("table", "breakroom", 6, 11, 0, { w = 7, d = 4, meal = true })
	b:put("table", "breakroom", 16.5, 11, 0, { w = 7, d = 4, meal = true })
	for i, p in { { 4.2, 8.2, 0 }, { 8, 8.2, 0 }, { 4.2, 13.8, 180 }, { 8, 13.8, 180 }, { 14.7, 8.2, 0 }, { 18.4, 8.2, 0 }, { 18.4, 13.8, 180 } } do
		b:put("chair", "breakroom", p[1], p[2], p[3] + i * 7 % 13 - 6, { loose = true })
	end
	b:put("notices", "breakroom", 0, 0, 0, { at = b:onWall("breakroom", "w", 10, 5.6) })
	b:put("clock", "breakroom", 0, 0, 0, { at = b:onWall("breakroom", "e", 10, 8) })
	b:put("vending", "breakroom", 20, 18.2, 180)

	-- Security
	b:put("monitors", "security", 1.8, 8, 90)
	b:put("swivel", "security", 5.5, 8, -90, { loose = true })
	b:put("locker", "security", 6, 1.5, 0, { hide = "hide:security" })
	b:put("locker", "security", 9, 1.5, 0)
	b:put("cabinet", "security", 5, 14.6, 180, { n = 3 })
	b:put("sign", "security", 0, 0, 0, { at = b:onWall("security", "e", 13, 6.5), words = "OBSERVE.\nDO NOT INTERVENE.", w = 4.4, h = 1.6, size = 24 })
	b:put("clock", "security", 0, 0, 0, { at = b:onWall("security", "s", 12, 8) })

	-- Cloakroom
	b:put("coats", "cloaks", 9, 15.4, 180, { n = 9 })
	b:put("shoes", "cloaks", 13.5, 14.6, 180, { n = 9 })
	b:put("bench", "cloaks", 9, 10, 0, { w = 6 })
	b:put("locker", "cloaks", 16.4, 4, -90, { hide = "hide:cloaks" })
	b:put("locker", "cloaks", 16.4, 7, -90)
	b:put("locker", "cloaks", 16.4, 10, -90)

	-- Plant room
	b:put("generator", "utility", 7.5, 13.5, 180)
	b:put("panel", "utility", 0, 0, 0, { at = b:onWall("utility", "e", 5, 4.6), sockets = 2 })
	b:put("barrel", "utility", 2, 9.5, 0, { loose = true })
	b:put("barrel", "utility", 3.2, 8, 0, { color = rgb(116, 60, 40) })
	b:put("crate", "utility", 11.6, 9.2, 20, { words = "SPARES", loose = true })
	b:put("shelf", "utility", 5, 1.2, 0, { w = 5 })

	-- Stairwell: a landing, and steps going down out of the light.
	b:put("stairs", "stairs", 8, 8, 0, { at = b:at("stairs", 8, 7.6, 180), w = 8, n = 12 })
	local model = b.rooms.stairs.model
	local grey = rgb(62, 62, 58)
	local function slab(x: number, y: number, z: number, sx: number, sy: number, sz: number, solid: boolean?): Part
		return b:part(model, Vector3.new(sx, sy, sz), b:at("stairs", x, z, 180, y), grey, Enum.Material.Concrete, solid ~= false)
	end
	slab(8, -0.5, 12.2, 17, 1, 8.6)
	slab(2, -5.5, 4, 4, 11, 9)
	slab(14, -5.5, 4, 4, 11, 9)
	local ramp = b:part(model, Vector3.new(8, 0.6, 17), b:at("stairs", 8, 0.6, 180, -4.9) * CFrame.Angles(math.rad(-33.7), 0, 0), grey, Enum.Material.Concrete, true)
	ramp.Transparency = 1
	slab(8, -5, -7.5, 9, 14, 1)
	for _, x in { 3.6, 12.4 } do
		slab(x, -5, -4, 0.8, 14, 8)
	end
	slab(8, 2.6, -4, 9, 1, 8)
	slab(8, -9.6, -4.5, 9, 1, 8)
	b:put("sign", "stairs", 0, 0, 0, { at = b:onWall("stairs", "w", 12, 6), words = "SUB-LEVEL 1  >\nSUB-LEVEL 2  >\nSUB-LEVEL 3  >\n", w = 4, h = 2.4, size = 22 })
	b:put("barrel", "stairs", 2, 14, 0)

	-- Lights
	local mode = o.lamps or { "off" }
	local kind = if look == "97" then "warm" else "tube"
	b:lampGrid("reception", 3, 2, kind, "ground", mode)
	b:lampGrid("hall", 5, 1, kind, "ground", mode, { turn = 90 })
	b:lampGrid("records", 1, 2, kind, "ground", mode)
	b:lampGrid("marrow", 1, 2, kind, "ground", mode)
	b:lampGrid("breakroom", 2, 1, kind, "ground", mode)
	b:lampGrid("security", 1, 1, kind, "ground", mode)
	b:lampGrid("cloaks", 1, 1, kind, "ground", mode)
	b:lamp("utility", 7, 5, "cage", "plant", "on")
	b:lamp("stairs", 8, 12, "red", "stairs", "on")

	-- Where he stands
	b:spot("watch", "reception", 36, 18, -90)
	b:spot("watch", "reception", 4, 4, 0)
	b:spot("watch", "reception", 20, 3, 0)
	b:spot("watch", "hall", 57, 5.5, -90)
	b:spot("watch", "hall", 2.5, 4, 90)
	b:spot("watch", "hall", 44, 2, -90)
	b:spot("watch", "records", 9, 3.5, 0)
	b:spot("watch", "marrow", 9, 17, 0)
	b:spot("watch", "breakroom", 11, 4.4, 0)
	b:spot("watch", "cloaks", 9, 13, 0)
	b:spot("watch", "utility", 3, 5, -90)
	for _, p in { { "records", 9, 3.6 }, { "breakroom", 11, 16 }, { "cloaks", 4, 13 }, { "reception", 36, 24 }, { "utility", 4, 6 }, { "hall", 40, 4 } } do
		b:spot("silent", p[1], p[2], p[3])
	end
	b:spot("friend", "hall", 55, 4, -90)
	b:spot("friend", "hall", 5, 4, 90)
	b:spot("friend", "reception", 20, 8, 0)
	b:spot("friend", "breakroom", 11, 7, 0)
	b:put("vent", "hall", 0, 0, 0, { at = b:onWall("hall", "s", 27, 1.5), mouth = true })
	b:put("vent", "breakroom", 0, 0, 0, { at = b:onWall("breakroom", "e", 16, 1.5), mouth = true })
	b:put("vent", "reception", 0, 0, 0, { at = b:onWall("reception", "w", 15, 1.5), mouth = true })
end

-- Outside, at night, as you find it.
function Ground.yard(b: any)
	b:put("van", "yard", 52, 62, 180)
	b:put("gate", "yard", 45, 71, 180)
	b:put("booth", "yard", 27, 50, 90)
	b:put("swivel", "yard", 26, 51, 90, { y = 0.4 })
	b:put("barrel", "yard", 62, 6, 0)
	b:put("barrel", "yard", 65, 7.4, 0, { color = rgb(116, 60, 40) })
	b:put("crate", "yard", 22, 5, 14, { words = "BWS" })
	b:put("crate", "yard", 19, 6.4, 40, { s = 2 })
	b:put("antenna", "yard", 78, 16, 0, { h = 26 })
	b:put("sign", "yard", 36, 40, 180, { y = 5, words = "NO UNAUTHORISED\nPERSONS\nBEYOND THIS POINT", w = 5, h = 2.8, size = 28, paper = rgb(150, 142, 112), color = rgb(60, 24, 20) })
	b:part(b.rooms.yard.model, Vector3.new(0.3, 4, 0.3), b:at("yard", 36, 40.2, 0, 2), rgb(70, 70, 66), Enum.Material.Metal)
	-- The drive, cracked, with grass coming through.
	b:part(b.rooms.yard.model, Vector3.new(14, 0.12, 73), b:at("yard", 45, 36.5, 0, 0.02), rgb(50, 52, 52), Enum.Material.Asphalt)
	local seed = Random.new(41)
	for i = 0, 9 do
		b:part(
			b.rooms.yard.model,
			Vector3.new(seed:NextNumber(4, 13), 0.13, 0.3),
			b:at("yard", 45 + seed:NextNumber(-2, 2), 4 + i * 7, seed:NextNumber(-30, 30), 0.03),
			rgb(40, 46, 34),
			Enum.Material.Grass
		)
	end
	-- The wood has come right up to the fence. Some of it is older than the building.
	for i = 0, 41 do
		local a = i / 42 * math.pi * 2
		local far = seed:NextNumber(4, 26)
		local x, z = 45 + math.cos(a) * (47 + far), 40 + math.sin(a) * (40 + far)
		if z > 2 or x < -14 or x > 104 then
			b:put("tree", "yard", x, z, i * 40, { h = seed:NextNumber(22, 38) })
		end
	end
	for _, p in { { 10, 14 }, { 82, 40 }, { 14, 62 }, { 74, 66 } } do
		b:put("tree", "yard", p[1], p[2], p[1] * 9, { h = 24 })
	end
	b:lamp("yard", 38, 58, "post", "yard", "on", { y = 13, turn = -90 })
	b:lamp("yard", 52, 30, "post", "yard", "flicker", { y = 13, turn = 90 })
	b:lamp("yard", 45, 1.4, "cage", "yard", "on", { y = 12.6, range = 34, bright = 2 })
	b:lamp("yard", 27, 50, "cage", "yard", "on", { y = 8.9, range = 14 })
	b:spot("watch", "yard", 8, 22, 90)
	b:spot("watch", "yard", 82, 26, -90)
	b:spot("watch", "yard", 33, 3.5, 180)
	b:spot("watch", "yard", 57, 3.5, 180)
	b:spot("watch", "yard", 70, 62, -90)
end

return Ground
