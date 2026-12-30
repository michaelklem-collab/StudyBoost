--!nonstrict
-- One sheet of paper. Documents, notes, and what is written on walls.
local Lore = require(game:GetService("ReplicatedStorage").Shared.Story.Lore)
local Audio = require(script.Parent.Parent.AudioController)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local V: any = {}
local gui = K.screen("Document", 50)
local back = K.new("Frame", { Name = "document", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = gui })
local root = K.root(back)
local under = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 5, 0.5, 6), Rotation = 1.2, Size = UDim2.fromOffset(560, 600), BackgroundColor3 = K.rgb(0x8a8069), BorderSizePixel = 0, Parent = root })
local page = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = -0.5, Size = UDim2.fromOffset(560, 600), BackgroundColor3 = K.PAPER, BorderSizePixel = 0, ZIndex = 2, Parent = root })
K.new("UIGradient", { Rotation = 65, Color = ColorSequence.new(K.rgb(0xffffff), K.rgb(0xb8ac8e)), Parent = page })
local stamp = K.label(page, "", 13, K.rgb(0x8a2f24), { ZIndex = 3, Position = UDim2.fromOffset(44, 30), Size = UDim2.new(1, -88, 0, 18), Font = K.MONO })
local title = K.label(page, "", 26, K.INK, { ZIndex = 3, Position = UDim2.fromOffset(44, 52), Size = UDim2.new(1, -88, 0, 34), TextTruncate = Enum.TextTruncate.AtEnd })
local by = K.label(page, "", 14, K.rgb(0x5a5142), { ZIndex = 3, Position = UDim2.fromOffset(44, 90), Size = UDim2.new(1, -88, 0, 18) })
K.new("Frame", { ZIndex = 3, Position = UDim2.fromOffset(44, 116), Size = UDim2.new(1, -88, 0, 1), BackgroundColor3 = K.rgb(0x7a705a), BorderSizePixel = 0, Parent = page })
local scroll = K.scroll(page, { ZIndex = 3, Position = UDim2.fromOffset(44, 130), Size = UDim2.new(1, -76, 1, -206) })
local body = K.label(scroll, "", 17, K.INK, { ZIndex = 3, Size = UDim2.new(1, -14, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LineHeight = 1.18 })
local listen = K.button(page, "LISTEN", 15, "box", function()
	V.play()
end, { ZIndex = 4, Position = UDim2.new(0, 44, 1, -58), Size = UDim2.fromOffset(130, 36) })
local done = K.button(page, "CLOSE", 15, "box", K.close, { ZIndex = 4, Position = UDim2.new(1, -174, 1, -58), Size = UDim2.fromOffset(130, 36) })
local after
K.window("document", back, function()
	if after then
		local f = after
		after = nil
		f()
	end
end)
local current
function V.play()
	if current and current.say then
		local clean = string.gsub(string.gsub(string.gsub(current.text, "%[[^%]]*%]", ""), '"', ""), "\n+", " ")
		-- the voices take 300 letters at a time
		local parts, line = {}, ""
		for s in string.gmatch(clean, "[^%.%?!]+[%.%?!]*") do
			if #line + #s > 180 and line ~= "" then
				table.insert(parts, line)
				line = ""
			end
			line ..= s
		end
		table.insert(parts, line)
		for _, q in parts do
			Audio.prepare({ { current.say, q } })
		end
		Audio.speak(current.say, parts[1])
	end
end
function V.show(t, tag, sub, text, doc, onClose)
	after = nil
	title.Text, stamp.Text, by.Text, body.Text = t, tag, sub, text
	body.TextSize = 15 + U.prefs.text * 3
	current = doc
	listen.Visible = doc ~= nil and doc.say ~= nil and U.prefs.voices
	scroll.CanvasPosition = Vector2.zero
	Audio.play(if doc and doc.say then "click" else "page", nil, 0.7)
	K.open("document", done)
	after = onClose
end
local KIND = {}
for _, k in Lore.KINDS do
	KIND[k[1]] = string.upper(k[2])
end
function V.doc(id, onClose)
	local d = Lore.DOC[id]
	V.show(d.title, KIND[string.sub(id, 1, 1)] .. "  " .. string.sub(id, 2), d.date .. "   " .. d.by, d.text, d, onClose)
end
U.on("doc", function(id)
	V.doc(id)
	Audio.play("solved", nil, 0.25)
end)
U.on("note", function(t, text)
	V.show(t, "", "", text)
end)
_ = under
return V
