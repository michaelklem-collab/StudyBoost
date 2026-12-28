--!strict
-- THE MIMIC. Danny Voss, the night desk, and everyone he ever heard.
--
-- Sits somewhere dark and says things in voices you know. It repeats itself, and it hisses
-- like tape. It can't bear a light on it. Go to it in the dark and it has you.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lore = require(ReplicatedStorage:WaitForChild("Shared").Config.Lore)
local Brain = require(script.Parent.Brain)

local Mimic = Brain.extend()

function Mimic.new(run: any, options: any): any
	local self = Brain.make(Mimic, run, "mimic", options)
	self.wait = options.first or 14
	self.heard = {} -- what it has picked up and can give back
	return self
end

function Mimic.hear(self: any, at: Vector3, reach: number, player: Player?)
	if player and reach > 8 and #self.heard < 8 then
		table.insert(self.heard, "step_tile")
	elseif reach > 24 and not player and #self.heard < 8 then
		table.insert(self.heard, "door_wood")
	end
	self.lastHeard = at
end

function Mimic.settle(self: any, spot: any)
	self.spot = spot
	self:show(spot.at, "sit")
	self:become("sit")
	self.nextCall = 2
	self.lit = 0
	self.stay = self.seed:NextNumber(45, 80)
end

function Mimic.flee(self: any)
	local run = self.run
	run:sound("scream_mimic", self.at.Position + Vector3.new(0, 4, 0), { volume = 0.6, far = 200, bus = "voice" })
	run:scare("shake", { power = 0.5, at = self.at.Position })
	run.director:witnessed("mimic")
	self:pose("flee")
	self:become("flee")
end

local function call(self: any)
	local run = self.run
	local at = self.at.Position + Vector3.new(0, 4, 0)
	run:sound("mimic_hiss", at, { volume = 0.5, length = 2.6 })
	local awake = run:awake()
	if #awake == 0 then
		return
	end
	local listener = awake[self.seed:NextInteger(1, #awake)]
	local roll = self.seed:NextNumber()
	if self.options.tone and roll < 0.45 then
		run:sound("tuning", at, { volume = 1, far = 90 })
		return
	end
	if #self.heard > 0 and roll < 0.62 then
		-- Your own footsteps, coming from somewhere you aren't.
		local name = self.heard[self.seed:NextInteger(1, #self.heard)]
		run:spawn(function()
			for i = 1, if name == "step_tile" then 6 else 1 do
				if self.at then
					run:sound(name, self.at.Position + Vector3.new(self.seed:NextNumber(-2, 2), 0, self.seed:NextNumber(-2, 2)), { volume = 1.2 })
				end
				task.wait(0.42 + i * 0.01)
			end
		end)
		return
	end
	-- A friend's voice if there are friends; if you're alone, your own.
	local voice = listener.player.DisplayName
	for _, member in awake do
		if member ~= listener and self.seed:NextNumber() < 0.7 then
			voice = member.player.DisplayName
		end
	end
	local words = Lore.mimicry[self.seed:NextInteger(1, #Lore.mimicry)]
	run:sound("radio_burst", at, { volume = 0.8, far = 80 })
	run:say(voice, words, 3, listener.player)
	if self.seed:NextNumber() < 0.6 then
		run:later(3.4, function()
			if self.at then
				-- It always says it twice, the same, exactly.
				run:say(voice, words, 2.4, listener.player)
				run:sound("radio_burst", self.at.Position + Vector3.new(0, 4, 0), { volume = 0.8, far = 80 })
			end
		end)
	end
end

function Mimic.step(self: any, dt: number)
	self.since += dt
	local run = self.run
	if self.state == "away" then
		self.wait -= dt
		if self.wait > 0 then
			return
		end
		self.wait = 5
		local options = {}
		for _, spot in run.level.spots.mimic or {} do
			local _, away = run:nearest(spot.at.Position)
			if away > 20 and away < 90 and spot ~= self.spot and not run:anyoneSees(spot.at.Position + Vector3.new(0, 4, 0)) then
				table.insert(options, spot)
			end
		end
		if #options > 0 then
			self:settle(options[self.seed:NextInteger(1, #options)])
		end
	elseif self.state == "sit" then
		self.stay -= dt
		self.nextCall -= dt
		if self.nextCall <= 0 then
			self.nextCall = self.seed:NextNumber(8, 15)
			call(self)
		end
		local head = self.at.Position + Vector3.new(0, 4, 0)
		local watched = false
		for _, member in run:awake() do
			local at = run:position(member) :: Vector3
			local away = ((at - self.at.Position) * Vector3.new(1, 0, 1)).Magnitude
			if member.torch and away < 34 and run:sees(member, head, 34) then
				watched = true
			end
			if away < 6.5 and not member.hidden and os.clock() > member.safeUntil and run:clear(at, head) then
				run:take(member, "mimic")
				self:hideAway()
				self:become("away")
				self.wait = 30 + run.mercy * 8
				return
			end
		end
		self.lit = if watched then self.lit + dt else math.max(0, self.lit - dt)
		if self.lit > 0.7 then
			self:flee()
		elseif self.stay < 0 and not run:anyoneSees(head) then
			self:hideAway()
			self:become("away")
			self.wait = self.seed:NextNumber(8, 20)
		end
	elseif self.state == "flee" then
		if self.since > 1.3 then
			self:hideAway()
			self:become("away")
			self.wait = self.seed:NextNumber(20, 40) + run.mercy * 8
		end
	end
end

return Mimic
