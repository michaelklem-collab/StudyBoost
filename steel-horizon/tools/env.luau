-- Shared Roblox datatype globals for headless runs.
local roblox = require("@lune/roblox")
local L = require("./loader")
for k, v in roblox :: any do
	L.env[k] = v
end
return L
