--!nonstrict
-- What every client module needs to know.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local U: any = {
	me = Players.LocalPlayer,
	session = ReplicatedStorage:WaitForChild("Session"),
	remotes = ReplicatedStorage:WaitForChild("Remotes"),
	data = nil, -- the profile, once it is here
	prefs = { subtitles = true, voices = true, camera = true, reduced = false, music = 0.8, sound = 1, voice = 1, sens = 0.5, torch = 0.8, text = 1 },
	mode = "menu", -- menu, play, cut, credits
	modal = nil, -- the open window, if there is one
	input = "keys", -- keys, touch, pad
	handlers = {},
}
function U.on(name, f)
	U.handlers[name] = U.handlers[name] or {}
	table.insert(U.handlers[name], f)
end
function U.fire(name, ...)
	for _, f in U.handlers[name] or {} do
		task.spawn(f, ...)
	end
end
function U.ask(...)
	local r = table.pack(pcall(U.remotes.Ask.InvokeServer, U.remotes.Ask, ...))
	if not r[1] then
		return false, "No connection."
	end
	return table.unpack(r, 2, r.n)
end
function U.send(...) -- without waiting for the answer
	task.spawn(U.ask, ...)
end
function U.root()
	local c = U.me.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
function U.free(): boolean -- may the player act in the world?
	return U.mode == "play" and U.modal == nil
end
return U
