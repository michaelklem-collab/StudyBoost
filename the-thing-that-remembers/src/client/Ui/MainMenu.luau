--!nonstrict
-- The menu: a corridor, a lamp that is not well, and with every chapter somebody a little nearer.
local Shared = game:GetService("ReplicatedStorage").Shared
local Builder = require(Shared.World.Builder)
local Chapters = require(Shared.Story.Chapters)
local Cuts = require(Shared.Story.Cuts)
local Figure = require(Shared.World.Figure)
local Kit = require(Shared.World.Kit)
local ShopData = require(Shared.ShopData)
local Audio = require(script.Parent.Parent.AudioController)
local Effects = require(script.Parent.Parent.HorrorEffects)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local Bag = require(script.Parent.InventoryUI)
local Ending = require(script.Parent.EndingScreen)
local Settings = require(script.Parent.SettingsMenu)
local Shop = require(script.Parent.ShopUI)
local M: any = {}
local cam = workspace.CurrentCamera
local gui = K.screen("Menu", 42)
gui.Enabled = false
local shade = K.new("Frame", { Size = UDim2.fromScale(0.62, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui })
K.new("UIGradient", { Transparency = NumberSequence.new(0.1, 1), Parent = shade })
local root = K.root(gui)
local T1, T2 = "THE THING", "THAT REMEMBERS"
local a = K.label(root, T1, 34, K.DIM, { Position = UDim2.fromOffset(72, 74), Size = UDim2.fromOffset(700, 40) })
local b = K.label(root, T2, 62, K.BONE, { Position = UDim2.fromOffset(70, 108), Size = UDim2.fromOffset(800, 74) })
local ghost = K.label(root, T2, 62, K.RED, { Position = UDim2.fromOffset(70, 108), Size = UDim2.fromOffset(800, 74), TextTransparency = 1 })
local tag = K.label(root, "SOME THINGS SHOULD REMAIN FORGOTTEN.", 16, K.DIM, { Position = UDim2.fromOffset(74, 186), Size = UDim2.fromOffset(700, 22) })
local list = K.new("Frame", { Position = UDim2.fromOffset(70, 246), Size = UDim2.fromOffset(420, 420), BackgroundTransparency = 1, Parent = root })
K.list(list, 2)
local who = K.label(root, "", 14, K.DIM, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -40, 1, -30), Size = UDim2.fromOffset(460, 60), TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom })
local note = K.label(root, "", 16, K.RED, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 74, 1, -26), Size = UDim2.fromOffset(700, 22) })
local busy = false
local function go(...)
	if busy then
		return
	end
	busy = true
	note.TextColor3, note.Text = K.DIM, "..."
	local ok, why = U.ask(...)
	busy = false
	note.TextColor3 = K.RED
	note.Text = if ok then "" else why or "That did not work."
end
-- a question before a saved story is lost
local sure = K.sheet(gui, "sure", "BEGIN AGAIN?", 520, 230)
K.label(sure, "Your place in the story will be forgotten. Documents, endings and chapters you have reached stay with you.", 17, K.BONE, { Position = UDim2.fromOffset(26, 72), Size = UDim2.new(1, -52, 0, 70) })
K.button(sure, "FORGET, BEGIN AGAIN", 16, "red", function()
	K.close()
	go("play", 1)
end, { Position = UDim2.fromOffset(26, 160), Size = UDim2.fromOffset(250, 44) })

local chap = K.sheet(gui, "chapters", "CHAPTERS", 900, 620)
local cgrid = K.scroll(chap, { Position = UDim2.fromOffset(26, 74), Size = UDim2.new(1, -40, 1, -94) })
K.new("UIGridLayout", { CellSize = UDim2.fromOffset(410, 76), CellPadding = UDim2.fromOffset(12, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = cgrid })
local function chapters()
	K.clear(cgrid)
	local best = U.data and U.data.best or 0
	for i, c in Chapters do
		local on = i <= math.max(1, best)
		local q = K.button(cgrid, "", 16, "box", function()
			if on then
				K.close()
				go("play", i)
			end
		end, { LayoutOrder = i, Selectable = on })
		K.label(q, tostring(i), 30, if on then K.RED else K.LINE, { Position = UDim2.fromOffset(16, 20), Size = UDim2.fromOffset(44, 34) })
		K.label(q, if on then c.title else ". . .", 17, if on then K.BONE else K.LINE, { Position = UDim2.fromOffset(66, 15), Size = UDim2.new(1, -74, 0, 22) })
		K.label(q, if on then c.place else "", 13, K.DIM, { Position = UDim2.fromOffset(66, 42), Size = UDim2.new(1, -74, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
	end
	K.open("chapters")
end
local coll = K.sheet(gui, "collection", "WHAT IS REMEMBERED", 900, 640)
local cleft = K.new("Frame", { Position = UDim2.fromOffset(26, 74), Size = UDim2.fromOffset(440, 546), BackgroundTransparency = 1, Parent = coll })
local cright = K.new("Frame", { Position = UDim2.fromOffset(496, 74), Size = UDim2.fromOffset(378, 546), BackgroundTransparency = 1, Parent = coll })
local function collection()
	Bag.documents(cleft, function()
		M.collection()
	end)
	K.clear(cright)
	K.label(cright, "ENDINGS", 14, K.DIM, { Font = K.MONO })
	local d = U.data
	for i, e in Cuts.ENDINGS do
		local has = d and d.endings[e[1]]
		local f = K.frame(cright, 0, 28 + (i - 1) * 88, 378, 80, K.rgb(0x131413))
		K.stroke(f, if has then K.RED else K.LINE)
		K.label(f, if has then e[2] else "ENDING " .. i, 17, if has then K.BONE else K.LINE, { Position = UDim2.fromOffset(14, 10) })
		K.label(f, if has then e[3] else ". . .", 14, K.DIM, { Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 40) })
	end
	local s = d and d.stats
	if s then
		K.label(cright, string.format("Time spent down there: %d h %02d min\nTimes it remembered your face: %d", s.secs // 3600, s.secs // 60 % 60, s.taken), 15, K.DIM, { Position = UDim2.fromOffset(0, 396), Size = UDim2.new(1, 0, 0, 60), LineHeight = 1.3 })
	end
	K.open("collection")
end
M.collection = collection
function M.items() -- what the menu offers right now
	local out = {}
	local d = U.data
	if U.session:GetAttribute("Phase") ~= "menu" and U.session:GetAttribute("Playing") ~= "" and U.session:GetAttribute("Playing") then
		table.insert(out, { "JOIN " .. string.upper(U.session:GetAttribute("Host") or "THE OTHERS"), function()
			go("join")
		end })
	else
		if d and d.chapter > 0 then
			table.insert(out, { "CONTINUE   chapter " .. d.chapter, function()
				go("continue")
			end })
		end
		table.insert(out, { "NEW GAME", function()
			if d and d.chapter > 0 then
				K.open("sure")
			else
				go("play", 1)
			end
		end })
		table.insert(out, { "CHAPTER SELECT", chapters })
	end
	table.insert(out, { "COLLECTIBLES", collection })
	table.insert(out, { "WARDROBE", function()
		Shop.open()
	end })
	table.insert(out, { "SETTINGS", function()
		Settings.open()
	end })
	table.insert(out, { "CREDITS", function()
		M.hide()
		Ending.play(nil)
	end })
	table.insert(out, { "PLAY ON MY OWN SERVER", function()
		go("alone")
	end })
	return out
end
function M.paint()
	if not gui.Enabled then
		return
	end
	K.clear(list)
	for i, q in M.items() do
		K.button(list, q[1], if i == 1 then 26 else 21, "menu", q[2], { LayoutOrder = i, Size = UDim2.fromOffset(420, if i == 1 then 46 else 40), TextXAlignment = Enum.TextXAlignment.Left })
	end
	local names = U.session:GetAttribute("Playing")
	who.Text = (if names and names ~= "" then "Down there now: " .. names .. "\n" else "") .. "1 to 4 players. Best with headphones, alone, at night."
	if U.input == "pad" and not U.modal then
		game:GetService("GuiService").SelectedObject = list:FindFirstChildWhichIsA("TextButton")
	end
end
-- the picture behind it
local film
local function scene()
	if film then
		film.folder:Destroy()
		film = nil
	end
	local d = U.data
	local best = d and d.best or 0
	local item = d and ShopData.ITEM[d.wear.menu] or ShopData.ITEM.menu_std
	local def = Cuts.SET[item.set]
	film = { folder = Kit.model(workspace, "MenuScene"), o = CFrame.new(def.origin), set = item.set }
	local W = Builder.build(def, film.folder, 5)
	for _, r in W.rooms do
		r.model:SetAttribute("Lit", if item.set == "corridor" then (if best >= 4 then 2 else 2) else 1)
	end
	film.W = W
	Effects.light(if def.dawn then "dawn" else "night")
	local spot = ({ corridor = { 6, 60, 26 }, home = { 24, 8, 17 }, dawn = { 40, 12, 26 } })[item.set]
	film.cam = ({ corridor = { 6, 5.4, 3, 6.6, 5, 40 }, home = { 29, 6, 25, 8, 4, 9 }, dawn = { 32, 6, 62, 26, 7, 20 } })[item.set]
	if best >= 8 then
		film.it = Figure.new("remnant", film.folder, if best >= 11 then 3 else 1)
		local z = if best >= 11 then spot[3] else spot[2]
		film.at = film.o * CFrame.new(spot[1] + (if best >= 11 and item.set == "corridor" then 2.2 else 0), 0, z)
		film.at = CFrame.lookAt(film.at.Position, film.o * Vector3.new(film.cam[1], 0, film.cam[3]))
	end
	if d and (d.endings.forgotten or d.endings.replacement) then -- somebody you know has moved in
		film.you = Figure.you(film.folder)
		local x, z = if d.endings.forgotten then film.cam[1] - 1 else spot[1] - 2, if d.endings.forgotten then film.cam[3] + (if film.cam[6] > film.cam[3] then 9 else -9) else spot[3]
		local p = film.o * Vector3.new(x, 0, z)
		film.you:pose(CFrame.lookAt(p, film.o * Vector3.new(film.cam[1], 0, film.cam[3])), "stand")
	end
	film.best = best
end
function M.show()
	gui.Enabled = true
	U.mode = "menu"
	scene()
	M.paint()
	Audio.place({ menu = 1, hum = 0.5 })
	Effects.black(1)
	Effects.fade(0, 2)
end
function M.hide()
	gui.Enabled = false
	K.close()
	if film then
		film.folder:Destroy()
		film = nil
	end
end
local whisper, warp = 14, 0
function M.update(dt)
	if not film then
		return
	end
	local t = os.clock()
	local c = film.cam
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 62
	local k = if U.prefs.reduced then 0 else 1
	cam.CFrame = CFrame.lookAt(film.o * Vector3.new(c[1] + math.sin(t * 0.23) * 0.25 * k, c[2] + math.sin(t * 0.31) * 0.1 * k, c[3]), film.o * Vector3.new(c[4], c[5], c[6]))
	if film.it then
		film.it:pose(film.at, "stand", { head = { 0, 0.16 + math.sin(t * 0.2) * 0.12, 0 }, torso = { math.sin(t * 0.6) * 0.015 } })
	end
	whisper -= dt
	if whisper < 0 then
		whisper = 40 + math.random() * 50
		warp = 0.7
		Audio.play("whisper", nil, 1)
		Audio.speak("SELF", "Do you remember?", nil, 0.35)
	end
	warp = math.max(0, warp - dt)
	local on = warp > 0 and k > 0
	ghost.TextTransparency = if on then 0.45 else 1
	ghost.Position = UDim2.fromOffset(70 + (if on then math.random(-7, 7) else 0), 108 + (if on then math.random(-2, 2) else 0))
	b.Position = UDim2.fromOffset(70 + (if on then math.random(-2, 2) else 0), 108)
	b.Text = if on and warp < 0.25 then "THAT REMEMBERS YOU" else T2
	_, _ = a, tag
end
U.on("profile", function()
	if gui.Enabled then
		if film and U.data and (film.best ~= U.data.best or film.set ~= (ShopData.ITEM[U.data.wear.menu] or ShopData.ITEM.menu_std).set) then
			scene()
		end
		M.paint()
	end
end)
U.on("device", M.paint)
for _, n in { "Phase", "Playing", "Host" } do
	U.session:GetAttributeChangedSignal(n):Connect(M.paint)
end
return M
