--!nonstrict
-- The armory screen: weapons with attachments and skins, uniform and headgear, emotes, vehicle
-- upgrades and paint, and the player's record. What is chosen stands in a studio in the middle
-- of the screen. Every change goes to the server, which decides (Profile).
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Gear = require(Shared.Defs.Gear)
local Defs = require(Shared.Defs.Vehicles)
local WDefs = require(Shared.Defs.Weapons)
local Shop = require(Shared.Defs.Shop)
local Progress = require(Shared.Defs.Progress)
local Rig = require(Shared.Physics.Rig)
local Ui = require(script.Parent.Ui)
local Dummy = require(script.Parent.Dummy)
local Factory = require(script.Parent.Factory)
local Soldier = require(script.Parent.Soldier)
local Emotes = require(script.Parent.Emotes)
local Victory = require(script.Parent.Victory)
local Camera = require(script.Parent.CameraRig)
local Controls = require(script.Parent.Controls)
local Settings = require(script.Parent.Settings)
local Wallet = require(script.Parent.Wallet)
local Audio = require(script.Parent.Audio)
local Handling = require(script.Parent.Handling)
local Finish = require(script.Parent.Finish)
local Career = require(Shared.Defs.Career)
local A = { drag = 0 } :: any
local me = Players.LocalPlayer
local make, text, button = Ui.make, Ui.text, Ui.button
local INK, PANEL, LINE, BONE, DIM, AMBER, GREEN = Ui.INK, Ui.PANEL, Ui.LINE, Ui.BONE, Ui.DIM, Ui.AMBER, Ui.GREEN
local compact = Ui.touch
local AT = CFrame.new(Config.LOBBY + Vector3.new(0, 700, 0))
A.notice = nil :: any -- Menu.notice

local open = false
local tab, category, weapon, vehicle = "weapons", "assault", "AK74", "T-55A"
local try = nil :: string? -- an item being looked at that is not owned yet: "skin:gold"
local mine = Gear.fresh()
local ask, askAt = nil, 0 -- the purchase waiting for its second click
local wanted = nil :: any -- {key, fn}: put it on as soon as the server says it is ours
local seen = -1

local gui, stage = Ui.screen("Armory", 12)
gui.Enabled = false
local P = if compact then 14 else 40
local LW, RW = if compact then 268 else 400, if compact then 300 else 440
local function column(right: boolean, w: number)
	return make("Frame", { BackgroundColor3 = INK, BackgroundTransparency = 0.16, AnchorPoint = Vector2.new(if right then 1 else 0, 0), Position = UDim2.new(if right then 1 else 0, if right then -P else P, 0, if compact then 88 else 148), Size = UDim2.new(0, w, 1, if compact then -100 else -188), Parent = stage }, { make("UICorner", { CornerRadius = UDim.new(0, 14) }) })
end
make("Frame", { BackgroundColor3 = INK, BackgroundTransparency = 0.25, Size = UDim2.new(1, 0, 0, if compact then 80 else 134), Parent = stage })
text({ Text = "ARMORY", FontFace = Ui.HEAD, TextSize = if compact then 40 else 70, Position = UDim2.fromOffset(P, if compact then 6 else 14), Size = UDim2.fromOffset(360, if compact then 38 else 64), Parent = stage })
local purse = text({ Text = "", FontFace = Ui.BOLD, TextSize = if compact then 17 else 23, TextColor3 = AMBER, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -P - (if compact then 96 else 150), 0, if compact then 12 else 28), Size = UDim2.fromOffset(520, 30), Parent = stage })
button({ Name = "Back", Text = "BACK", FontFace = Ui.HEAD, TextSize = if compact then 22 else 30, TextColor3 = INK, BackgroundColor3 = AMBER, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -P, 0, if compact then 8 else 18), Size = UDim2.fromOffset(if compact then 84 else 130, if compact then 36 else 50), Parent = stage }, function()
	A.close()
end)
local TABS = { { "weapons", "WEAPONS" }, { "soldier", "SOLDIER" }, { "emotes", "EMOTES" }, { "extras", "EXTRAS" }, { "vehicles", "VEHICLES" }, { "inventory", "INVENTORY" }, { "record", "STATISTICS" } }
local tabBar = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(P, if compact then 48 else 88), Size = UDim2.fromOffset(800, if compact then 28 else 38), Parent = stage }, { Ui.list("Horizontal", 8) })
local tabs = {}
for i, t in TABS do
	tabs[t[1]] = button({ Name = "Tab" .. t[2], Text = t[2], TextSize = if compact then 14 else 17, LayoutOrder = i, Size = UDim2.fromOffset(if compact then 92 else 130, if compact then 28 else 38), Parent = tabBar }, function()
		tab, try, ask = t[1], nil, nil
		A.build()
	end)
end
local left, right = column(false, LW), column(true, RW)
local function scroller(parent, top: number)
	return make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, top), Size = UDim2.new(1, -18, 1, -top - 10), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = LINE, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = parent }, { Ui.list("Vertical", if compact then 4 else 6) })
end
local cats = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, if compact then 80 else 108), Parent = left })
-- the i-th cell of a grid three wide
local function cell(i: number, h: number, props)
	props.Position = UDim2.new(((i - 1) % 3) / 3, ((i - 1) % 3) * 2, 0, (i - 1) // 3 * (h + 6))
	props.Size = UDim2.new(1 / 3, -4, 0, h)
	return props
end
local list, panel = scroller(left, 12), scroller(right, 12)

local function clear(f)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
local order = 0
local function head(parent, s: string, note: string?)
	order += 1
	text({ Text = s, FontFace = Ui.HEAD, TextSize = if compact then 21 else 28, TextColor3 = AMBER, LayoutOrder = order, Size = UDim2.new(1, -10, 0, if compact then 24 else 32), Parent = parent })
	if note then
		order += 1
		text({ Text = note, TextSize = if compact then 13 else 16, TextColor3 = DIM, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = order, Size = UDim2.new(1, -10, 0, if compact then 32 else 40), Parent = parent })
	end
end
-- one line: name on the left, state on the right
local function entry(parent, name: string, label: string, state: string, color: Color3, on: boolean, fn, note: string?, rarity: any?)
	order += 1
	local tall = note ~= nil
	local b = button({ Name = name, Text = "", BackgroundColor3 = if on then AMBER else PANEL, BackgroundTransparency = if on then 0 else 0.25, LayoutOrder = order, Size = UDim2.new(1, -10, 0, if tall then (if compact then 40 else 50) else if compact then 30 else 40), Parent = parent }, fn)
	if rarity then -- one look at the colour says how rare it is
		make("Frame", { BackgroundColor3 = rarity.color, Position = UDim2.new(0, 4, 0, 7), Size = UDim2.new(0, 4, 1, -14), Parent = b }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	text({ Text = label, FontFace = Ui.BOLD, TextSize = if compact then 15 else 19, TextColor3 = if on then INK else BONE, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(if rarity then 16 else 12, if tall then (if compact then 3 else 5) else 0), Size = UDim2.new(1, -130, 0, if tall then (if compact then 18 else 23) else if compact then 30 else 40), Parent = b })
	if note then
		text({ Text = note, TextSize = if compact then 12 else 14, TextColor3 = if on then INK else DIM, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, if compact then 20 else 27), Size = UDim2.new(1, -110, 0, 18), Parent = b })
	end
	text({ Text = state, FontFace = Ui.BOLD, TextSize = if compact then 13 else 15, TextColor3 = if on then INK else color, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 150, 1, 0), Parent = b })
	return b
end
-- what stands on the right of something: ON, OWNED, or how to get it
local function price(it): string
	return (if it.level then "LV " .. it.level .. " / " else "") .. Wallet.comma(it.price)
end
local function status(key: string, on: boolean): (string, Color3)
	if on then
		return "ON", INK
	elseif Wallet.has(key) then
		return "OWNED", GREEN
	elseif ask == key and os.clock() - askAt < 3 then
		return "BUY? CLICK AGAIN", AMBER
	end
	return price(Gear.ITEMS[key]), AMBER
end

local function send()
	Net.Action:FireServer("Loadout", mine)
end
local function say(s: string)
	if A.notice then
		A.notice(s)
	end
end
-- use an item; if it is not ours yet, show it and offer to buy it
local function use(key: string, fn)
	if Wallet.has(key) then
		try, ask = nil, nil
		fn()
		send()
		Audio.ui("tick", 0.7, 1.3)
	else
		local it = Gear.ITEMS[key]
		if ask == key and os.clock() - askAt < 3 then
			ask = nil
			if Wallet.credits >= it.price then
				wanted = { key = key, fn = fn, till = os.clock() + 6 }
				Net.Action:FireServer("Gear", key)
			end
		elseif Wallet.credits >= it.price then
			ask, askAt, try = key, os.clock(), key
		else
			try = key
			say("You need " .. Wallet.comma(it.price - Wallet.credits) .. " more credits" .. (if it.level then ", or level " .. it.level .. "." else "."))
		end
	end
	A.build()
end

-- the weapon as it would look, with what is being tried on
local function worn(): string
	local skin = mine.skins[weapon]
	local mods = table.clone(mine.mods[weapon] or {})
	local it = try and Gear.ITEMS[try]
	if it and it.kind == "skin" then
		skin = it.id
	elseif it and it.kind == "mod" then
		mods[it.group] = it.mod
	end
	return Gear.pack(weapon, mods, skin, if tab == "extras" and it and it.kind == "charm" then it.id elseif Gear.WEAPONS[weapon].slot == "explosive" or Gear.WEAPONS[weapon].slot == "melee" then nil else mine.charm)
end

local function bars(d, base)
	local rows = if d.kind == "gun" then { { "Damage", d.dmg * (d.pellets or 1), base.dmg * (base.pellets or 1), 130 }, { "Fire rate", d.rpm, base.rpm, 1000 }, { "Accuracy", 1 / (0.004 + d.spread), 1 / (0.004 + base.spread), 200 }, { "Control", 1 / (0.35 + (d.kick or 1)), 1 / (0.35 + (base.kick or 1)), 1.6 }, { "Magazine", d.mag, base.mag, 100 }, { "Reload speed", 1 / d.reload, 1 / base.reload, 0.7 } }
		elseif d.kind == "missile" or d.kind == "shell" or d.kind == "rocket" then { { "Damage", d.dmg, d.dmg, 900 }, { "Armour", d.pen or 0, d.pen or 0, 900 }, { "Blast", d.blast or 0, d.blast or 0, 30 }, { "Reload speed", 1 / math.max(d.reload or 3, 0.1), 1 / math.max(d.reload or 3, 0.1), 0.6 } }
		elseif d.swing then { { "Damage", d.dmg, d.dmg, 130 }, { "Speed", 1 / d.swing, 1 / d.swing, 2.4 }, { "Reach", d.reach or 8, d.reach or 8, 14 } }
		else { { "Damage", d.blastDmg or d.dmg or 0, d.blastDmg or d.dmg or 0, 300 }, { "Blast", d.blast or 0, d.blast or 0, 40 } }
	for _, r in rows do
		order += 1
		local f = make("Frame", { BackgroundTransparency = 1, LayoutOrder = order, Size = UDim2.new(1, -10, 0, if compact then 17 else 23), Parent = panel })
		text({ Text = r[1], TextSize = if compact then 13 else 16, TextColor3 = DIM, Size = UDim2.new(0, if compact then 88 else 116, 1, 0), Parent = f })
		local bar = make("Frame", { BackgroundColor3 = LINE, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if compact then 92 else 122, 0.5, 0), Size = UDim2.new(1, if compact then -92 else -122, 0, if compact then 7 else 9), Parent = f })
		local a, b = math.clamp(r[2] / r[4], 0.02, 1), math.clamp(r[3] / r[4], 0.02, 1)
		make("Frame", { BackgroundColor3 = if a > b + 0.002 then GREEN elseif a < b - 0.002 then Ui.RED else BONE, Size = UDim2.fromScale(math.max(a, b), 1), Parent = bar })
		make("Frame", { BackgroundColor3 = BONE, Size = UDim2.fromScale(math.min(a, b), 1), Parent = bar })
	end
end

local BUILD = {}
function BUILD.weapons()
	for i, c in Gear.CATEGORIES do
		button(cell(i, if compact then 22 else 30, { Name = "Cat" .. c.id, Text = c.name, TextSize = if compact then 12 else 14, BackgroundColor3 = if c.id == category then AMBER else PANEL, TextColor3 = if c.id == category then INK else BONE, Parent = cats }), function()
			category, try, ask = c.id, nil, nil
			weapon = c.list[1][1]
			for _, e in c.list do
				if mine[c.slot] == e[1] then
					weapon = e[1]
				end
			end
			A.build()
		end)
	end
	local slot
	for _, c in Gear.CATEGORIES do
		if c.id == category then
			slot = c.slot
			for _, e in c.list do
				local key = "weapon:" .. e[1]
				local s, color = status(key, mine[c.slot] == e[1])
				entry(list, e[1], WDefs[e[1]].name, if s == "ON" then "EQUIPPED" else s, if s == "ON" then GREEN else color, weapon == e[1], function()
					if weapon ~= e[1] then -- first look, then choose
						weapon, try, ask = e[1], nil, nil
						A.build()
					else
						use(key, function()
							mine[c.slot] = e[1]
						end)
					end
				end, nil, Gear.rarity(Gear.ITEMS[key]))
			end
		end
	end
	local _, mods = Gear.unpack(worn())
	local rare = Gear.rarity(Gear.WEAPONS[weapon])
	head(panel, string.upper(WDefs[weapon].name))
	order += 1
	text({ Text = rare.name .. "   " .. Handling.style(WDefs[weapon]), FontFace = Ui.BOLD, TextSize = if compact then 13 else 16, TextColor3 = rare.color, LayoutOrder = order, Size = UDim2.new(1, -10, 0, 20), Parent = panel })
	bars(Gear.tune(weapon, mods), WDefs[weapon])
	local key = "weapon:" .. weapon
	local on = mine[slot] == weapon
	local s = status(key, on)
	order += 1
	local kills = Wallet.arms[WDefs[weapon].name] or 0
	button({ Name = "Equip", Text = if on then "EQUIPPED" elseif s == "OWNED" then "EQUIP" elseif ask == key then s else "UNLOCK  " .. s, FontFace = Ui.HEAD, TextSize = if compact then 22 else 29, TextColor3 = if on then DIM else INK, BackgroundColor3 = if on then LINE elseif s == "OWNED" then GREEN else AMBER, LayoutOrder = order, Size = UDim2.new(1, -10, 0, if compact then 38 else 52), Parent = panel }, function()
		if not on then
			use(key, function()
				mine[slot] = weapon
			end)
		end
	end)
	do -- how well he knows this weapon
		local l, from, goal = Career.mastery(kills)
		order += 1
		local f = make("Frame", { BackgroundTransparency = 1, LayoutOrder = order, Size = UDim2.new(1, -10, 0, if compact then 36 else 46), Parent = panel })
		text({ Text = "MASTERY " .. l, FontFace = Ui.HEAD, TextSize = if compact then 16 else 21, TextColor3 = AMBER, Size = UDim2.new(0.5, 0, 0, if compact then 20 else 26), Parent = f })
		text({ Text = if l >= #Career.MASTERY then Wallet.comma(kills) .. " eliminations" else kills .. " / " .. goal .. "   +" .. Career.masteryPay(l + 1), TextSize = if compact then 13 else 16, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, 0, 0, if compact then 20 else 26), Parent = f })
		local bar = make("Frame", { BackgroundColor3 = LINE, Position = UDim2.new(0, 0, 1, if compact then -12 else -15), Size = UDim2.new(1, 0, 0, if compact then 7 else 9), Parent = f })
		make("Frame", { BackgroundColor3 = AMBER, Size = UDim2.fromScale(if l >= #Career.MASTERY then 1 else math.clamp((kills - from) / (goal - from), 0, 1), 1), Parent = bar })
	end
	for _, g in Gear.GROUPS do
		if Gear.takes(weapon, g.id) then
			head(panel, g.name)
			for _, e in g.list do
				local k = "mod:" .. g.id .. "." .. e[1]
				local now = (mine.mods[weapon] or {})[g.id] == e[1]
				local st, color = status(k, now)
				entry(panel, k, e[2], st, color, now, function()
					use(k, function()
						local m = mine.mods[weapon] or {}
						m[g.id] = if m[g.id] ~= e[1] then e[1] else nil -- a second click takes it off
						mine.mods[weapon] = if next(m) then m else nil
					end)
				end, e[5])
			end
		end
	end
	head(panel, "SKINS")
	A.swatches("skin", function(id)
		return mine.skins[weapon] == id
	end, function(id)
		mine.skins[weapon] = if mine.skins[weapon] ~= id then id else nil
	end)
end

-- skins and paints as patches of colour
function A.swatches(kind: string, isOn, set)
	local all = {}
	for _, it in Gear.ITEMS do
		if it.kind == kind then
			table.insert(all, it)
		end
	end
	table.sort(all, function(a, b)
		return if a.price ~= b.price then a.price < b.price else a.id < b.id
	end)
	order += 1
	local h = if compact then 52 else 70
	local rows = math.ceil(#all / 3)
	local grid = make("Frame", { BackgroundTransparency = 1, LayoutOrder = order, Size = UDim2.new(1, -10, 0, rows * (h + 6)), Parent = panel })
	for i, it in all do
		local now = isOn(it.id)
		local s, color = status(it.key, now)
		local b = button(cell(i, h, { Name = it.key, Text = "", BackgroundColor3 = if now then AMBER else PANEL, Parent = grid }), function()
			use(it.key, function()
				set(it.id)
			end)
		end)
		local colors = it.swatch
		if not colors then
			colors = {}
			for _, c in { it.base, table.unpack(it.patches) } do
				table.insert(colors, Color3.fromRGB(c[1], c[2], c[3]))
			end
		end
		for k, c in colors do
			make("Frame", { BackgroundColor3 = c, Position = UDim2.new((k - 1) / #colors, if k == 1 then 6 else 0, 0, 6), Size = UDim2.new(1 / #colors, if k == 1 or k == #colors then -6 else 0, 0, if compact then 13 else 21), Parent = b })
		end
		text({ Text = it.name, FontFace = Ui.BOLD, TextSize = if compact then 12 else 15, TextColor3 = if now then INK else BONE, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, if compact then 20 else 29), Size = UDim2.new(1, 0, 0, if compact then 15 else 20), Parent = b })
		text({ Text = if string.sub(s, 1, 3) == "BUY" then "CLICK AGAIN" else s, FontFace = Ui.BOLD, TextSize = if compact then 11 else 13, TextColor3 = if now then INK else color, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, if compact then 35 else 48), Size = UDim2.new(1, 0, 0, if compact then 14 else 18), Parent = b })
	end
end

local function kindList(parent, kind: string, isOn, fn, note)
	local all = {}
	for _, it in Gear.ITEMS do
		if it.kind == kind then
			table.insert(all, it)
		end
	end
	table.sort(all, function(a, b)
		return if a.price ~= b.price then a.price < b.price else a.id < b.id
	end)
	for _, it in all do
		local on = isOn(it.id)
		local s, color = status(it.key, on)
		entry(parent, it.key, it.name, s, color, on or try == it.key, function()
			use(it.key, function()
				fn(it.id)
			end)
		end, note and note(it))
	end
end
function BUILD.soldier()
	head(list, "UNIFORM", "Each side has its own colours, and an armband says who is who.")
	kindList(list, "outfit", function(id)
		return mine.outfit == id
	end, function(id)
		mine.outfit = id
	end)
	head(panel, "HEADGEAR")
	kindList(panel, "hat", function(id)
		return mine.hat == id
	end, function(id)
		mine.hat = id
	end)
end
function BUILD.emotes()
	head(list, "EMOTES", if compact then "Pick up to four. The EMOTE button plays them." else "Pick up to four. Press " .. Controls.LABEL.Lock .. " in battle, then a number.")
	kindList(list, "emote", function(id)
		return table.find(mine.emotes, id) ~= nil
	end, function(id)
		A.show = id
		local i = table.find(mine.emotes, id)
		if i then
			if #mine.emotes > 1 then
				table.remove(mine.emotes, i)
			end
		elseif #mine.emotes < Gear.EMOTE_SLOTS then
			table.insert(mine.emotes, id)
		else
			mine.emotes[Gear.EMOTE_SLOTS] = id
		end
	end)
	head(panel, "YOUR ROW")
	for i = 1, Gear.EMOTE_SLOTS do
		local id = mine.emotes[i]
		entry(panel, "Slot" .. i, i .. "   " .. (if id then Gear.ITEMS["emote:" .. id].name else "Empty"), if id then "PLAY" else "", GREEN, false, function()
			if id then
				A.show, try = id, nil
			end
		end)
	end
end
-- kill effects and weapon charms
local FEAT = { "I", "II", "III", "IV", "V" }
local function gift(it): string?
	return if it.feat then Career.FEAT[it.feat[1]].name .. " " .. FEAT[it.feat[2]] .. " brings it for nothing" else nil
end
function BUILD.extras()
	head(list, "KILL EFFECTS", "What everybody sees where you eliminate somebody. Looks only.")
	kindList(list, "effect", function(id)
		return mine.effect == id
	end, function(id)
		mine.effect = id
	end, gift)
	head(panel, "CHARMS", "It hangs from your weapons and swings as you move.")
	kindList(panel, "charm", function(id)
		return mine.charm == id
	end, function(id)
		mine.charm = id
	end, gift)
end

-- everything that is yours, by kind; a click puts it on
local KIND = {
	{ "weapon", "Weapons" }, { "mod", "Attachments" }, { "skin", "Weapon skins" }, { "outfit", "Uniforms" }, { "hat", "Headgear" },
	{ "emote", "Emotes" }, { "effect", "Kill effects" }, { "charm", "Charms" }, { "paint", "Vehicle paint" },
}
local bag = "weapon"
function BUILD.inventory()
	head(list, "INVENTORY", "Everything you own. Pick a shelf.")
	local shelves = {}
	for _, it in Gear.ITEMS do
		local s = shelves[it.kind] or { have = {}, all = 0 }
		shelves[it.kind] = s
		s.all += 1
		if Wallet.has(it.key) then
			table.insert(s.have, it)
		end
	end
	for _, k in KIND do
		local s = shelves[k[1]]
		entry(list, "Shelf" .. k[1], k[2], #s.have .. " / " .. s.all, GREEN, bag == k[1], function()
			bag, try, ask = k[1], nil, nil
			A.build()
		end)
	end
	local owned, every = 0, 0
	for _, id in Defs.ORDER do
		every += 1
		owned += if Wallet.owns(id) then 1 else 0
	end
	entry(list, "ShelfVehicles", "Vehicles", owned .. " / " .. every, GREEN, false, function()
		tab, try, ask = "vehicles", nil, nil
		A.build()
	end)
	local w = mine.primary
	local have = shelves[bag].have
	table.sort(have, function(a, b)
		return if a.price ~= b.price then a.price > b.price else a.id < b.id
	end)
	for _, k in KIND do
		if k[1] == bag then
			head(panel, string.upper(k[2]), if bag == "skin" or bag == "mod" then "For your " .. WDefs[w].name elseif bag == "paint" then "For your " .. Defs[vehicle].name else nil)
		end
	end
	for _, it in have do
		local id, on, set = it.id, false, nil
		if bag == "weapon" then
			on = mine[it.slot] == id
			set = function()
				mine[it.slot] = id
				weapon, category = id, it.category
			end
		elseif bag == "mod" then
			if not Gear.takes(w, it.group) then
				continue
			end
			on = (mine.mods[w] or {})[it.group] == it.mod
			set = function()
				local m = mine.mods[w] or {}
				m[it.group] = if on then nil else it.mod
				mine.mods[w] = if next(m) then m else nil
			end
		elseif bag == "skin" then
			on = mine.skins[w] == id
			set = function()
				mine.skins[w] = if on then nil else id
			end
		elseif bag == "paint" then
			on = mine.paints[vehicle] == id
			set = function()
				mine.paints[vehicle] = if on then nil else id
			end
		elseif bag == "emote" then
			on = table.find(mine.emotes, id) ~= nil
			set = function()
				if on and #mine.emotes > 1 then
					table.remove(mine.emotes, table.find(mine.emotes, id))
				elseif not on then
					if #mine.emotes >= Gear.EMOTE_SLOTS then
						table.remove(mine.emotes)
					end
					table.insert(mine.emotes, id)
				end
			end
		else
			on = mine[bag] == id
			set = function()
				mine[bag] = id
			end
		end
		entry(panel, it.key, it.name, if on then "ON" else "USE", if on then GREEN else AMBER, on, function()
			use(it.key, set)
		end, nil, Gear.rarity(it))
	end
end
function BUILD.vehicles()
	head(list, "YOUR VEHICLES")
	for _, id in Defs.ORDER do
		if Wallet.owns(id) then
			local s = Wallet.steps(id)
			local n = s.armour + s.engine + s.gun
			entry(list, id, Defs[id].name, if n > 0 then n .. " / 9" else "", GREEN, vehicle == id, function()
				vehicle, try, ask = id, nil, nil
				A.build()
			end)
		end
	end
	local d = Defs[vehicle]
	local s = Wallet.steps(vehicle)
	head(panel, string.upper(d.name))
	head(panel, "UPGRADES")
	for _, u in Gear.UPGRADES do
		if u.id == "gun" and #(d.weapons or {}) == 0 then
			continue
		end
		local n = s[u.id]
		local cost = Gear.upgradePrice(Shop.price(d), n + 1)
		local key = "up:" .. vehicle .. u.id
		local state = if n >= Gear.STEPS then "FULL" elseif Wallet.free then "FREE" elseif ask == key and os.clock() - askAt < 3 then "CLICK AGAIN" else Wallet.comma(cost)
		entry(panel, u.id, u.name .. "   " .. string.rep("I", n), state, if n >= Gear.STEPS then GREEN else AMBER, false, function()
			if n >= Gear.STEPS then
				return
			elseif Wallet.free or (ask == key and os.clock() - askAt < 3 and Wallet.credits >= cost) then
				ask = nil
				Net.Action:FireServer("Upgrade", vehicle, u.id)
			elseif Wallet.credits >= cost then
				ask, askAt = key, os.clock()
			else
				say("You need " .. Wallet.comma(cost - Wallet.credits) .. " more credits.")
			end
			A.build()
		end, u.text)
	end
	head(panel, "PAINT")
	A.swatches("paint", function(id)
		return mine.paints[vehicle] == id
	end, function(id)
		mine.paints[vehicle] = if mine.paints[vehicle] ~= id then id else nil
	end)
end
function BUILD.record()
	local l, into, need = Progress.at(Wallet.xp)
	head(list, "LEVEL " .. l .. "   " .. string.upper(Progress.rank(l)))
	order += 1
	local bar = make("Frame", { BackgroundColor3 = LINE, LayoutOrder = order, Size = UDim2.new(1, -10, 0, 16), Parent = list })
	make("Frame", { BackgroundColor3 = AMBER, Size = UDim2.fromScale(if l >= Progress.MAX then 1 else into / need, 1), Parent = bar })
	local function stat(parent, name, value)
		order += 1
		local f = make("Frame", { BackgroundColor3 = PANEL, BackgroundTransparency = 0.4, LayoutOrder = order, Size = UDim2.new(1, -10, 0, if compact then 24 else 32), Parent = parent })
		text({ Text = name, TextSize = if compact then 14 else 17, TextColor3 = DIM, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.6, 0, 1, 0), Parent = f })
		text({ Text = value, FontFace = Ui.BOLD, TextSize = if compact then 14 else 18, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -12, 1, 0), Parent = f })
	end
	local q = Wallet.stats
	local function n(k: string): number
		return q[k] or 0
	end
	stat(list, "Experience", Wallet.comma(Wallet.xp))
	stat(list, "To the next level", if l >= Progress.MAX then "highest level" else Wallet.comma(need - into))
	stat(list, "Credit bonus", string.format("x %.2f", Progress.multiplier(l)))
	stat(list, "Battles", Wallet.comma(n("battles")))
	stat(list, "Wins", Wallet.comma(n("wins")) .. (if n("battles") > 0 then string.format("  (%d%%)", n("wins") / n("battles") * 100) else ""))
	stat(list, "Time in battle", string.format("%d h %02d min", n("minutes") // 60, n("minutes") % 60))
	stat(list, "Eliminations", Wallet.comma(n("kills")))
	stat(list, "Losses", Wallet.comma(n("deaths")))
	stat(list, "Eliminations per loss", string.format("%.2f", n("kills") / math.max(n("deaths"), 1)))
	stat(list, "Headshots", Wallet.comma(n("headshots")))
	stat(list, "Melee", Wallet.comma(n("melee")))
	stat(list, "Vehicles destroyed", Wallet.comma(n("vehicles")))
	stat(list, "Assists", Wallet.comma(n("assists")))
	stat(list, "Objectives", Wallet.comma(n("objectives")))
	stat(list, "Best streak", Wallet.comma(n("best")))
	stat(list, "Killstreaks called", Wallet.comma(n("streaks")))
	stat(list, "Pieces built", Wallet.comma(n("built")))
	head(panel, "BY WEAPON")
	local arms = {}
	for id, k in Wallet.arms do
		table.insert(arms, { id, k })
	end
	table.sort(arms, function(a, b)
		return a[2] > b[2]
	end)
	for i = 1, math.min(#arms, 25) do
		local d = WDefs[arms[i][1]]
		stat(panel, if d then d.name else arms[i][1], Wallet.comma(arms[i][2]))
	end
	if #arms == 0 then
		stat(panel, "No eliminations yet", "")
	end
end

function A.build()
	if not open then
		return
	end
	local focus = GuiService.SelectedObject and GuiService.SelectedObject.Name
	seen, order = Wallet.version, 0
	local l = Progress.at(Wallet.xp)
	purse.Text = "LEVEL " .. l .. "     " .. Wallet.comma(Wallet.credits) .. " CREDITS"
	for id, b in tabs do
		b.BackgroundColor3, b.TextColor3 = if id == tab then AMBER else PANEL, if id == tab then INK else BONE
	end
	local at = { list.CanvasPosition, panel.CanvasPosition }
	local top = if tab == "weapons" then (if compact then 100 else 128) else 12
	list.Position, list.Size = UDim2.fromOffset(12, top), UDim2.new(1, -18, 1, -top - 10)
	clear(cats)
	clear(list)
	clear(panel)
	BUILD[tab]()
	list.CanvasPosition = if A.last == tab .. category then at[1] else Vector2.zero
	panel.CanvasPosition = if A.last == tab .. category then at[2] else Vector2.zero
	A.last = tab .. category
	if Controls.device == "gamepad" then
		GuiService.SelectedObject = (focus and stage:FindFirstChild(focus, true)) or tabs[tab]
	end
end

-- the studio --------------------------------------------------------------------------------
local room, stand, standKey, t = nil, nil, "", 0
A.drag = 0
local function put()
	if not room then
		room = Instance.new("Model")
		room.Name = "Studio"
		local function part(size, cf, color, shape)
			local p = Instance.new("Part")
			p.Shape = shape or Enum.PartType.Block
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size, p.CFrame, p.Color, p.Material = size, AT * cf, color, Enum.Material.SmoothPlastic
			p.Parent = room
			return p
		end
		part(Vector3.new(1, 420, 420), CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(150, 168, 214), Enum.PartType.Cylinder)
		part(Vector3.new(0.2, 130, 130), CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(184, 200, 238), Enum.PartType.Cylinder)
		for i = 0, 15 do
			local a = i / 16 * math.pi * 2
			part(Vector3.new(84, 150, 2), CFrame.Angles(0, a, 0) * CFrame.new(0, 74, -206), if i % 2 == 0 then Color3.fromRGB(112, 134, 194) else Color3.fromRGB(100, 122, 182))
		end
		for _, q in { { 8, 34, 16, 34 }, { -9, 10, 14, 30 }, { 60, 60, 70, 60 }, { -60, 40, -60, 60 } } do -- light from where the viewer stands
			local lamp = part(Vector3.one * 0.2, CFrame.new(q[1], q[2], q[3]), Color3.new(1, 1, 1))
			lamp.Transparency = 1
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Shadows = q[4], 1.6, false
			l.Parent = lamp
		end
		room.Parent = workspace
	end
	local side = me:GetAttribute("Side") or "Volk"
	local it = try and Gear.ITEMS[try]
	local key, make_
	if tab == "weapons" or tab == "extras" then
		local id = worn()
		key = "w" .. id
		make_ = function()
			local m = Instance.new("Model")
			local parts = Factory.clone(Soldier.model(id), m)
			for _, q in parts do
				q.part.Anchored = true
			end
			m.Parent = workspace
			return { parts = parts, destroy = function()
				m:Destroy()
			end }
		end
	elseif tab == "vehicles" then
		local paint = if it and it.kind == "paint" then it.id else mine.paints[vehicle]
		key = "v" .. vehicle .. side
		if stand and standKey == key then
			if stand.dummy.model:GetAttribute("Paint") ~= paint then
				stand.dummy.model:SetAttribute("Paint", paint)
			end
			return
		end
		make_ = function()
			local d = Defs[vehicle]
			local rig = Rig.get(vehicle, d)
			local dummy = Dummy(vehicle, side, AT * CFrame.new(0, rig.rideHeight - 0.4 + (if d.boat then d.draft * Config.STUDS_PER_M else 0), 0), { Paint = paint })
			dummy.view.own = true
			dummy.view.pose.flags = Net.FLAG.gear
			return { dummy = dummy, destroy = dummy.destroy }
		end
	else
		local look = { outfit = if it and it.kind == "outfit" then it.id else mine.outfit, hat = if it and it.kind == "hat" then it.id else mine.hat, held = Gear.pack(mine.primary, mine.mods[mine.primary], mine.skins[mine.primary], mine.charm) }
		key = "s" .. look.outfit .. look.hat .. look.held .. side
		make_ = function()
			local f = Victory.figure(side, look, AT * CFrame.new(0, 3, 0))
			return { figure = f, destroy = function()
				f:Destroy()
			end }
		end
	end
	if key == standKey then
		return
	end
	if stand then
		stand.destroy()
		stand = nil
	end
	standKey = key
	task.spawn(function() -- a model may take a moment
		local made = make_()
		if standKey == key and open and not stand then
			stand = made
		else
			made.destroy()
		end
	end)
end

function A.isOpen(): boolean
	return open
end
function A.open(which: string?)
	if open then
		return
	end
	open = true
	mine = Gear.clean(Wallet.loadout)
	tab, try, ask, wanted = which or tab, nil, nil, nil
	if not Wallet.owns(vehicle) then
		vehicle = Wallet.best("tank")
	end
	gui.Enabled = true
	A.build()
	Audio.ui("tick", 0.8, 0.9)
end
function A.close()
	if not open then
		return
	end
	open, gui.Enabled = false, false
	if stand then
		stand.destroy()
	end
	if room then
		room:Destroy()
	end
	stand, room, standKey = nil, nil, ""
	GuiService.SelectedObject = nil
	Camera.cut()
end

-- drives the camera while the armory is open
function A.render(dt: number)
	if wanted and Wallet.has(wanted.key) then
		local w = wanted
		wanted, try = nil, nil
		w.fn()
		send()
		A.build()
	elseif wanted and os.clock() > wanted.till then
		wanted = nil
	elseif Wallet.version ~= seen then
		A.build()
	elseif ask and os.clock() - askAt > 3 then
		ask = nil
		A.build()
	end
	put()
	local it = try and Gear.ITEMS[try]
	A.drag *= 0.92
	t += dt * 0.4 + A.drag * 6
	local shift = (RW - LW) / 2 / Ui.REF.X -- the free space between the columns is a little left of the middle
	if tab == "extras" then -- the chosen effect, again and again
		local id = if it and it.kind == "effect" then it.id else mine.effect
		if id ~= "none" and os.clock() - (A.played or 0) > (if A.playing == id then 3.4 else 0) then
			A.played, A.playing = os.clock(), id
			Finish.play(id, (AT * CFrame.new(0, 29, -9)).Position, me:GetAttribute("Side") or "Volk")
		end
	end
	if tab == "weapons" or tab == "extras" then
		local at = AT * CFrame.new(0, 30, 0)
		local size = 4
		if stand and stand.parts then
			local z0, z1 = 0, 0
			for _, q in stand.parts do
				local r = math.max(q.part.Size.X, q.part.Size.Y, q.part.Size.Z) / 2
				z0, z1 = math.min(z0, q.offset.Z - r), math.max(z1, q.offset.Z + r)
			end
			size = math.clamp(z1 - z0, 0.8, 7)
			local cf = at * CFrame.Angles(0, math.rad(90) + math.sin(t * 0.8) * 0.6 + A.drag, 0) * CFrame.Angles(0, 0, 0.06) * CFrame.new(0, 0, -(z0 + z1) / 2)
			for _, q in stand.parts do
				q.part.CFrame = cf * q.offset
			end
		end
		local d = size * 2.15 + 0.6
		Camera.fixed(CFrame.lookAt((at * CFrame.new(0, size * 0.16, d)).Position, at.Position) * CFrame.new(d * shift * 1.1, 0, 0), 46, dt)
	elseif tab == "vehicles" then
		local v = stand and stand.dummy and stand.dummy.view
		local b = v and v.template and v.template.bounds
		local L = if b then math.max(b.z1 - b.z0, (b.x1 or 0) - (b.x0 or 0)) * Config.STUDS_PER_M else 40
		Camera.orbit(AT.Position + Vector3.new(0, L * 0.12, 0), L * 2.0, t * 0.35, L * 0.42, L * shift * 1.9, dt)
	else
		local f = stand and stand.figure
		if f and f.Parent then
			if tab == "emotes" then
				Emotes.play(f, if it and it.kind == "emote" then it.id else A.show or mine.emotes[1])
			else
				Emotes.carry(f, nil, false)
			end
			if f.PrimaryPart then
				f.PrimaryPart.CFrame = AT * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi + math.sin(t * 0.5) * 0.7, 0)
			end
		end
		Camera.fixed(CFrame.lookAt((AT * CFrame.new(0, 4.4, 13)).Position, (AT * CFrame.new(0, 3.1, 0)).Position) * CFrame.new(13 * shift, 0, 0), 46, dt)
	end
	_ = Settings
end

-- turn it by dragging in the space between the columns
local input = game:GetService("UserInputService")
local from = nil
make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = -1, Selectable = false, Parent = stage }).InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		from = i.Position
	end
end)
input.InputChanged:Connect(function(i)
	if from and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		A.drag = math.clamp((from.X - i.Position.X) * -0.0016, -0.08, 0.08)
		from = i.Position
	end
end)
input.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		from = nil
	end
end)
return A
