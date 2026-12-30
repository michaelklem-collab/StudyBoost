-- Who may drive what: free access for one name, and one jet, helicopter, tank and boat per team,
-- on the real server scripts.  lune run tools/test-limits
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
local server = E.side(true)
local env = require("./env").env
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain() end
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Match = server.require("src/server/MatchService")
local Profile = server.require("src/server/Profile")
local Defs = server.require("src/shared/Defs/Vehicles")
local Shop = server.require("src/shared/Defs/Shop")
local Vehicles = server.require("src/server/VehicleService")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local match = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
E.game._p.CreatorId = 1
local bad = 0
local function check(what, ok, extra)
	print((if ok then "ok    " else "FAIL  ") .. what .. (if ok or extra == nil then "" else "   got " .. tostring(extra)))
	if not ok then
		bad += 1
	end
end
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local function op(p, ...)
	Action.OnServerEvent:Fire(p, ...)
end
-- chosen on the deploy screen, then climbed into where it stands
local function deploy(p, id)
	op(p, "Spawn", id)
	run(0.3)
	for _, rec in Vehicles.list do
		if rec.forPlayer == p and rec.type == id then
			op(p, "Enter", rec.id)
		end
	end
	run(0.2)
end
while match:GetAttribute("Phase") ~= "Live" do
	E.step(1 / 30)
	assert(E.now < 400 and next(E.errors) == nil, "the map never loaded: " .. tostring(next(E.errors)))
end

-- free access: one name, nobody else ------------------------------------------------------------------
local vip = E.addPlayer("MichaPlay15", 500)
local fake = E.addPlayer("michaplay155", 501)
local boss = E.addPlayer("TheCreator", 1)
for _, p in { vip, fake, boss } do
	E.join(p)
end
run(1)
local all, none, own = 0, 0, 0
for _, id in Defs.ORDER do
	all += if Profile.owns(vip, id) then 1 else 0
	if not Shop.STARTER[id] then
		none += if Profile.owns(fake, id) then 1 else 0
		own += if Profile.owns(boss, id) then 1 else 0
	end
end
check("michaplay15 has every vehicle for free", all == #Defs.ORDER, all)
check("nobody else does, not even the creator", none == 0 and own == 0, none .. " / " .. own)
fake.DisplayName = "michaplay15"
check("a copied display name does not help", not Profile.owns(fake, "Su-57"))

-- one jet, one helicopter, one tank, one boat per team ------------------------------------------------
Match.admin(boss, "Match", "Conquest", "Countryside")
while not (match:GetAttribute("Phase") == "Live" and match:GetAttribute("Map") == "Countryside") do
	E.step(1 / 30)
end
Match.admin(boss, "Bots", 0)
run(3)
local t1, t2, t3 = E.addPlayer("Tanker", 510), E.addPlayer("Second", 511), E.addPlayer("Other", 512)
for _, p in { t1, t2, t3 } do
	E.join(p)
end
run(1)
for _, p in { t1, t2, t3 } do
	Profile.live[p].passes.arsenal = true
	p:SetAttribute("Lobby", nil)
end
t1:SetAttribute("Side", "Volk")
t2:SetAttribute("Side", "Volk")
t3:SetAttribute("Side", "Sokol")
for _, case in { { "T-14", "M1A2" }, { "Su-57", "F-16C" }, { "Ka-52", "UH-1" }, { "MkVI", "PBR" } } do
	local class = Defs[case[1]].class
	deploy(t1, case[1])
	run(0.6)
	deploy(t2, case[2])
	deploy(t3, case[2])
	run(0.6)
	local r1, r2, r3 = Vehicles.byPlayer[t1], Vehicles.byPlayer[t2], Vehicles.byPlayer[t3]
	check(class .. ": the first gets it, the second does not, the other team has its own", r1 ~= nil and r2 == nil and r3 ~= nil, `{r1} {r2} {r3}`)
	run(1.1)
	check(class .. ": everybody can see who has it", match:GetAttribute("Slot_Volk_" .. class) == "Tanker", match:GetAttribute("Slot_Volk_" .. class))
	if r1 then
		Vehicles.kill(r1, nil, "Test")
	end
	run(8)
	deploy(t2, case[2])
	run(0.6)
	check(class .. ": destroyed, so the next one may", Vehicles.byPlayer[t2] ~= nil)
	for _, p in { t1, t2, t3 } do
		op(p, "Redeploy")
	end
	run(8)
end
deploy(t1, "BMP-1")
deploy(t2, "BTR-60")
run(0.6)
check("other vehicles are not limited", Vehicles.byPlayer[t1] ~= nil and Vehicles.byPlayer[t2] ~= nil)
op(t1, "Redeploy")
op(t2, "Redeploy")
run(4)
-- a bot holds the tank: it goes when a person wants it
local dummy = Vehicles.spawn("T-55A", "Volk", env.CFrame.new(900, 60, 900), { bot = "Dummy" })
dummy.root.Anchored = true
deploy(t1, "T-14")
run(0.8)
check("a bot gives its tank up for a player", Vehicles.byPlayer[t1] ~= nil and #Match.holders("Volk", "tank") == 1, #Match.holders("Volk", "tank"))
for _, p in { vip, fake, boss, t1, t2, t3 } do
	E.leave(p)
end
run(1)
local n = 0
for m, k in E.errors do
	n += 1
	print("  x" .. k, string.match(m, "^[^\n]*"))
end
print(if n + bad == 0 then "LIMITS OK" else "LIMITS FAILED: " .. bad .. " checks, " .. n .. " errors")
process.exit(if n + bad == 0 then 0 else 1)
