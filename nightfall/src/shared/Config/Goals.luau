--!strict
-- Endings, achievements, challenges and the things they unlock. Nothing here is sold,
-- and nothing makes anyone harder to catch.

local Goals = {}

Goals.endings = {
	{ id = "escape", name = "LAST ONE OUT", hint = "Take the way up." },
	{ id = "truth", name = "ALLOWED TO FORGET", hint = "Give it the whole account. All six tapes." },
	{ id = "wrong", name = "OPEN CHANNEL", hint = "Let it answer." },
	{ id = "secret", name = "MORGAN", hint = "Somebody wrote it where the lights aren't." },
	{ id = "stay", name = "BED FORTY-TWO", hint = "It has been made up for you." },
}
Goals.endingById = {} :: { [string]: any }
for _, item in Goals.endings do
	Goals.endingById[item.id] = item
end

-- `reward` names a cosmetic below.
Goals.achievements = {
	{ id = "signedin", name = "Signed In", about = "Finish The Entrance", reward = "amber" },
	{ id = "experiments", name = "Forty-Two Patterns", about = "Finish The Experiments", reward = "clinic" },
	{ id = "lower", name = "Took the Dark One", about = "Finish The Lower Level", reward = "sodium" },
	{ id = "signal", name = "Off the Air", about = "Finish The Signal", reward = "radio" },
	{ id = "source", name = "317 Metres", about = "Finish The Source", reward = "deep" },
	{ id = "endings1", name = "Morning", about = "Reach any ending", reward = "dawn" },
	{ id = "endings4", name = "Theorist", about = "Reach four different endings", reward = "badgeTheorist" },
	{ id = "endings5", name = "Kept", about = "Reach all five endings", reward = "badgeKept" },
	{ id = "evidence10", name = "Curious", about = "Collect 10 pieces of evidence", reward = "badgeCurious" },
	{ id = "evidence30", name = "Investigator", about = "Collect 30 pieces of evidence", reward = "badgeInvestigator" },
	{ id = "evidenceAll", name = "Archivist", about = "Collect every piece of evidence", reward = "badgeArchivist" },
	{ id = "marks", name = "Where the Lights Aren't", about = "Find all six painted letters", reward = "ghostlight" },
	{ id = "untaken", name = "It Forgot Me", about = "Finish a chapter from 2 to 6 without being taken", reward = "badgeUntaken" },
	{ id = "nightmare", name = "Didn't Sleep", about = "Finish any chapter with the Nightmare challenge", reward = "red" },
	{ id = "blackout", name = "Eyes Adjusted", about = "Finish any chapter with the No Torch challenge", reward = "badgeBlackout" },
	{ id = "quiet", name = "Library Voice", about = "Finish The Experiments without running once", reward = "badgeQuiet" },
	{ id = "hurry", name = "Late for Breakfast", about = "Beat the par time on every chapter", reward = "badgeHurry" },
	{ id = "stare", name = "Nobody Blinked", about = "Hold the Silent Man still for 20 seconds", reward = "badgeStare" },
	{ id = "together", name = "Count Again", about = "Finish a chapter in a crew of four", reward = "badgeTogether" },
	{ id = "shift", name = "Six A.M.", about = "Survive The Night Shift", reward = "badgeShift" },
	{ id = "bell", name = "Service", about = "Ring the reception bell 41 times. Then once more", reward = "badgeBell", hidden = true },
	{ id = "rare", name = "What Did I Just See", about = "Witness something very few people have", reward = "badgeWitness", hidden = true },
}
Goals.achievementById = {} :: { [string]: any }
for _, item in Goals.achievements do
	Goals.achievementById[item.id] = item
end

-- Torch beams, and the tag by your name in the lay-by.
Goals.cosmetics = {
	{ id = "standard", kind = "beam", name = "Standard issue", color = Color3.fromRGB(255, 240, 214) },
	{ id = "amber", kind = "beam", name = "Old bulb", color = Color3.fromRGB(255, 200, 128) },
	{ id = "clinic", kind = "beam", name = "Clinic", color = Color3.fromRGB(214, 255, 236) },
	{ id = "sodium", kind = "beam", name = "Sodium", color = Color3.fromRGB(255, 168, 84) },
	{ id = "radio", kind = "beam", name = "Dial glow", color = Color3.fromRGB(176, 255, 176) },
	{ id = "deep", kind = "beam", name = "Black water", color = Color3.fromRGB(150, 186, 255) },
	{ id = "dawn", kind = "beam", name = "Dawn", color = Color3.fromRGB(255, 206, 196) },
	{ id = "ghostlight", kind = "beam", name = "Glow paint", color = Color3.fromRGB(150, 255, 226) },
	{ id = "red", kind = "beam", name = "Darkroom", color = Color3.fromRGB(255, 96, 80) },
	{ id = "visitor", kind = "badge", name = "VISITOR" },
	{ id = "badgeCurious", kind = "badge", name = "CURIOUS" },
	{ id = "badgeInvestigator", kind = "badge", name = "INVESTIGATOR" },
	{ id = "badgeArchivist", kind = "badge", name = "ARCHIVIST" },
	{ id = "badgeTheorist", kind = "badge", name = "THEORIST" },
	{ id = "badgeKept", kind = "badge", name = "KEPT" },
	{ id = "badgeUntaken", kind = "badge", name = "UNREMEMBERED" },
	{ id = "badgeBlackout", kind = "badge", name = "EYES ADJUSTED" },
	{ id = "badgeQuiet", kind = "badge", name = "SOFT SHOES" },
	{ id = "badgeHurry", kind = "badge", name = "NIGHT RUNNER" },
	{ id = "badgeStare", kind = "badge", name = "UNBLINKING" },
	{ id = "badgeTogether", kind = "badge", name = "STAFF OF 41" },
	{ id = "badgeShift", kind = "badge", name = "NIGHT OBSERVER" },
	{ id = "badgeBell", kind = "badge", name = "NUMBER 42" },
	{ id = "badgeWitness", kind = "badge", name = "WITNESS" },
}
Goals.cosmeticById = {} :: { [string]: any }
for _, item in Goals.cosmetics do
	Goals.cosmeticById[item.id] = item
end

-- Chosen by whoever leads the crew. All optional.
Goals.challenges = {
	{ id = "nightmare", name = "Nightmare", about = "Taken three times between you, and the chapter starts again. Everything is faster." },
	{ id = "blackout", name = "No Torch", about = "Your torch doesn't work. Light what you can." },
	{ id = "alone", name = "Interference", about = "No objectives and no hints on screen." },
	{ id = "speedrun", name = "Speedrun", about = "A clock on screen, no story pauses, best times kept." },
}
Goals.challengeById = {} :: { [string]: any }
for _, item in Goals.challenges do
	Goals.challengeById[item.id] = item
end

return Goals
