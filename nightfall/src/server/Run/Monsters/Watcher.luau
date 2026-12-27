--!strict
-- THE WATCHER. Thomas Hale, as twelve sleepers saw him through a mirror.
--
-- Stands at the ends of things and looks. Go towards him and he isn't there. Stare and he
-- comes closer. He has never hurt anybody, which nobody ever believes, and where he stands
-- is usually somewhere you shouldn't go.

local Brain = require(script.Parent.Brain)

local Watcher = Brain.extend()

function Watcher.new(run: any, options: any): any
	local self = Brain.make(Watcher, run, "watcher", options)
	self.wait = options.first or self.seed:NextNumber(12, 25)
	self.interest = 0 -- how much they've been looking back
	return self
end

-- Somewhere in sight but not in view, or far off and in both.
local function post(self: any, member: any, near: number, far: number): CFrame?
	local run = self.run
	local at = run:position(member)
	if not at then
		return nil
	end
	local best: CFrame?, top = nil, -math.huge
	for _, spot in run.level.spots.watch or {} do
		local head = spot.at.Position + Vector3.new(0, 7, 0)
		local away = (spot.at.Position - at).Magnitude
		if away > near and away < far and spot.at ~= self.last and run:clear(at + Vector3.new(0, 2, 0), head) then
			local seen = run:sees(member, head)
			local score = self.seed:NextNumber(0, 30) + (if seen then 0 else 14) + (if run:lit(spot.at.Position) then 0 else 10)
			if score > top then
				best, top = spot.at, score
			end
		end
	end
	return best
end

function Watcher.appear(self: any, at: CFrame, only: Player?)
	self.last = at
	self.stare = 0
	self.unseen = 0
	self.met = false
	self:show(at, "stand", only)
	self:become("stand")
end

function Watcher.vanish(self: any, how: string)
	local run = self.run
	if self.at then
		local room = run.level:roomAt(self.at.Position)
		if how ~= "quiet" then
			run:sound("sting_soft", nil, { volume = 0.7 })
		end
		if room and how == "near" then
			run:sound("light_die", self.at.Position + Vector3.new(0, 9, 0))
			run:dim(room.id, 3.5)
		end
	end
	self:hideAway()
	self:become("away")
	self.wait = self.seed:NextNumber(18, 42) / (1 + self.interest * 0.15) * (self.options.gap or 1)
end

-- A chapter can put him somewhere particular.
function Watcher.place(self: any, at: CFrame, hold: number?)
	self:appear(at)
	self.hold = hold
end

function Watcher.step(self: any, dt: number)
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
		self.wait = 4
		local awake = run:awake()
		if #awake == 0 then
			return
		end
		local member = awake[self.seed:NextInteger(1, #awake)]
		if member.hidden then
			return
		end
		-- With company, sometimes only one of them sees him. That starts arguments.
		local only = if #awake > 1 and self.seed:NextNumber() < 0.4 then member.player else nil
		local position = run:position(member)
		if self.interest >= 5 and self.options.close and position and self.seed:NextNumber() < 0.5 then
			local root = member.player.Character.HumanoidRootPart
			local back = position - root.CFrame.LookVector * 5.5
			local room = run.level:roomAt(back)
			if room and room == member.room and run:clear(position, back) then
				self.interest = 0
				self:appear(CFrame.lookAt(Vector3.new(back.X, run.origin.Y, back.Z), Vector3.new(position.X, run.origin.Y, position.Z)), member.player)
				self.behind = member
				self:become("behind")
				run:sound("breath_out", back + Vector3.new(0, 6, 0), { volume = 0.5, pitch = 0.6 }, member.player)
				return
			end
		end
		local at = post(self, member, 24, 95)
		if at then
			self:appear(CFrame.lookAt(at.Position, Vector3.new((position :: Vector3).X, at.Position.Y, (position :: Vector3).Z)), only)
		end
	elseif self.state == "stand" then
		if self.hold then
			self.hold -= dt
			if self.hold <= 0 then
				self.hold = nil
				self:vanish("quiet")
				return
			end
		end
		local head = self.at.Position + Vector3.new(0, 7, 0)
		local only = self.part:GetAttribute("For")
		local viewer: any = nil
		for _, member in run:awake() do
			if only == nil or member.player.UserId == only then
				local away = ((run:position(member) :: Vector3) - self.at.Position).Magnitude
				if away < 17 then
					self.interest += 1
					self:vanish("near")
					return
				end
				if run:sees(member, head) then
					viewer = member
				end
			end
		end
		if viewer then
			self.unseen = 0
			self.stare += dt * (if viewer.torch then 1.4 else 1)
			if not self.met then
				self.met = true
				run.director:witnessed("watcher")
			end
			self:face(run:position(viewer) :: Vector3)
			if self.stare > 3.4 then
				-- He knows you've seen him.
				self.interest += 1
				self:pose("tilt")
				if self.stare > 5 then
					local closer = post(self, viewer, 17, (self.at.Position - (run:position(viewer) :: Vector3)).Magnitude - 6)
					if closer and self.interest % 2 == 0 then
						run:dim(viewer.room.id, 1.1)
						run:sound("servo", self.at.Position)
						self:appear(CFrame.lookAt(closer.Position, Vector3.new((run:position(viewer) :: Vector3).X, closer.Position.Y, (run:position(viewer) :: Vector3).Z)), nil)
						self.met = true
						self.stare = 1.6
					else
						self:vanish("near")
					end
				end
			end
		else
			self.unseen += dt
			if self.unseen > (if self.met then 1.2 else 14) and not self.hold then
				self:vanish("quiet")
			end
		end
	elseif self.state == "behind" then
		local member = self.behind
		local at = run:position(member)
		if not at or member.out then
			self:vanish("quiet")
			return
		end
		local head = self.at.Position + Vector3.new(0, 7, 0)
		if run:sees(member, head, 16) then
			run:scare("face", { kind = "watcher" }, member.player)
			run.director:witnessed("behind")
			run:dim(member.room.id, 2.5)
			self:vanish("quiet")
		elseif (at - self.at.Position).Magnitude > 22 or self.since > 9 then
			self:vanish("quiet")
		end
	end
end

return Watcher
