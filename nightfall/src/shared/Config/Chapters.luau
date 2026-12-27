--!strict
-- The chapters, as the menu shows them. The places and events are in Server/Chapters.

local Chapters = {}

export type Chapter = { id: number, name: string, line: string, about: string, par: number }

Chapters.list = {
	{ id = 1, name = "THE ENTRANCE", line = "Somebody left the lights on.", about = "Ground level. Find a way in, and a way down.", par = 300 },
	{ id = 2, name = "THE EXPERIMENTS", line = "Forty-one sleepers. Forty-two patterns.", about = "Sub-level 1. The sleep laboratory. Something is in the ducts.", par = 420 },
	{ id = 3, name = "THE LOWER LEVEL", line = "The lit way goes round and round.", about = "Sub-level 2. Tunnels, black water, and a man who makes no sound.", par = 480 },
	{ id = 4, name = "THE SIGNAL", line = "If it is your own voice, put the headphones down.", about = "Sub-level 3. Trace the broadcast. Not everything you hear is real.", par = 420 },
	{ id = 5, name = "THE SOURCE", line = "It remembers this place. Almost.", about = "Three hundred and seventeen metres down.", par = 480 },
	{ id = 6, name = "THE FINAL NIGHT", line = "It is three o'clock in the morning, 1997.", about = "Everybody is here. Decide.", par = 600 },
} :: { Chapter }

-- Outside the story: open every weekend, and all through October and early November.
Chapters.shift =
	{ id = 7, name = "THE NIGHT SHIFT", line = "Sit in Hale's chair. Notice what changes.", about = "Hold the station from midnight to six. Things move. Put them right.", par = 360 } :: Chapter

function Chapters.of(id: number): Chapter
	return if id == 7 then Chapters.shift else Chapters.list[id]
end

function Chapters.shiftOpen(now: number): boolean
	local day = os.date("!*t", now) :: any
	return day.wday == 1 or day.wday == 6 or day.wday == 7 or day.month == 10 or (day.month == 11 and day.day <= 9)
end

return Chapters
