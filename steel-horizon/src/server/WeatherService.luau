--!nonstrict
-- Picks the weather and runs the clock. Only state lives here; clients draw it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Maps = require(ReplicatedStorage.Shared.Defs.Maps)
local W = {}
W.KINDS = { "clear", "rain", "storm", "fog", "snow", "blizzard", "dust", "sandstorm" }
local WET = { rain = true, storm = true }
W.wet = false
local match
local nextAt = 0
local locked = false

local function now()
	return workspace:GetServerTimeNow()
end

function W.set(kind: string, lock: boolean?)
	match:SetAttribute("Weather", kind)
	match:SetAttribute("WeatherAt", now())
	W.wet = WET[kind] == true
	workspace.GlobalWind = Vector3.new(math.random(-10, 10), 0, math.random(-10, 10)) * (if kind == "storm" or kind == "blizzard" or kind == "sandstorm" then 3 else 1)
	if lock ~= nil then
		locked = lock
	end
end

-- one full day takes about 48 minutes; sunrise and sunset therefore move visibly in a round
function W.clock(hour: number, rate: number?)
	match:SetAttribute("Clock0", hour % 24)
	match:SetAttribute("ClockAt", now())
	match:SetAttribute("ClockRate", rate or (0.5 / 60))
end

function W.start(folder, mapId: string)
	match = folder
	locked = false
	local def = Maps[mapId]
	W.clock(def.sky.clock)
	W.set(def.weather[1])
	nextAt = os.clock() + math.random(150, 260)
end

function W.tick(mapId: string)
	if locked or os.clock() < nextAt then
		return
	end
	local list = Maps[mapId].weather
	W.set(list[math.random(#list)])
	nextAt = os.clock() + math.random(150, 300)
end

return W
