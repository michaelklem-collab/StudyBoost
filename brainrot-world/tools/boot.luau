-- Starts the whole game in the stand-in engine: the server, and one player's client.
local E = require("./engine")
local roblox = require("@lune/roblox")
local B = { E = E }
E.workspace._p.Gravity = 196.2
local rs = E.game:GetService("ReplicatedStorage")
local remotes = E.new("Folder", "Remotes")
E.parent(remotes, rs)
for _, q in { { "RemoteFunction", "Request" }, { "RemoteEvent", "Sync" }, { "RemoteEvent", "Notify" } } do
	E.parent(E.new(q[1], q[2]), remotes)
end
B.remotes = remotes
E.parent(E.new("Configuration", "Event"), rs)
B.server = E.side(true)
local W = B.server.require("src/config/WorldConfig")
B.W = W
E.spawnAt = W.SPAWN
E.world = function()
	return { sea = -5, height = function(_, x, z)
		local w = W.worldAt(roblox.Vector3.new(x, 0, z))
		if w then
			for _, q in w.ISLANDS do -- only somebody who is up there stands on an island
				local p = E.player and E.player.Character and E.player.Character.PrimaryPart
				if p and p.CFrame.Position.Y > q[2] and ((x - w.O.X - q[1]) ^ 2 + (z - q[3]) ^ 2) < q[4] ^ 2 then
					return q[2]
				end
			end
			return W.height(x, z)
		end
		return if x * x + z * z < 118 ^ 2 then 1 else 0
	end }
end
B.server.run("src/server/init.server")
function B.svc(name)
	return B.server.require("src/server/" .. name)
end
function B.wait(seconds: number, dt: number?)
	local d = dt or 1 / 30
	for _ = 1, math.ceil(seconds / d) do
		E.step(d)
	end
end
function B.join(name, id)
	local p = E.addPlayer(name, id)
	E.join(p)
	return p
end
function B.ready(p)
	local Data = B.svc("PlayerDataService")
	for _ = 1, 900 do
		if Data.data(p) and p.Character then
			return Data.data(p)
		end
		E.step(1 / 30)
	end
	error("never ready: " .. p.Name)
end
-- a request as if it came from this player; waits for the answer
function B.ask(p, ...)
	local done, r = false, nil
	local a = table.pack(...)
	E.task.spawn(function()
		r = table.pack(pcall(E.invoke, remotes.Request, p, table.unpack(a, 1, a.n)))
		done = true
	end)
	for _ = 1, 600 do
		if done then
			break
		end
		E.step(1 / 60)
	end
	assert(done, "no answer to " .. tostring((...)))
	if not r[1] then
		return false, "CRASH " .. tostring(r[2])
	end
	return r[2], r[3]
end
function B.at(p, pos)
	p.Character:PivotTo(roblox.CFrame.new(pos))
	for _, c in p.Character:GetChildren() do
		if c.ClassName == "Part" then
			c.AssemblyLinearVelocity = roblox.Vector3.zero
		end
	end
end
function B.client()
	B.cl = E.side(false)
	B.cl.run("src/client/init.client")
	return B.cl
end
-- changes a player's document for a test
function B.edit(p, f)
	return B.svc("PlayerDataService").transact(p, nil, function(d)
		f(d, B.svc("PlayerDataService"))
		return true
	end)
end
local fails, oks = 0, 0
function B.ok(cond, text, got)
	if cond then
		oks += 1
	else
		fails += 1
		print("FAIL  " .. text .. (if got ~= nil then "   got: " .. tostring(got) else ""))
	end
end
function B.finish(name, quiet: { string }?)
	for e in E.errors do
		fails += 1
		_ = e
	end
	for w in E.warnings do
		local fine = false
		for _, q in quiet or {} do
			fine = fine or string.find(w, q, 1, true) ~= nil
		end
		if not fine then
			fails += 1
			print("FAIL  unexpected warning: " .. w)
		end
	end
	print(string.format("%s: %d ok, %d failed", name, oks, fails))
	require("@lune/process").exit(if fails > 0 then 1 else 0)
end
return B
