--!strict
-- THE CRAWLER. Ruth Okafor, who was only ever heard. Blind. Lives in the ducts, comes out
-- where the noise is, and leaves again if there isn't any. Stand still, crouch, or hide.

local Brain = require(script.Parent.Brain)

local Crawler = Brain.extend()

function Crawler.new(run: any, options: any): any
	local self = Brain.make(Crawler, run, "crawler", options)
	self.heat = 0
	self.rest = options.first or 20
	self.nextBang = 6
	self.nextStep = 0
	return self
end

function Crawler.hear(self: any, at: Vector3, reach: number, _player: Player?)
	local run = self.run
	if self.state == "away" or self.state == "stirring" then
		-- Sound carries down the ducts a good way.
		self.heat = math.min(60, self.heat + reach * 0.075)
		self.last = at
	elseif self.at and (at - self.at.Position).Magnitude < reach * 1.5 + 6 then
		local room = run.level:roomAt(at)
		if room then
			self.target = at
			self.quiet = 0
		end
	end
end

function Crawler.saw(self: any, member: any, id: string)
	-- Climbing into a locker right in front of it doesn't help.
	local at = self.run:position(member)
	if self.at and at and self.state == "hunt" and (at - self.at.Position).Magnitude < 9 then
		self.knows = { member = member, id = id }
	end
end

function Crawler.vent(self: any, near: Vector3): any
	local best, least = nil, math.huge
	for _, vent in self.run.level.spots.vent or {} do
		local d = (vent.at.Position - near).Magnitude
		if d < least then
			best, least = vent, d
		end
	end
	return best, least
end

-- Out it comes. Chapters call this too.
function Crawler.emerge(self: any, vent: any)
	local run = self.run
	run:sound("vent_bang", vent.high.Position, { volume = 1.3 })
	run:sound("crawler_breath", vent.high.Position)
	run:scare("shake", { power = 0.6, at = vent.high.Position })
	self:show(CFrame.new(vent.at.Position) * vent.high.Rotation, "drop")
	self.target = self.last or vent.at.Position
	self.quiet = 0
	self.heat = 0
	self:become("drop")
	run.director:witnessed("crawler")
end

function Crawler.step(self: any, dt: number)
	self.since += dt
	local run = self.run
	if self.state == "away" then
		self.rest -= dt
		self.heat = math.max(0, self.heat - dt * 1.1)
		self.nextBang -= dt
		if self.nextBang <= 0 then
			-- Round and round, looking for something.
			self.nextBang = self.seed:NextNumber(9, 24) - math.min(6, self.heat / 6)
			local member = run:nearest(self.last or run.origin)
			local at = member and run:position(member)
			if at then
				local vent = self:vent(at + Vector3.new(self.seed:NextNumber(-40, 40), 0, self.seed:NextNumber(-40, 40)))
				if vent then
					run:sound(if self.seed:NextNumber() < 0.6 then "crawl" else "vent_bang", vent.high.Position, { volume = 0.5, pitch = 0.9 })
				end
			end
		end
		if self.rest <= 0 and self.heat > 24 + run.mercy * 6 and self.last then
			local vent, away = self:vent(self.last)
			if vent and away < 70 then
				self:become("stirring")
				self.mouth = vent
				-- Two and a half seconds of warning: everything in the duct coming this way.
				run:sound("crawl", vent.high.Position, { volume = 1.2, pitch = 1.2 })
				run:sound("vent_bang", vent.high.Position, { volume = 0.7 })
			end
		end
	elseif self.state == "stirring" then
		if self.since > 2.5 then
			self:emerge(self.mouth)
		end
	elseif self.state == "drop" then
		if self.since > 1.1 then
			self:pose("crawl")
			self:become("hunt")
		end
	elseif self.state == "hunt" then
		self.quiet += dt
		self.nextStep -= dt
		if self.nextStep <= 0 then
			self.nextStep = 0.55
			run:sound("crawl", self.at.Position, { volume = 0.6, pitch = 1.3 })
			if self.seed:NextNumber() < 0.18 then
				run:sound("crawler_breath", self.at.Position)
			end
		end
		if self.knows then
			local at = run:position(self.knows.member)
			if at and self.knows.member.hidden == self.knows.id then
				if (at - self.at.Position).Magnitude < 6 then
					run:take(self.knows.member, "crawler")
					self.knows = nil
					self:become("leave")
					return
				end
				self.target = at
				self.quiet = 0
			else
				self.knows = nil
			end
		end
		for _, member in run:awake() do
			local at = run:position(member) :: Vector3
			local away = ((at - self.at.Position) * Vector3.new(1, 0, 1)).Magnitude
			if not member.hidden and os.clock() > member.safeUntil then
				if away < 4 and member.noise > 0.05 or (away < 2.2 and member.pace > 0.6) then
					run:take(member, "crawler")
					self:become("leave")
					return
				elseif away < 9 and member.noise == 0 and not member.sniffed then
					-- It stops, and listens, with its face right there.
					member.sniffed = os.clock()
					self:become("sniff")
					self:face(at)
					self:pose("sniff")
					run:sound("crawler_breath", self.at.Position + Vector3.new(0, 2, 0), { volume = 1.2 })
					run:scare("near", { at = self.at.Position }, member.player)
					return
				elseif member.sniffed and os.clock() - member.sniffed > 12 then
					member.sniffed = nil
				end
			end
		end
		local there = self:walk(self.target, self:pace(if self.quiet < 2 then 13.5 else 7), dt)
		if there and self.quiet > 1.5 then
			-- Nothing here. Cast about nearby.
			local room = run.level:roomAt(self.at.Position)
			if room then
				self.target = room.center + Vector3.new(self.seed:NextNumber(-0.4, 0.4) * room.w, 0, self.seed:NextNumber(-0.4, 0.4) * room.d)
			end
		end
		if self.quiet > 12 or self.since > 55 then
			self:become("leave")
		end
	elseif self.state == "sniff" then
		for _, member in run:awake() do
			local away = ((run:position(member) :: Vector3) - self.at.Position).Magnitude
			if not member.hidden and away < 9 and member.noise > 0.05 and os.clock() > member.safeUntil then
				run:take(member, "crawler")
				self:become("leave")
				return
			end
		end
		if self.since > 3.2 then
			self:pose("crawl")
			self:become("hunt")
			self.quiet = 6
			local vent = self:vent(self.at.Position)
			self.target = if vent then vent.at.Position else self.at.Position
		end
	elseif self.state == "leave" then
		if self.since < dt * 1.5 then
			self:pose("crawl")
			self.exit = self:vent(self.at.Position)
		end
		if not self.exit or self:walk(self.exit.at.Position, 15, dt) or self.since > 20 then
			if self.exit then
				run:sound("vent_bang", self.exit.high.Position, { volume = 0.8 })
			end
			self:hideAway()
			self:become("away")
			self.heat = 0
			self.rest = self.seed:NextNumber(24, 45) + run.mercy * 10
			self.target = nil
		end
	end
end

return Crawler
