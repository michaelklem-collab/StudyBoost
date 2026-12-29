--!nonstrict
-- Sound and music, saved with the player, and a short list of the controls.
local client = script.Parent.Parent
local State = require(client.State)
local Ui = require(client.Ui)
local M: any = { note = nil }
local at = Ui.at
local _, stage = Ui.screen("SettingsUI", 22)
local win = Ui.window(stage, "MORE", 560, if Ui.touch then 424 else 440)
M.win = win
local buttons = {}
for i, q in { { "music", "Music" }, { "sound", "Sound effects" } } do
	Ui.text({ Text = q[2], TextSize = 22, Position = at(28, 18 + (i - 1) * 58), Size = at(260, 46), Parent = win.body })
	buttons[q[1]] = Ui.button({ Name = q[1], Position = at(404, 18 + (i - 1) * 58), Size = at(128, 46), TextSize = 20, Parent = win.body }, "", Ui.GREEN, function()
		local ok, why = State.ask("Pref", q[1], not State.data.prefs[q[1]])
		if not ok then
			M.note(why, Ui.RED)
		end
	end)
end
Ui.text({ Text = "HOW TO PLAY", FontFace = Ui.HEAD, TextSize = 24, TextColor3 = Ui.YELLOW, Position = at(28, 140), Size = at(400, 28), Parent = win.body })
local keys = if Ui.touch
	then "Hold the button next to a creature to make friends.\nFuse two of them in the lab to get a new one.\nPut creatures in your park: they earn Meme Coins.\nJump on the red mushrooms to reach the sky islands.\nYour game is saved by itself."
	else "E  hold next to a creature to make friends\nB  bag     F  fusion     N  index     G  go to\nPut creatures in your park: they earn Meme Coins.\nJump on the red mushrooms to reach the sky islands.\nYour game is saved by itself."
Ui.text({ Text = keys, TextSize = 18, TextWrapped = true, LineHeight = 1.25, TextYAlignment = Enum.TextYAlignment.Top, Position = at(28, 174), Size = at(506, 180), Parent = win.body })
State.onChange(function(d)
	for k, b in buttons do
		Ui.setButton(b, if d.prefs[k] then "ON" else "OFF", if d.prefs[k] then Ui.GREEN else Ui.GREY)
	end
end)

return M
