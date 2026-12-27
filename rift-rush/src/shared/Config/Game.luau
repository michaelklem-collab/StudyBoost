--!strict
-- The numbers that shape a run. Tune here first.

return {
	-- Movement
	WalkSpeed = 22,
	JumpHeight = 9.5,
	Gravity = 196.2,

	-- Booping: the one button in the game
	BoopRadius = 11,
	BoopCooldown = 0.4,
	-- Extra reach the server allows for lag before it ignores a boop.
	BoopLagAllowance = 3,

	-- Expeditions
	RiftSeconds = 180,
	CollapseSeconds = 25,
	FirstEventAt = 22,
	EventGap = 13,
	EventWarning = 2.5,
	JoinWindow = 75,
	MaxParty = 6,
	GateChannel = 1.6,
	GateRadius = 8,
	GateOpensAt = 15,
	EjectKeep = 0.6, -- share of coins and dust kept if the rift collapses on you
	HeatEvery = 30,
	HeatStep = 0.2,
	HeatMax = 2,
	PickupRadius = 6,

	-- Falling off puts you in a bubble. Friends can pop it; it also pops itself.
	BubbleSecondsParty = 5,
	BubbleSecondsSolo = 2.5,
	BubbleCoinLoss = 0.1,

	-- Company is a bonus. Going alone gets its own.
	PartyBonusEach = 0.1,
	PartyBonusMax = 0.3,
	FriendBonus = 0.1,
	SoloBonus = 0.1,

	-- After this many runs without a new species, one is guaranteed to appear.
	NewSpeciesGuarantee = 3,

	-- Home
	IslandRingRadius = 330,
	IslandHeight = 120,
	JarHours = 8,
	RiftOriginX = 4000,
	RiftSpacing = 1600,
	RiftHeight = 300,
}
