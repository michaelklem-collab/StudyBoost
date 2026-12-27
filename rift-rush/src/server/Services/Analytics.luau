--!strict
-- Thin wrapper over AnalyticsService. Analytics must never break the game, so every
-- call is protected and failures are ignored.

local Service = game:GetService("AnalyticsService")

local Analytics = {}

-- The first minute, in order. Watch where people drop off in the Creator Dashboard.
local ONBOARDING = { "Spawned", "EnteredRift", "FirstFriend", "FirstEvent", "Escaped", "FirstRealRift" }

function Analytics.onboarding(player: Player, step: string)
	local index = table.find(ONBOARDING, step)
	if index then
		pcall(function()
			Service:LogOnboardingFunnelStepEvent(player, index, step)
		end)
	end
end

function Analytics.event(player: Player, name: string, value: number?)
	pcall(function()
		Service:LogCustomEvent(player, name, value or 1)
	end)
end

function Analytics.economy(player: Player, currency: string, amount: number, balance: number, reason: string)
	if amount == 0 then
		return
	end
	pcall(function()
		local flow = if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
		local kind = if amount > 0 then Enum.AnalyticsEconomyTransactionType.Gameplay else Enum.AnalyticsEconomyTransactionType.Shop
		Service:LogEconomyEvent(player, flow, currency, math.abs(amount), balance, kind.Name, reason)
	end)
end

return Analytics
