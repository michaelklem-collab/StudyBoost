--!nonstrict
local Audio = require(script.Parent.Parent.AudioController)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local S: any = {}
local ROWS = {
	{ "subtitles", "Subtitles", "yes" }, { "text", "Text size", "bar", 2 }, { "voices", "Voices (computer speech)", "yes" }, { "voice", "Voice volume", "bar", 1 }, { "sound", "Sound volume", "bar", 1 }, { "music", "Music volume", "bar", 1 },
	{ "sens", "Mouse sensitivity", "bar", 1 }, { "torch", "Torch brightness", "bar", 1 }, { "camera", "Camera effects (sway, noise)", "yes" }, { "reduced", "Reduced effects (no flicker, no shaking)", "yes" },
}
local gui = K.screen("Settings", 47)
local back
local sheet = K.sheet(gui, "settings", "SETTINGS", 680, 640, function()
	U.send("prefs", U.prefs)
	if back then
		local b = back
		back = nil
		task.defer(U.fire, "window", b)
	end
end)
local list = K.scroll(sheet, { Position = UDim2.fromOffset(26, 72), Size = UDim2.new(1, -40, 1, -92) })
K.list(list, 4)
local paint = {}
for i, r in ROWS do
	local f = K.new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -16, 0, 50), BackgroundTransparency = 1, Parent = list })
	K.label(f, r[2], 17, K.BONE, { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, -270, 0, 22) })
	if r[3] == "yes" then
		local b = K.button(f, "", 15, "box", function()
			U.prefs[r[1]] = not U.prefs[r[1]]
			S.paint()
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 6), Size = UDim2.fromOffset(90, 38) })
		paint[r[1]] = function(v)
			b.Text = if v then "ON" else "OFF"
			b.BackgroundColor3 = if v then K.rgb(0x5a1d16) else K.rgb(0x171816)
		end
	else
		local steps = {}
		local function step(d)
			U.prefs[r[1]] = math.clamp(math.floor((U.prefs[r[1]] / r[4] * 10) + d + 0.5) / 10 * r[4], 0, r[4])
			S.paint()
			Audio.play("tick", nil, 0.6)
		end
		K.button(f, "-", 18, "box", function()
			step(-1)
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -212, 0, 6), Size = UDim2.fromOffset(38, 38) })
		K.button(f, "+", 18, "box", function()
			step(1)
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 6), Size = UDim2.fromOffset(38, 38) })
		for k = 1, 10 do
			steps[k] = K.new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -46 - (10 - k) * 16, 0, 15), Size = UDim2.fromOffset(12, 20), BackgroundColor3 = K.BONE, BorderSizePixel = 0, Parent = f })
		end
		paint[r[1]] = function(v)
			for k, q in steps do
				q.BackgroundTransparency = if v / r[4] * 10 >= k - 0.01 then 0.1 else 0.85
			end
		end
	end
end
function S.paint()
	for k, f in paint do
		f(U.prefs[k])
	end
end
function S.open(from)
	S.paint()
	K.open("settings")
	back = from
end
return S
