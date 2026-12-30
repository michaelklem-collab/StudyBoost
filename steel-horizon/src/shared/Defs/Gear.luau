--!nonstrict
-- The armoury: every weapon by category, attachments, skins, uniforms, headgear, emotes,
-- vehicle paint and vehicle upgrades, and what a player's loadout may look like.
-- An item belongs to a player when its level is reached or when it was bought with credits.
-- Nothing here is a random box. The one thing for Robux is the style pack: looks only.
local W = require(script.Parent.Weapons) :: any
local G = {}

G.ITEMS = {} :: { [string]: any } -- "kind:id" -> {key, kind, id, name, level (free from then on), price}
local function item(kind: string, id: string, name: string, level: number?, price: number, more)
	local it = more or {}
	it.key, it.kind, it.id, it.name, it.level, it.price = kind .. ":" .. id, kind, id, name, level, price
	G.ITEMS[it.key] = it
	return it
end

-- weapons ---------------------------------------------------------------------------------
-- slot: where it goes in the loadout
G.CATEGORIES = {
	{ id = "assault", name = "ASSAULT", slot = "primary", list = { { "AK74", 1, 0 }, { "M4A1", 3, 900 }, { "AKM", 5, 1200 }, { "M16A4", 7, 1500 }, { "QBZ95", 9, 1800 }, { "G36", 13, 2400 }, { "G3A3", 18, 3200 }, { "AK12", 23, 4200 }, { "HK416", 29, 5400 }, { "SCARH", 36, 7000 } } },
	{ id = "smg", name = "SUBMACHINE", slot = "primary", list = { { "MP5", 2, 700 }, { "Bizon", 11, 2200 }, { "MP7", 25, 4600 } } },
	{ id = "lmg", name = "MACHINE GUNS", slot = "primary", list = { { "RPK", 6, 1500 }, { "M249", 15, 2800 }, { "PKM", 21, 3800 }, { "M240Foot", 30, 5600 }, { "MG3Foot", 38, 7600 }, { "Minigun", 60, 16000 } } },
	{ id = "sniper", name = "SNIPER", slot = "primary", list = { { "SVD", 7, 1600 }, { "QBU88", 16, 3000 }, { "M110", 24, 4400 }, { "G22", 34, 6600 }, { "M82", 44, 9400 } } },
	{ id = "shotgun", name = "SHOTGUNS", slot = "primary", list = { { "M870", 2, 800 }, { "M1014", 4, 1000 }, { "Saiga12", 27, 5000 } } },
	{ id = "pistol", name = "PISTOLS", slot = "sidearm", list = { { "Makarov", 1, 0 }, { "M9", 3, 500 }, { "P8", 8, 900 }, { "QSZ92", 14, 1300 }, { "G18", 20, 2400 }, { "DEagle", 26, 3600 } } },
	{ id = "launcher", name = "LAUNCHERS", slot = "launcher", list = { { "RPG7", 1, 0 }, { "M72", 6, 1300 }, { "IglaS", 10, 2000 }, { "Pzf3", 14, 2600 }, { "CarlGustaf", 19, 3400 }, { "FIM92", 22, 3900 }, { "PF98", 28, 5200 }, { "MGL", 33, 6400 }, { "RPG29", 41, 8600 }, { "Javelin", 48, 11000 } } },
	{ id = "explosive", name = "EXPLOSIVES", slot = "explosive", list = { { "Frag", 1, 0 }, { "Impact", 12, 1800 }, { "Satchel", 20, 3600 } } },
	{ id = "melee", name = "MELEE", slot = "melee", list = { { "Knife", 1, 0 }, { "Spade", 7, 800 }, { "Machete", 17, 2000 }, { "Axe", 31, 4000 } } },
}
G.WEAPONS = {} -- [weapon] = item, with its slot and category
for _, c in G.CATEGORIES do
	for _, e in c.list do
		G.WEAPONS[e[1]] = item("weapon", e[1], W[e[1]].name, e[2], e[3], { slot = c.slot, category = c.id })
	end
end
-- How rare a thing is follows from how long it takes to get: one glance at the colour tells
G.RARITY = {
	{ name = "COMMON", color = Color3.fromRGB(176, 186, 200) },
	{ name = "UNCOMMON", color = Color3.fromRGB(92, 204, 104) },
	{ name = "RARE", color = Color3.fromRGB(74, 150, 255) },
	{ name = "EPIC", color = Color3.fromRGB(184, 98, 255) },
	{ name = "LEGENDARY", color = Color3.fromRGB(255, 176, 46) },
}
function G.rarity(it): any
	local p = it.price
	return G.RARITY[if p < 700 then 1 elseif p < 1700 then 2 elseif p < 3800 then 3 elseif p < 7200 then 4 else 5]
end
G.SLOTS = { "primary", "launcher", "sidearm", "explosive", "melee" }
G.SLOT_NAME = { primary = "PRIMARY", launcher = "LAUNCHER", sidearm = "SIDEARM", explosive = "EXPLOSIVE", melee = "MELEE" }
G.COUNT = { Frag = 3, Impact = 3, Satchel = 2 } -- how many a loadout carries

-- attachments --------------------------------------------------------------------------------
-- One of each group per weapon. Once unlocked it fits every weapon that takes the group.
G.GROUPS = {
	{ id = "sight", name = "SIGHT", list = { { "dot", "Red dot", 2, 400, "Clear view, a little closer" }, { "scope", "4x scope", 10, 1500, "Magnified glass sight" } } },
	{ id = "muzzle", name = "MUZZLE", list = { { "brake", "Compensator", 4, 600, "28% less recoil" }, { "can", "Suppressor", 8, 1200, "Quiet and no flash, 6% less damage" } } },
	{ id = "mag", name = "MAGAZINE", list = { { "ext", "Extended", 6, 900, "40% more rounds, slower to change" }, { "quick", "Quick-change", 12, 1600, "Reloads a quarter faster" } } },
	{ id = "grip", name = "GRIP", list = { { "fore", "Foregrip", 5, 700, "20% less recoil" }, { "laser", "Laser", 14, 1900, "15% tighter shots" } } },
}
G.MODS = {} -- [group] = {[id] = item}
for _, g in G.GROUPS do
	G.MODS[g.id] = {}
	for _, e in g.list do
		G.MODS[g.id][e[1]] = item("mod", g.id .. "." .. e[1], e[2], e[3], e[4], { group = g.id, mod = e[1], text = e[5] })
	end
end

-- may this weapon carry this group?
function G.takes(id: string, group: string): boolean
	local w = W[id]
	if not w or w.kind ~= "gun" or not G.WEAPONS[id] then
		return false
	elseif w.hold == "pistol" then
		return group == "muzzle" or group == "mag"
	elseif id == "Minigun" then
		return false
	elseif group == "sight" then
		return not w.scope
	end
	return true
end

-- the weapon with its attachments: the same numbers on the server and on the client
local tuned = {}
function G.tune(id: string, mods): any
	local w = W[id]
	if not w or not mods or next(mods) == nil then
		return w
	end
	local key = G.pack(id, mods, nil)
	if tuned[key] then
		return tuned[key]
	end
	local t = table.clone(w)
	local function scale(k: string, f: number)
		t[k] = (t[k] or 1) * f
	end
	if mods.sight == "dot" then
		t.zoom = math.min(t.zoom, 36)
		scale("spread", 0.95)
	elseif mods.sight == "scope" then
		t.zoom, t.scope = 18, true
		scale("spread", 0.85)
	end
	if mods.muzzle == "brake" then
		scale("kick", 0.72)
	elseif mods.muzzle == "can" then
		t.quiet = true
		scale("kick", 0.92)
		scale("dmg", 0.94)
	end
	if mods.mag == "ext" then
		t.mag = math.floor(w.mag * 1.4 + 0.5)
		scale("reload", 1.15)
	elseif mods.mag == "quick" then
		scale("reload", 0.75)
	end
	if mods.grip == "fore" then
		scale("kick", 0.8)
	elseif mods.grip == "laser" then
		scale("spread", 0.85)
	end
	tuned[key] = t
	return t
end

-- skins --------------------------------------------------------------------------------------
-- colours by surface (Materials.luau); shine: the material of the painted parts
local rgb = Color3.fromRGB
local function skin(id, name, level, price, body, top, dark, trim, shine)
	item("skin", id, name, level, price, { colors = {
		gunBody = { body, shine }, gunTan = { body, shine }, gunOlive = { body, shine }, gunPale = { body, shine }, gunTop = { top, shine }, gunDark = { dark, shine }, gunWood = { dark, shine },
		gunAccent = { trim }, gunSky = { trim }, gunLime = { trim }, gunRed = { trim },
	}, swatch = { body, top, dark, trim } })
end
skin("dune", "Dune", 3, 300, rgb(222, 186, 124), rgb(176, 138, 86), rgb(140, 104, 66), rgb(250, 240, 214))
skin("pine", "Pine", 5, 300, rgb(92, 138, 70), rgb(58, 92, 52), rgb(44, 66, 44), rgb(214, 196, 120))
skin("frost", "Frost", 9, 450, rgb(236, 244, 250), rgb(176, 204, 226), rgb(120, 152, 184), rgb(70, 160, 236))
skin("ember", "Ember", 15, 700, rgb(196, 48, 38), rgb(120, 26, 28), rgb(48, 30, 34), rgb(255, 176, 46))
skin("tide", "Tide", nil, 900, rgb(40, 112, 206), rgb(26, 66, 142), rgb(20, 38, 86), rgb(120, 236, 255))
skin("violet", "Violet", nil, 900, rgb(142, 82, 214), rgb(88, 46, 150), rgb(48, 30, 84), rgb(255, 138, 226))
skin("candy", "Candy", nil, 1200, rgb(255, 142, 190), rgb(250, 246, 250), rgb(240, 96, 156), rgb(110, 226, 240))
skin("hazard", "Hazard", nil, 1500, rgb(250, 196, 30), rgb(34, 34, 38), rgb(34, 34, 38), rgb(250, 196, 30))
skin("carbon", "Carbon", 25, 1800, rgb(44, 47, 54), rgb(28, 30, 35), rgb(18, 19, 23), rgb(255, 92, 60), Enum.Material.DiamondPlate)
skin("jade", "Jade", nil, 2400, rgb(48, 190, 140), rgb(24, 122, 96), rgb(16, 74, 62), rgb(255, 226, 128), Enum.Material.Foil)
skin("gold", "Gold", 50, 6000, rgb(255, 200, 62), rgb(232, 160, 36), rgb(66, 48, 32), rgb(255, 246, 206), Enum.Material.Foil)
skin("plasma", "Plasma", nil, 8000, rgb(40, 34, 72), rgb(66, 240, 255), rgb(24, 20, 48), rgb(255, 74, 210), nil)

-- people ----------------------------------------------------------------------------------------
-- uniforms keep the team readable: each side wears its own shade of the pattern, and everybody
-- carries a band in the team colour
local function outfit(id, name, level, price, volk, sokol, boots)
	item("outfit", id, name, level, price, { shirt = { Volk = volk, Sokol = sokol }, boots = boots or rgb(34, 32, 30) })
end
outfit("field", "Field uniform", 1, 0, rgb(118, 134, 72), rgb(196, 170, 112))
outfit("winter", "Winter smock", 6, 500, rgb(232, 226, 220), rgb(214, 228, 240), rgb(70, 72, 80))
outfit("night", "Night ops", 12, 900, rgb(72, 50, 54), rgb(46, 56, 82))
outfit("jungle", "Jungle", 18, 1200, rgb(74, 122, 58), rgb(56, 122, 104))
outfit("pilot", "Flight suit", nil, 1600, rgb(196, 104, 52), rgb(74, 122, 178), rgb(48, 44, 42))
outfit("parade", "Parade dress", nil, 2600, rgb(146, 34, 40), rgb(34, 60, 134), rgb(18, 18, 22))
outfit("arctic", "Snow leopard", 32, 3200, rgb(208, 196, 188), rgb(182, 204, 224), rgb(92, 96, 108))
item("hat", "helmet", "Helmet", 1, 0)
item("hat", "beret", "Beret", 4, 400)
item("hat", "boonie", "Bush hat", 10, 700)
item("hat", "cap", "Field cap", 14, 700)
item("hat", "nvg", "Night-vision helmet", 21, 1800)
item("hat", "ushanka", "Fur hat", nil, 1500)
item("hat", "mask", "Gas mask", nil, 2200)
item("hat", "crown", "Champion's crown", 75, 20000)
G.EMOTES = {}
local function emote(id, name, level, price, time, loop)
	table.insert(G.EMOTES, item("emote", id, name, level, price, { time = time, loop = loop }))
end
emote("wave", "Wave", 1, 0, 2.6)
emote("salute", "Salute", 1, 0, 2.4)
emote("cheer", "Cheer", 5, 400, 3)
emote("point", "Move out", 8, 400, 2)
emote("flex", "Flex", nil, 800, 3.2)
emote("dance", "Boot camp shuffle", 15, 1200, 8, true)
emote("spin", "Windmill", nil, 1600, 6, true)
emote("pushups", "Push-ups", nil, 1200, 8, true)
emote("sit", "Take five", 11, 600, 20, true)
G.EMOTE_SLOTS = 4

-- what happens where an enemy goes down, for everybody to see
item("effect", "none", "Nothing", 1, 0)
item("effect", "confetti", "Confetti", 4, 500)
item("effect", "cubes", "Block burst", 9, 900)
item("effect", "bubbles", "Bubbles", nil, 900)
item("effect", "stars", "Seeing stars", nil, 1200)
item("effect", "coins", "Coin shower", nil, 1600)
item("effect", "bolt", "Lightning", 17, 2000)
item("effect", "rocket", "Fireworks", 28, 3400)
item("effect", "ghost", "Ghost", nil, 2800)
item("effect", "crown", "Crowned", nil, 18000, { feat = { "best", 3 } })
-- a little something that hangs from the weapon
item("charm", "none", "Nothing", 1, 0)
item("charm", "cube", "Lucky cube", 2, 300)
item("charm", "tag", "Dog tags", 7, 600)
item("charm", "star", "Star", 12, 900)
item("charm", "duck", "Rubber duck", nil, 1100)
item("charm", "die", "Die", nil, 1100)
item("charm", "bomb", "Little bomb", nil, 1400)
item("charm", "heart", "Heart", 19, 1500)
item("charm", "target", "Bullseye", nil, 9000, { feat = { "heads", 2 } })
item("charm", "wreck", "Wrecking ball", nil, 9000, { feat = { "blocks", 2 } })
item("charm", "cup", "Golden cup", nil, 24000, { feat = { "wins", 3 } })

-- vehicle paint: base coat and the patches of the pattern, laid over the original scheme
local function paint(id, name, level, price, base, ...)
	item("paint", id, name, level, price, { base = base, patches = { ... } })
end
paint("sand", "Desert sand", 8, 1200, { 206, 176, 122 }, { 168, 130, 82 }, { 126, 96, 64 })
paint("snow", "Snowfield", 13, 1200, { 232, 238, 242 }, { 182, 200, 214 }, { 120, 138, 152 })
paint("forest", "Deep forest", 19, 1500, { 78, 104, 58 }, { 44, 66, 40 }, { 122, 96, 62 })
paint("urban", "Concrete", nil, 1800, { 142, 146, 150 }, { 92, 96, 102 }, { 54, 57, 62 })
paint("midnight", "Midnight", nil, 2600, { 34, 42, 66 }, { 22, 26, 42 }, { 58, 72, 112 })
paint("tiger", "Tiger", nil, 4200, { 232, 134, 40 }, { 34, 28, 26 }, { 250, 196, 96 })
paint("lagoon", "Lagoon", nil, 4200, { 34, 152, 170 }, { 22, 92, 128 }, { 142, 222, 214 })
paint("royal", "Royal", 45, 7000, { 78, 44, 132 }, { 232, 184, 64 }, { 48, 28, 88 })

-- vehicle upgrades: three steps each, for one vehicle at a time
G.UPGRADES = {
	{ id = "armour", name = "Armour", text = "+6% strength per step", step = 0.06 },
	{ id = "engine", name = "Engine", text = "+4% power and speed per step", step = 0.04 },
	{ id = "gun", name = "Loading gear", text = "7% faster fire per step", step = 0.07 },
}
G.STEPS = 3
G.STYLE = { skin = true, outfit = true, hat = true, emote = true, paint = true, effect = true, charm = true } -- what the style pack covers
G.UPGRADE = {}
for _, u in G.UPGRADES do
	G.UPGRADE[u.id] = u
end
-- what step n (1 to 3) costs for a vehicle whose unlock price is given
function G.upgradePrice(price: number, n: number): number
	return math.max(100, math.floor(price * 0.14 * n / 50 + 0.5) * 50)
end

-- levels -> the vehicle's own numbers; a table shared by everybody who asks for the same
local made = {}
function G.vehicle(d, up): any
	if not up or ((up.armour or 0) + (up.engine or 0) + (up.gun or 0)) == 0 then
		return d
	end
	local key = tostring(d.id or d.name) .. (up.armour or 0) .. (up.engine or 0) .. (up.gun or 0)
	if made[key] then
		return made[key]
	end
	local t = table.clone(d)
	t.hp = math.floor(d.hp * (1 + (up.armour or 0) * G.UPGRADE.armour.step) + 0.5)
	local e = 1 + (up.engine or 0) * G.UPGRADE.engine.step
	for _, k in { "vmax", "power", "wet", "dry", "lift", "climb" } do
		if type(d[k]) == "number" then
			t[k] = d[k] * (if k == "lift" then 1 + (e - 1) * 0.4 elseif k == "vmax" then 1 + (e - 1) * 0.7 else e)
		end
	end
	t.haste = 1 - (up.gun or 0) * G.UPGRADE.gun.step
	made[key] = t
	return t
end
-- "210" on the model's Upgrades attribute
function G.steps(s: any): { [string]: number }
	s = if type(s) == "string" then s else ""
	return { armour = tonumber(string.sub(s, 1, 1)) or 0, engine = tonumber(string.sub(s, 2, 2)) or 0, gun = tonumber(string.sub(s, 3, 3)) or 0 }
end

-- loadout ------------------------------------------------------------------------------------------
function G.fresh()
	return { primary = "AK74", launcher = "RPG7", sidearm = "Makarov", explosive = "Frag", melee = "Knife", mods = {}, skins = {}, outfit = "field", hat = "helmet", emotes = { "wave", "salute" }, paints = {}, effect = "none", charm = "none" }
end

-- "AK74/dot.can.ext.fore/ember/duck"
function G.pack(id: string, mods, skinId: string?, charm: string?): string
	local m = mods or {}
	return id .. "/" .. (m.sight or "") .. "." .. (m.muzzle or "") .. "." .. (m.mag or "") .. "." .. (m.grip or "") .. "/" .. (skinId or "") .. (if charm and charm ~= "none" then "/" .. charm else "")
end
function G.unpack(s: string): (string, any, string?, string?)
	local a = string.split(s, "/")
	local mods = {}
	local m = string.split(a[2] or "", ".")
	for i, g in { "sight", "muzzle", "mag", "grip" } do
		if m[i] and m[i] ~= "" then
			mods[g] = m[i]
		end
	end
	return a[1], mods, if a[3] and a[3] ~= "" then a[3] else nil, a[4]
end

-- Whatever was stored, or sent by a client, becomes a loadout that makes sense. has(key) says
-- whether the player owns an item; what is not theirs is replaced by the standard issue.
function G.clean(raw, has: ((string) -> boolean)?)
	local out = G.fresh()
	if type(raw) ~= "table" then
		return out
	end
	local function own(key: string): boolean
		return G.ITEMS[key] ~= nil and (has == nil or has(key))
	end
	for _, slot in G.SLOTS do
		local id = raw[slot]
		if type(id) == "string" and G.WEAPONS[id] and G.WEAPONS[id].slot == slot and own("weapon:" .. id) then
			out[slot] = id
		end
	end
	for id, m in if type(raw.mods) == "table" then raw.mods else {} do
		if type(id) == "string" and G.WEAPONS[id] and type(m) == "table" then
			local keep = {}
			for group, mod in m do
				if type(group) == "string" and type(mod) == "string" and G.takes(id, group) and own("mod:" .. group .. "." .. mod) then
					keep[group] = mod
				end
			end
			if next(keep) then
				out.mods[id] = keep
			end
		end
	end
	for id, s in if type(raw.skins) == "table" then raw.skins else {} do
		if type(id) == "string" and G.WEAPONS[id] and type(s) == "string" and own("skin:" .. s) then
			out.skins[id] = s
		end
	end
	if type(raw.outfit) == "string" and own("outfit:" .. raw.outfit) then
		out.outfit = raw.outfit
	end
	for _, k in { "effect", "charm" } do
		if type(raw[k]) == "string" and own(k .. ":" .. raw[k]) then
			out[k] = raw[k]
		end
	end
	if type(raw.hat) == "string" and own("hat:" .. raw.hat) then
		out.hat = raw.hat
	end
	if type(raw.emotes) == "table" then
		out.emotes = {}
		for i = 1, G.EMOTE_SLOTS do
			local e = raw.emotes[i]
			if type(e) == "string" and own("emote:" .. e) and not table.find(out.emotes, e) then
				table.insert(out.emotes, e)
			end
		end
		if #out.emotes == 0 then
			out.emotes = { "wave" }
		end
	end
	local n = 0
	for v, p in if type(raw.paints) == "table" then raw.paints else {} do
		if type(v) == "string" and #v < 24 and type(p) == "string" and own("paint:" .. p) and n < 120 then
			out.paints[v] = p
			n += 1
		end
	end
	return out
end

return G
