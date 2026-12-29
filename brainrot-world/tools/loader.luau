-- Loads the game's ModuleScripts inside Lune with a `script` proxy, so the exact
-- same source runs headless for previews and tests.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local L = { env = {}, cache = {} }

local function proxy(path)
	return setmetatable({}, {
		__index = function(_, k)
			if k == "Parent" then
				return proxy(string.match(path, "^(.*)/[^/]+$") or "")
			elseif k == "__path" then
				return path
			elseif k == "WaitForChild" or k == "FindFirstChild" then
				return function(_, n)
					return proxy(path .. "/" .. n)
				end
			end
			return proxy(path .. "/" .. k)
		end,
	})
end
L.proxy = proxy

function L.require(p)
	local path = if type(p) == "string" then p else p.__path
	if L.cache[path] == nil then
		local src = fs.readFile(path .. ".luau")
		local env = table.clone(L.env) -- luau.load ignores metatables on the environment
		env.script = proxy(path)
		env.require = L.require
		local fn = luau.load(luau.compile(src, { optimizationLevel = 2, debugLevel = 1 }), { debugName = path, environment = env, codegenEnabled = true, injectGlobals = true })
		L.cache[path] = fn()
	end
	return L.cache[path]
end
return L
