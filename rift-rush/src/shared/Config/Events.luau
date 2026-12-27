--!strict
-- The rift events. Ten turn up anywhere, and `world` keeps one to its own world. The server half of each lives in server/Rift/Events and the
-- client half in client/World/EventFx, both under the same id.

export type RiftEvent = { id: string, shout: string, hint: string, seconds: number, color: Color3, world: string? }

local list: { RiftEvent } = {
	{ id = "wave", shout = "JELLY WAVE!", hint = "Jump as it hits to surf it!", seconds = 13, color = Color3.fromRGB(255, 96, 160) },
	{ id = "tiny", shout = "EVERYBODY SHRINK!", hint = "Crumbs are treasure now. Grab them!", seconds = 18, color = Color3.fromRGB(255, 214, 74) },
	{ id = "slimefloor", shout = "THE FLOOR IS SLIME!", hint = "You bounce now. Good luck.", seconds = 16, color = Color3.fromRGB(116, 236, 96) },
	{ id = "bigboy", shout = "UH OH. BIG ONE.", hint = "Boop the giant! Coins fall out!", seconds = 20, color = Color3.fromRGB(255, 150, 60) },
	{ id = "gravity", shout = "WHICH WAY IS DOWN?", hint = "Float up. Coins are up there.", seconds = 18, color = Color3.fromRGB(150, 120, 255) },
	{ id = "rain", shout = "IT'S RAINING TREASURE!", hint = "Run around with your arms out!", seconds = 15, color = Color3.fromRGB(255, 206, 40) },
	{ id = "fog", shout = "STRANGE FOG...", hint = "Something shy is glowing in there.", seconds = 24, color = Color3.fromRGB(120, 230, 220) },
	{ id = "melon", shout = "RUNAWAY MELON!", hint = "RUN.", seconds = 18, color = Color3.fromRGB(255, 84, 84) },
	{ id = "gateshift", shout = "THE EXIT IS LEAVING!", hint = "Catch it now for bonus loot, or stay?", seconds = 20, color = Color3.fromRGB(64, 255, 214) },
	{ id = "copycat", shout = "SOMEONE'S COPYING YOU", hint = "Jump! Make it jump! It drops coins!", seconds = 18, color = Color3.fromRGB(255, 130, 230) },
	{ id = "avalanche", shout = "INCOMING SNOWBALLS!", hint = "Dodge! They're full of coins.", seconds = 17, color = Color3.fromRGB(150, 220, 255), world = "frostfall" },
	{ id = "dance", shout = "DANCE FLOOR ONLINE!", hint = "Stand on the colour it calls!", seconds = 21, color = Color3.fromRGB(255, 92, 206), world = "glitchcity" },
}

local byId: { [string]: RiftEvent } = {}
for _, event in list do
	byId[event.id] = event
end

return { list = list, byId = byId }
