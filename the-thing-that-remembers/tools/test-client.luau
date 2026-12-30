-- Runs the real client next to the real server: menus, panels, every film scene, and (with "full")
-- a robot that plays all chapters while the client draws. lune run tools/test-client [touch|full]
local B = require("./boot")
local args = require("@lune/process").args
local mode = args[1] or "plain"
local E, G = B.E, B.G
E.products = { { id = 1, name = "TTR Lantern" } }
local p = B.join("michaplay15", 1)
local C = E.side(false)
B.client = C
C.run("src/client/init.client")
B.wait(1)
local U = C.require("src/client/State")
local PG = p.PlayerGui
local function find(root, name)
	for _, q in root:GetDescendants() do
		if q._p.Name == name and q._c ~= "UIStroke" then
			return q
		end
	end
	return nil
end
local function shown(o)
	while o and o ~= PG do
		if o._i.ancestors.GuiObject and not o.Visible or o._c == "ScreenGui" and not o.Enabled then
			return false
		end
		o = o.Parent
	end
	return true
end
local function press(gui, text): boolean -- the visible button with this text
	for _, q in PG:FindFirstChild(gui):GetDescendants() do
		if q._c == "TextButton" and (q.Text == text or #text > 1 and string.sub(q.Text, 1, #text) == text) and shown(q) then
			q.Activated:Fire()
			B.wait(0.3)
			return true
		end
	end
	return false
end
local function texts(gui)
	local out = {}
	for _, q in PG:FindFirstChild(gui):GetDescendants() do
		if (q._c == "TextLabel" or q._c == "TextButton") and q.Text ~= "" and shown(q) then
			table.insert(out, q.Text)
		end
	end
	return table.concat(out, "|")
end
B.find, B.pressGui, B.texts = find, press, texts
local ok = B.ok
local Film = C.require("src/client/CutPlayer")
if mode == "lib" then
	return B
end

if mode ~= "full" then
	ok(PG.Menu.Enabled and U.mode == "menu", "the menu is there")
	ok(U.data ~= nil, "the profile has arrived")
	ok(string.find(texts("Menu"), "NEW GAME") and not string.find(texts("Menu"), "CONTINUE"), "new game, nothing to continue", texts("Menu"))
	ok(press("Menu", "CHAPTER SELECT") and U.modal == "chapters", "chapters open")
	press("Menu", "CLOSE")
	ok(U.modal == nil, "and close")
	ok(press("Menu", "COLLECTIBLES") and string.find(texts("Menu"), "0 of 40"), "collection opens")
	press("Menu", "CLOSE")
	ok(press("Menu", "WARDROBE") and U.modal == "shop", "wardrobe opens")
	for _, t in { "PACK", "TORCH", "JACKET", "MENU" } do
		press("Shop", t)
	end
	ok(press("Shop", "WEAR"), "something to wear")
	press("Shop", "CLOSE")
	ok(press("Menu", "SETTINGS") and U.modal == "settings", "settings open")
	local before = U.prefs.subtitles
	press("Settings", "ON")
	ok(U.prefs.subtitles ~= before, "a switch switches")
	press("Settings", "OFF")
	press("Settings", "+")
	press("Settings", "CLOSE")
	B.wait(0.5)
	ok(press("Menu", "CREDITS") and PG.Ending.Enabled, "credits")
	B.wait(2)
	press("Ending", "BACK")
	ok(PG.Menu.Enabled and not PG.Ending.Enabled, "back from the credits")

	-- every look of the menu
	local Menu = C.require("src/client/Ui/MainMenu")
	for _, q in { { 4, {} }, { 8, {} }, { 12, { replacement = true } }, { 12, { forgotten = true } } } do
		U.data.best, U.data.endings = q[1], q[2]
		for _, id in { "menu_std", "menu_home", "menu_dawn" } do
			U.data.wear.menu = id
			Menu.show()
			B.wait(0.4)
		end
	end
	U.data.wear.menu = "menu_std"

	-- all films, shot by shot
	local Cuts = B.shared("Story/Cuts")
	local n = 0
	for id in Cuts.CUT do
		Film.play_ = nil
		E.task.spawn(function()
			Film.play(id, 0, true)
			n += 1
		end)
		B.wait(Cuts.length(id) + 1.5, 1 / 10)
		ok(Film.running == nil, "film ends: " .. id)
		U.mode = "menu"
	end
	print(n .. " films")
	Menu.show()

	-- the first minutes, for real
	ok(press("Menu", "NEW GAME"), "new game")
	for _ = 1, 200 do
		if U.mode == "play" then
			break
		end
		B.wait(0.5)
	end
	ok(U.mode == "play" and PG.HUD.Enabled and not PG.Menu.Enabled, "playing", U.mode)
	ok(E.workspace.CurrentCamera.CameraType.Name == "Custom", "eyes back in the head")
	B.wait(6)
	ok(U.session:GetAttribute("Goal") ~= nil, "a goal")
	-- windows in play
	E.key("Tab", true)
	B.wait(0.3)
	ok(U.modal == "bag" and string.find(texts("Bag"), "NOW"), "bag")
	E.key("Tab", true)
	B.wait(0.3)
	ok(U.modal == nil, "bag closes")
	E.key("P", true)
	B.wait(0.3)
	ok(U.modal == "pause", "pause")
	ok(press("Pause", "SETTINGS") and U.modal == "settings", "settings from the pause")
	press("Settings", "CLOSE")
	B.wait(0.3)
	ok(U.modal == "pause", "back in the pause", U.modal)
	press("Pause", "GO ON")
	ok(U.modal == nil, "on")
	E.key("H", true)
	B.wait(0.5)
	for id in B.shared("Story/Lore").DOC do
		U.fire("doc", id)
		B.wait(0.1)
	end
	ok(U.modal == "document", "documents")
	press("Document", "LISTEN")
	press("Document", "CLOSE")
	-- panels
	local P = B.svc("PuzzleManager")
	local seen = {}
	for ch = 1, 12 do
		B.ask(p, "leave")
		B.wait(0.5)
		B.svc("SaveManager").change(p, function(d)
			d.best = 12
		end)
		ok(B.ask(p, "play", ch), "chapter " .. ch)
		B.calm(p)
		for _ = 1, 100 do
			if U.mode == "play" then
				break
			end
			B.calm(p)
			B.wait(0.5)
		end
		B.wait(6)
		for id, t in G.W.things do
			if t.kind == "puzzle" then
				U.fire("puzzle", P.view(t))
				B.wait(0.3)
				ok(U.modal == "panel", "panel " .. t.def.type .. " in " .. ch, U.modal)
				seen[t.def.type] = true
				press("Panels", "CLOSE")
			elseif t.kind == "suspect" and not seen.suspect then
				seen.suspect = true
				U.fire("suspect", id, "a clock", "It says 03:17.")
				B.wait(0.3)
				ok(string.find(texts("Panels"), "IT FITS") ~= nil, "suspect")
				press("Panels", "IT FITS")
			end
		end
	end
	for _, k in { "route", "order", "tune", "catalog" } do
		ok(seen[k], "seen " .. k)
	end
	U.fire("keypad", "nodoor", "Four digits.")
	B.wait(0.3)
	for _, d in { "1", "2", "C", "9", "9", "9", "9" } do
		ok(press("Panels", d), "key " .. d, tostring(U.modal) .. U.mode)
	end
	B.wait(2)
	ok(string.find(texts("Panels"), "_ _ _ _") ~= nil, "a wrong code clears", texts("Panels"))
	press("Panels", "CLOSE")
	U.fire("voice", "none", B.pos(p))
	B.wait(13)
	ok(string.find(texts("Panels"), "SAY NOTHING") ~= nil, "the voice")
	press("Panels", "SAY NOTHING")
	local feeds = {}
	for i = 1, 5 do
		feeds[i] = { "CAM 0" .. i, "room " .. i, B.pos(p), 12, require("@lune/roblox").Vector3.new(20, 12, 20) }
	end
	U.fire("cams", feeds)
	B.wait(0.5)
	for i = 1, 24 do
		press("Panels", "CAM 0" .. i % 5 + 1)
		B.wait(0.2)
	end
	press("Panels", "LEAVE")
	ok(U.modal == nil and E.workspace.CurrentCamera.CameraType.Name == "Custom", "cameras off")
	-- every small thing the director can do
	local at = B.pos(p)
	for _, q in { { "knock", at }, { "breath", at }, { "visitor" }, { "follow" }, { "pipevoice", at }, { "mimic", at, 2 }, { "screen", nil, "I SEE YOU" }, { "shadow" }, { "near" }, { "glimpse" }, { "warn", at }, { "search", at }, { "calm" }, { "wrong" }, { "shake", 0.3 }, { "toast", "hello" }, { "hush", 3 }, { "sound", "door", at }, { "loop", true, 2 }, { "answer", false }, { "stepdone", "x" }, { "turn", E.workspace.CurrentCamera.CFrame.LookVector }, { "say", { { "HALE", "Hello, {name}." }, { "VOSS", "No." } } }, { "taken" } } do
		U.fire(table.unpack(q, 1, 3))
		B.wait(2)
	end
	B.wait(15)
	for _, id in { "escape", "replacement", "truth", "forgotten" } do
		U.fire("credits", id)
		U.fire("menu")
		B.wait(1)
		ok(PG.Ending.Enabled and string.find(texts("Ending"), "ENDING") ~= nil, "ending " .. id)
		press("Ending", "BACK")
		ok(PG.Menu.Enabled, "menu after it")
	end
else
	B.svc("SaveManager").change(p, function(d)
		d.best = 12
	end)
	B.DT = 1 / 12
	ok(B.ask(p, "play", 1), "starts")
	for n = 1, 12 do
		ok(G.chapter == n, "chapter " .. n, G.chapter)
		local stuck = false
		while G.chapter == n and not stuck and G.W.def.steps[G.step].id ~= "choice" do
			local good, why = B.step(p)
			ok(good, "step " .. n, why)
			stuck = not good
		end
		if stuck then
			break
		end
		ok(U.mode ~= "menu", "the client is with it", U.mode)
	end
end
ok(#E.voices > 10, "voices were ordered", #E.voices)
local quick = 0
for i = 7, #E.voices do
	quick = math.max(quick, 60 / math.max(0.1, E.voices[i][1] - E.voices[i - 6][1]) * 6)
end
print(string.format("%d voices, at most %.1f a minute", #E.voices, quick))
B.finish("CLIENT " .. mode)
