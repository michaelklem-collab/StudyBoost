--!nonstrict
-- Subtitles: who speaks and what, one line after the other, with the voice.
local Speech = require(game:GetService("ReplicatedStorage").Shared.Story.Speech)
local Audio = require(script.Parent.Parent.AudioController)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local D = {}
local root = K.root(K.screen("Dialogue", 40))
local box = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -92), Size = UDim2.fromOffset(760, 84), BackgroundTransparency = 1, Parent = root })
local back = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.new(1, 40, 1, 6), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = box })
K.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.5), NumberSequenceKeypoint.new(0.75, 0.5), NumberSequenceKeypoint.new(1, 1) }), Parent = back })
local name = K.label(box, "", 14, K.DIM, { Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Center })
local text = K.label(box, "", 22, K.BONE, { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 62), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Font = K.TYPE })
box.Visible = false
local shown = 0
function D.line(who: string, line: string, at: Vector3?, secs: number?)
	local w = Speech.WHO[who]
	line = Audio.name(line)
	shown += 1
	local n = shown
	Audio.speak(who, line, at)
	box.Visible = U.prefs.subtitles or w == nil
	name.Text = w and w.name or ""
	name.TextColor3 = if w then K.rgb(w.color) else K.DIM
	text.TextSize = 18 + U.prefs.text * 4
	text.Text = line
	task.delay(secs or Speech.time(line), function()
		if shown == n then
			box.Visible = false
		end
	end)
end
function D.clear()
	shown += 1
	box.Visible = false
end
local talk = 0
U.on("say", function(lines) -- in the world; a new talk replaces the old one
	talk += 1
	local mine = talk
	for _, l in lines do
		if talk ~= mine or U.mode ~= "play" then
			return
		end
		D.line(l[1], l[2])
		task.wait(Speech.time(l[2]) + 0.35)
	end
end)
U.on("caption", function(who, line) -- a voice somewhere; no name, it does not have one
	if U.prefs.subtitles and not box.Visible then
		shown += 1
		local n = shown
		box.Visible, name.Text, text.Text = true, "", "(" .. Audio.name(line) .. ")"
		text.TextSize = 18 + U.prefs.text * 3
		task.delay(3.5, function()
			if shown == n then
				box.Visible = false
			end
		end)
	end
	_ = who
end)
return D
