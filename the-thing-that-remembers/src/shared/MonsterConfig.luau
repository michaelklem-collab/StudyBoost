--!strict
-- How the Remnant behaves from chapter to chapter. fear is the chapter's number in its plan.
export type Mood = { sights: number, gap: number, watch: number, near: number, stalk: number, hunts: number, mimic: number, stage: number }
local C = {}
C.STATES = { "Dormant", "Observing", "Mimicking", "Investigating", "Stalking", "Hunting", "Reconstructing", "Retreating" }
C.HUNT, C.STALK, C.SEARCH = 14.5, 7, 6.5 -- studs a second; a player walks 10 and runs 17
C.WARN = 3 -- seconds it stands and stares before it runs
C.CATCH = 4.2
C.REST = 200 -- seconds of peace after a chase
C.MOOD = {
	[0] = { sights = 0, gap = 999, watch = 2, near = 34, stalk = 0, hunts = 0, mimic = 0, stage = 1 },
	[1] = { sights = 1, gap = 260, watch = 0.9, near = 30, stalk = 0, hunts = 0, mimic = 0.2, stage = 1 },
	[2] = { sights = 2, gap = 220, watch = 1.2, near = 26, stalk = 0.3, hunts = 0, mimic = 0.35, stage = 2 },
	[3] = { sights = 3, gap = 180, watch = 1.6, near = 22, stalk = 0.55, hunts = 1, mimic = 0.4, stage = 3 },
	[4] = { sights = 2, gap = 190, watch = 2, near = 20, stalk = 0.5, hunts = 1, mimic = 0.4, stage = 4 },
} :: { [number]: Mood }
return C
