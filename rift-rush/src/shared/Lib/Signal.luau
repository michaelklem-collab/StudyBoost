--!strict
-- A tiny in-process event.

export type Signal<T...> = {
	connect: (self: Signal<T...>, fn: (T...) -> ()) -> () -> (),
	fire: (self: Signal<T...>, T...) -> (),
}

local function new<T...>(): Signal<T...>
	local handlers: { [(T...) -> ()]: boolean } = {}
	return {
		connect = function(_self, fn)
			handlers[fn] = true
			return function()
				handlers[fn] = nil
			end
		end,
		fire = function(_self, ...)
			for fn in table.clone(handlers) do
				task.spawn(fn, ...)
			end
		end,
	}
end

return { new = new }
