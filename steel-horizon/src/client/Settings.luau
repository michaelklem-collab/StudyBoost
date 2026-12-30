--!nonstrict
-- Player-tunable options, and the governor that keeps the frame rate up: it watches real
-- frame times and steps the graphics preset down (or back up) until the game runs smoothly.
local UserInputService = game:GetService("UserInputService")
local S = {}
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

S.PRESETS = {
	-- tex: own machine's texture size (others get half); trees: budget; far: small-part range
	{ name = "Fastest", tex = 256, detail = 0.6, trees = 220, far = 260, fx = 0.25, links = 0, horizon = 14, clouds = false, blur = false, shadows = false, treeShadow = false, lamps = 0, debris = 10, outlines = 0 },
	{ name = "Low", tex = 256, detail = 0.6, trees = 420, far = 380, fx = 0.4, links = 0, horizon = 18, clouds = false, blur = false, shadows = false, treeShadow = false, lamps = 4, debris = 20, outlines = 2 },
	{ name = "Medium", tex = 512, detail = 1, trees = 800, far = 650, fx = 0.7, links = 70, horizon = 26, clouds = true, blur = false, shadows = true, treeShadow = false, lamps = 8, debris = 45, outlines = 5 },
	{ name = "High", tex = 1024, detail = 1, trees = 1400, far = 1200, fx = 1, links = 160, horizon = 36, clouds = true, blur = true, shadows = true, treeShadow = true, lamps = 14, debris = 90, outlines = 9 },
	{ name = "Ultra", tex = 1024, detail = 1, trees = 2300, far = 2400, fx = 1.4, links = 360, horizon = 48, clouds = true, blur = true, shadows = true, treeShadow = true, lamps = 24, debris = 160, outlines = 14 },
}
S.values = {
	quality = if touch then 2 else 3,
	auto = true, -- let the governor pick the preset
	sensitivity = 1,
	invertY = false,
	volume = 0.8,
	music = 0.5,
	radio = true,
	shake = true,
	bob = true, -- the view moves with every step
	outlines = true, -- drawn edges around vehicles and soldiers
	comic = true, -- words over explosions
	hudScale = if touch then 0.85 else 1,
	mouseAim = true,
	fov = 70,
}
S.touch = touch
local listeners = {}

function S.get(k)
	return S.values[k]
end
function S.q()
	return S.PRESETS[S.values.quality]
end
function S.set(k, v)
	S.values[k] = v
	for _, f in listeners do
		f(k, v)
	end
end
-- the profile's copy: {["set.volume"] = 0.8, ...}
function S.load(prefs)
	for k, v in S.values do
		local p = prefs["set." .. k]
		if type(p) == type(v) and k ~= "quality" then
			S.set(k, p)
		end
	end
	if prefs["set.auto"] == false and type(prefs["set.quality"]) == "number" then
		S.set("quality", math.clamp(math.floor(prefs["set.quality"]), 1, #S.PRESETS))
	end
end
function S.prefs()
	local out = {}
	for k, v in S.values do
		out["set." .. k] = v
	end
	return out
end
function S.onChange(f)
	table.insert(listeners, f)
end

-- the governor ----------------------------------------------------------------------
local clock_, frames, good, ceiling = 0, 0, 0, if touch then 3 else 4
-- feed it every rendered frame's real duration while a round is being played
function S.sample(dt: number)
	if not S.values.auto then
		return
	end
	if dt > 0.5 then -- alt-tab, not lag
		clock_, frames = 0, 0
		return
	end
	clock_ += dt
	frames += 1
	if clock_ < 4 then
		return
	end
	local fps = frames / clock_
	clock_, frames = 0, 0
	local q = S.values.quality
	if fps < 42 and q > 1 then
		good = 0
		ceiling = q - 1 -- this machine has shown it cannot hold that preset
		S.set("quality", q - 1)
	elseif fps > 56 and q < ceiling then
		good += 1
		if good >= 5 then
			good = 0
			S.set("quality", q + 1)
		end
	else
		good = 0
	end
end
return S
