--!strict
-- The arithmetic of a trade, with no engine in it, so the server, the client and a save
-- being repaired all follow exactly the same rules.
--
--   * Only creatures can be traded. Nothing that was bought, with coins or Robux, can.
--   * You always keep at least one of every species.

local Creatures = require(script.Parent.Parent.Config.Creatures)
local Mutations = require(script.Parent.Parent.Config.Mutations)
local Rarities = require(script.Parent.Parent.Config.Rarities)
local Types = require(script.Parent.Parent.Types)

local Swap = {}
Swap.SLOTS = 6

type Offer = { Types.CreatureRef }

-- How many more of this exact look can be added to an offer.
function Swap.spare(profile: Types.Profile, offer: Offer, id: string, mut: string): number
	local entry = profile.creatures[id]
	if not entry or not Creatures.byId[id] then
		return 0
	end
	local species, look = 0, 0
	for _, ref in offer do
		if ref.id == id then
			species += 1
			look += if ref.mut == mut then 1 else 0
		end
	end
	return math.max(0, math.min(entry.n - 1 - species, (entry.muts[mut] or 0) - look))
end

function Swap.canGive(profile: Types.Profile, offer: Offer): boolean
	if #offer > Swap.SLOTS then
		return false
	end
	local checked: Offer = {}
	for _, ref in offer do
		if Swap.spare(profile, checked, ref.id, ref.mut) < 1 then
			return false
		end
		table.insert(checked, ref)
	end
	return true
end

-- Does one side of a trade. Returns the species that are new to this player.
function Swap.apply(profile: Types.Profile, gave: Offer, got: Offer): { Types.CreatureRef }
	local fresh: { Types.CreatureRef } = {}
	for _, ref in gave do
		local entry = profile.creatures[ref.id]
		if entry then
			entry.n = math.max(1, entry.n - 1)
			local left = (entry.muts[ref.mut] or 0) - 1
			entry.muts[ref.mut] = if left > 0 then left else nil
			if next(entry.muts) == nil then
				entry.muts.none = 1
			end
		end
	end
	for _, ref in got do
		local entry = profile.creatures[ref.id]
		if not entry then
			entry = { n = 0, stage = 1, muts = {} }
			profile.creatures[ref.id] = entry
			table.insert(fresh, ref)
		end
		entry.n += 1
		entry.muts[ref.mut] = (entry.muts[ref.mut] or 0) + 1
	end
	Swap.tidy(profile)
	return fresh
end

-- If the look someone was using has been traded away, fall back to one they still have.
function Swap.tidy(profile: Types.Profile)
	local function fix(ref: Types.CreatureRef)
		local entry = profile.creatures[ref.id]
		if entry and not entry.muts[ref.mut] then
			ref.mut = if entry.muts.none then "none" else next(entry.muts) :: string
		end
	end
	fix(profile.companion)
	for _, ref in profile.display do
		fix(ref)
	end
end

-- A rough sense of worth, only used to say "are you sure?" about lopsided trades.
function Swap.worth(offer: Offer): number
	local total = 0
	for _, ref in offer do
		local creature = Creatures.byId[ref.id]
		if creature then
			local value = 3 ^ (Rarities.byId[creature.rarity].order - 1)
			local mutation = Mutations.byId[ref.mut]
			total += value * (if mutation then 4 else 1)
		end
	end
	return total
end

return Swap
