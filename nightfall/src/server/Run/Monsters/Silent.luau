--!strict
-- THE SILENT MAN. Abel Crane, who gave away his voice and then the rest of the sound.
--
-- When he's near, the world goes quiet; that is the only warning. He is perfectly still
-- while anyone looks at him, and not while they don't.

local Brain = require(script.Parent.Brain)
local Progress = require(script.Parent.Parent.Parent.Services.Progress)

local Silent = Brain.extend()

function Silent.new(run: any, options: any): any
	local self = Brain.make(Silent, run, "silent", options)
	self.wait = options.first or self.seed:NextNumber(30, 55)
	self.quietDoors = true
	self.held = 0
	return self
end

local function hush(self: any, on: boolean)
	for _, member in self.run.members do
		local at = self.run:position(member)
		local near = on and self.at ~= nil and at ~= nil and (at - self.at.Position).Magnitude < 52
		if (member.player:GetAttribute("Hush") == true) ~= near then
			member.player:SetAttribute("Hush", if near then true else nil)
		end
	end
end

function Silent.destroy(self: any)
	hush(self, false)
	self:hideAway()
end

function Silent.arrive(self: any, at: CFrame)
	self:show(at, "stand")
	self:become("here")
	self.stay = self.seed:NextNumber(32, 55)
	self.held = 0
	self.grace = 3.5
	hush(self, true)
end

function Silent.leave(self: any)
	hush(self, false)
	self:hideAway()
	self:become("away")
	self.wait = self.seed:NextNumber(35, 70) * (self.options.gap or 1) + self.run.mercy * 12
end

function Silent.step(self: any, dt: number)
	self.since += dt
	local run = self.run
	if self.state == "away" then
		if self.options.still then
			return
		end
		self.wait -= dt
		if self.wait > 0 then
			return
		end
		self.wait = 3
		local awake = run:awake()
		if #awake == 0 then
			return
		end
		local member = awake[self.seed:NextInteger(1, #awake)]
		local at = run:position(member) :: Vector3
		-- Somewhere they aren't looking, not too near.
		local options = {}
		for _, spot in run.level.spots.silent or {} do
			local away = (spot.at.Position - at).Magnitude
			if away > 26 and away < 70 and not run:anyoneSees(spot.at.Position + Vector3.new(0, 5, 0)) then
				table.insert(options, spot.at)
			end
		end
		if #options > 0 then
			self:arrive(options[self.seed:NextInteger(1, #options)])
		end
		return
	end
	if self.state == "guard" then
		return
	end
	self.stay -= dt
	self.grace -= dt
	hush(self, true)
	local chest = self.at.Position + Vector3.new(0, 4.6, 0)
	local viewer = run:anyoneSees(chest, 80) or run:anyoneSees(self.at.Position + Vector3.new(0, 1.5, 0), 80)
	if viewer then
		run.director:witnessed("silent")
		self.held += dt
		if self.held > 20 and not self.paid then
			self.paid = true
			for _, member in run:awake() do
				Progress.award(member.player, "stare")
			end
		end
		if self.stay < 0 and self.held > 6 then
			-- Looked at for long enough. That was all he wanted.
			run:dim(viewer.room.id, 1.2)
			self:leave()
		end
		return
	end
	local member, away = run:nearest(self.at.Position, true)
	if member and member.hidden then
		member = nil
	end
	if self.stay < 0 and not member or self.stay < -25 then
		self:leave()
		return
	end
	if member and self.grace <= 0 then
		local at = run:position(member) :: Vector3
		if away < 3.6 then
			run:take(member, "silent")
			self:leave()
			return
		end
		self:walk(at, self:pace(10.5), dt)
		if away < 12 then
			self:pose("reach")
		else
			self:pose("stand")
		end
	end
end

return Silent
