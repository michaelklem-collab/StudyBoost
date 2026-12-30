--!nonstrict
-- Starts this player's side of the game.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local UIController = require(script.UIController)
UIController.start()
require(script.Audio).start()
require(script.CreatureView).start()
require(script.WorldController).start()
require(script.RaceView).start()
require(script.EventView).start()
require(script.FindView).start()
require(script.Sky).start()
require(script.FusionShow).start()
require(script.InputController).start()
