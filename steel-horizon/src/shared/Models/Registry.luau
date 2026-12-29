--!nonstrict
-- vehicle id -> finished model (pure data; no Instances)
local R = {}
local cache = {}
local Models = script.Parent
local JetDefs = require(Models.JetDefs)
local Mesh = require(script.Parent.Parent.Geometry.Mesh)

local function build(id: string, detail: number)
	if JetDefs[id] then
		return require(Models.Jet)(JetDefs[id], detail)
	end
	local H = require(Models.Helicopters)
	if H[id] then
		return H[id](detail)
	end
	local G = require(Models.Ground)
	if G[id] then
		return G[id](detail)
	end
	local W = require(Models.GroundWorld)
	if W[id] then
		return W[id](detail)
	end
	local R2 = require(Models.HelicoptersWorld)
	if R2[id] then
		return R2[id](detail)
	end
	local B = require(Models.Boats)
	if B[id] then
		return B[id](detail)
	end
	error("no model for " .. id)
end

function R.get(id: string, detail: number?)
	local level = detail or 1
	local key = `{id}@{level}@{Mesh.simple}`
	local m = cache[key]
	if not m then
		local M = build(id, level)
		if M.nodes.rotor then -- the tail boom of a helicopter can be shot off
			local lo, hi = M:extent()
			local z = lo + (hi - lo) * 0.62
			M:split("boom", Mesh.V(0, 0, z), function(c)
				return c.z > z
			end)
		end
		m = M:finish()
		cache[key] = m
	end
	return m
end

return R
