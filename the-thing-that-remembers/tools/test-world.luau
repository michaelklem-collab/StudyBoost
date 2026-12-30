-- Every chapter: does the plan fit together, does everything have a place, can everything be reached?
local Vector3 = require("@lune/roblox").Vector3
local E = require("./engine")
local side = E.side(true)
local Builder, Nav, Layout = side.require("src/shared/World/Builder"), side.require("src/shared/World/Nav"), side.require("src/shared/World/Layout")
local Chapters, Lore = side.require("src/shared/Story/Chapters"), side.require("src/shared/Story/Lore")
local bad, seen = 0, {}
local function check(ok, what)
	if not ok then
		bad += 1
		print("FAIL  " .. what)
	end
end
for n, def in Chapters do
	check(def.n == n, "number of chapter " .. n)
	for seed = 1, 3 do
		local W = Builder.build(def, E.workspace, seed * 101 + n)
		local plan = W.plan
		for _, d in plan.doors do
			local l = d.locked
			if l and l.answer ~= false then
				d.locked = false
			end
		end
		local x, z = Layout.cell(W.spawn.Position)
		check(plan.cells[Layout.key(x, z)] ~= nil and not plan.blocked[Layout.key(x, z)], "chapter " .. n .. " start is free")
		local from = { { x, z } }
		for _, t in def.things do -- places one is taken to
			for _, e in t.fx or {} do
				if e[1] == "go" then
					local r = plan.rooms[e[2]]
					table.insert(from, { r.x + r.w // 2, r.z + r.d // 2 })
				end
			end
		end
		local reach = {}
		for _, f in from do
			for k in Nav.flood(plan, f[1], f[2]) do
				reach[k] = true
			end
		end
		for k, name in plan.cells do
			if not reach[k] and not plan.blocked[k] and not plan.rooms[name].def.isolated then
				check(false, string.format("chapter %d seed %d: %s cell %d,%d cannot be reached", n, seed, name, k // 4096, k % 4096))
				break
			end
		end
		local count = 0
		for id, t in W.things do
			if t.prompt then
				count += 1
				local p = t.prompt.Parent.Position
				local best = 1e9
				for k in reach do
					best = math.min(best, (Layout.center(k // 4096, k % 4096) + Vector3.new(0, 3, 0) - p).Magnitude)
				end
				check(best < 6.6, string.format("chapter %d seed %d: %s is out of reach (%.1f)", n, seed, id, best))
			end
		end
		if seed == 1 then
			local parts, lamps = 0, 0
			for _, o in W.model:GetDescendants() do
				if o:IsA("BasePart") then
					parts += 1
				elseif o:IsA("Light") then
					lamps += 1
				end
			end
			print(string.format("%2d  %-28s %5d parts %3d lights %2d rooms %3d things %2d hiding places", n, def.title, parts, lamps, #W.model:GetChildren(), count, #W.hides))
			check(parts < 9000, "too many parts")
			for _, t in def.things do
				if t.kind == "doc" then
					check(Lore.DOC[t.id] and not seen[t.id], "document " .. t.id)
					seen[t.id] = true
				end
				for _, e in t.fx or {} do
					if e[1] == "doc" then
						seen[e[2]] = true
					end
				end
			end
		end
		W.model:Destroy()
	end
end
for id in Lore.DOC do
	check(seen[id], "document " .. id .. " lies nowhere")
end
check(#Lore.ORDER == 40, "40 documents")
for m in E.errors do
	check(false, m)
end
print(if bad == 0 then "WORLD OK" else bad .. " FAILED")
require("@lune/process").exit(if bad == 0 then 0 else 1)
