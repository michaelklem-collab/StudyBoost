--!nonstrict
-- Player-tunable options. Changing one fires Settings.changed(name, value).
local UserInputService = game:GetService("UserInputService")
local S = {}
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

S.PRESETS = {
	{ name = "Low", tex = 256, detail = 0.6, trees = 700, far = 500, fx = 0.4, links = 0, horizon = 18, clouds = false, blur = false, shadows = false, debris = 25 },
	{ name = "Medium", tex = 512, detail = 1, trees = 1100, far = 900, fx = 0.7, links = 140, horizon = 26, clouds = true, blur = false, shadows = true, debris = 60 },
	{ name = "High", tex = 1024, detail = 1, trees = 1700, far = 1500, fx = 1, links = 260, horizon = 36, clouds = true, blur = true, shadows = true, debris = 120 },
	{ name = "Ultra", tex = 1024, detail = 1, trees = 2500, far = 2600, fx = 1.4, links = 460, horizon = 48, clouds = true, blur = true, shadows = true, debris = 200 },
}
S.values = {
	quality = if touch then 2 else 3,
	sensitivity = 1,
	invertY = false,
	volume = 0.8,
	radio = true,
	shake = true,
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
function S.onChange(f)
	table.insert(listeners, f)
end
return S
