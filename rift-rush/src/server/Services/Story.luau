--!strict
-- Hands out the journal, one page at a time and always in order.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Config = require(Shared.Config.Story)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)
local Analytics = require(script.Parent.Analytics)

local Story = {}

-- The number of the next page this player can find, or nil when they have them all.
function Story.next(player: Player): number?
	local profile = Data.get(player)
	return if profile and profile.story.page < #Config.pages then profile.story.page + 1 else nil
end

function Story.found(player: Player)
	local profile = Data.get(player)
	local number = Story.next(player)
	if not profile or not number then
		return
	end
	profile.story.page = number
	Data.push(player, "story")
	Net.event("Page"):FireClient(player, number)
	Analytics.event(player, "JournalPage", number)

	local chapter = Config.chapters[Config.pages[number].chapter]
	local after = Config.pages[number + 1]
	if not after or after.chapter ~= Config.pages[number].chapter then
		if Rewards.unlock(player, chapter.reward.kind, chapter.reward.id) then
			Rewards.toast(player, `Chapter complete! {chapter.reward.text}`, "good")
		end
	end
end

return Story
