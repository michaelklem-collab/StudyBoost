--!strict
-- Shapes shared by server and client. Nothing here runs.

export type CreatureRef = { id: string, mut: string }
export type CreatureEntry = { n: number, stage: number, muts: { [string]: number } }
export type Decoration = { k: string, x: number, z: number, r: number }
export type MissionState = { id: string, progress: number, claimed: boolean }

export type Profile = {
	v: number,
	coins: number,
	dust: number,
	xp: number,
	level: number,
	rank: number,
	rankXp: number,
	creatures: { [string]: CreatureEntry },
	companion: CreatureRef,
	display: { CreatureRef },
	island: { tier: number, theme: string, deco: { Decoration }, jarAt: number },
	owned: {
		deco: { [string]: number },
		theme: { [string]: boolean },
		trail: { [string]: boolean },
		portal: { [string]: boolean },
		title: { [string]: boolean },
		hat: { [string]: boolean },
		aura: { [string]: boolean },
		vehicle: { [string]: boolean },
		paint: { [string]: boolean },
		skin: { [string]: boolean },
	},
	equipped: { trail: string, portal: string, title: string, hat: string, aura: string, vehicle: string, paint: string, skin: string },
	boosts: { [string]: number },
	daily: { day: number, missions: { MissionState }, bonus: boolean, notes: { number }, finds: { number } },
	stats: { [string]: number },
	milestones: { [string]: boolean },
	sinceNew: number,
	tutorial: number,
	story: { page: number },
	-- The land below: waystones touched, echoes heard, best race times and medals (1 to 3).
	wilds: { stones: { [string]: boolean }, echoes: { [string]: boolean }, best: { [string]: number }, medals: { [string]: number } },
	-- A trade this profile was in the middle of when it was last saved. See Data.
	swap: string?,
	settings: { music: boolean, sfx: boolean, lowfx: boolean, trades: boolean },
	receipts: { string },
}

-- A pickup as it travels to clients: id, kind, position, and when it lands
-- (server time) if it is falling out of the sky.
export type Pickup = { id: number, kind: string, pos: Vector3, lands: number? }

export type Reply = { ok: boolean, err: string?, data: any }

return nil
