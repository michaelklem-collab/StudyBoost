-- A small stand-in for the Roblox engine: instance tree with properties checked against the
-- reflection database, signals, remotes, a simulated clock and scheduler, raycasts against
-- the generated world, and velocity integration. Enough to boot and play the real scripts.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local task_ = require("@lune/task")
local db = roblox.getReflectionDatabase()
local Vector3, CFrame, Vector2, Color3 = roblox.Vector3, roblox.CFrame, roblox.Vector2, roblox.Color3
local UDim2, UDim = roblox.UDim2, roblox.UDim
local E = { errors = {}, warnings = {}, now = 0, epoch = os.time(), counts = {}, sent = {}, terrain = 0, realStart = os.clock() }

-- names newer than the bundled reflection database, checked by hand against the current docs
local NEWER = { ForcePublicServer = "TeleportOptions", ReservedServerId = "TeleportOptions", ProcessReceipt = "MarketplaceService", ImageContent = "ImageLabel", LocalTransparencyModifier = "BasePart" }
local ENUM_NEW = {}

-- file reads yield to Lune's own scheduler, so every source is loaded up front
local sources = {}
local function preload(dir)
	for _, n in fs.readDir(dir) do
		local p = dir .. "/" .. n
		if fs.isDir(p) then
			preload(p)
		elseif string.sub(n, -5) == ".luau" then
			sources[string.sub(p, 1, -6)] = fs.readFile(p)
		end
	end
end
preload("src")

-- enums --------------------------------------------------------------------------------
local fakeEnum = {}
local Enum = setmetatable({}, {
	__index = function(self, k)
		local ok, e = pcall(function()
			return roblox.Enum[k]
		end)
		if ok and e and k ~= "PlayerActions" then
			-- items must be the same object every time or they cannot be table keys
			local c = setmetatable({}, { __index = function(t, n)
				local item = e[n]
				rawset(t, n, item)
				return item
			end })
			rawset(self, k, c)
			return c
		end
		if not fakeEnum[k] then
			ENUM_NEW[k] = true
			fakeEnum[k] = setmetatable({}, { __index = function(t, n)
				local item = { Name = n, EnumType = k, Value = 0 }
				rawset(t, n, item)
				return item
			end })
		end
		return fakeEnum[k]
	end,
})

-- scheduler ------------------------------------------------------------------------------
local queue = {}
local function fail(co, err)
	local msg = tostring(err)
	local tb = debug.traceback(co)
	E.errors[msg] = (E.errors[msg] or 0) + 1
	if E.errors[msg] == 1 then
		print("ERROR " .. msg .. "\n" .. tb)
	end
end
local function resume(co, ...)
	local r = table.pack(coroutine.resume(co, ...))
	if not r[1] then
		fail(co, r[2])
	end
	return co
end
local function spawn(f, ...)
	return resume(if type(f) == "thread" then f else coroutine.create(f), ...)
end
local task = {}
function task.spawn(f, ...)
	return spawn(f, ...)
end
function task.defer(f, ...)
	table.insert(queue, { t = E.now, co = if type(f) == "thread" then f else coroutine.create(f), args = table.pack(...) })
end
function task.delay(s, f, ...)
	table.insert(queue, { t = E.now + (s or 0), co = if type(f) == "thread" then f else coroutine.create(f), args = table.pack(...) })
end
function task.wait(s)
	local t0 = E.now
	table.insert(queue, { t = E.now + math.max(s or 0, 1e-3), co = coroutine.running(), args = table.pack(), wait = t0 })
	return coroutine.yield()
end
function task.cancel(co)
	for i = #queue, 1, -1 do
		if queue[i].co == co then
			table.remove(queue, i)
		end
	end
end
local function pump()
	local due = {}
	for i = #queue, 1, -1 do
		if queue[i].t <= E.now then
			table.insert(due, table.remove(queue, i))
		end
	end
	table.sort(due, function(a, b)
		return a.t < b.t
	end)
	for _, q in due do
		if q.wait then
			resume(q.co, E.now - q.wait)
		else
			resume(q.co, table.unpack(q.args, 1, q.args.n))
		end
	end
end

-- signals ----------------------------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
local function signal()
	return setmetatable({ h = {}, w = {} }, Signal)
end
function Signal:Connect(f)
	assert(type(f) == "function", "Connect needs a function")
	local c = { f = f, Connected = true }
	local s = self
	function c.Disconnect()
		c.Connected = false
		local i = table.find(s.h, c)
		if i then
			table.remove(s.h, i)
		end
	end
	table.insert(self.h, c)
	return c
end
function Signal:Once(f)
	local c
	c = self:Connect(function(...)
		c.Disconnect()
		f(...)
	end)
	return c
end
function Signal:Wait()
	table.insert(self.w, coroutine.running())
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, c in table.clone(self.h) do
		if c.Connected then
			spawn(c.f, ...)
		end
	end
	local w = self.w
	self.w = {}
	for _, co in w do
		resume(co, ...)
	end
end

-- instances -----------------------------------------------------------------------------------
local MT = {}
local methods = {}
local classInfo = {}
local tags = {} -- tag -> {set, added, removed}
local function info(class)
	local c = classInfo[class]
	if not c then
		local d = db:FindClass(class)
		assert(d, "unknown class " .. class)
		c = { props = {}, defaults = {}, ancestors = {} }
		local k = d
		while k do
			c.ancestors[k.Name] = true
			for n, p in k.Properties do
				c.props[n] = p
			end
			for n, v in k.DefaultProperties do
				if c.defaults[n] == nil then
					c.defaults[n] = v
				end
			end
			k = if k.Superclass then db:FindClass(k.Superclass) else nil
		end
		classInfo[class] = c
	end
	return c
end
local SIGNALS = {}
for s in string.gmatch("TeleportInitFailed PromptGamePassPurchaseFinished Changed Destroying Activated InputBegan InputChanged InputEnded MouseEnter MouseLeave OnServerEvent OnClientEvent PlayerAdded PlayerRemoving CharacterAdded Died PreSimulation PreRender Heartbeat PostSimulation Stepped RenderStepped TouchMoved TouchStarted TouchEnded WindowFocusReleased Ended Touched ChildAdded ChildRemoved DescendantAdded AncestryChanged AttributeChanged", "%S+") do
	SIGNALS[s] = true
end
E.all = 0
local function new(class, name)
	local ci = info(class)
	local o = { _c = class, _i = ci, _p = { Name = name or class }, _ch = {}, _at = {}, _s = {}, _ps = {}, _as = {}, _tags = {}, _id = E.all }
	E.all += 1
	E.counts[class] = (E.counts[class] or 0) + 1
	return setmetatable(o, MT)
end
E.new = new

local function under(o, anc)
	while o do
		if o == anc then
			return true
		end
		o = rawget(o, "_par")
	end
	return false
end
local game = nil
local grid = {}
local dynamic = {}
local CELL = 160
local function isPart(o)
	return o._i.ancestors.BasePart == true
end
local function unindex(o)
	local cells = rawget(o, "_cells")
	if cells then
		for _, k in cells do
			grid[k][o] = nil
		end
		o._cells = nil
	end
	dynamic[o] = nil
end
local function index(o)
	unindex(o)
	if not isPart(o) or o._c == "Terrain" or not under(o, E.workspace) then
		return
	end
	if o.Anchored == false then
		local owner = rawget(o, "_par")
		if not (owner and isPart(owner)) then -- pieces welded under a part only follow it
			dynamic[o] = true
		end
		return
	end
	if o.CanQuery == false then
		return
	end
	local p, r = o.CFrame.Position, o.Size.Magnitude / 2
	local cells = {}
	for x = math.floor((p.X - r) / CELL), math.floor((p.X + r) / CELL) do
		for z = math.floor((p.Z - r) / CELL), math.floor((p.Z + r) / CELL) do
			local k = x * 4096 + z
			grid[k] = grid[k] or {}
			grid[k][o] = true
			table.insert(cells, k)
		end
	end
	o._cells = cells
end

local function tagState(t)
	tags[t] = tags[t] or { set = {}, added = signal(), removed = signal() }
	return tags[t]
end
local function walk(o, f)
	f(o)
	for _, c in table.clone(o._ch) do
		walk(c, f)
	end
end
local function setParent(o, p)
	local old = rawget(o, "_par")
	if old == p then
		return
	end
	assert(not rawget(o, "_dead") or p == nil, "The Parent property of " .. o._p.Name .. " is locked (destroyed)")
	local was = under(o, game)
	if old then
		local i = table.find(old._ch, o)
		if i then
			old._ch[i] = old._ch[#old._ch]
			old._ch[#old._ch] = nil
		end
	end
	o._par = p
	if p then
		table.insert(p._ch, o)
	end
	local is = under(o, game)
	walk(o, function(q)
		if isPart(q) then
			index(q)
		end
		if was ~= is then
			for t in q._tags do
				local s = tagState(t)
				if is then
					s.set[q] = true
					s.added:Fire(q)
				else
					s.set[q] = nil
					s.removed:Fire(q)
				end
			end
		end
	end)
end

local function sameType(p, v): boolean
	local dt = p.Datatype
	local t = roblox and typeof(v)
	if type(v) == "table" and getmetatable(v) == MT then
		t = "Instance"
	end
	if v == nil then
		return true
	end
	if string.sub(dt, 1, 5) == "Enum." or string.find(dt, "^Enum") then
		return t == "EnumItem" or (type(v) == "table" and v.EnumType ~= nil)
	elseif dt == "Float32" or dt == "Float64" or dt == "Int32" or dt == "Int64" then
		return type(v) == "number" and v == v
	elseif dt == "Bool" then
		return type(v) == "boolean"
	elseif dt == "String" or dt == "ContentId" then
		return type(v) == "string" or type(v) == "number"
	elseif dt == "Vector3" or dt == "CFrame" or dt == "Color3" or dt == "UDim2" or dt == "UDim" or dt == "Vector2" or dt == "NumberRange" or dt == "NumberSequence" or dt == "ColorSequence" or dt == "BrickColor" or dt == "Font" then
		if t ~= dt then
			return false
		end
		if dt == "CFrame" then
			local q = v.Position
			return q.X == q.X and q.Y == q.Y and q.Z == q.Z and math.abs(q.X) < 1e7
		elseif dt == "Vector3" then
			return v.X == v.X and v.Y == v.Y and v.Z == v.Z
		end
		return true
	end
	return true
end

local TOUCH = require("@lune/process").env.TOUCH ~= nil -- a phone in landscape
local guiSize = if TOUCH then Vector2.new(896, 414) else Vector2.new(1600, 900)
E.guiSize = guiSize
local function absolute(o)
	-- enough layout to answer AbsoluteSize for unmanaged frames
	if o._c == "ScreenGui" then
		return guiSize, Vector2.zero
	end
	local par = rawget(o, "_par")
	if not par or not par._i.ancestors.GuiBase2d then
		return Vector2.zero, Vector2.zero
	end
	local ps, pp = absolute(par)
	local s, p, a = o.Size, o.Position, o.AnchorPoint
	local size = Vector2.new(ps.X * s.X.Scale + s.X.Offset, ps.Y * s.Y.Scale + s.Y.Offset)
	return size, pp + Vector2.new(ps.X * p.X.Scale + p.X.Offset - size.X * a.X, ps.Y * p.Y.Scale + p.Y.Offset - size.Y * a.Y)
end

MT.__index = function(o, k)
	local m = methods[k]
	if m then
		return m
	end
	if k == "Parent" then
		return rawget(o, "_par")
	elseif k == "ClassName" then
		return o._c
	end
	local v = o._p[k]
	if v ~= nil then
		return v
	end
	if SIGNALS[k] then
		o._s[k] = o._s[k] or signal()
		return o._s[k]
	end
	if k == "Position" and isPart(o) then
		return o.CFrame.Position
	elseif k == "AbsoluteSize" then
		return (absolute(o))
	elseif k == "AbsolutePosition" then
		return select(2, absolute(o))
	elseif k == "AssemblyMass" then
		return 480
	elseif k == "ViewportSize" then
		return guiSize
	elseif k == "FloorMaterial" then
		return rawget(o, "_floor") or Enum.Material.Grass
	elseif k == "MoveDirection" then
		return rawget(o, "_walk") or Vector3.zero
	elseif k == "UserId" then
		return 0
	end
	local d = o._i.defaults[k]
	if d ~= nil then
		return d
	end
	for _, c in o._ch do
		if c._p.Name == k then
			return c
		end
	end
	if o._i.props[k] then
		local dt = o._i.props[k].Datatype
		if dt == "CFrame" then
			return CFrame.identity
		elseif dt == "Vector3" then
			return Vector3.zero
		elseif dt == "Bool" then
			return false
		elseif dt == "Float32" or dt == "Int32" then
			return 0
		end
		return nil
	end
	if NEWER[k] and o._i.ancestors[NEWER[k]] then
		return if k == "LocalTransparencyModifier" then 0 else nil
	end
	error(string.format("%s is not a valid member of %s \"%s\"", tostring(k), o._c, o._p.Name), 2)
end
MT.__newindex = function(o, k, v)
	if string.sub(k, 1, 1) == "_" then
		rawset(o, k, v)
		return
	end
	if k == "Parent" then
		setParent(o, v)
		return
	end
	local p = o._i.props[k]
	if not p and not (NEWER[k] and o._i.ancestors[NEWER[k]]) then
		error(string.format("%s is not a valid property of %s", tostring(k), o._c), 2)
	end
	if p and not sameType(p, v) then
		error(string.format("bad value for %s.%s: expected %s, got %s (%s)", o._c, k, p.Datatype, typeof(v), tostring(v)), 2)
	end
	if p and (p.Scriptability == "Read" or p.Scriptability == "None") and k ~= "CurrentCamera" and k ~= "Occupant" then
		error(string.format("%s.%s cannot be written by scripts (%s)", o._c, k, p.Scriptability), 2)
	end
	if k == "Position" and isPart(o) then
		k, v = "CFrame", CFrame.new(v) * o.CFrame.Rotation
	end
	if E.writes then
		local w = o._c .. "." .. k
		E.writes[w] = (E.writes[w] or 0) + 1
	end
	o._p[k] = v
	if isPart(o) and (k == "CFrame" or k == "Anchored" or k == "CanQuery" or k == "Size") then
		if rawget(o, "_cells") or k ~= "CFrame" then
			index(o)
		end
		if k == "CFrame" then -- parts welded underneath follow
			for _, c in o._ch do
				local w = isPart(c) and c._ch[#c._ch]
				if w and w._c == "Weld" and w._p.Part0 == o then
					c._p.CFrame = v * w._p.C0
				end
			end
		end
	end
	local s = o._ps[k]
	if s then
		s:Fire()
	end
	if k == "Character" and v then
		o.CharacterAdded:Fire(v)
	elseif k == "Health" and v <= 0 and o._c == "Humanoid" and not rawget(o, "_died") then
		o._died = true
		o.Died:Fire()
	end
end
MT.__tostring = function(o)
	return o._p.Name
end

function methods:GetAttribute(k)
	return self._at[k]
end
function methods:SetAttribute(k, v)
	assert(type(k) == "string" and #k <= 100 and string.match(k, "^[%w_]+$"), "bad attribute name " .. tostring(k))
	local t = type(v)
	assert(v == nil or t == "string" or t == "number" or t == "boolean" or ({ Vector3 = 1, CFrame = 1, Color3 = 1, Vector2 = 1 })[typeof(v)], "attribute type " .. typeof(v))
	if self._at[k] ~= v then
		self._at[k] = v
		if self._as[k] then
			self._as[k]:Fire()
		end
		self.AttributeChanged:Fire(k)
	end
end
function methods:GetAttributeChangedSignal(k)
	self._as[k] = self._as[k] or signal()
	return self._as[k]
end
function methods:GetPropertyChangedSignal(k)
	self._ps[k] = self._ps[k] or signal()
	return self._ps[k]
end
function methods:GetChildren()
	return table.clone(self._ch)
end
function methods:ClearAllChildren()
	for _, c in self:GetChildren() do
		c:Destroy()
	end
end
function methods:GetDescendants()
	local out = {}
	for _, c in self._ch do
		walk(c, function(q)
			table.insert(out, q)
		end)
	end
	return out
end
function methods:IsA(c)
	assert(db:FindClass(c), "IsA unknown class " .. c)
	return self._i.ancestors[c] == true
end
function methods:IsDescendantOf(a)
	return self ~= a and under(self, a)
end
function methods:FindFirstChild(n)
	for _, c in self._ch do
		if c._p.Name == n then
			return c
		end
	end
	return nil
end
function methods:FindFirstChildOfClass(n)
	for _, c in self._ch do
		if c._c == n then
			return c
		end
	end
	return nil
end
function methods:FindFirstAncestorOfClass(n)
	local p = rawget(self, "_par")
	while p do
		if p._c == n then
			return p
		end
		p = rawget(p, "_par")
	end
	return nil
end
function methods:WaitForChild(n, t)
	local limit = E.now + (t or 60)
	while true do
		local c = self:FindFirstChild(n)
		if c then
			return c
		end
		if E.now > limit then
			if not t then
				error("WaitForChild timed out: " .. self._p.Name .. "." .. n)
			end
			return nil
		end
		task.wait(0.03)
	end
end
function methods:Clone()
	local map = {}
	local function copy(o)
		local n = new(o._c)
		map[o] = n
		for k, v in o._p do
			n._p[k] = v
		end
		n._at = table.clone(o._at)
		for t in o._tags do
			n._tags[t] = true
		end
		rawset(n, "_mesh", rawget(o, "_mesh"))
		rawset(n, "_maps", rawget(o, "_maps"))
		for _, c in o._ch do
			local q = copy(c)
			q._par = n
			table.insert(n._ch, q)
		end
		return n
	end
	local top = copy(self)
	for _, n in map do -- references inside the copied tree point at the copies
		for k, v in n._p do
			if type(v) == "table" and map[v] then
				n._p[k] = map[v]
			end
		end
	end
	return top
end
function methods:Destroy()
	if rawget(self, "_dead") then
		return
	end
	if self._s.Destroying then
		self._s.Destroying:Fire()
	end
	setParent(self, nil)
	walk(self, function(q)
		q._dead = true
		unindex(q)
	end)
end
function methods:AddTag(t)
	self._tags[t] = true
	if under(self, game) then
		tagState(t).set[self] = true
		tagState(t).added:Fire(self)
	end
end
function methods:PivotTo(cf)
	local root = self._p.PrimaryPart or self
	local delta = cf * root.CFrame:Inverse()
	for _, c in self._ch do -- a welded assembly moves as one
		if isPart(c) and c ~= root then
			c.CFrame = delta * c.CFrame
		end
	end
	root.CFrame = cf
end
function methods:SetNetworkOwner(p)
	assert(self.Anchored == false, "Network Ownership API cannot be called on Anchored parts")
	self._owner = p
end
function methods:CanSetNetworkOwnership()
	return self.Anchored == false and under(self, E.workspace)
end
function methods:Emit(n)
	assert(type(n) == "number")
end
function methods:Play()
	assert(self._c == "Sound")
	self._p.IsPlaying = true
end
function methods:Stop()
	self._p.IsPlaying = false
end
methods.Pause = methods.Stop
methods.Resume = methods.Play
function methods:TakeDamage(n)
	self.Health = math.max(0, self.Health - n)
end
function methods:ChangeState() end
function methods:Move(dir)
	assert(self._c == "Humanoid" and dir.X == dir.X, "Move")
	rawset(self, "_walk", if dir.Magnitude > 1 then dir.Unit else dir)
end
function methods:GetState()
	return Enum.HumanoidStateType.Running
end
-- services and singletons
function methods:GetService(n)
	local s = self:FindFirstChildOfClass(n)
	if not s then
		s = new(n)
		s._par = self
		table.insert(self._ch, s)
	end
	return s
end
function methods:GetServerTimeNow()
	return E.epoch + E.now
end
function methods:GetTagged(t)
	local out = {}
	for o in tagState(t).set do
		table.insert(out, o)
	end
	return out
end
function methods:GetInstanceAddedSignal(t)
	return tagState(t).added
end
function methods:GetInstanceRemovedSignal(t)
	return tagState(t).removed
end
-- a data store that behaves like the real one: values are copied, and it can fail or be slow
E.store, E.storeFails, E.storeWrites, E.closing = {}, false, 0, {}
local function deep(v)
	if type(v) ~= "table" then
		return v
	end
	local o = {}
	for k, x in v do
		o[k] = deep(x)
	end
	return o
end
function methods:GetDataStore(name)
	return { UpdateAsync = function(_, key, f)
		task.wait(0.05)
		assert(not E.storeFails, "data store is down")
		local v = f(deep(E.store[name .. "/" .. key]))
		if v ~= nil then
			E.storeWrites += 1
			E.store[name .. "/" .. key] = deep(v)
		end
		return v
	end }
end
-- ordered stores: whole numbers by key, read back from the top
E.boards = {}
function methods:GetOrderedDataStore(name)
	local s = E.boards[name] or {}
	E.boards[name] = s
	return {
		SetAsync = function(_, key, v)
			task.wait(0.05)
			assert(not E.storeFails, "data store is down")
			assert(type(key) == "string" and v % 1 == 0 and v >= 0, "bad value for an ordered store")
			s[key] = v
		end,
		GetSortedAsync = function(_, up, size)
			task.wait(0.05)
			assert(not E.storeFails, "data store is down")
			local list = {}
			for k, v in s do
				table.insert(list, { key = k, value = v })
			end
			table.sort(list, function(a, b)
				return if up then a.value < b.value else a.value > b.value
			end)
			while #list > size do
				table.remove(list)
			end
			return { GetCurrentPage = function()
				return list
			end }
		end,
	}
end
function methods:GetNameFromUserIdAsync(id)
	return "Player" .. id
end
-- memory stores: shared by all servers of the pretend game, with no expiry
E.memory = {}
local function memory(name)
	local s = E.memory[name] or {}
	E.memory[name] = s
	local function up()
		task.wait(0.05)
		assert(not E.storeFails, "memory store is down")
	end
	return {
		SetAsync = function(_, key, v, life, sort)
			up()
			assert(type(key) == "string" and life > 0, "bad key or lifetime")
			s[key] = { deep(v), sort }
			return true
		end,
		GetAsync = function(_, key)
			up()
			return s[key] and deep(s[key][1])
		end,
		RemoveAsync = function(_, key)
			up()
			s[key] = nil
		end,
		UpdateAsync = function(_, key, f)
			up()
			local v, sort = f(s[key] and deep(s[key][1]), s[key] and s[key][2])
			if v == nil then
				return nil
			end
			s[key] = { deep(v), sort }
			return deep(v)
		end,
		GetRangeAsync = function(_, _, count)
			up()
			local list = {}
			for k, e in s do
				if #list < count then
					table.insert(list, { key = k, value = deep(e[1]), sortKey = e[2] })
				end
			end
			return list
		end,
	}
end
function methods:GetSortedMap(name)
	return memory("sorted " .. name)
end
function methods:GetHashMap(name)
	return memory("hash " .. name)
end
local guid = 0
function methods:GenerateGUID()
	guid += 1
	return "guid-" .. guid
end
E.trips = {} -- every teleport: {place, players, options}
function methods:TeleportAsync(place, players, options)
	assert(not E.noTeleport, "teleporting is off")
	assert(#players > 0, "Players empty")
	table.insert(E.trips, { place = place, players = players, id = options and options.ReservedServerId, data = options and rawget(options, "data"), public = options and options.ForcePublicServer })
	return {}
end
function methods:SetTeleportData(d)
	rawset(self, "data", d)
end
function methods:GetJoinData()
	return { TeleportData = rawget(self, "arrived") }
end
E.prompts = {}
function methods:PromptProductPurchase(player, id)
	table.insert(E.prompts, { player = player, product = id })
end
function methods:PromptGamePassPurchase(player, id)
	table.insert(E.prompts, { player = player, pass = id })
end
E.passes = {}
function methods:UserOwnsGamePassAsync(user, pass)
	return E.passes[user .. "|" .. pass] == true
end
-- developer products of the pretend game: {id, name}. As on Roblox, the list also shows a
-- number that cannot be bought.
E.products = {}
function methods:GetProductInfoAsync(id)
	for _, p in E.products do
		if p.id == id then
			return { Name = p.name, PriceInRobux = 123, IsForSale = true }
		end
	end
	return { Name = "Somebody else's thing", PriceInRobux = 123 }
end
function methods:GetDeveloperProductsAsync()
	local at = 1
	local pages = { IsFinished = #E.products <= 4 }
	function pages:GetCurrentPage()
		local out = {}
		for i = at, math.min(at + 3, #E.products) do
			local p = E.products[i]
			table.insert(out, { Name = p.name, ProductId = p.id * 1000, DeveloperProductId = p.id })
		end
		return out
	end
	function pages:AdvanceToNextPageAsync()
		at += 4
		pages.IsFinished = at + 3 >= #E.products
	end
	return pages
end
function methods:GetPlayerByUserId(id)
	for _, p in self:GetPlayers() do
		if p.UserId == id then
			return p
		end
	end
	return nil
end
function methods:BindToClose(f)
	table.insert(E.closing, f)
end
function methods:CollisionGroupSetCollidable() end
function methods:RegisterCollisionGroup() end
function methods:AddItem(o, t)
	task.delay(t, function()
		o:Destroy()
	end)
end
function methods:GetPlayers()
	local out = {}
	for _, c in self._ch do
		if c._c == "Player" then
			table.insert(out, c)
		end
	end
	return out
end
function methods:GetPlayerFromCharacter(ch)
	for _, p in self:GetPlayers() do
		if p.Character == ch then
			return p
		end
	end
	return nil
end
function methods:IsStudio()
	return false
end
E.render = {}
function methods:BindToRenderStep(_, _, f)
	table.insert(E.render, f)
end
-- a bound action that sinks its input makes Roblox report the key as already processed
local SINKS = { CharacterForward = "W", CharacterBackward = "S", CharacterLeft = "A", CharacterRight = "D", CharacterJump = "Space" }
E.sunk = { RobloxCamera = {} }
for _, k in { "W", "A", "S", "D", "Space", "Left", "Right", "I", "O" } do -- the game must cope with every one of them being taken
	E.sunk.RobloxCamera[k] = function() end
end
function methods:BindActionAtPriority(name, fn, _, _, ...)
	local keys = {}
	for _, a in { ... } do
		local key = SINKS[tostring(a.Name)] or a.Name
		keys[key] = fn
	end
	E.sunk[name] = keys
end
function methods:BindAction(name, fn, touch, ...)
	self:BindActionAtPriority(name, fn, touch, 2000, ...)
end
function methods:UnbindAction(name)
	E.sunk[name] = nil
end
function methods:GetFocusedTextBox()
	return E.typing
end
function methods:RemoveDefaultLoadingScreen() end
function methods:SetCoreGuiEnabled() end
function methods:RequestStreamAroundAsync() end
function methods:LoadCharacterAsync()
	if self.Character then
		self.Character:Destroy()
	end
	local m = new("Model", self._p.Name)
	local prev
	for _, n in { "HumanoidRootPart", "UpperTorso", "Head", "RightHand", "LeftHand", "RightFoot", "LeftFoot", "LeftUpperLeg", "RightUpperLeg" } do
		local p = new("Part", n)
		p.Size = Vector3.new(2, 2, 1)
		p.CFrame = CFrame.new(0, if n == "Head" then 1.6 else 0, 0)
		setParent(p, m)
		if prev then
			local j = new("Motor6D", if n == "Head" then "Neck" else n)
			j.Part0, j.Part1 = prev, p
			setParent(j, p)
		else
			m.PrimaryPart = p
			prev = p
		end
	end
	local h = new("Humanoid")
	h.Health, h.MaxHealth = 100, 100
	setParent(h, m)
	setParent(m, E.workspace)
	self.Character = m
end
-- asset service
E.meshes, E.images, E.tRender, E.tSim = 0, 0, 0, 0
function methods:CreateEditableMesh()
	if E.noMesh then
		error("EditableMesh is not enabled for this experience")
	end
	local em = { attr = {}, faces = 0, dead = false }
	function em:BatchAdd(kind, list)
		assert(#list > 0, "BatchAdd with an empty list")
		if kind.Name == "Vertex" then
			for _, v in list do
				local x = if type(v) == "vector" then v.x else v.X
				assert(x == x and math.abs(x) < 60000, "vertex out of range")
			end
		end
		local ids = table.create(#list)
		for i = 1, #list do
			ids[i] = i
		end
		em[kind.Name] = list
		return ids
	end
	function em:BatchSetFaceAttributes(faces, t)
		assert(#faces == #t, "face attribute count mismatch")
	end
	function em:Destroy()
		em.dead = true
	end
	return em
end
function methods:CreateEditableImage(o)
	assert(o.Size.X <= 1024 and o.Size.Y <= 1024, "image too large")
	local im = { size = o.Size }
	function im:WritePixelsBuffer(_, size, b)
		assert(buffer.len(b) == size.X * size.Y * 4, "pixel buffer size")
		im.data = b
		E.images += 1
	end
	function im:Destroy() end
	return im
end
function methods:CreateDataModelContentAsync(c)
	return Enum.CreateContentResult.Success, c
end
function methods:CreateMeshPartAsync(c, _)
	local em = c.obj
	local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	for _, q in em.Vertex do
		local v = if type(q) == "vector" then q else { x = q.X, y = q.Y, z = q.Z }
		lo = Vector3.new(math.min(lo.X, v.x), math.min(lo.Y, v.y), math.min(lo.Z, v.z))
		hi = Vector3.new(math.max(hi.X, v.x), math.max(hi.Y, v.y), math.max(hi.Z, v.z))
	end
	E.meshes += 1
	local p = new("MeshPart")
	p._p.Size = hi - lo
	p._mesh = { em = em, center = (lo + hi) / 2 }
	return p
end
function methods:CreateSurfaceAppearanceAsync(t)
	local s = new("SurfaceAppearance")
	s._maps = t
	return s
end
-- workspace
function methods:BulkMoveTo(parts, cfs)
	assert(#parts == #cfs, "BulkMoveTo length mismatch " .. #parts .. " " .. #cfs)
	E.moved = (E.moved or 0) + #parts
	for i, p in parts do
		local cf = cfs[i]
		assert(typeof(cf) == "CFrame", "BulkMoveTo cframe is " .. typeof(cf))
		local q = cf.Position
		assert(q.X == q.X and q.Y == q.Y, "NaN CFrame for " .. p._p.Name)
		p._p.CFrame = cf
	end
end
local function slab(o, from, dir)
	local cf, half = o.CFrame, o.Size / 2
	local p, d = cf:PointToObjectSpace(from), cf:VectorToObjectSpace(dir)
	local t0, t1, ax, sg = 0, 1, nil, 1
	for _, a in { "X", "Y", "Z" } do
		local pp, dd, h = p[a], d[a], half[a]
		if math.abs(dd) < 1e-9 then
			if math.abs(pp) > h then
				return nil
			end
		else
			local a0, a1 = (-h - pp) / dd, (h - pp) / dd
			local s = -1
			if a0 > a1 then
				a0, a1, s = a1, a0, 1
			end
			if a0 > t0 then
				t0, ax, sg = a0, a, s
			end
			t1 = math.min(t1, a1)
			if t0 > t1 then
				return nil
			end
		end
	end
	if not ax then
		return nil
	end
	return t0, cf:VectorToWorldSpace(Vector3.new(if ax == "X" then sg else 0, if ax == "Y" then sg else 0, if ax == "Z" then sg else 0))
end
local function world()
	return E.world and E.world()
end
E.casts = 0
function methods:Raycast(from, dir, params)
	E.casts += 1
	assert(typeof(from) == "Vector3" and typeof(dir) == "Vector3", "Raycast arguments")
	assert(dir.X == dir.X and from.X == from.X, "NaN ray")
	local len = dir.Magnitude
	if len < 1e-6 then
		return nil
	end
	local best, hit, normal, mat = 1.0001, nil, nil, nil
	local skip = params and params.FilterDescendantsInstances or {}
	local function test(o)
		if o.CanQuery == false or (params and params.CollisionGroup == "Projectile" and (o.CollisionGroup == "Debris" or o.CollisionGroup == "Grenade")) then
			return
		end
		for _, s in skip do
			if under(o, s) then
				return
			end
		end
		local t, n = slab(o, from, dir)
		if t and t < best then
			best, hit, normal, mat = t, o, n, o.Material or Enum.Material.Plastic
		end
	end
	local seen = {}
	local n = math.ceil(len / (CELL / 2))
	for i = 0, n do
		local p = from + dir * (i / n)
		local c = grid[math.floor(p.X / CELL) * 4096 + math.floor(p.Z / CELL)]
		if c and not seen[c] then
			seen[c] = true
			for o in c do
				test(o)
			end
		end
	end
	for o in dynamic do
		test(o)
	end
	local w = world()
	if w and not w.voxel then
		local steps = math.clamp(math.ceil(len / 60), 1, 60)
		local function h(p)
			local g = (w:height(p.X, p.Z))
			if not (params and params.IgnoreWater) then
				g = math.max(g, w.sea)
			end
			return g
		end
		local prev = 0
		if from.Y >= h(from) - 0.05 then
			for i = 1, steps do
				local t = i / steps * math.min(best, 1)
				local p = from + dir * t
				if p.Y < h(p) then
					for _ = 1, 14 do
						local m = (prev + t) / 2
						local q = from + dir * m
						if q.Y < h(q) then
							t = m
						else
							prev = m
						end
					end
					local q = from + dir * t
					local g = h(q)
					best, hit = t, E.workspace.Terrain
					normal = Vector3.new(g - h(q + Vector3.new(2, 0, 0)), 2, g - h(q + Vector3.new(0, 0, 2))).Unit
					mat = if g <= w.sea then Enum.Material.Water else Enum.Material.Grass
					break
				end
				prev = t
			end
		end
	end
	if not hit then
		return nil
	end
	return { Instance = hit, Position = from + dir * best, Normal = normal, Material = mat, Distance = len * best }
end
function methods:GetPartBoundsInRadius(at, r, _)
	local out, seen = {}, {}
	for x = math.floor((at.X - r) / CELL), math.floor((at.X + r) / CELL) do
		for z = math.floor((at.Z - r) / CELL), math.floor((at.Z + r) / CELL) do
			for o in grid[x * 4096 + z] or {} do
				if not seen[o] and (o.CFrame.Position - at).Magnitude < r + o.Size.Magnitude / 2 then
					seen[o] = true
					table.insert(out, o)
				end
			end
		end
	end
	for o in dynamic do
		if (o.CFrame.Position - at).Magnitude < r + o.Size.Magnitude / 2 then
			table.insert(out, o)
		end
	end
	return out
end
-- oriented boxes, separating axes
local function boxes(a, sa, b, sb): boolean
	local d = b.Position - a.Position
	local A, B = { a.RightVector, a.UpVector, a.LookVector }, { b.RightVector, b.UpVector, b.LookVector }
	local ha, hb = { sa.X / 2, sa.Y / 2, sa.Z / 2 }, { sb.X / 2, sb.Y / 2, sb.Z / 2 }
	local axes = { A[1], A[2], A[3], B[1], B[2], B[3] }
	for i = 1, 3 do
		for j = 1, 3 do
			local c = A[i]:Cross(B[j])
			if c.Magnitude > 1e-3 then
				table.insert(axes, c.Unit)
			end
		end
	end
	for _, x in axes do
		local r = 0
		for i = 1, 3 do
			r += math.abs(A[i]:Dot(x)) * ha[i] + math.abs(B[i]:Dot(x)) * hb[i]
		end
		if math.abs(d:Dot(x)) > r then
			return false
		end
	end
	return true
end
function methods:GetPartBoundsInBox(cf, size, params)
	local out = {}
	for _, o in self:GetPartBoundsInRadius(cf.Position, size.Magnitude / 2) do
		local inside = false
		for _, f in params.FilterDescendantsInstances do
			inside = inside or under(o, f)
		end
		if inside and #out < params.MaxParts and boxes(cf, size, o.CFrame, o.Size) then
			table.insert(out, o)
		end
	end
	return out
end
function methods:Clear() end
function methods:FillBall() end
function methods:WriteVoxelChannels(_, res, ch)
	assert(res == 4 and ch.SolidMaterial and ch.SolidOccupancy)
	E.terrain += 1
end
function methods:WorldToViewportPoint(p)
	local cf, fov = self.CFrame, math.rad(self.FieldOfView)
	local l = cf:PointToObjectSpace(p)
	local z = -l.Z
	local f = guiSize.Y / 2 / math.tan(fov / 2)
	return Vector3.new(guiSize.X / 2 + l.X / z * f, guiSize.Y / 2 - l.Y / z * f, z), z > 0
end

-- remotes: serialised by hand so an Instance that the client cannot see is caught early ----------
local function crossable(v, depth)
	local t = typeof(v)
	if t == "table" and getmetatable(v) == MT then
		return
	end
	assert(t ~= "function" and t ~= "thread", "cannot send a " .. t)
	if t == "table" then
		assert(depth < 6, "nested too deep")
		local n = 0
		for k, q in v do
			n += 1
			crossable(q, depth + 1)
		end
		assert(#v == 0 or #v == n, "mixed table over a remote")
	end
end
local function size(v): number
	local t = typeof(v)
	if t == "buffer" then
		return buffer.len(v)
	elseif t == "string" then
		return #v + 2
	elseif t == "number" then
		return 9
	elseif t == "Vector3" then
		return 13
	elseif t == "CFrame" then
		return 20
	elseif t == "table" and getmetatable(v) ~= MT then
		local s = 2
		for _, q in v do
			s += size(q)
		end
		return s
	end
	return 2
end
local function send(o, sig, first, ...)
	local n = 0
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		crossable(v, 0)
		n += size(v)
	end
	local k = o._p.Name
	local s = E.sent[k] or { n = 0, bytes = 0, max = 0 }
	s.n += 1
	s.bytes += n
	s.max = math.max(s.max, n)
	E.sent[k] = s
	if o._c == "UnreliableRemoteEvent" and n > 1000 then
		E.warnings["unreliable payload over 1000 bytes on " .. k] = n
	end
	if first then
		o[sig]:Fire(first, ...)
	else
		o[sig]:Fire(...)
	end
end
function methods:FireServer(...)
	send(self, "OnServerEvent", E.player, ...)
end
function methods:FireAllClients(...)
	send(self, "OnClientEvent", nil, ...)
end
function methods:FireClient(p, ...)
	assert(p and p._c == "Player", "FireClient needs a player")
	if p == E.player then
		send(self, "OnClientEvent", nil, ...)
	end
end

-- environment ----------------------------------------------------------------------------------------
game = new("DataModel", "game")
game._p.PrivateServerId, game._p.PrivateServerOwnerId, game._p.CreatorId = "", 0, 0
game._p.CreatorType, game._p.JobId = Enum.CreatorType.User, "server-A"
E.game = game
local ws = game:GetService("Workspace")
E.workspace = ws
ws._p.CurrentCamera = new("Camera", "Camera")
setParent(ws.CurrentCamera, ws)
setParent(new("Terrain", "Terrain"), ws)
setParent(new("Clouds", "Clouds"), ws.Terrain)
local lighting = game:GetService("Lighting")
_ = lighting
for _, s in { "ReplicatedStorage", "Players", "Teams", "RunService", "SoundService", "UserInputService", "StarterGui" } do
	game:GetService(s)
end
local uis = game:GetService("UserInputService")
uis._p.MouseEnabled, uis._p.KeyboardEnabled, uis._p.TouchEnabled = not TOUCH, not TOUCH, TOUCH
local Players = game:GetService("Players")

local function typeof_(v)
	if type(v) == "table" and getmetatable(v) == MT then
		return "Instance"
	end
	return typeof(v)
end
local clock = { clock = function()
	return E.now
end, time = os.time, date = os.date }

function E.side(server: boolean)
	local cache, env = {}, {}
	for k, v in roblox :: any do
		env[k] = v
	end
	env.Enum = Enum
	-- two Lune datatype bugs: lookAt mirrors Z, and the two-value sequences lose the second value
	local function lookAt(at, to, up)
		local look = (to - at).Unit
		assert(look.X == look.X, "CFrame.lookAt with no direction")
		local right = look:Cross(up or Vector3.yAxis)
		right = if right.Magnitude < 1e-4 then Vector3.xAxis else right.Unit
		return CFrame.fromMatrix(at, right, right:Cross(look), -look)
	end
	E.lookAt = lookAt
	env.CFrame = setmetatable({ lookAt = lookAt }, { __index = CFrame })
	local function sequence(kind, key)
		return setmetatable({ new = function(a, b)
			if b == nil then
				return kind.new(a)
			end
			return kind.new({ key.new(0, a), key.new(1, b) })
		end }, { __index = kind })
	end
	env.NumberSequence = sequence(roblox.NumberSequence, roblox.NumberSequenceKeypoint)
	env.ColorSequence = sequence(roblox.ColorSequence, roblox.ColorSequenceKeypoint)
	env.game, env.workspace = game, ws
	env.task, env.typeof, env.os = task, typeof_, clock
	env.Instance = { new = function(c, p)
		local o = new(c)
		if p then
			setParent(o, p)
		end
		return o
	end }
	env.Content = { fromObject = function(o)
		return { obj = o }
	end }
	env.RaycastParams = { new = function()
		return { FilterDescendantsInstances = {}, FilterType = nil, IgnoreWater = false, CollisionGroup = "Default" }
	end }
	env.OverlapParams = env.RaycastParams
	env.Random = { new = function()
		return { NextInteger = function(_, a, b)
			return math.random(a, b)
		end, NextNumber = function(_, a, b)
			return if a then a + (b - a) * math.random() else math.random()
		end, NextUnitVector = function()
			return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
		end }
	end }
	env.warn = function(...)
		local m = table.concat({ ... }, " ")
		E.warnings[m] = (E.warnings[m] or 0) + 1
		if E.warnings[m] == 1 then
			print("WARN " .. m)
		end
	end
	local req
	local function proxy(path)
		return setmetatable({ __path = path }, { __index = function(_, k)
			if k == "Parent" then
				return proxy(string.match(path, "^(.*)/[^/]+$") or "")
			elseif k == "WaitForChild" or k == "FindFirstChild" then
				return function(_, n)
					return proxy(path .. "/" .. n)
				end
			end
			return proxy(path .. "/" .. k)
		end })
	end
	function req(p)
		local path = p.__path
		if cache[path] == nil then
			assert(cache["#" .. path] == nil, "circular require: " .. path)
			cache["#" .. path] = true
			local src = assert(sources[path], "no module " .. path)
			local e = table.clone(env)
			e.script, e.require = proxy(path), req
			-- the RunService this side sees
			cache[path] = luau.load(luau.compile(src, { optimizationLevel = 1, debugLevel = 1 }), { debugName = path, environment = e, codegenEnabled = true, injectGlobals = true })()
			if cache[path] == nil then
				cache[path] = true
			elseif path == "src/shared/Config" then
				cache[path].FIRST = E.first or cache[path].FIRST
				cache[path].MATCHMAKING = E.hub == true
				cache[path].COUNTDOWN = E.countdown or 0
			end
		end
		return cache[path]
	end
	-- game.ReplicatedStorage.Shared resolves to files, everything else to the shared tree
	local rs = game:GetService("ReplicatedStorage")
	local run = game:GetService("RunService")
	local function wrap(o, extra)
		return setmetatable({}, { __index = function(_, k)
			if extra[k] ~= nil then
				return extra[k]
			end
			local v = o[k]
			if type(v) == "function" then
				return function(_, ...)
					return v(o, ...)
				end
			end
			return v
		end })
	end
	local rsw = wrap(rs, { Shared = proxy("src/shared") })
	rawset(rsw, "_real", rs)
	local waitReal = methods.WaitForChild
	rawset(rsw, "WaitForChild", function(_, n)
		return if n == "Shared" then proxy("src/shared") else waitReal(rs, n)
	end)
	local runw = wrap(run, { IsServer = function()
		return server
	end, IsClient = function()
		return not server
	end })
	local plw = if server then Players else wrap(Players, {})
	if not server then
		rawset(plw, "LocalPlayer", E.player)
	end
	env.game = setmetatable({}, { __index = function(_, k)
		if k == "GetService" then
			return function(_, n)
				return if n == "ReplicatedStorage" then rsw elseif n == "RunService" then runw elseif n == "Players" then plw else game:GetService(n)
			end
		elseif k == "ReplicatedStorage" then
			return rsw
		end
		return game[k]
	end })
	return { require = function(path)
		return req(proxy(path))
	end, run = function(path)
		spawn(function()
			req(proxy(path))
		end)
	end }
end

function E.addPlayer(name, id)
	local p = new("Player", name)
	p._p.UserId, p._p.DisplayName = id, name
	setParent(new("PlayerGui", "PlayerGui"), p)
	E.player = E.player or p
	return p
end
function E.join(p)
	setParent(p, Players)
	Players.PlayerAdded:Fire(p)
end
E.parent = setParent
-- puts a joined player on a team with every vehicle unlocked, as most tests want
function E.enlist(p, server, side)
	local Profile = server.require("src/server/Profile")
	for _ = 1, 90 do
		if Profile.live[p] and Profile.live[p].ready and p.Character then
			break
		end
		E.step(1 / 30)
	end
	assert(Profile.live[p] and Profile.live[p].ready, "profile never loaded")
	Profile.live[p].passes.arsenal = true
	server.require("src/server/MatchService").chooseTeam(p, side or "Volk")
	assert(p:GetAttribute("Side"), "did not join a team")
end
function E.leave(p)
	setParent(p, nil)
	Players.PlayerRemoving:Fire(p)
end

-- a man on a block map: he falls, walks up stairs and kerbs, jumps, and does not go through walls
local function stride(w, m, hum, p, v, walk, dt)
	local g, R, C = w.grid, 0.95, 3
	local feet = p - Vector3.new(0, 3, 0)
	local function floorAt(x, z, y) -- the top of what is solid in the cell at y, or nil
		local i, j, k = g:cell(Vector3.new(x, y, z))
		if not g:solid(i, j, k) then
			return nil
		end
		local d = g.dir[g:get(i, j, k)]
		local base = g.at.Y + j * C
		if d then
			local q = (Vector3.new(x, y, z) - g.at) / C
			return base + g.slope(d, q.X - i, q.Z - k) * C
		end
		return base + C
	end
	local function free(x, z, y) -- may he be here, with his feet at y? how high must he step?
		local top = y
		for _, o in { { 0, 0 }, { R, 0 }, { -R, 0 }, { 0, R }, { 0, -R } } do
			local a, b = x + o[1], z + o[2]
			for h = 0.05, 4.85, 1.2 do
				local t = floorAt(a, b, y + h)
				if t and t > y + 0.01 and y + h < t then
					if t > y + 2.1 then
						return nil
					end
					top = math.max(top, t)
				end
			end
		end
		return top
	end
	local jumping = hum.Jump
	hum._p.Jump = false
	if walk then
		local flat = walk * hum.WalkSpeed
		v = Vector3.new(flat.X, v.Y, flat.Z)
	end
	if jumping and hum._floor == Enum.Material.Grass then
		v = Vector3.new(v.X, hum.JumpPower, v.Z)
	end
	local steps = math.max(1, math.ceil(v.Magnitude * dt / 0.6))
	local x, y, z = feet.X, feet.Y, feet.Z
	local ground = false
	local was = Vector3.new(x, y, z)
	for _ = 1, steps do
		local h = dt / steps
		local vy = v.Y - E.workspace.Gravity * h
		v = Vector3.new(v.X, vy, v.Z)
		for _, axis in { Vector3.new(v.X * h, 0, 0), Vector3.new(0, 0, v.Z * h) } do
			if axis.Magnitude > 0 then
				local t = free(x + axis.X, z + axis.Z, y)
				if t and (t <= y + 0.01 or free(x + axis.X, z + axis.Z, t)) then
					x, z, y = x + axis.X, z + axis.Z, math.max(y, t)
				end
			end
		end
		local ny = y + vy * h
		if vy <= 0 then
			local top = nil
			for _, o in { { 0, 0 }, { R, 0 }, { -R, 0 }, { 0, R }, { 0, -R } } do
				for _, q in { y - 0.02, ny } do
					local t = floorAt(x + o[1], z + o[2], q)
					if t and t <= y + 0.3 and t >= ny - 0.001 then
						top = math.max(top or -1e9, t)
					end
				end
			end
			if top then
				ny, v, ground = top, Vector3.new(v.X, 0, v.Z), true
			else
				ground = false
			end
		elseif floorAt(x, z, ny + 5) then
			ny, v = y, Vector3.new(v.X, 0, v.Z)
		end
		y = ny
	end
	hum._floor = if ground then Enum.Material.Grass else Enum.Material.Air
	local d = Vector3.new(x, y, z) - was
	return Vector3.new(x, y + 3, z), Vector3.new(d.X / dt, v.Y, d.Z / dt)
end

-- one frame: render, simulate, heartbeat
function E.step(dt)
	E.now += dt
	pump()
	local t0 = os.clock()
	if E.legs then -- what Roblox's own control script does with W A S D and the jump key
		local p = E.legs
		local char = p and p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local down = E.down
			local side, ahead = (down.D and 1 or 0) - (down.A and 1 or 0), (down.W and 1 or 0) - (down.S and 1 or 0)
			local look = E.workspace.CurrentCamera.CFrame.LookVector
			local fwd = Vector3.new(look.X, 0, look.Z).Unit
			local dir = fwd * ahead + Vector3.new(-fwd.Z, 0, fwd.X) * side
			hum:Move(if dir.Magnitude > 0.01 then dir.Unit else Vector3.zero)
			if down.Space then
				hum.Jump = true
			end
		end
	end
	for _, f in E.render do
		spawn(f, dt)
	end
	local run = game:GetService("RunService")
	E.tRender += os.clock() - t0
	t0 = os.clock()
	run.PreSimulation:Fire(dt)
	for o in dynamic do
		local m = rawget(o, "_par")
		if m and m._p.PrimaryPart == o then
			local v, w = o.AssemblyLinearVelocity, o.AssemblyAngularVelocity
			assert(v.X == v.X and w.X == w.X, "NaN velocity on " .. m._p.Name)
			local cf = o.CFrame
			local p = cf.Position + v * dt
			local a = w.Magnitude * dt
			local rot = if a > 1e-6 then CFrame.fromAxisAngle(w.Unit, a) * cf.Rotation else cf.Rotation
			local voxels = world()
			if m:FindFirstChildOfClass("Humanoid") and voxels and voxels.voxel and p.Y < 3000 then
				local h = m:FindFirstChildOfClass("Humanoid")
				if h.Health > 0 then
					p, v = stride(voxels, m, h, cf.Position, v, rawget(h, "_walk"), dt)
					o._p.AssemblyLinearVelocity = v
				else
					p = cf.Position
				end
			elseif m:FindFirstChildOfClass("Humanoid") then
				local walk = rawget(m:FindFirstChildOfClass("Humanoid"), "_walk")
				if walk and m:FindFirstChildOfClass("Humanoid").Health > 0 then
					local s = m:FindFirstChildOfClass("Humanoid").WalkSpeed
					v = Vector3.new(walk.X * s, v.Y, walk.Z * s)
				end
				o._p.AssemblyLinearVelocity = v - Vector3.new(0, 90 * dt, 0)
				local wd = world()
				local g = wd and math.max(wd:height(p.X, p.Z), wd.sea) + 3 or p.Y
				if p.Y < g then
					p = Vector3.new(p.X, g, p.Z)
					o._p.AssemblyLinearVelocity = if walk then Vector3.new(v.X, 0, v.Z) else Vector3.zero
				end
				local h = m:FindFirstChildOfClass("Humanoid")
				h._floor = if p.Y <= g + 0.1 then Enum.Material.Grass else Enum.Material.Air
			end
			local wd = world()
			if wd and m:GetAttribute("Type") and p.Y < 3000 then -- terrain is solid
				local g = (wd:height(p.X, p.Z)) + 0.6
				if p.Y < g + 14 then -- the lowest corner of each collision box rests on the ground
					local now = CFrame.new(p) * rot
					for _, c in m._ch do
						if isPart(c) and c.CanCollide and c.Name ~= "Core" then
							local k = now * cf:ToObjectSpace(c.CFrame)
							local x, y, z, s = k.RightVector, k.UpVector, k.LookVector, c.Size / 2
							local low = k.Position - x * s.X * math.sign(x.Y) - y * s.Y * math.sign(y.Y) - z * s.Z * math.sign(z.Y)
							g = math.max(g, p.Y + (wd:height(low.X, low.Z)) - low.Y)
						end
					end
				end
				if p.Y < g then
					p = Vector3.new(p.X, g, p.Z)
					o._p.AssemblyLinearVelocity = Vector3.new(v.X * 0.9, math.max(v.Y, 0), v.Z * 0.9)
				end
			end
			local new_ = CFrame.new(p) * rot
			local delta = new_ * cf:Inverse()
			for _, c in m._ch do
				if isPart(c) then
					c._p.CFrame = delta * c.CFrame
				end
			end
		end
	end
	run.Heartbeat:Fire(dt)
	E.tSim += os.clock() - t0
end
E.down = {}
function E.key(code, down: boolean, kind)
	E.down[code or kind] = down or nil
	local i = { KeyCode = Enum.KeyCode[code or "Unknown"], UserInputType = Enum.UserInputType[kind or "Keyboard"], Position = Vector3.zero, Delta = Vector3.zero }
	if down then
		local processed = E.typing ~= nil
		for _, keys in E.sunk do
			local fn = code and keys[code]
			if fn and fn() ~= Enum.ContextActionResult.Pass then
				processed = true
			end
		end
		uis.InputBegan:Fire(i, processed)
	else
		uis.InputEnded:Fire(i, false)
	end
end
function E.mouse(dx, dy)
	uis.InputChanged:Fire({ KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType.MouseMovement, Delta = Vector3.new(dx, dy, 0), Position = Vector3.zero }, false)
end
E.newEnums = ENUM_NEW
E.task = task
E.under = under
_ = task_
_ = UDim
_ = UDim2
_ = Color3
return E
