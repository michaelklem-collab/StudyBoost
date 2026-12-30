--!nonstrict
-- What the hands do with a weapon in the first-person view: changing a magazine, pushing in shells
-- one by one, putting a rocket on the tube, working a pump or a bolt. Computed from the clock; the
-- moving parts are the nodes "mag", "bolt", "pump", "round" and "left" of the models in Armoury.
local Audio = require(script.Parent.Audio)
local H = {}
local NONE = CFrame.identity

local function ease(p: number, a: number, b: number): number
	local x = math.clamp((p - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
local function pulse(p: number, a: number, b: number): number
	local x = math.clamp((p - a) / (b - a), 0, 1)
	return math.sin(x * math.pi)
end
-- a sound once, when the movement passes a point
local heard = { key = "", p = 0 } :: any
local function at(key: string, p: number, list: { any })
	if heard.key ~= key or p < heard.p then
		heard.key, heard.p = key, -1
	end
	for _, e in list do
		if heard.p < e[1] and p >= e[1] then
			Audio.ui(e[2], e[3] or 0.6, e[4])
		end
	end
	heard.p = p
end
function H.quiet()
	heard.key = ""
end

-- how a weapon is loaded, for the text on the screen
function H.style(w): string
	return if (w.mag or 0) < 2 and w.hold ~= "tube" then "" elseif w.load == "shell" then "SHELL BY SHELL" elseif w.kind == "missile" then "NEW MISSILE" elseif w.hold == "tube" then "NEW ROCKET" elseif w.mag >= 100 then "NEW BELT" else "NEW MAGAZINE"
end

-- p: 0 to 1 through the reload; dry: the last round was gone. Returns the movement of the whole
-- weapon, how far it dips out of sight, and the parts that move by themselves.
function H.reload(w, k, p: number, dry: boolean): (CFrame, number, { [string]: CFrame }, boolean)
	local up = ease(p, 0, 0.12) - ease(p, 0.86, 1)
	if w.load == "shell" then
		local n = w.mag + 1
		local q = (p * n) % 1
		local push = pulse(q, 0.25, 1)
		local hand = k.reach + Vector3.new(-0.1, -0.35 + push * 0.35, 0.25 - push * 0.3)
		return CFrame.new(-0.12 * up, 0.12 * up + push * 0.02, 0.1 * up) * CFrame.Angles(0.16 * up, 0.12 * up, -0.55 * up), 0, { left = CFrame.new(hand * up) }, true
	elseif w.hold == "tube" then
		if w.kind == "missile" or not k.round then -- a fresh tube altogether
			at("tube", p, { { 0.1, "mag_out" }, { 0.8, "mag_in" } })
			return NONE, math.sin(math.clamp(p, 0, 1) * math.pi) ^ 0.6 * 1.5, {}, true
		end
		at("rocket", p, { { 0.3, "mag_out", 0.5 }, { 0.68, "mag_in", 0.8 } })
		local come = ease(p, 0.22, 0.68)
		local turn = CFrame.Angles((1 - come) * 0.9, 0, 0)
		local away = Vector3.new(-0.5, -1.7, -0.9) * (1 - come)
		return CFrame.new(-0.1 * up, 0.05 * up, 0.35 * up) * CFrame.Angles(-0.12 * up, 0.35 * up, 0), 0, { round = CFrame.new(away) * turn, left = CFrame.new((away + Vector3.new(0, 0, -1.1)) * (ease(p, 0.1, 0.25) - ease(p, 0.72, 0.9))) }, p > 0.2
	end
	at("mag", p, { { 0.2, "mag_out" }, { 0.6, "mag_in", 0.8 }, { if dry then 0.74 else 2, "bolt", 0.8 } })
	local pistol = w.hold == "pistol"
	local out = ease(p, 0.2, 0.36) - ease(p, 0.46, 0.62)
	local mag = Vector3.new(-0.35, -1.5, 0.15) * out
	local grab = ease(p, 0.05, 0.18) - ease(p, 0.66, 0.8)
	local tap = pulse(p, 0.6, 0.68) * 0.03 -- the palm sends it home
	local rack = if dry then pulse(p, 0.72, 0.86) else 0
	local back = if pistol then (if dry then 1 - ease(p, 0.74, 0.8) else 0) else rack
	local nodes = {
		mag = CFrame.new(mag) * CFrame.Angles(out * 0.5, 0, out * 0.3),
		left = CFrame.new(k.reach * grab + mag),
		bolt = CFrame.new(0, 0, back * (if pistol then 0.11 else 0.2)),
	}
	local roll = if pistol then 0.2 else 0.42
	return CFrame.new(-0.14 * up, 0.1 * up + tap, 0.12 * up) * CFrame.Angles(0.24 * up - rack * 0.05, 0.14 * up, -roll * up + rack * 0.16), 0, nodes, true
end

-- t: seconds since the last shot
function H.shot(w, t: number, left: number): (CFrame, { [string]: CFrame })
	if w.action == "pump" and t < 0.75 then
		at("pump", t, { { 0.2, "pump", 0.8, 0.9 }, { 0.42, "pump", 0.9, 1.2 } })
		local s = ease(t, 0.18, 0.34) - ease(t, 0.38, 0.54)
		local move = CFrame.new(0, 0, s * 0.42)
		return CFrame.new(0, -s * 0.05, s * 0.06) * CFrame.Angles(s * 0.07, 0, s * 0.1), { pump = move, left = move, bolt = CFrame.new(0, 0, s * 0.2) }
	elseif w.action == "bolt" and t < 1.25 then
		at("bolt", t, { { 0.32, "bolt", 0.8, 0.8 }, { 0.78, "bolt", 0.9, 1.15 } })
		local turn = ease(t, 0.26, 0.4) - ease(t, 0.86, 1)
		local s = ease(t, 0.4, 0.58) - ease(t, 0.66, 0.84)
		return CFrame.new(0, -turn * 0.04, turn * 0.03) * CFrame.Angles(turn * 0.03, 0, turn * 0.16), { bolt = CFrame.new(0, turn * 0.03, s * 0.34) }
	end
	local s = math.max(0, 1 - t / 0.075)
	if w.hold == "pistol" and left == 0 then
		s = 1 -- the slide stays back
	end
	return NONE, { bolt = CFrame.new(0, 0, s * (if w.hold == "pistol" then 0.11 else 0.13)) }
end

return H
