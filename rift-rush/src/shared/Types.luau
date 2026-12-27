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
	},
	equipped: { trail: string, portal: string, title: string },
	boosts: { [string]: number },
	daily: { day: number, missions: { MissionState }, bonus: boolean },
	stats: { [string]: number },
	milestones: { [string]: boolean },
	sinceNew: number,
	tutorial: number,
	settings: { music: boolean, sfx: boolean, lowfx: boolean },
	receipts: { string },
}

-- A pickup as it travels to clients: id, kind, position, and when it lands
-- (server time) if it is falling out of the sky.
export type Pickup = { id: number, kind: string, pos: Vector3, lands: number? }

export type Reply = { ok: boolean, err: string?, data: any }

return nil
