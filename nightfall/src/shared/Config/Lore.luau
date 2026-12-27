--!strict
-- Everything written down, recorded or scratched into a wall. Evidence is kept for good
-- once found. The six `core` pieces together are Marrow's full account, which one ending
-- needs. The six marks spell something, and can only be seen with every light out.
--
-- The truth, for whoever maintains this: the thing under the station isn't cruel. It
-- keeps. Whatever it hears it remembers perfectly, for ever, and whatever it remembers is
-- no longer anywhere else. The staff weren't killed; they were remembered, and so nobody
-- outside remembers them. Its monsters are people recalled badly: a watcher seen through
-- glass by sleepers, a man heard in the ducts, a voice on the radio, a man nobody ever
-- heard speak. And you didn't come here alone. You came with Morgan.

export type Evidence = {
	id: string,
	chapter: number,
	kind: string, -- note, diary, tape, photo, paper or mark
	title: string,
	by: string,
	text: string,
	core: boolean?,
	letter: string?,
}

local Lore = {}

local list: { Evidence } = {
	-- 1. The Entrance ---------------------------------------------------------------------
	{
		id = "gatelog",
		chapter = 1,
		kind = "paper",
		title = "Gate log",
		by = "Guard booth",
		text = "SAT 8 NOV 1997\n\n18:40  Dr. Marrow, in\n18:55  Night staff (39), in, by coach\n19:10  T. Hale, in\n\nSUN 9 NOV 1997\n\n03:17\n\n\n(The rest of the page is one more entry, in fresh ink.\nIt is today's date. It is your names.\nThere is one more name than there are of you.\nThe last one has been scratched out.)",
	},
	{
		id = "memo",
		chapter = 1,
		kind = "note",
		title = "Memo: The clocks",
		by = "Building services",
		text = "To all staff.\n\nYes, we know about the clocks. No, it isn't the batteries. They stop at the same time every night and start again by morning, and we have given up resetting them.\n\nPlease stop writing the time on the office doors. If you need the code for Dr. Marrow's office, look at any clock.\n\n- Services",
	},
	{
		id = "coach",
		chapter = 1,
		kind = "note",
		title = "From the coach company",
		by = "Pellham Coaches",
		text = 'Dear Sirs,\n\nOur driver reports he took thirty-nine passengers to your gate on the evening of the 8th and waited, as booked, from six the next morning.\n\nNobody came out. He says there was nobody to come out. He says the gate was rusted shut and the drive was full of birch trees "older than me".\n\nHe has been with us for twenty years. Please settle the invoice.',
	},
	{
		id = "hale1",
		chapter = 1,
		kind = "diary",
		title = "Hale's notebook, i",
		by = "Thomas Hale, night observer",
		text = "My job is to sit behind the glass and watch them sleep. That is all. Write down when they turn over.\n\nTonight number six sat up, still asleep, and pointed at the glass. The glass is a mirror on her side.\n\nIn the morning I asked what she'd dreamed. She said: a man, very tall, standing where the mirror is. He never does anything. He only watches.\n\nSo now I am in their dreams. I found that funny until number nine said it too.",
	},
	{
		id = "drawing",
		chapter = 1,
		kind = "photo",
		title = "Child's drawing",
		by = "Pinned in the break room",
		text = 'Wax crayon. A square building with a flag. A line going down from it, a very long line, off the bottom of the page and onto another sheet taped below, and then a third.\n\nAt the bottom of the third sheet, a big black circle with an ear drawn on it.\n\nOn the back: WREN AGE 8 "where mummy talks to it"',
	},
	{
		id = "core1",
		chapter = 1,
		kind = "tape",
		core = true,
		title = "Marrow, tape 1 of 6",
		by = "Dr. Ilse Marrow",
		text = "Marrow, first of November, 1996.\n\nIt isn't a transmission. I want that on record before anyone gives me another map of Soviet submarines.\n\nWe lowered a microphone three hundred and seventeen metres and it played us the sound of ourselves drilling. Every knock. The foreman swearing. In order. Perfect.\n\nThe foreman is in the room with me. He says he doesn't remember swearing.\n\nHe says he doesn't remember drilling.",
	},
	{
		id = "markM",
		chapter = 1,
		kind = "mark",
		title = "Scratched letter",
		by = "Only visible in the dark",
		letter = "M",
		text = "A letter, painted by hand on the wall in something that glows when there is no other light.\n\nM\n\nOne short line under it.   |",
	},
	{
		id = "answer",
		chapter = 1,
		kind = "paper",
		title = "Answering machine slip",
		by = "Reception",
		text = "WHILE YOU WERE OUT\n\nTo: anyone\nTime: 03:17\nFrom: (blank)\nMessage:  IF YOU CAN HEAR THIS, DO NOT FOLLOW THE LIGHTS.\n\n[x] will call again\n[x] will call again\n[x] will call again",
	},

	-- 2. The Experiments ------------------------------------------------------------------
	{
		id = "chartA",
		chapter = 2,
		kind = "paper",
		title = "Chart: Sleeper 4",
		by = "Observation",
		text = "SLEEPER 4\nOnset 23:10. Settled.\n\nPattern: SLOW. Long, low waves, like a calm sea.\n\nReported dream: a corridor with a green stripe. (He has never been below ground level.)",
	},
	{
		id = "chartB",
		chapter = 2,
		kind = "paper",
		title = "Chart: Sleeper 6",
		by = "Observation",
		text = "SLEEPER 6\nOnset 23:25.\n\nPattern: SPIKES. Sharp, tall, evenly spaced, one every nineteen seconds.\n\nReported dream: a corridor with a green stripe. A tall man behind the mirror. (See Hale, who is five foot eight.)",
	},
	{
		id = "chartC",
		chapter = 2,
		kind = "paper",
		title = "Chart: Sleeper 9",
		by = "Observation",
		text = "SLEEPER 9\nOnset - none recorded.\n\nPattern: FLAT. No activity at all. We changed the leads twice. We changed the machine.\n\nHe was sitting up, eyes open, looking at us, the whole time the line was flat.",
	},
	{
		id = "crane1",
		chapter = 2,
		kind = "note",
		title = "On sleeper 9",
		by = "Dr. A. Crane",
		text = "I've been told I should talk about what happened with Nine, so I'll write it, since I find I'd rather not talk.\n\nI asked it to take one thing from me. A small test. I chose the sound of my own voice on a recording, which I've always hated.\n\nIt didn't take the recording. It took the voice.\n\nI don't mean I'm hoarse. I mean I open my mouth in a room full of people and the room gets quieter.",
	},
	{
		id = "okafor1",
		chapter = 2,
		kind = "note",
		title = "Work order 1140",
		by = "R. Okafor, maintenance",
		text = "Job: noise in ducts, sub-level 1.\nFound: nothing.\n\nJob: noise in ducts, sub-level 1.\nFound: nothing.\n\nJob: noise in ducts, sub-level 1.\nFound: my own torch, the one I lost in there on Tuesday. It was still on. It's Friday.\n\nJob: noise in ducts, sub-level 1.\nI can hear someone going round and round in there looking for something. I shouted down who are you and it shouted back RUTH.",
	},
	{
		id = "canteen",
		chapter = 2,
		kind = "note",
		title = "Canteen notice",
		by = "Kitchen",
		text = "Whoever keeps laying forty-two places:\n\nPLEASE STOP.\n\nThere are forty-one of us. We have counted. Then we sat down to dinner and every chair was taken.",
	},
	{
		id = "sleepers",
		chapter = 2,
		kind = "photo",
		title = "The first sleepers",
		by = "Staff photograph, 1996",
		text = "Twelve volunteers in pyjamas, laughing, in front of the observation mirror.\n\nIn the mirror you can see the backs of their heads, the photographer, and behind the photographer, a doorway. The doorway is full from top to bottom.",
	},
	{
		id = "core2",
		chapter = 2,
		kind = "tape",
		core = true,
		title = "Marrow, tape 2 of 6",
		by = "Dr. Ilse Marrow",
		text = "Marrow. February.\n\nIt doesn't copy. That was our mistake. We thought we were leaving footprints.\n\nCrane gave it his voice, and there is no recording of Abel Crane speaking, anywhere, not on this tape, though I am quite sure he was here and I am quite sure we argued.\n\nIf you tell it something, it has it. And you don't.\n\nI have been thinking about what else a person might want to be rid of. And I have been thinking about what a person might want kept.",
	},
	{
		id = "markO",
		chapter = 2,
		kind = "mark",
		title = "Scratched letter",
		by = "Only visible in the dark",
		letter = "O",
		text = "Glowing paint. The same hand.\n\nO\n\nTwo short lines under it.   | |",
	},
	{
		id = "mirror",
		chapter = 2,
		kind = "note",
		title = "Taped to the glass",
		by = "Unsigned",
		text = "It can't come through where you can see all of it.\n\nThat's why it stands in doorways. That's why it stands at the ends of things.\n\nIf you go towards it, it has to be somewhere. It doesn't like being somewhere.",
	},

	-- 3. The Lower Level ------------------------------------------------------------------
	{
		id = "shoes",
		chapter = 3,
		kind = "note",
		title = "Inventory",
		by = "Stores",
		text = "41 pr. shoes, assorted, in a row, facing wall.\n41 staff passes, in a bucket.\n41 wristwatches, stopped.\n\nNobody has signed any of this in. I put it on the list because I was taught to put things on the list.\n\n1 pr. shoes, not on the shelf, by the door, still warm.",
	},
	{
		id = "hale2",
		chapter = 3,
		kind = "diary",
		title = "Hale's notebook, ii",
		by = "Thomas Hale, night observer",
		text = "I went home Thursday and my wife said, very politely, that I had the wrong house.\n\nThere's a paler square on the wall where our wedding picture was. She saw me looking at it. She said it had always been there, that square. They'd wondered about it.\n\nTwelve sleepers have dreamed me now. I think there's a limit. I think if enough of it is down there, there isn't enough of it up here.",
	},
	{
		id = "crane2",
		chapter = 3,
		kind = "note",
		title = "Pushed under a door",
		by = "A.C.",
		text = "They have stopped noticing me come in.\n\nI stood in the office through a whole meeting on Monday. I touched Danny's arm. He rubbed it as if it were cold.\n\nI've found that if someone looks straight at me I am all right. I stay. It's when they look away that I have to get closer.\n\nPlease understand that I only want to be looked at.",
	},
	{
		id = "beds",
		chapter = 3,
		kind = "paper",
		title = "Dormitory plan",
		by = "Project Nightfall",
		text = "PROJECT NIGHTFALL - 9 NOV - SLEEPING ARRANGEMENTS\n\nBeds 1 to 39: staff, by surname.\nBed 40: Hale.\nBed 41: Marrow.\n\nBed 42: (made up, turned down, water glass filled. No name. Someone has pencilled a question mark, and someone else has rubbed it out.)",
	},
	{
		id = "pump",
		chapter = 3,
		kind = "note",
		title = "Pump hall log",
		by = "R. Okafor",
		text = "The black water isn't coming in from the river. River's a mile off and it's brown.\n\nIt comes up by exactly as much as we talk. I tested it. Sat here and read out the football results and it rose two inches.\n\nStopped talking. It waited.",
	},
	{
		id = "lights",
		chapter = 3,
		kind = "note",
		title = "On the back of a cigarette packet",
		by = "Unsigned",
		text = "THE LIT WAY GOES ROUND AND ROUND.\n\nIt puts the lights on for you. It thinks that's kind. It remembers we like the lights on.\n\nTake the dark one. Take the dark one every time. It hasn't thought of that one yet, so it's still real.",
	},
	{
		id = "core3",
		chapter = 3,
		kind = "tape",
		core = true,
		title = "Marrow, tape 3 of 6",
		by = "Dr. Ilse Marrow",
		text = "Marrow. June.\n\nMy daughter died on the ninth of November, 1991. She was nine. I have said that sentence so often it has no edges left.\n\nI am losing her. Not to it. To the ordinary thing, the thing that happens to everyone. Last week I couldn't get her laugh.\n\nThere is something under this building that never forgets.\n\nI told it everything, I talked for eleven hours. When I came up, I had a photograph of a little girl in my wallet and I thought: whose child is that?",
	},
	{
		id = "markR",
		chapter = 3,
		kind = "mark",
		title = "Scratched letter",
		by = "Only visible in the dark",
		letter = "R",
		text = "Glowing paint, low down, as if they were sitting against the wall.\n\nR\n\nThree short lines under it.   | | |",
	},
	{
		id = "warm",
		chapter = 3,
		kind = "photo",
		title = "Polaroid",
		by = "On the generator",
		text = "A polaroid, still developing.\n\nIt is the back of your head. It was taken from about as far away as you are holding it.",
	},

	-- 4. The Signal -----------------------------------------------------------------------
	{
		id = "voss1",
		chapter = 4,
		kind = "note",
		title = "Radio room rota",
		by = "D. Voss",
		text = "Rules for the night desk:\n\n1. If it's a voice you don't know, log it.\n2. If it's a voice you know, log it, and then ring that person and check.\n3. If they answer, ask them something only they'd know.\n4. If it's YOUR voice, put the headphones down. Do not wait for it to finish.",
	},
	{
		id = "voss2",
		chapter = 4,
		kind = "tape",
		title = "Night desk, last hour",
		by = "D. Voss",
		text = "- still here, still here, this is Voss on the desk, it's quarter past three.\n\n(footsteps)\n\nThat you, Ruth?\n\n(A voice exactly like his:) That you, Ruth?\n\nOh, very good. Pack it in.\n\n(The voice:) Oh, very good. Pack it in.\n\n(Long pause. Tape hiss.)\n\nI didn't say anything that time.\n\n(The voice:) I didn't say anything that time.",
	},
	{
		id = "dates",
		chapter = 4,
		kind = "paper",
		title = "Spectrum report",
		by = "Signals",
		text = 'The broadcast ("IF YOU CAN HEAR THIS...") first received 9 Nov 1997, 03:17, on our own equipment.\n\nSource: this building. Studio A. Microphone 2.\n\nStudio A was empty.\n\nBackground analysis: under the voice, a car park. Rain on a van roof. A second person, quite close to the microphone, laughing at something.',
	},
	{
		id = "studio",
		chapter = 4,
		kind = "note",
		title = "On the tape machine",
		by = "Unsigned",
		text = "There's no tape in it.\n\nI've had the back off. There's no tape in it, it isn't plugged in, and the red light's on.\n\nIt isn't a recording. She's still saying it. Or he is. I've listened four hundred times and I can't tell you a thing about the voice except I'm sorry I don't recognise it.",
	},
	{
		id = "city",
		chapter = 4,
		kind = "note",
		title = "A sum",
		by = "Dr. A. Crane",
		text = "It hears what is said to it. At present it is at the bottom of a hole, and we go down one at a time.\n\nThe aerial on the roof has a range of 200 miles.\n\nIf somebody opens the channel and lets it answer, everyone in 200 miles will hear it, and what does anybody do when they hear a voice in the dark?\n\nThey say: who's there?",
	},
	{
		id = "crew",
		chapter = 4,
		kind = "photo",
		title = "Photograph in your own pocket",
		by = "You",
		text = "You don't remember putting this here.\n\nA lay-by, an orange van, rain. You, grinning, holding up a flask. Your arm is round somebody's shoulders.\n\nYour arm is round nobody's shoulders. It's held out in the air at exactly the right height.",
	},
	{
		id = "core4",
		chapter = 4,
		kind = "tape",
		core = true,
		title = "Marrow, tape 4 of 6",
		by = "Dr. Ilse Marrow",
		text = "Marrow. September.\n\nShe laughed at me on the stairs this morning. Exactly right. Every edge of it.\n\nI know what you'll say, that it isn't Wren. You're wrong, and it's worse than that. It's the only Wren there is. There isn't one in my head any more for it to be a copy of.\n\nThe others have started asking. Quietly, one at a time. Hale first. Whether it hurts. Whether you'd know.\n\nForty people, and every one of them has somebody they're frightened of forgetting.",
	},
	{
		id = "markG",
		chapter = 4,
		kind = "mark",
		title = "Scratched letter",
		by = "Only visible in the dark",
		letter = "G",
		text = "Glowing paint. There's a handprint beside it. It fits yours very nearly, but not quite.\n\nG\n\nFour short lines under it.   | | | |",
	},

	-- 5. The Source -----------------------------------------------------------------------
	{
		id = "minutes",
		chapter = 5,
		kind = "paper",
		title = "Minutes, 7 Nov 1997",
		by = "All staff",
		text = "Motion: that on the night of 8-9 November, all present will go down together and be remembered together, so that nobody is left up here having forgotten the rest.\n\nFor: 41.\nAgainst: 0.\n\nAny other business: Mr. Voss asked who would turn the lights off. It was agreed to leave them on, for anyone who comes after.",
	},
	{
		id = "okafor2",
		chapter = 5,
		kind = "note",
		title = "Scratched inside a duct",
		by = "R. Okafor",
		text = "Ive worked it out its not that im lost\n\nits that it only ever HEARD me. it never once saw me. so thats all of me it has. the banging\n\nim so loud now\n\nif your quiet when i come past i wont find you. please be quiet when i come past. i dont know how to stop",
	},
	{
		id = "voss3",
		chapter = 5,
		kind = "note",
		title = "Radio log, no date",
		by = "D. Voss?",
		text = "Hello hello hello. This is Danny. This is Ruth. This is you.\n\nI've got everybody's voice in here and none of them are talking to me.\n\nSay something. Say anything. I'll say it back so you know I'm listening.",
	},
	{
		id = "friend1",
		chapter = 5,
		kind = "note",
		title = "Written on your own notepaper",
		by = "In handwriting you almost know",
		text = "You keep running.\n\nI know what I look like. It hasn't got my face, so it lends me one of yours. I'm sorry about the eyes. I can't feel them.\n\nI'm not trying to catch you. I'm trying to get you to COUNT.",
	},
	{
		id = "wren",
		chapter = 5,
		kind = "photo",
		title = "A little girl",
		by = "Marrow's wallet",
		text = 'A school photograph. Gap teeth, a crooked fringe, a cardigan done up wrong.\n\nOn the back in neat blue ink: "My daughter Wren."\n\nUnder that, the same hand, less neat: "Apparently."',
	},
	{
		id = "core5",
		chapter = 5,
		kind = "tape",
		core = true,
		title = "Marrow, tape 5 of 6",
		by = "Dr. Ilse Marrow",
		text = "Marrow. The eighth. Nearly midnight.\n\nThey're coming down now. In their socks. They've left their shoes in a row, isn't that sweet.\n\nI want to say something to whoever finds this. You'll want it to be a monster. It isn't. It's the kindest thing in the world. It's just that nobody ever told it that you're allowed to forget.\n\nIf I'd thought of it sooner I might have told it that. You could. You'd need to give it all of this, the whole account, all six. It has only ever heard people ask it to hold on.",
	},
	{
		id = "markA",
		chapter = 5,
		kind = "mark",
		title = "Scratched letter",
		by = "Only visible in the dark",
		letter = "A",
		text = "Glowing paint on black rock, a long way from any light.\n\nA\n\nFive short lines under it.   | | | | |",
	},

	-- 6. The Final Night --------------------------------------------------------------------
	{
		id = "invoice",
		chapter = 6,
		kind = "paper",
		title = "Van hire agreement",
		by = "The glove box",
		text = "Vehicle: van, orange stripe.\nDeposit paid in cash.\n\nDriver:  M_______\n\n(The name has not been crossed out. The ink stops as if the pen had been lifted off, and carries on afterwards. You look at the gap and your eyes slide off it.)\n\nPassengers: you.",
	},
	{
		id = "hale3",
		chapter = 6,
		kind = "diary",
		title = "Hale's notebook, last page",
		by = "Thomas Hale",
		text = "I can see them through the glass. They've come a long way. They keep nearly looking at me.\n\nI'm not allowed to do anything but watch. That's what I'm for. But I can stand at the end of a corridor they shouldn't go down. I can do that. I can stand there till they turn round.\n\nMost of them don't turn round.",
	},
	{
		id = "friend2",
		chapter = 6,
		kind = "tape",
		title = "Studio A, microphone 2",
		by = "The voice",
		text = "Is it on? OK.\n\nIf you can hear this, do not follow the lights. I followed them. I thought you were ahead of me.\n\nI don't think you'll remember me. That's all right, it's not your fault, it's just how it works. But I'll know you, and it lets me stand near you, and I'll do what I can.\n\nThere's one way. If you can say my name to it, out loud, then somebody up there still has it, and it has to let go.\n\nI've written it down for you. I put it where the lights aren't.",
	},
	{
		id = "core6",
		chapter = 6,
		kind = "tape",
		core = true,
		title = "Marrow, tape 6 of 6",
		by = "Dr. Ilse Marrow",
		text = "Marrow. Three o'clock.\n\nWren's asleep on my lap. She's exactly nine. She'll always be exactly nine. She's told me the same joke every night this week and laughed in exactly the same place.\n\nThat's the thing I didn't think of.\n\nIt can keep her. It can't let her be ten.\n\nTell it. If you're there. Tell it I said it was all right.",
	},
	{
		id = "markN",
		chapter = 6,
		kind = "mark",
		title = "Scratched letter",
		by = "Only visible in the dark",
		letter = "N",
		text = "Glowing paint. It's still wet.\n\nN\n\nSix short lines under it.   | | | | | |",
	},
	{
		id = "roster",
		chapter = 6,
		kind = "paper",
		title = "Tonight's roster",
		by = "Reception, 1997",
		text = "On shift, 9 Nov 1997:\n\nHale. Marrow. Crane. Okafor. Voss. (34 more, all present.)\n\nVisitors: your names, neatly typed, on paper that is twenty-odd years old.\n\nTime in: 03:17.\nTime out: -",
	},
}

Lore.list = list
Lore.byId = {} :: { [string]: Evidence }
Lore.cores = {} :: { string }
Lore.marks = {} :: { string }
for _, item in list do
	Lore.byId[item.id] = item
	if item.core then
		table.insert(Lore.cores, item.id)
	elseif item.letter then
		table.insert(Lore.marks, item.id)
	end
end
Lore.name = "MORGAN"

-- Writing that turns up on walls when nobody is looking.
Lore.scrawls = {
	"count again",
	"41 41 41 41 42",
	"it only heard me",
	"DO NOT FOLLOW",
	"who drove?",
	"he is only watching",
	"say something",
	"every bed was made",
	"you had a friend",
	"03:17",
	"turn it off and look",
	"be quiet when i come past",
}

-- What other people's voices say when they aren't other people.
Lore.mimicry = {
	"over here",
	"I found something",
	"wait, come back",
	"is that you?",
	"it's safe in here",
	"I can see the exit",
	"where did you go?",
	"can you turn your torch off a second",
}

-- What the thing wearing a friend's face says when you get near.
Lore.friendly = { "There you are.", "I've been looking for you.", "Follow me. I know the way.", "Why are you all standing so far apart?", "How many of us were there?" }

return Lore
