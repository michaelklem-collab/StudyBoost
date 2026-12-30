--!nonstrict
-- The state of this server's one playthrough, shared by all server modules. Modules put the functions
-- others need into it, so that none of them has to require another in a circle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local G: any = {
	phase = "menu", -- menu, play, cut, end
	chapter = 0, step = 0, run = 0, -- run counts up with every chapter start; old threads see that and stop
	W = nil, done = {}, used = {}, items = {}, side = {}, spawn = nil,
	who = {}, -- [player] = {phase, look, torch, run, crouch, stamina, battery, spares, hidden, taken, ...}
}
G.session = ReplicatedStorage.Session
G.remotes = ReplicatedStorage.Remotes
function G.tell(player, ...)
	G.remotes.Tell:FireClient(player, ...)
end
function G.all(...) -- everybody who is playing
	for p, s in G.who do
		if s.phase == "play" then
			G.remotes.Tell:FireClient(p, ...)
		end
	end
end
function G.players()
	local out = {}
	for p, s in G.who do
		if s.phase == "play" then
			table.insert(out, p)
		end
	end
	return out
end
function G.root(player)
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
function G.at(player): Vector3?
	local r = G.root(player)
	return r and r.Position
end
function G.show()
	local s = G.session
	s:SetAttribute("Phase", G.phase)
	s:SetAttribute("Chapter", G.chapter)
	s:SetAttribute("Step", G.step)
	s:SetAttribute("Items", HttpService:JSONEncode(G.items))
	s:SetAttribute("Side", HttpService:JSONEncode(G.side))
end
return G
