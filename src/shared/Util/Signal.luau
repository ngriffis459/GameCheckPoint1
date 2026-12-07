--!strict
-- Minimal typed signal for cross-system events, e.g. Pets.Hatched:Connect(fn).

export type Connection = { Disconnect: (self: Connection) -> () }

export type Signal<T...> = {
	Connect: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
	FireSync: (self: Signal<T...>, T...) -> (), -- runs handlers in order; they must not yield
	DisconnectAll: (self: Signal<T...>) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local handlers: { [number]: (T...) -> () } = {}
	local nextId = 0

	local self = {}

	function self.Connect(_: any, fn: (T...) -> ()): Connection
		nextId += 1
		local id = nextId
		handlers[id] = fn
		local conn = {}
		function conn.Disconnect(_: any)
			handlers[id] = nil
		end
		return conn :: any
	end

	function self.Fire(_: any, ...: T...)
		for _, fn in handlers do
			task.spawn(fn, ...)
		end
	end

	function self.FireSync(_: any, ...: T...)
		for _, fn in handlers do
			fn(...)
		end
	end

	function self.DisconnectAll(_: any)
		table.clear(handlers)
	end

	return self :: any
end

return Signal
