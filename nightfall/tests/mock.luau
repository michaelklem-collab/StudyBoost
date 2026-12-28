-- A headless stand-in for the Roblox engine, just big enough to boot this game's real
-- server and client scripts and play it with bots.
--
-- It is strict on purpose. Every property is checked against Roblox's own reflection
-- database (name, type, writability), remote arguments are checked the way Roblox
-- serialises them, and time is virtual, so minutes of play take seconds.
-- What it does NOT do: physics, rendering, streaming, or real networking.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Layout = require("./layout")

local db = roblox.getReflectionDatabase()

local Mock = {}

-- Scheduler -------------------------------------------------------------------------

type VM = { name: string, player: any, env: any, cache: any, errors: { string } }
local clock = 1000
local EPOCH = 1_800_000_000
local queue: { { at: number, order: number, vm: any, co: thread, args: any } } = {}
local order = 0
local current: any = { name = "test" }
local vmOf: { [thread]: any } = setmetatable({}, { __mode = "k" }) :: any
Mock.errors = {} :: { string }
Mock.warnings = {} :: { string }

local function resume(co: thread, vm: any, ...)
	local before = current
	current = vm
	vmOf[co] = vm
	local ok, err = coroutine.resume(co, ...)
	current = before
	if not ok then
		-- A fault in a per-frame step would repeat endlessly; keep the first of each.
		local text = `[{vm.name}] {tostring(err)}`
		if not table.find(Mock.errors, text) then
			table.insert(Mock.errors, text)
		end
	end
end

local function schedule(delay: number, vm: any, co: thread, ...)
	order += 1
	table.insert(queue, { at = clock + math.max(0, delay), order = order, vm = vm, co = co, args = table.pack(...) })
end

local function toThread(fn: any): thread
	return if type(fn) == "thread" then fn else coroutine.create(fn)
end

local cancelled: { [thread]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local task = {}
function task.spawn(fn, ...)
	local co = toThread(fn)
	resume(co, current, ...)
	return co
end
function task.defer(fn, ...)
	local co = toThread(fn)
	schedule(0, current, co, ...)
	return co
end
function task.delay(seconds, fn, ...)
	local co = toThread(fn)
	schedule(seconds or 0, current, co, ...)
	return co
end
function task.wait(seconds)
	local co = coroutine.running()
	local began = clock
	schedule(math.max(seconds or 0, 1 / 60), current, co)
	coroutine.yield()
	return clock - began
end
function task.cancel(co)
	cancelled[co] = true
end
Mock.task = task

local function runDue()
	while true do
		local best: number? = nil
		for i, item in queue do
			if item.at <= clock and (not best or item.at < queue[best].at or (item.at == queue[best].at and item.order < queue[best].order)) then
				best = i
			end
		end
		if not best then
			return
		end
		local item = table.remove(queue, best) :: any
		if not cancelled[item.co] and coroutine.status(item.co) == "suspended" then
			resume(item.co, item.vm, table.unpack(item.args, 1, item.args.n))
		end
	end
end

-- Signals ----------------------------------------------------------------------------

local function newSignal(name: string)
	local signal = { __signal = true, name = name, connections = {} :: any }
	function signal:Connect(fn)
		assert(type(fn) == "function", `{name}:Connect needs a function`)
		local connection = { fn = fn, vm = current, Connected = true }
		function connection:Disconnect()
			connection.Connected = false
			local at = table.find(signal.connections, connection)
			if at then
				table.remove(signal.connections, at)
			end
		end
		table.insert(signal.connections, connection)
		if signal.onConnect then
			signal.onConnect(connection)
		end
		return connection
	end
	function signal:Once(fn)
		local connection
		connection = signal:Connect(function(...)
			connection:Disconnect()
			fn(...)
		end)
		return connection
	end
	function signal:Wait()
		local co = coroutine.running()
		local vm = current
		local connection
		connection = signal:Connect(function(...)
			connection:Disconnect()
			schedule(0, vm, co, ...)
		end)
		return coroutine.yield()
	end
	function signal:fire(...)
		for _, connection in table.clone(signal.connections) do
			resume(coroutine.create(connection.fn), connection.vm, ...)
		end
	end
	return signal
end

-- Instances ---------------------------------------------------------------------------

local EVENTS = {
	"AttributeChanged",
	"TeleportInitFailed",
	"PlayerAdded",
	"PlayerRemoving",
	"CharacterAdded",
	"ChildAdded",
	"ChildRemoved",
	"Died",
	"Heartbeat",
	"PreSimulation",
	"RenderStepped",
	"PreRender",
	"InputBegan",
	"InputEnded",
	"Activated",
	"MouseEnter",
	"SelectionGained",
	"SelectionLost",
	"MouseLeave",
	"OnServerEvent",
	"OnClientEvent",
	"Touched",
	"DescendantAdded",
	"JumpRequest",
	"Triggered",
	"PromptShown",
	"PromptHidden",
	"PromptTriggered",
	"PromptButtonHoldBegan",
	"PromptButtonHoldEnded",
	"InputChanged",
	"LastInputTypeChanged",
	"FocusLost",
	"Focused",
	"Ended",
	"DescendantRemoving",
}
local CONTAINERS = { Workspace = true }
local isMock: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local tags: { [string]: { list: { any }, added: any, removed: any } } = {}
local methods: { [string]: { [string]: (any, ...any) -> ...any } } = {}
Mock.methods = methods

local propertyCache: { [string]: any } = {}
local function property(class: string, name: string): any
	local key = class .. "." .. name
	if propertyCache[key] == nil then
		local found: any = false
		local at: string? = class
		while at do
			local info = db:GetClass(at)
			if not info then
				break
			end
			if info.Properties[name] then
				found = info.Properties[name]
				break
			end
			at = info.Superclass
		end
		propertyCache[key] = found
	end
	return propertyCache[key]
end

local defaultCache: { [string]: any } = {}
local function default(class: string, name: string): any
	local key = class .. "." .. name
	if defaultCache[key] == nil then
		local info = db:GetClass(class)
		local value = info and info.DefaultProperties[name]
		defaultCache[key] = if value == nil then "__none" else value
	end
	return if defaultCache[key] == "__none" then nil else defaultCache[key]
end

local function isA(class: string, wanted: string): boolean
	local at: string? = class
	while at do
		if at == wanted then
			return true
		end
		local info = db:GetClass(at)
		at = info and info.Superclass
	end
	return false
end

local function mockTypeof(value: any): string
	if isMock[value] then
		return "Instance"
	end
	return typeof(value)
end

local NUMBERS = { Float32 = true, Float64 = true, Int32 = true, Int64 = true }
local function check(class: string, name: string, info: any, value: any)
	local expected = tostring(info.Datatype)
	local got = mockTypeof(value)
	local fine
	if string.sub(expected, 1, 5) == "Enum." then
		fine = got == "EnumItem" and tostring(value):find(string.sub(expected, 6) .. ".", 1, true) ~= nil
		if got == "string" or got == "number" then
			fine = false
		end
	elseif NUMBERS[expected] then
		fine = got == "number" and value == value
	elseif expected == "Bool" then
		fine = got == "boolean"
	elseif expected == "String" or expected == "ContentId" or expected == "Content" then
		fine = got == "string"
	elseif expected == "Ref" then
		fine = got == "Instance" or value == nil
	elseif expected == "OptionalCFrame" then
		fine = got == "CFrame" or value == nil
	else
		fine = got == expected
	end
	if not fine then
		error(`{class}.{name} expects {expected}, got {got} ({tostring(value)})`, 3)
	end
end

local meta = {}
local rawNew

local function data(self): any
	return isMock[self]
end

local function changed(self, name: string, value: any)
	local signals = data(self).propertySignals
	if signals[name] then
		signals[name]:fire(value)
	end
end

local function untag(self)
	for tag in data(self).tags do
		local entry = tags[tag]
		local at = entry and table.find(entry.list, self)
		if at then
			table.remove(entry.list, at)
			entry.removed:fire(self)
		end
	end
end

local function inGame(self): boolean
	local at = self
	while at do
		if at == Mock.game then
			return true
		end
		at = data(at).parent
	end
	return false
end

local function everyone(self, fn)
	fn(self)
	for _, child in data(self).children do
		everyone(child, fn)
	end
end

local function setParent(self, parent)
	local d = data(self)
	if d.destroyed and parent then
		error(`The Parent property of {d.name} is locked (it was destroyed)`, 3)
	end
	if d.parent == parent then
		return
	end
	local was = inGame(self)
	if d.parent then
		local siblings = data(d.parent).children
		table.remove(siblings, table.find(siblings, self) :: number)
	end
	d.parent = parent
	if parent then
		table.insert(data(parent).children, self)
	end
	local now = inGame(self)
	if was ~= now then
		everyone(self, function(item)
			if now then
				for tag in data(item).tags do
					table.insert(tags[tag].list, item)
					tags[tag].added:fire(item)
				end
			else
				untag(item)
			end
		end)
	end
	if parent and data(parent).signals.ChildAdded then
		data(parent).signals.ChildAdded:fire(self)
	end
	local above = parent
	while above do
		if data(above).signals.DescendantAdded then
			everyone(self, function(item)
				data(above).signals.DescendantAdded:fire(item)
			end)
		end
		above = data(above).parent
	end
end

local FRAME_CLASSES = { Position = true, CFrame = true }

function meta.__index(self, key: string): any
	local d = data(self)
	if key == "Name" then
		return d.name
	elseif key == "ClassName" then
		return d.class
	elseif key == "Parent" then
		return d.parent
	end
	local at: string? = d.class
	while at do
		if methods[at] and methods[at][key] then
			return methods[at][key]
		end
		local info = db:GetClass(at)
		at = info and info.Superclass
	end
	if table.find(EVENTS, key) then
		if not d.signals[key] then
			d.signals[key] = newSignal(`{d.name}.{key}`)
			if Mock.onSignal then
				Mock.onSignal(self, key, d.signals[key])
			end
		end
		return d.signals[key]
	end
	if key == "AbsolutePosition" or key == "AbsoluteSize" then
		assert(d.parent and d.parent.ClassName == "ScreenGui", "The mock only knows the absolute place of a top-level frame")
		local view = Mock.game.Workspace.CurrentCamera.ViewportSize
		local x, y, w, h = Layout.top(self, view.X, view.Y)
		return if key == "AbsoluteSize" then roblox.Vector2.new(w, h) else roblox.Vector2.new(x, y)
	end
	if d.class == "DataModel" and d.props[key] ~= nil then
		return d.props[key]
	end
	local info = d.class ~= "DataModel" and property(d.class, key)
	if info then
		if key == "Position" and isA(d.class, "BasePart") then
			return (d.props.CFrame or roblox.CFrame.new()).Position
		end
		local value = d.props[key]
		if value == nil then
			value = default(d.class, key)
		end
		if value == nil then
			if key == "CFrame" then
				value = roblox.CFrame.new()
			elseif NUMBERS[tostring(info.Datatype)] then
				value = 0
			elseif tostring(info.Datatype) == "Vector3" then
				value = roblox.Vector3.zero
			elseif tostring(info.Datatype) == "Bool" then
				value = false
			end
		end
		return value
	end
	for _, child in d.children do
		if data(child).name == key then
			return child
		end
	end
	if Mock.special and Mock.special[d.class] and Mock.special[d.class][key] then
		return Mock.special[d.class][key](self)
	end
	error(`{key} is not a valid member of {d.class} "{d.name}"`, 2)
end

local WRITABLE_ANYWAY = { OnServerInvoke = true, ProcessReceipt = true, AssemblyLinearVelocity = true, Position = true, CurrentCamera = true, Sit = true, AssemblyAngularVelocity = true }

function meta.__newindex(self, key: string, value: any)
	local d = data(self)
	if key == "Name" then
		assert(type(value) == "string", "Name must be a string")
		d.name = value
		return
	elseif key == "Parent" then
		assert(value == nil or isMock[value], "Parent must be an Instance")
		setParent(self, value)
		return
	elseif key == "OnServerInvoke" or key == "ProcessReceipt" then
		d.props[key] = { fn = value, vm = current }
		return
	end
	local info = property(d.class, key)
	if not info then
		error(`{key} is not a valid member of {d.class} "{d.name}"`, 2)
	end
	if not WRITABLE_ANYWAY[key] and table.find(info.Tags, "ReadOnly") then
		error(`{d.class}.{key} is read-only`, 2)
	end
	check(d.class, key, info, value)
	if key == "Sit" and value == false and d.props.SeatPart then
		Mock.stand(self)
	end
	if key == "Position" and isA(d.class, "BasePart") then
		d.props.CFrame = (d.props.CFrame or roblox.CFrame.new()).Rotation + value
	else
		d.props[key] = value
	end
	changed(self, key, value)
end

meta.__tostring = function(self)
	return data(self).name
end

function rawNew(class: string): any
	local info = db:GetClass(class)
	assert(info, `Unknown class {class}`)
	local self = setmetatable({}, meta)
	isMock[self] = {
		class = class,
		name = class,
		parent = nil,
		children = {},
		props = {},
		attributes = {},
		attributeSignals = {},
		propertySignals = {},
		signals = {},
		tags = {},
		destroyed = false,
	}
	return self
end
Mock.new = rawNew

local Instance = {
	new = function(class: string, parent: any?)
		local info = db:GetClass(class)
		assert(info and not table.find(info.Tags, "NotCreatable"), `Can't create a {class}`)
		local self = rawNew(class)
		if parent then
			self.Parent = parent
		end
		return self
	end,
}

local function find(self, name: string, recursive: boolean?)
	for _, child in data(self).children do
		if data(child).name == name then
			return child
		end
		if recursive then
			local deeper = find(child, name, true)
			if deeper then
				return deeper
			end
		end
	end
	return nil
end

local ATTRIBUTE_TYPES = { string = true, number = true, boolean = true, Vector3 = true, Vector2 = true, CFrame = true, Color3 = true, UDim = true, UDim2 = true, ["nil"] = true }

methods.Instance = {
	Clone = function(self)
		local function copy(item)
			local d = data(item)
			local twin = rawNew(d.class)
			local t = data(twin)
			t.name, t.props, t.mesh = d.name, table.clone(d.props), d.mesh
			for key, value in d.attributes or {} do
				twin:SetAttribute(key, value)
			end
			for tag in d.tags do
				Mock.game.CollectionService:AddTag(twin, tag)
			end
			for _, child in d.children do
				copy(child).Parent = twin
			end
			return twin
		end
		return copy(self)
	end,
	IsA = function(self, class)
		return isA(data(self).class, class)
	end,
	FindFirstChild = find,
	FindFirstChildWhichIsA = function(self, class, deep)
		for _, child in if deep then self:GetDescendants() else self:GetChildren() do
			if child:IsA(class) then
				return child
			end
		end
		return nil
	end,
	FindFirstChildOfClass = function(self, class)
		for _, child in data(self).children do
			if data(child).class == class then
				return child
			end
		end
		return nil
	end,
	WaitForChild = function(self, name, timeout)
		local began = clock
		while true do
			local child = find(self, name)
			if child then
				return child
			end
			if timeout and clock - began > timeout then
				return nil
			end
			if clock - began > 30 then
				error(`Infinite yield waiting for {name} in {data(self).name}`)
			end
			task.wait()
		end
	end,
	GetChildren = function(self)
		return table.clone(data(self).children)
	end,
	GetDescendants = function(self)
		local list = {}
		local function walk(item)
			for _, child in data(item).children do
				table.insert(list, child)
				walk(child)
			end
		end
		walk(self)
		return list
	end,
	IsDescendantOf = function(self, other)
		local at = data(self).parent
		while at do
			if at == other then
				return true
			end
			at = data(at).parent
		end
		return false
	end,
	ClearAllChildren = function(self)
		for _, child in table.clone(data(self).children) do
			child:Destroy()
		end
	end,
	Destroy = function(self)
		if data(self).name == "SeatWeld" and data(self).parent then
			Mock.stand(data(self).parent.Occupant)
		elseif data(self).class == "Humanoid" and data(self).props.SeatPart then
			Mock.stand(self)
		end
		for _, child in table.clone(data(self).children) do
			child:Destroy()
		end
		setParent(self, nil)
		data(self).destroyed = true
		for _, signal in data(self).signals do
			signal.connections = {}
		end
	end,
	GetAttribute = function(self, name)
		return data(self).attributes[name]
	end,
	SetAttribute = function(self, name, value)
		assert(string.match(name, "^[%w_]+$"), `Bad attribute name {name}`)
		assert(ATTRIBUTE_TYPES[mockTypeof(value)], `Attribute {name} can't hold a {mockTypeof(value)}`)
		if data(self).attributes[name] ~= value then
			data(self).attributes[name] = value
			if data(self).attributeSignals[name] then
				data(self).attributeSignals[name]:fire()
			end
			if data(self).signals.AttributeChanged then
				data(self).signals.AttributeChanged:fire(name)
			end
		end
	end,
	GetAttributeChangedSignal = function(self, name)
		local signals = data(self).attributeSignals
		signals[name] = signals[name] or newSignal(name)
		return signals[name]
	end,
	GetPropertyChangedSignal = function(self, name)
		assert(property(data(self).class, name), `{name} is not a property of {data(self).class}`)
		local signals = data(self).propertySignals
		signals[name] = signals[name] or newSignal(name)
		return signals[name]
	end,
}
methods.Model = {
	GetPivot = function(self)
		local primary = data(self).props.PrimaryPart
		if primary then
			return primary.CFrame
		end
		if data(self).props.WorldPivot then
			return data(self).props.WorldPivot
		end
		for _, child in self:GetDescendants() do
			if child:IsA("BasePart") then
				return child.CFrame
			end
		end
		return roblox.CFrame.new()
	end,
	PivotTo = function(self, to)
		assert(typeof(to) == "CFrame", "PivotTo needs a CFrame")
		local from = self:GetPivot()
		for _, child in self:GetDescendants() do
			if child:IsA("BasePart") then
				child.CFrame = to * from:Inverse() * child.CFrame
			end
		end
		if not data(self).props.PrimaryPart then
			data(self).props.WorldPivot = to
		end
	end,
	GetScale = function(self)
		return data(self).scale or 1
	end,
	ScaleTo = function(self, scale)
		assert(type(scale) == "number" and scale > 0)
		local by, pivot = scale / (data(self).scale or 1), self:GetPivot()
		for _, child in self:GetDescendants() do
			if child:IsA("BasePart") then
				local own = pivot:ToObjectSpace(child.CFrame)
				child.Size *= by
				child.CFrame = pivot * (roblox.CFrame.new(own.Position * by) * own.Rotation)
			end
		end
		data(self).scale = scale
	end,
}
-- What a ray finds is up to the test: the bots' world decides. Nothing, unless it says so.
Mock.surface = nil :: ((origin: any, reach: any, water: boolean) -> (any, any, any))?
methods.Workspace = {
	Raycast = function(_, origin, reach, params)
		assert(typeof(origin) == "Vector3" and typeof(reach) == "Vector3" and origin == origin and reach.Magnitude < 15000, "Bad ray")
		assert(params == nil or params.isRay, "Raycast needs RaycastParams")
		assert(params == nil or Mock.groups[params.CollisionGroup], "No such collision group")
		if Mock.surface then
			local at, normal, material = Mock.surface(origin, reach, params == nil or not params.IgnoreWater)
			if at then
				return { Position = at, Normal = normal, Material = material, Distance = (at - origin).Magnitude, Instance = Mock.game.Workspace.Terrain }
			end
		end
		return nil
	end,
	GetServerTimeNow = function()
		return EPOCH + clock
	end,
	BulkMoveTo = function(_, parts, frames, _mode)
		assert(#parts == #frames, "BulkMoveTo lists differ in length")
		for i, part in parts do
			assert(typeof(frames[i]) == "CFrame", "BulkMoveTo needs CFrames")
			data(part).props.CFrame = frames[i]
		end
	end,
}
methods.Camera = {
	WorldToScreenPoint = function(self, at)
		local p = self.CFrame:PointToObjectSpace(at)
		local depth = -p.Z
		local f = (self.ViewportSize.Y / 2) / math.tan(math.rad(35))
		return roblox.Vector3.new(self.ViewportSize.X / 2 + p.X / math.max(math.abs(depth), 0.1) * f, self.ViewportSize.Y / 2 - p.Y / math.max(math.abs(depth), 0.1) * f, depth)
	end,
}
-- Seats. A seated character is welded on, so it goes where the seat goes.
function Mock.stand(humanoid: any)
	local seat = humanoid and data(humanoid).props.SeatPart
	if seat then
		data(humanoid).props.SeatPart = nil
		data(humanoid).props.Sit = false
		data(seat).props.Occupant = nil
		if data(seat).class == "VehicleSeat" then
			data(seat).props.ThrottleFloat, data(seat).props.SteerFloat = 0, 0
		end
		local weld = find(seat, "SeatWeld")
		if weld then
			setParent(weld, nil)
		end
		changed(seat, "Occupant", nil)
	end
end
local function sit(seat, humanoid)
	assert(isMock[humanoid] and data(humanoid).class == "Humanoid", "Sit needs a Humanoid")
	if data(seat).props.Occupant then
		return
	end
	Mock.stand(humanoid)
	local weld = rawNew("Weld")
	weld.Name = "SeatWeld"
	weld.Parent = seat
	data(humanoid).props.SeatPart = seat
	data(humanoid).props.Sit = true
	data(seat).props.Occupant = humanoid
	changed(seat, "Occupant", humanoid)
end
methods.Seat = { Sit = sit }
methods.VehicleSeat = { Sit = sit }
methods.BasePart = {
	SetNetworkOwner = function(self, player)
		assert(not self.Anchored, "Network Ownership API cannot be called on Anchored parts")
		data(self).owner = player
	end,
}
methods.PhysicsService = {
	RegisterCollisionGroup = function(_, name)
		Mock.groups[name] = true
	end,
	CollisionGroupSetCollidable = function(_, a, b, on)
		assert(Mock.groups[a] and Mock.groups[b], "No such collision group")
		assert(type(on) == "boolean")
	end,
}
Mock.groups = { Default = true } :: { [string]: boolean }
Mock.keys = {} :: { [any]: boolean } -- held down, for whoever asks
methods.UserInputService = {
	IsKeyDown = function(_, key)
		assert(typeof(key) == "EnumItem")
		return Mock.keys[key] == true and Mock.keysOf == current.player
	end,
	IsGamepadButtonDown = function(_, pad, key)
		assert(typeof(pad) == "EnumItem" and typeof(key) == "EnumItem")
		return false
	end,
	GetMouseDelta = function()
		return roblox.Vector2.new(0, 0)
	end,
	GetLastInputType = function()
		return roblox.Enum.UserInputType[Mock.hands]
	end,
}
Mock.hands = "Keyboard" -- what the player last touched
Mock.preferred = "KeyboardAndMouse" -- or Touch, or Gamepad
methods.GuiService = {
	-- Roblox picks the first button it can find in there.
	Select = function(self, parent)
		for _, item in parent:GetDescendants() do
			if item.ClassName == "TextButton" and item.Visible then
				self.SelectedObject = item
				return
			end
		end
	end,
}
methods.Humanoid = {
	GetState = function()
		return roblox.Enum.HumanoidStateType.Running
	end,
	ChangeState = function(_, state)
		assert(typeof(state) == "EnumItem")
	end,
}
methods.ParticleEmitter = {
	Emit = function(_, count)
		assert(type(count) == "number")
	end,
}
methods.Sound = {
	Play = function(self)
		assert(data(self).props.SoundId, "Playing a sound with no SoundId")
		data(self).props.Playing = true
		table.insert(Mock.heard, { name = self.Name, id = data(self).props.SoundId, player = current.player, at = clock })
	end,
	Stop = function(self)
		data(self).props.Playing = false
	end,
}
Mock.heard = {} :: { any }

-- Remotes -------------------------------------------------------------------------------

-- Copies a value the way Roblox sends it, and refuses what Roblox would mangle.
local function send(value: any, where: string): any
	local kind = mockTypeof(value)
	if kind == "table" then
		assert(getmetatable(value) == nil, `{where}: table with a metatable`)
		local copy = {}
		local count, strings = 0, 0
		for key, item in value do
			count += 1
			if type(key) == "string" then
				strings += 1
			else
				assert(type(key) == "number", `{where}: a {mockTypeof(key)} used as a table key is lost over a remote`)
			end
			copy[key] = send(item, where)
		end
		assert(strings == 0 or strings == count, `{where}: mixed table`)
		assert(strings > 0 or count == #value, `{where}: list with holes`)
		return copy
	end
	assert(kind ~= "function" and kind ~= "thread", `{where}: can't send a {kind}`)
	return value
end

local function sendAll(where: string, ...)
	local args = table.pack(...)
	for i = 1, args.n do
		args[i] = send(args[i], where)
	end
	return args
end

Mock.traffic = {} :: { [string]: number }

local function remoteMethods(limit: number?)
	return {
		FireServer = function(self, ...)
			local args = sendAll(self.Name, ...)
			local player = current.player
			task.defer(function()
				self.OnServerEvent:fire(player, table.unpack(args, 1, args.n))
			end)
		end,
		FireAllClients = function(self, ...)
			for _, player in table.clone(Mock.players) do
				self:FireClient(player, ...)
			end
		end,
		FireClient = function(self, player, ...)
			assert(isMock[player] and player.ClassName == "Player", `{self.Name}:FireClient needs a player`)
			Mock.traffic[self.Name] = (Mock.traffic[self.Name] or 0) + 1
			local args = sendAll(self.Name, ...)
			if limit and typeof(args[1]) == "buffer" then
				assert(buffer.len(args[1]) <= limit, `{self.Name}: {buffer.len(args[1])} bytes is too big for an unreliable message`)
			end
			local d = data(self)
			d.pending = d.pending or {}
			task.defer(function()
				local heard = false
				for _, connection in table.clone(self.OnClientEvent.connections) do
					if connection.vm.player == player then
						heard = true
						resume(coroutine.create(connection.fn), connection.vm, table.unpack(args, 1, args.n))
					end
				end
				if not heard and not limit then
					table.insert(d.pending, { player = player, args = args })
				end
			end)
		end,
	}
end
methods.RemoteEvent = remoteMethods(nil)
methods.UnreliableRemoteEvent = remoteMethods(900)
methods.RemoteFunction = {
	InvokeServer = function(self, ...)
		local args = sendAll(self.Name, ...)
		local handler = data(self).props.OnServerInvoke
		assert(handler, `Nothing handles {self.Name}`)
		local player = current.player
		local co, vm = coroutine.running(), current
		schedule(
			0.05,
			handler.vm,
			coroutine.create(function()
				local result = table.pack(pcall(handler.fn, player, table.unpack(args, 1, args.n)))
				if not result[1] then
					table.insert(Mock.errors, `[server] {self.Name}: {result[2]}`)
				end
				schedule(0.05, vm, co, send(result[2], self.Name))
			end)
		)
		return coroutine.yield()
	end,
}

Mock.onSignal = function(self, key, signal)
	if key == "OnClientEvent" then
		-- Deliver anything that arrived before the client was listening, as Roblox does.
		signal.onConnect = function(connection)
			local pending = data(self).pending or {}
			for i = #pending, 1, -1 do
				if pending[i].player == connection.vm.player then
					local item = table.remove(pending, i) :: any
					schedule(0, connection.vm, coroutine.create(connection.fn), table.unpack(item.args, 1, item.args.n))
				end
			end
		end
	end
end

-- Services --------------------------------------------------------------------------------

Mock.store = {} :: { [string]: string }
Mock.storeFailures = 0
Mock.storeWrites = 0
Mock.studio = false
Mock.prompts = {}
Mock.kicks = {}
Mock.analytics = {}

local function storable(value: any, path: string)
	if type(value) == "table" then
		local strings, numbers = 0, 0
		for key, item in value do
			if type(key) == "string" then
				strings += 1
			else
				numbers += 1
			end
			storable(item, `{path}.{tostring(key)}`)
		end
		assert(strings == 0 or numbers == 0, `DataStore: mixed keys at {path}`)
		assert(numbers == #value, `DataStore: list with holes at {path}`)
	else
		assert(type(value) ~= "userdata" and type(value) ~= "function", `DataStore: can't save {typeof(value)} at {path}`)
		assert(value == value and value ~= math.huge, `DataStore: bad number at {path}`)
	end
end

-- Set by a test to stop the server dead: nothing in flight ever finishes.
Mock.crashed = false
local function maybeFail()
	if Mock.crashed then
		coroutine.yield()
	end
	task.wait(0.05)
	if Mock.storeFailures > 0 then
		Mock.storeFailures -= 1
		error("502: API Services rejected request", 0)
	end
end

methods.DataStoreService = {
	GetOrderedDataStore = function(_, name)
		return {
			SetAsync = function(_, key, value)
				maybeFail()
				assert(type(key) == "string" and type(value) == "number" and value % 1 == 0 and value >= 0, "OrderedDataStore holds whole numbers")
				Mock.store[name .. key] = tostring(value)
			end,
			GetSortedAsync = function(_, up, size)
				maybeFail()
				local rows = {}
				for path, value in Mock.store do
					if string.sub(path, 1, #name) == name then
						table.insert(rows, { key = string.sub(path, #name + 1), value = tonumber(value) })
					end
				end
				table.sort(rows, function(a, b)
					return if up then a.value < b.value else a.value > b.value
				end)
				return {
					GetCurrentPage = function()
						return table.move(rows, 1, math.min(#rows, size), 1, {})
					end,
				}
			end,
		}
	end,
	GetDataStore = function(_, name)
		return {
			GetAsync = function(_, key)
				maybeFail()
				return if Mock.store[name .. key] then serde.decode("json", Mock.store[name .. key]) else nil
			end,
			UpdateAsync = function(_, key, change)
				maybeFail()
				local old = if Mock.store[name .. key] then serde.decode("json", Mock.store[name .. key]) else nil
				local new, ids = change(old)
				if new ~= nil then
					assert(type(ids) == "table", "UpdateAsync should return the user ids too")
					storable(new, key)
					Mock.store[name .. key] = serde.encode("json", new)
					Mock.storeWrites += 1
				end
				if Mock.afterWrite then
					Mock.afterWrite(name, key)
				end
				if Mock.crashed then
					coroutine.yield()
				end
				return new
			end,
			RemoveAsync = function(_, key)
				maybeFail()
				Mock.store[name .. key] = nil
			end,
		}
	end,
}
Mock.afterWrite = nil :: ((string, string) -> ())?

-- Shared between servers, like the saves: survives Mock.boot unless wiped.
Mock.memory = {} :: { [string]: { value: any, ends: number } }
methods.MemoryStoreService = {
	GetSortedMap = function(_, name)
		return {
			SetAsync = function(_, key, value, seconds)
				task.wait(0.05)
				storable(value, key)
				Mock.memory[`{name}/{key}`] = { value = value, ends = clock + seconds }
			end,
			GetRangeAsync = function(_, _direction, count)
				task.wait(0.05)
				assert(count <= 200)
				local list = {}
				for path, entry in Mock.memory do
					if entry.ends > clock and string.sub(path, 1, #name + 1) == `{name}/` then
						table.insert(list, { key = string.sub(path, #name + 2), value = entry.value })
					end
				end
				table.sort(list, function(a, b)
					return a.key < b.key
				end)
				return list
			end,
		}
	end,
}
Mock.trips = {}
Mock.teleportFails = false
methods.TeleportService = {
	TeleportAsync = function(_, place, players, options)
		assert(type(place) == "number" and #players > 0)
		task.wait(0.2)
		if Mock.teleportFails then
			error("HTTP 500", 0)
		end
		for _, player in players do
			table.insert(Mock.trips, { player = player, reserved = options.ReservedServerId, data = data(options).teleportData })
		end
	end,
}
methods.TeleportOptions = {
	SetTeleportData = function(self, value)
		storable(value, "TeleportData")
		data(self).teleportData = value
	end,
}
methods.HttpService = {
	GenerateGUID = function()
		Mock.guid = (Mock.guid or 0) + 1
		return `guid-{Mock.guid}`
	end,
	JSONEncode = function(_, value)
		return serde.encode("json", value)
	end,
	JSONDecode = function(_, text)
		return serde.decode("json", text)
	end,
}
methods.CollectionService = {
	AddTag = function(_, item, tag)
		tags[tag] = tags[tag] or { list = {}, added = newSignal(tag), removed = newSignal(tag) }
		if not data(item).tags[tag] then
			data(item).tags[tag] = true
			if inGame(item) then
				table.insert(tags[tag].list, item)
				tags[tag].added:fire(item)
			end
		end
	end,
	RemoveTag = function(_, item, tag)
		data(item).tags[tag] = nil
		local entry = tags[tag]
		local at = entry and table.find(entry.list, item)
		if at then
			table.remove(entry.list, at)
		end
	end,
	GetTags = function(_, item)
		local list = {}
		for tag in data(item).tags do
			table.insert(list, tag)
		end
		return list
	end,
	GetTagged = function(_, tag)
		return if tags[tag] then table.clone(tags[tag].list) else {}
	end,
	GetInstanceAddedSignal = function(_, tag)
		tags[tag] = tags[tag] or { list = {}, added = newSignal(tag), removed = newSignal(tag) }
		return tags[tag].added
	end,
	GetInstanceRemovedSignal = function(_, tag)
		tags[tag] = tags[tag] or { list = {}, added = newSignal(tag), removed = newSignal(tag) }
		return tags[tag].removed
	end,
}
methods.TweenService = {
	Create = function(_, target, info, goal)
		assert(info.Time, "Create needs a TweenInfo")
		for key, value in goal do
			local found = property(data(target).class, key)
			assert(found, `Can't tween {data(target).class}.{key}`)
			check(data(target).class, key, found, value)
		end
		return {
			Play = function()
				-- A newer tween of the same property takes over from an older one.
				local owners = data(target).tweens or {}
				data(target).tweens = owners
				local mine = {}
				for key in goal do
					owners[key] = mine
				end
				task.delay(info.Time, function()
					if not data(target).destroyed then
						for key, value in goal do
							if owners[key] == mine then
								target[key] = value
							end
						end
					end
				end)
			end,
		}
	end,
}
methods.Debris = {
	AddItem = function(_, item, seconds)
		task.delay(seconds, function()
			item:Destroy()
		end)
	end,
}
methods.RunService = {
	IsServer = function()
		return current.player == nil
	end,
	IsStudio = function()
		return Mock.studio
	end,
	BindToRenderStep = function(_, _name, priority, fn)
		table.insert(Mock.renderSteps, { fn = fn, vm = current, priority = priority })
		table.sort(Mock.renderSteps, function(a, b)
			return a.priority < b.priority
		end)
	end,
}
Mock.renderSteps = {}
Mock.pitch = 0 -- how far up or down the player is looking
Mock.products = {} :: { any } -- what the Creator Dashboard would list, two to a page
methods.MarketplaceService = {
	GetDeveloperProductsAsync = function()
		task.wait(0.1)
		local at = 1
		local pages: any = { IsFinished = #Mock.products <= 2 }
		function pages:GetCurrentPage()
			return { Mock.products[at], Mock.products[at + 1] }
		end
		function pages:AdvanceToNextPageAsync()
			assert(not pages.IsFinished, "No more pages")
			task.wait(0.1)
			at += 2
			pages.IsFinished = at + 1 >= #Mock.products
		end
		return pages
	end,
	PromptProductPurchase = function(_, player, id)
		table.insert(Mock.prompts, { player = player, id = id })
	end,
	GetProductInfoAsync = function(_, id, kind)
		assert(typeof(kind) == "EnumItem")
		task.wait(0.1)
		return { PriceInRobux = id }
	end,
}

-- Meshes made by scripts, and terrain. Both only remember what they were told, so tests can
-- check it and the previews can draw it.
Mock.meshes = true -- false: as if the game's "Allow Mesh / Image APIs" switch were off
local Content = {
	fromObject = function(object)
		return { __type = "Content", Object = object }
	end,
}
local function meshList(name: string)
	return function(self, value, extra)
		local d = data(self)
		d[name] = d[name] or {}
		assert(typeof(value) == (if name == "colors" then "Color3" else "Vector3"), `EditableMesh {name} got {typeof(value)}`)
		if name ~= "colors" then
			assert(value.X == value.X and value.Y == value.Y and value.Z == value.Z, `NaN in mesh {name}`)
		else
			assert(type(extra) == "number", "AddColor needs an alpha")
		end
		table.insert(d[name], value)
		return #d[name]
	end
end
local function faceSetter(field: string, list: string)
	return function(self, face, ids)
		local d = data(self)
		assert(#ids == 3)
		for _, id in ids do
			assert(d[list][id], `No such {list} id`)
		end
		d.faces[face][field] = ids
	end
end
methods.EditableMesh = {
	Destroy = function() end,
	AddVertex = meshList("points"),
	AddNormal = meshList("normals"),
	AddColor = meshList("colors"),
	AddTriangle = function(self, a, b, c)
		local d = data(self)
		d.faces = d.faces or {}
		assert(d.points[a] and d.points[b] and d.points[c] and a ~= b and b ~= c and a ~= c, "Bad triangle")
		table.insert(d.faces, { points = { a, b, c } })
		assert(#d.points <= 60000 and #d.faces <= 20000, "EditableMesh is full")
		return #d.faces
	end,
	SetFaceNormals = faceSetter("normals", "normals"),
	SetFaceColors = faceSetter("colors", "colors"),
}
methods.AssetService = {
	CreateEditableMesh = function()
		assert(Mock.meshes, "EditableMesh is not allowed in this game")
		return rawNew("EditableMesh")
	end,
	CreateDataModelContentAsync = function(_, content)
		return roblox.Enum.CreateContentResult and roblox.Enum.CreateContentResult.Success, { __type = "Content", Object = content.Object, opaque = true }
	end,
	CreateMeshPartAsync = function(_, content, _options)
		task.wait()
		local part = rawNew("MeshPart")
		data(part).mesh = data(content.Object)
		return part
	end,
}
Mock.Content = Content

-- Terrain: a sparse grid of voxels, keyed by column then height.
Mock.voxels = {} :: { [number]: { [number]: { any } } }
local AIR = nil
local function column(x: number, z: number): any
	local key = (x + 4096) * 16384 + z + 4096
	local list = Mock.voxels[key]
	if not list then
		list = {}
		Mock.voxels[key] = list
	end
	return list
end
local function gridded(v: any): boolean
	return v.X % 4 == 0 and v.Y % 4 == 0 and v.Z % 4 == 0
end
methods.Terrain = {
	SetMaterialColor = function(_, material, color)
		assert(typeof(material) == "EnumItem" and typeof(color) == "Color3")
	end,
	WriteVoxels = function(_, region, resolution, materials, fills)
		AIR = AIR or roblox.Enum.Material.Air
		assert(resolution == 4, "resolution must be 4")
		local size, low = region.Size, region.CFrame.Position - region.Size / 2
		assert(gridded(low) and gridded(size), "Region is not on the voxel grid")
		local nx, ny, nz = size.X / 4, size.Y / 4, size.Z / 4
		assert(nx * ny * nz <= 4194304, "Region is too large")
		assert(#materials == nx and #fills == nx, "Wrong size along x")
		local x0, y0, z0 = low.X / 4, low.Y / 4, low.Z / 4
		for i = 1, nx do
			assert(#materials[i] == ny and #fills[i] == ny, "Wrong size along y")
			for j = 1, ny do
				local row, fill = materials[i][j], fills[i][j]
				assert(#row == nz and #fill == nz, "Wrong size along z")
				for k = 1, nz do
					if row[k] ~= AIR or fill[k] > 0 then
						assert(fill[k] >= 0 and fill[k] <= 1, "Occupancy must be 0 to 1")
						column(x0 + i - 1, z0 + k - 1)[y0 + j - 1] = { row[k], fill[k] }
					else
						local list = Mock.voxels[(x0 + i - 1 + 4096) * 16384 + z0 + k - 1 + 4096]
						if list then
							list[y0 + j - 1] = nil
						end
					end
				end
			end
		end
	end,
	ReadVoxels = function(_, region, resolution)
		AIR = AIR or roblox.Enum.Material.Air
		assert(resolution == 4, "resolution must be 4")
		local size, low = region.Size, region.CFrame.Position - region.Size / 2
		assert(gridded(low) and gridded(size), "Region is not on the voxel grid")
		local nx, ny, nz = size.X / 4, size.Y / 4, size.Z / 4
		local x0, y0, z0 = low.X / 4, low.Y / 4, low.Z / 4
		local materials, fills = table.create(nx), table.create(nx)
		for i = 1, nx do
			local mx, ox = table.create(ny), table.create(ny)
			for j = 1, ny do
				mx[j], ox[j] = table.create(nz, AIR), table.create(nz, 0)
			end
			for k = 1, nz do
				local list = Mock.voxels[(x0 + i - 1 + 4096) * 16384 + z0 + k - 1 + 4096]
				if list then
					for j = 1, ny do
						local v = list[y0 + j - 1]
						if v then
							mx[j][k], ox[j][k] = v[1], v[2]
						end
					end
				end
			end
			materials[i], fills[i] = mx, ox
		end
		return materials, fills
	end,
	FillBlock = function(_, cf, size, material)
		-- Good enough for upright boxes, which are all the game uses.
		local p = cf.Position
		if material == roblox.Enum.Material.Water then
			table.insert(Mock.sea, { p, size })
			return
		end
		for x = math.floor((p.X - size.X / 2) / 4 + 0.5), math.floor((p.X + size.X / 2) / 4 + 0.5) - 1 do
			for z = math.floor((p.Z - size.Z / 2) / 4 + 0.5), math.floor((p.Z + size.Z / 2) / 4 + 0.5) - 1 do
				local list = if material == roblox.Enum.Material.Air then Mock.voxels[(x + 4096) * 16384 + z + 4096] else column(x, z)
				if list then
					for y = math.floor((p.Y - size.Y / 2) / 4 + 0.5), math.floor((p.Y + size.Y / 2) / 4 + 0.5) - 1 do
						list[y] = if material == roblox.Enum.Material.Air then nil else { material, 1 }
					end
				end
			end
		end
	end,
	FillBall = function(_, center, radius, material)
		for x = math.floor((center.X - radius) / 4), math.floor((center.X + radius) / 4) do
			for z = math.floor((center.Z - radius) / 4), math.floor((center.Z + radius) / 4) do
				for y = math.floor((center.Y - radius) / 4), math.floor((center.Y + radius) / 4) do
					local d = (roblox.Vector3.new(x * 4 + 2, y * 4 + 2, z * 4 + 2) - center).Magnitude
					local fill = math.clamp((radius - d) / 4 + 0.5, 0, 1)
					local list = column(x, z)
					if fill > (if list[y] then list[y][2] else 0) then
						list[y] = { material, fill }
					end
				end
			end
		end
	end,
}
Mock.sea = {}
Mock.land = false

methods.StarterGui = { SetCoreGuiEnabled = function() end }
methods.SocialService = {
	CanSendGameInviteAsync = function()
		return false
	end,
	PromptGameInvite = function() end,
}
local function analytics(kind: string)
	return function(_, player, ...)
		assert(isMock[player], "Analytics needs a player")
		table.insert(Mock.analytics, { kind, ... })
	end
end
methods.AnalyticsService = {
	LogOnboardingFunnelStepEvent = analytics("onboarding"),
	LogCustomEvent = analytics("custom"),
	LogEconomyEvent = analytics("economy"),
}
methods.Players = {
	GetNameFromUserIdAsync = function(_, id)
		task.wait(0.05)
		return `user{id}`
	end,
	GetPlayerFromCharacter = function(_, character)
		for _, player in Mock.players do
			if player.Character == character then
				return player
			end
		end
		return nil
	end,
	GetPlayers = function()
		return table.clone(Mock.players)
	end,
	GetPlayerByUserId = function(_, id)
		for _, player in Mock.players do
			if player.UserId == id then
				return player
			end
		end
		return nil
	end,
}
methods.Player = {
	GetJoinData = function(self)
		return { TeleportData = data(self).joinData }
	end,
	LoadCharacterAsync = function(self)
		if self.Character then
			self.Character:Destroy()
		end
		task.wait(0.1)
		local character = Instance.new("Model")
		character.Name = self.Name
		for name, look in
			{
				HumanoidRootPart = { 2, 2, 1, 0, 0 },
				Torso = { 2, 2, 1, 0, 0 },
				Head = { 1.2, 1.2, 1.2, 0, 1.6 },
				LeftLeg = { 0.9, 2, 0.9, -0.5, -2 },
				RightLeg = { 0.9, 2, 0.9, 0.5, -2 },
				LeftArm = { 0.9, 2, 0.9, -1.5, 0 },
				RightArm = { 0.9, 2, 0.9, 1.5, 0 },
			}
		do
			local part = Instance.new("Part")
			part.Name = name
			part.Size = roblox.Vector3.new(look[1], look[2], look[3])
			part.CFrame = roblox.CFrame.new(look[4], look[5], 0)
			part.Color = if string.find(name, "Leg") then roblox.Color3.fromRGB(70, 80, 160) elseif name == "Torso" then roblox.Color3.fromRGB(255, 140, 90) else roblox.Color3.fromRGB(240, 200, 160)
			part.Transparency = if name == "HumanoidRootPart" then 1 else 0
			part.Parent = character
		end
		character.PrimaryPart = character.HumanoidRootPart
		Instance.new("Humanoid", character)
		character.Humanoid.Health = 100
		character.Parent = Mock.game.Workspace
		data(self).props.Character = character
		self.CharacterAdded:fire(character)
	end,
	RequestStreamAroundAsync = function(_, at)
		assert(typeof(at) == "Vector3")
		task.wait(0.1)
	end,
	IsFriendsWithAsync = function(self, id)
		task.wait(0.1)
		return Mock.friends[`{self.UserId}-{id}`] == true or Mock.friends[`{id}-{self.UserId}`] == true
	end,
	Kick = function(self, why)
		table.insert(Mock.kicks, { player = self, why = why })
		Mock.leave(self)
	end,
}
-- The size of the window.
function Mock.view(w: number, h: number)
	local camera = Mock.game.Workspace.CurrentCamera
	data(camera).props.ViewportSize = roblox.Vector2.new(w, h)
	changed(camera, "ViewportSize", data(camera).props.ViewportSize)
end
Mock.friends = {}
Mock.players = {}
Mock.special = {
	Players = {
		LocalPlayer = function()
			return current.player
		end,
	},
}
propertyCache["UserInputService.PreferredInput"] = false
-- LocalPlayer is a real property, so intercept it before the database answers.
-- Newer than the class list these tests read.
Mock.special.UserInputService = {
	PreferredInput = function()
		return roblox.Enum.PreferredInput and roblox.Enum.PreferredInput[Mock.preferred] or { Name = Mock.preferred }
	end,
}
propertyCache["Players.LocalPlayer"] = false
propertyCache["Players.MaxPlayers"] = false
Mock.special.Players.MaxPlayers = function()
	return Mock.maxPlayers or 12
end
propertyCache["Player.Character"] = { Datatype = "Ref", Tags = {} }
propertyCache["RemoteFunction.OnServerInvoke"] = { Datatype = "Ref", Tags = {} }

-- The DataModel ----------------------------------------------------------------------------

local function environment(vm: any): any
	local env: any = {
		game = Mock.game,
		workspace = Mock.game.Workspace,
		task = task,
		Instance = Instance,
		typeof = mockTypeof,
		warn = function(...)
			local bits = {}
			for _, bit in { ... } do
				table.insert(bits, tostring(bit))
			end
			table.insert(Mock.warnings, `[{vm.name}] {table.concat(bits, " ")}`)
		end,
		print = print,
		os = setmetatable({
			clock = function()
				return clock
			end,
			time = function()
				return math.floor(EPOCH + clock)
			end,
		}, { __index = os }),
		TweenInfo = {
			new = function(seconds, style, direction)
				assert(type(seconds) == "number")
				assert(style == nil or typeof(style) == "EnumItem")
				assert(direction == nil or typeof(direction) == "EnumItem")
				return { Time = seconds }
			end,
		},
		RaycastParams = {
			new = function()
				return setmetatable({ isRay = true }, {
					__index = function(_, key)
						return ({ IgnoreWater = false, RespectCanCollide = false, CollisionGroup = "Default" } :: any)[key]
					end,
					__newindex = function(self, key, value)
						assert(table.find({ "IgnoreWater", "RespectCanCollide", "CollisionGroup", "FilterDescendantsInstances", "FilterType" }, key), `RaycastParams has no {key}`)
						rawset(self, key, value)
					end,
				})
			end,
		},
		Random = Mock.Random,
		Content = Mock.Content,
	}
	for _, name in
		{
			"Region3",
			"PhysicalProperties",
			"Vector3",
			"Vector2",
			"CFrame",
			"Color3",
			"UDim",
			"UDim2",
			"NumberRange",
			"NumberSequence",
			"NumberSequenceKeypoint",
			"ColorSequence",
			"ColorSequenceKeypoint",
			"Enum",
		}
	do
		env[name] = (roblox :: any)[name]
	end
	env.require = function(module)
		assert(isMock[module] and module.ClassName == "ModuleScript", `require needs a ModuleScript, got {tostring(module)}`)
		if vm.cache[module] == nil then
			vm.cache[module] = "loading"
			local own = table.clone(env)
			own.script = module
			local fn = luau.load(data(module).source, { debugName = data(module).path, environment = own, injectGlobals = true, codegenEnabled = true })
			vm.cache[module] = fn()
		end
		assert(vm.cache[module] ~= "loading", `Circular require of {module.Name}`)
		return vm.cache[module]
	end
	vm.env = env
	return env
end

-- Deterministic, unlike Roblox's, but with the same interface.
Mock.Random = {
	new = function(seed: number?)
		local state = bit32.bxor((seed or math.random(1, 2 ^ 30)) % 4294967296, 0x9E3779B9)
		local function nextFloat(): number
			state = (state + 0x6D2B79F5) % 4294967296
			local t = state
			t = bit32.bxor(t, bit32.rshift(t, 15))
			t = (t % 65536 * 40503 + bit32.lshift(bit32.rshift(t, 16) * 40503 % 65536, 16)) % 4294967296
			t = bit32.bxor(t, bit32.rshift(t, 13))
			t = (t % 65536 * 60493 + bit32.lshift(bit32.rshift(t, 16) * 60493 % 65536, 16)) % 4294967296
			t = bit32.bxor(t, bit32.rshift(t, 16))
			return t / 4294967296
		end
		local random = {}
		function random:NextNumber(low, high)
			return if low then low + nextFloat() * (high - low) else nextFloat()
		end
		function random:NextInteger(low, high)
			assert(low <= high, `NextInteger({low}, {high}) is empty`)
			return low + math.floor(nextFloat() * (high - low + 1))
		end
		function random:NextUnitVector()
			local z, a = nextFloat() * 2 - 1, nextFloat() * 2 * math.pi
			local r = math.sqrt(1 - z * z)
			return roblox.Vector3.new(r * math.cos(a), r * math.sin(a), z)
		end
		return random
	end,
}

local function load(path: string, name: string, parent: any)
	local folder = rawNew("Folder")
	folder.Name = name
	for _, entry in fs.readDir(path) do
		local full = `{path}/{entry}`
		if fs.isDir(full) then
			load(full, entry, folder)
		else
			local class = "ModuleScript"
			local short = string.gsub(entry, "%.luau$", "")
			if string.match(short, "%.server$") then
				class, short = "Script", string.gsub(short, "%.server$", "")
			elseif string.match(short, "%.client$") then
				class, short = "LocalScript", string.gsub(short, "%.client$", "")
			end
			local script = rawNew(class)
			script.Name = short
			data(script).source = fs.readFile(full)
			data(script).path = full
			script.Parent = folder
		end
	end
	folder.Parent = parent
	return folder
end

-- Starts a fresh server. Saves survive, as they would, unless `wipe` is set.
function Mock.boot(root: string, wipe: boolean?)
	table.clear(queue)
	table.clear(tags)
	table.clear(Mock.renderSteps)
	table.clear(Mock.players)
	for _, list in { Mock.errors, Mock.warnings, Mock.prompts, Mock.kicks, Mock.analytics, Mock.trips } :: { any } do
		table.clear(list)
	end
	Mock.groups, Mock.keys, Mock.surface = { Default = true }, {}, nil
	Mock.hands = "Keyboard"
	Mock.storeFailures = 0
	Mock.afterWrite = nil
	Mock.crashed = false
	Mock.teleportFails = false
	if wipe ~= false then
		table.clear(Mock.store)
		table.clear(Mock.memory)
	end
	Mock.game = rawNew("DataModel")
	Mock.game.Name = "Game"
	data(Mock.game).props.PlaceId = 1
	data(Mock.game).props.PrivateServerId = Mock.reserved or ""
	data(Mock.game).props.PrivateServerOwnerId = 0
	methods.DataModel = {
		GetService = function(_, name)
			local service = find(Mock.game, name)
			assert(service, `The mock has no {name}`)
			return service
		end,
		BindToClose = function(_, fn)
			Mock.onClose = { fn = fn, vm = current }
		end,
	}
	for _, name in
		{
			"Workspace",
			"Players",
			"Lighting",
			"ReplicatedStorage",
			"ServerScriptService",
			"StarterPlayer",
			"RunService",
			"HttpService",
			"DataStoreService",
			"CollectionService",
			"TweenService",
			"Debris",
			"MarketplaceService",
			"AnalyticsService",
			"SoundService",
			"StarterGui",
			"UserInputService",
			"GuiService",
			"PhysicsService",
			"SocialService",
			"MemoryStoreService",
			"TeleportService",
			"AssetService",
			"ProximityPromptService",
			"ContextActionService",
			"VoiceChatService",
			"TextChatService",
			"ContentProvider",
		}
	do
		local service = rawNew(name)
		data(service).parent = Mock.game
		table.insert(data(Mock.game).children, service)
	end
	local camera = rawNew("Camera")
	camera.Parent = Mock.game.Workspace
	local terrain = rawNew("Terrain")
	terrain.Parent = Mock.game.Workspace
	data(Mock.game.Workspace).props.Terrain = terrain
	-- Writing the whole landscape takes a while, so only the test about it does.
	Mock.game.Workspace:SetAttribute("SkipLand", not Mock.land)
	Mock.voxels, Mock.sea = {}, {}
	data(camera).props.ViewportSize = roblox.Vector2.new(1280, 720)
	Mock.game.Workspace.CurrentCamera = camera
	load(`{root}/src/shared`, "Shared", Mock.game.ReplicatedStorage)
	load(`{root}/src/server`, "Server", Mock.game.ServerScriptService)
	load(`{root}/src/client`, "Client", Mock.game.StarterPlayer)

	Mock.server = { name = "server", player = nil, cache = {}, errors = {} }
	local env = environment(Mock.server)
	env.script = Mock.game.ServerScriptService.Server.Main
	local main = luau.load(data(env.script).source, { debugName = data(env.script).path, environment = env, codegenEnabled = true })
	resume(coroutine.create(main), Mock.server)
end

-- Runs a module inside a VM, so tests can reach the game's own code.
function Mock.module(vm: any, path: string): any
	local at = Mock.game
	for _, name in string.split(path, "/") do
		at = find(at, name)
		assert(at, `No {name} in {path}`)
	end
	local result
	resume(
		coroutine.create(function()
			result = vm.env.require(at)
		end),
		vm
	)
	return result
end

function Mock.as(vm: any, fn: () -> ...any)
	resume(coroutine.create(fn), vm)
end

function Mock.join(id: number, name: string, withClient: boolean?, joinData: any?): any
	local player = rawNew("Player")
	player.Name = name
	data(player).props.UserId = id
	data(player).props.DisplayName = name
	data(player).joinData = joinData
	propertyCache["Player.UserId"] = { Datatype = "Int64", Tags = {} }
	local gui = rawNew("PlayerGui")
	gui.Parent = player
	player.Parent = Mock.game.Players
	table.insert(Mock.players, player)
	local vm = { name = name, player = player, cache = {}, errors = {} }
	if withClient ~= false then
		local env = environment(vm)
		env.script = Mock.game.StarterPlayer.Client.Main
		local main = luau.load(data(env.script).source, { debugName = data(env.script).path, environment = env, codegenEnabled = true })
		resume(coroutine.create(main), vm)
	end
	Mock.game.Players.PlayerAdded:fire(player)
	return vm
end

function Mock.leave(player: any)
	local at = table.find(Mock.players, player)
	if at then
		Mock.game.Players.PlayerRemoving:fire(player)
		table.remove(Mock.players, at)
		player.Parent = nil
		for i = #Mock.renderSteps, 1, -1 do
			if Mock.renderSteps[i].vm.player == player then
				table.remove(Mock.renderSteps, i)
			end
		end
	end
end

function Mock.close()
	local hook = Mock.onClose
	resume(coroutine.create(hook.fn), hook.vm)
end

-- Advances time. `each` runs once per frame, before anything else.
function Mock.run(seconds: number, each: ((number) -> ())?, rate: number?)
	local dt = 1 / (rate or 30)
	local stop = clock + seconds
	while clock < stop do
		clock += dt
		if each then
			each(dt)
		end
		runDue()
		local steps = table.clone(Mock.renderSteps)
		for _, step in steps do
			if step.priority < 200 then
				resume(coroutine.create(step.fn), step.vm, dt)
			end
		end
		-- Roblox's own camera, in first person.
		local camera = Mock.game.Workspace.CurrentCamera
		local seen = steps[1] and steps[1].vm.player
		local head = seen and seen.Character and find(seen.Character, "HumanoidRootPart")
		if head and camera.CameraType == roblox.Enum.CameraType.Custom then
			camera.CFrame = head.CFrame * roblox.CFrame.new(0, 2, 0) * roblox.CFrame.Angles(Mock.pitch, 0, 0)
		end
		for _, step in steps do
			if step.priority >= 200 then
				resume(coroutine.create(step.fn), step.vm, dt)
			end
		end
		Mock.game.RunService.PreRender:fire(dt)
		Mock.game.RunService.PreSimulation:fire(dt)
		Mock.game.RunService.Heartbeat:fire(dt)
	end
end

-- What os.clock() says in there.
function Mock.clock(): number
	return clock
end
function Mock.now(): number
	return EPOCH + clock
end

function Mock.skip(seconds: number)
	clock += seconds
end

Mock.data = data
return Mock
