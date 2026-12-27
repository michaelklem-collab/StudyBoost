--!strict
-- THE FALSE FRIEND. Somebody nobody remembers, wearing a face that belongs to one of you.
--
-- Stands ahead and beckons. Up close the neck is wrong and the words are wrong. It isn't
-- trying to hurt anyone. It never manages to explain that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lore = require(ReplicatedStorage:WaitForChild("Shared").Config.Lore)
local Brain = require(script.Parent.Brain)

local Friend = Brain.extend()

function Friend.new(run: any, options: any): any
	local self = Brain.make(Friend, run, "friend", options)
	self.wait = options.first or self.seed:NextNumber(35, 60)
	return self
end

-- Whose face it has on, as `who` would see it.
local function faceFor(self: any, who: any): Player
	local others = {}
	for _, member in self.run:awake() do
		if member ~= who then
			table.insert(others, member.player)
		end
	end
	return if #others > 0 then others[self.seed:NextInteger(1, #others)] else who.player
end

function Friend.appear(self: any, at: CFrame, who: any)
	self.who = who
	self:show(at, "stand", if self.options.everyone then nil else who.player)
	self.part:SetAttribute("Face", faceFor(self, who).UserId)
	self.spoke = false
	self.near = 0
	self:become("wait")
end

function Friend.leave(self: any)
	self:hideAway()
	self:become("away")
	self.wait = self.seed:NextNumber(40, 80) * (self.options.gap or 1)
end

function Friend.step(self: any, dt: number)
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
		local who = awake[self.seed:NextInteger(1, #awake)]
		local at = run:position(who) :: Vector3
		local options = {}
		for _, spot in run.level.spots.friend or {} do
			local away = (spot.at.Position - at).Magnitude
			local chest = spot.at.Position + Vector3.new(0, 4, 0)
			if away > 18 and away < 60 and run:clear(at + Vector3.new(0, 2, 0), chest) then
				table.insert(options, spot.at)
			end
		end
		if #options > 0 then
			local spot = options[self.seed:NextInteger(1, #options)]
			self:appear(CFrame.lookAt(spot.Position, Vector3.new(at.X, spot.Position.Y, at.Z)), who)
		end
		return
	end
	if self.state == "guide" then
		return
	end
	local who = self.who
	local at = run:position(who)
	if not at or who.out or not run.members[who.player] then
		self:leave()
		return
	end
	local away = (at - self.at.Position).Magnitude
	local seen = run:sees(who, self.at.Position + Vector3.new(0, 4, 0), 70)
	if self.state == "wait" then
		self:face(at)
		if seen then
			run.director:witnessed("friend")
			if self.since > 2 then
				self:pose("beckon")
			end
		end
		if away < 9 then
			self:become("turn")
			self:pose("turn")
			run:say(self:name(), Lore.friendly[self.seed:NextInteger(1, #Lore.friendly)], 3, who.player)
			run:sound("whisper", self.at.Position + Vector3.new(0, 5, 0), nil, who.player)
			run:sound("bones", self.at.Position + Vector3.new(0, 5, 0), nil, who.player)
		elseif self.since > 24 and not seen then
			self:leave()
		end
	elseif self.state == "turn" then
		self:face(at)
		if away < 4.5 or self.since > 2.4 then
			if away < 14 and seen then
				run:scare("face", { kind = "friend", face = self.part:GetAttribute("Face") }, who.player)
				if who.room then
					run:dim(who.room.id, 4)
				end
			end
			self:leave()
		end
	end
end

function Friend.name(self: any): string
	local id = self.part and self.part:GetAttribute("Face")
	for _, player in self.run:players() do
		if player.UserId == id then
			return player.DisplayName
		end
	end
	return "?"
end

return Friend
