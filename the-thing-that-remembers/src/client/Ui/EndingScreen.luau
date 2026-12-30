--!nonstrict
-- After an ending: which one it was, and the credits, which differ a little each time.
local Cuts = require(game:GetService("ReplicatedStorage").Shared.Story.Cuts)
local Audio = require(script.Parent.Parent.AudioController)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local E: any = {}
local gui = K.screen("Ending", 60)
gui.Enabled = false
local back = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui })
local root = K.root(back)
local roll = K.label(root, "", 20, K.BONE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(700, 1500), TextXAlignment = Enum.TextXAlignment.Center, LineHeight = 1.35 })
local free = K.new("TextButton", { Name = "Free", Modal = true, Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = back })
_ = free
local skip = K.button(root, "BACK TO THE MENU", 15, "menu", function()
	E.stop()
end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, -20), Size = UDim2.fromOffset(260, 36), TextXAlignment = Enum.TextXAlignment.Right })
local LAST = {
	escape = "Somewhere a lamp is still burning.\n\nYou left the radio on.",
	replacement = "With thanks to {name},\nwho showed us how it is done.\n\nWith thanks to {name},\nwho is no longer needed.",
	truth = "The corridor is empty now.\nIt is not lonely.\nIt has never known the word.",
	forgotten = "SUBJECT 000 . . . . . {name}\n\nThank you for remembering me.",
}
local function text(id)
	local e
	for i, q in Cuts.ENDINGS do
		if q[1] == id then
			e = { i, q[2], q[3] }
		end
	end
	local head = if e then string.format("ENDING %d OF 4\n\n%s\n\n%s\n\n\n\n", e[1], e[2], e[3]) else ""
	return head .. "THE THING THAT REMEMBERS\n\n\nDR. ELIAS VOSS\nDR. MIRIAM HALE\nJONAS REED\nNOAH KELLER\nANNA LIND\nINGRID SOLHEIM   PER DAHL\nSOLVEIG BERG   EMIL REED\n\n\nand\n\nYOU\nas\n" .. (if id == "forgotten" then "yourself?" else "the investigator") .. "\n\n\n\nThe voices are spoken by a computer.\nNobody was asked to remember anything.\n\n\n\n" .. (if id then Audio.name(LAST[id]) else "SOME THINGS SHOULD REMAIN FORGOTTEN.")
end
local run = 0
function E.play(id: string?)
	run += 1
	local mine = run
	U.mode = "credits"
	gui.Enabled = true
	roll.Text = text(id)
	Audio.place({ menu = 0.8 })
	local y = 760
	while run == mine and y > -1250 do
		y -= task.wait() * 46
		roll.Position = UDim2.new(0.5, 0, 0, y)
	end
	if run == mine then
		E.stop()
	end
end
function E.stop()
	if gui.Enabled then
		run += 1
		gui.Enabled = false
		U.fire("menu", true)
	end
end
E.skip = skip
return E
