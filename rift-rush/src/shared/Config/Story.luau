--!strict
-- The story of Everhum, told in twenty short pages of an old journal. One page can be
-- found per rift, always the next one, so everybody reads it in order.
--
-- The rules of the game are part of it: why a boop makes friends, why rifts last three
-- minutes, why the temple has drums, and who the Whoopsie really is.

export type Chapter = { name: string, reward: { kind: string, id: string, text: string }, pages: { string } }

local chapters: { Chapter } = {
	{
		name = "The One Land",
		reward = { kind = "title", id = "Page Turner", text = "Title: Page Turner" },
		pages = {
			"If you've found this: hello! I'm Pim. I was the smallest Keeper, so they gave me the smallest job. Write everything down. So here goes. The sky was not always full of islands.",
			"There was one land once. We called it Everhum, because it hummed. Stand still in the grass and you'd feel it in your knees. Every creature had its own note, and all the notes together held the ground up.",
			"That's what a boop is, by the way. It's the oldest question there is. It means: will you sing with me? They remember, even now. Boop one and watch its face.",
			"We Keepers kept the beat. Big drums, eight beats, dawn and dusk. I was only allowed to dust them. (I played them once, at night. Don't tell Tilly.)",
		},
	},
	{
		name = "The Quiet One",
		reward = { kind = "aura", id = "fireflies", text = "Aura: Fireflies" },
		pages = {
			"One creature never sang. Small, round, dark as the gap between stars. It came to every dusk song and sat at the back. I asked its name. It looked sorry, and didn't say.",
			'I asked the Elders what its note was. They looked in the big book. "It hasn\'t got one," they said, and shut the book. It was sitting right there. It heard.',
			"I should have said something. I'm writing this in ink so I can't rub it out. I should have said something.",
			"On the longest night, all of Everhum sang at once. And at the back, very quietly, the small one took a breath and tried to join in.",
		},
	},
	{
		name = "Whoops",
		reward = { kind = "hat", id = "keeper", text = "Companion hat: Keeper's Hood" },
		pages = {
			'What came out wasn\'t a note. It was a hole. A perfectly round hole in the middle of the song, and the sky fell into it sideways. Then, in the silence, a tiny voice. "Whoops."',
			"With a hole in the song, the land let go of itself. It didn't crash. It drifted apart, like a cake cut by someone very polite. By morning we each had an island.",
			"The rifts are the old places, trying to remember themselves. They don't always get it right. Floor made of slime? Gravity on its side? That's a place remembering wrong.",
			"A place can hold its breath for about three minutes. Then it forgets, and everything crumbles. So: look around, make friends, GET OUT. That's rule one. I've underlined it.",
		},
	},
	{
		name = "Lost Notes",
		reward = { kind = "trail", id = "starsong", text = "Trail: Starsong" },
		pages = {
			"The glittery dust is old song, dried out. And the odd-coloured creatures swallowed a stray note. Neon ones hum of Glitch City, crystal ones of Frostfall. Shadow ones swallowed a bit of the quiet. They're all right. Just far from home.",
			"I built a hideout high above the jungle, to look for the small one. The way up is a hollow log. Mind your head. And from up there, I saw it: going from rift to rift, pushing the pieces together with its tiny hands.",
			'It\'s been trying to fix everything. This whole time. On its own. Every time it gets close it gets nervous, and there\'s another hole. "My bad," it says, to nobody. "Was that yours?"',
			"I went down to say sorry. It fled. Fair enough. In all its life, nobody had ever run towards it before. Somebody should.",
		},
	},
	{
		name = "The Ninth Beat",
		reward = { kind = "portal", id = "everhum", text = "Portal: Everhum" },
		pages = {
			"I've been humming the old song, the bits I remember, and something bothered me. So I counted on my fingers. The song has nine beats. We only ever played eight.",
			"The ninth beat is silence. A rest. It was always there, and we'd been stamping over it for a thousand years. A song with no rests isn't a song. It's just noise in a hurry.",
			"So it did have a note. Its note is the quiet one. The breath before everybody comes in. We told the one creature who could hold the song together that it didn't belong in it.",
			"My knees are done with jumping, so this part is yours. Make friends with every last one of them. And when you meet the small round one, don't chase it. Boop it. Ask the oldest question. Then leave it room to answer. With love, Pim.",
		},
	},
}

local pages: { { text: string, chapter: number } } = {}
for i, chapter in chapters do
	for _, text in chapter.pages do
		table.insert(pages, { text = text, chapter = i })
	end
end

-- Echoes: the second half of the story, heard at the old places in the Wilds, in whatever
-- order you find them. Each is somebody who stayed below when the land let go. The last
-- one can only be heard when the others have been.
export type Echo = { id: string, name: string, who: string, text: string }
local echoes: { Echo } = {
	{
		id = "lowhum",
		name = "Everybody Waves",
		who = "Marl, who kept the inn",
		text = "Not all of it went up, you know. They always tell it as if it did. The middle of Everhum stayed right here with its feet on the floor, and so did we. That first morning we stood in the road, looked up at the undersides of our neighbours' gardens, and waved. Somebody waved back. We've done it every morning since.",
	},
	{
		id = "lake",
		name = "The Ferry Without a Lake",
		who = "Old Dorrin, ferryman",
		text = "Half my lake left. The bottom half stayed. My best friend went up with the top half, still paddling, and I could hear him shouting that he'd be back for the oars. I keep them oiled. If you meet a very large beak up there, tell it I'm not cross.",
	},
	{
		id = "bell",
		name = "The Bell That Rang Itself",
		who = "Hesper, bell keeper",
		text = "I didn't ring it that night. Nobody did. It rang once by itself, the same moment the sky went in. I've thought about it for a long time, up here with the snow. Bells ring when something hits them. So I don't think that note was nothing. I think it was the biggest note there's ever been, and it was too low for us to hear.",
	},
	{
		id = "ember",
		name = "Field Notes, Slightly Burnt",
		who = "Professor Quill",
		text = "Day 40. The mountain hums. Day 41. It hums eight beats and skips one. Day 42. I have told everybody and nobody is excited. Day 43. It isn't skipping. It's LISTENING. Day 44. My other boot has melted. Worth it.",
	},
	{
		id = "raceway",
		name = "First Place",
		who = "Nyoom's daughter, Dash",
		text = "Mum was sent to get help. She was the fastest there was, so she ran so fast that she ran right off the edge, and she just kept going. She's a captain now, up there. She doesn't remember who she was fetching help for. It was me. I built this track so I'd be fast enough to go up and tell her I'm fine.",
	},
	{
		id = "arch",
		name = "What the Wind Left",
		who = "nobody signed this one",
		text = "I tried to put it back. I pushed two pieces together here and held them until my hands shook. They stayed up, but there was a hole in the middle again. There's always a hole in the middle. A lady came by with a picnic and said it was the most beautiful thing she'd ever seen. I hid until she'd gone. I think about it all the time.",
	},
	{
		id = "choir",
		name = "Rehearsal",
		who = "The Tidewater Choir",
		text = "We kept its chair. Third row, at the back. The Elders said to take it away and we said yes, yes, of course, and we didn't. When the tide comes in, the water sings all our parts, and there's one gap in every line exactly as long as a breath. We used to think that was the water getting it wrong.",
	},
	{
		id = "harbour",
		name = "Any Day Now",
		who = "Bess, harbour master",
		text = "A small dark round visitor comes on foggy nights. It doesn't speak. It straightens the ropes, moves the boats closer together, and it's always gone by morning. I leave a lamp out and a biscuit. The biscuit goes. Last week it left me a pebble. It's a very good pebble.",
	},
	{
		id = "elder",
		name = "Rings",
		who = "Pim, much later",
		text = "Found you! I knew you'd come down. I'm old now and I live by the tree. You can read a tree's whole life in its rings, did you know? Thick for good years, thin for bad. There's one from the longest night that isn't there at all. Just a smooth little gap. And the tree grew round it, and it's the strongest part of the trunk.",
	},
	{
		id = "stones",
		name = "Eight of Us",
		who = "The Elders, together",
		text = "We each raised one stone here, to say that we were wrong. It took us thirty years to agree on the word. Then we dug one more place and left it open. Travellers ask when we'll finish. It is finished. We're not missing a stone. We're keeping a seat.",
	},
}
local finale: Echo = {
	id = "ninth",
	name = "The Ninth Stone",
	who = "in very small, very careful letters",
	text = "whoops. hello. i heard you go to all the places. you were quiet at the end of every one. nobody does that bit. i was here the whole time, i just didn't want to be in the way. i have brought my stone. it is only a little one. they left me so much room. you can sit too, if you like. listen. this is my favourite part.",
}
local echoById: { [string]: Echo } = { [finale.id] = finale }
for _, echo in echoes do
	echoById[echo.id] = echo
end

-- One thing about each creature that its card tells you once you've met.
local creatures: { [string]: string } = {
	blobble = "The first note anyone learns. Every song in Everhum started on a blorp.",
	rockroach = "Picking up the pieces of the old land, one pebble at a time. It has a plan. It won't share it.",
	fernip = "Its roots still point to where the middle of Everhum used to be.",
	puddlop = "Keeps a mouthful of the last rain that fell on everybody at once.",
	nutterfly = "Was meant to be a tree in the Keepers' garden. Saw the sky and changed its mind.",
	snorkle = "Slept through the end of the world. Nobody has found a kind way to tell it.",
	zoomling = "On the night of the hole it was sent to fetch help. It's still going.",
	cloudcat = "Rains a little whenever it thinks of home. So, most days.",
	toucanoe = "Ferried folk across the great lake. There's no lake now. It's keeping the beak ready.",
	twigglet = 'Pim\'s best friend. It swears it hid the journal pages "somewhere safe".',
	bongopher = "Learned the eight beats by listening under the temple floor. Always felt one was missing.",
	moonmoth = "Follows the one light it can see from every island at once.",
	glitchpup = "Fell out of Glitch City when the map tore. Its owner is still calling. It can h-hear.",
	pangolump = "Curled up on the longest night and rolled for a year. Regrets nothing.",
	mangobo = "Hugged as many islands as it could reach when they began to drift. That's why its arms are long.",
	orchidrake = "Guards the last flower that opened when Everhum was whole.",
	jellyphant = "Remembers every single name. Remembers one creature that never gave one.",
	kingslime = "Nobody crowned it. It found the crown in a rift, and nobody's had the heart to ask.",
	slothunder = "Was winding up for one big note on the longest night. Still winding up.",
	snowbun = "The Keepers' children built one the winter before the hole. It waited till nobody was looking, and has been looking for them since.",
	penglider = "Saw the land lift off and took it as a dare.",
	chillipede = "Carries a bit of the old hearth from the inn at Lowhum. Every leg is keeping it lit.",
	foxicle = "Ran along the first aurora, the night the sky learned to sing without us.",
	yakicle = "Wore the bell from the pass, so travellers could find the road. It still walks the road. The road is gone.",
	yetiny = "Climbed the tallest mountain in Everhum to feel big. The mountain left. It stayed the same size, and minds less than it did.",
	bytefly = "Glitch City counts its people every night. The count is always one short. This one keeps checking.",
	toastbot = "Made breakfast for ninety on the morning of the hole. Still has it warm.",
	trashcoon = "Keeps what the city forgets: keys, umbrellas, one very small stone with nobody's name on it.",
	cathode = "Every screen in the city showed the same thing that night: a shape, waving. Cathode recorded it.",
	discodile = "The music stopped, so it became the lights.",
	bossum = "Built to be the end of the game. Decided it liked the middle.",
	whoopsie = "It isn't a hole in the song. It's the rest. It has been waiting a very long time to be asked.",
}

-- The folk of Skyhaven. `lines` are chosen by how many pages the player has found, so
-- the town keeps up with the story. `opens` is the window their button leads to.
export type Talk = { page: number, lines: { string } }
export type Townsfolk = { id: string, name: string, role: string, creature: string, stage: number, mut: string, hat: string, opens: string?, action: string?, talk: { Talk } }

local folk: { Townsfolk } = {
	{
		id = "tilly",
		name = "Tilly",
		role = "Keeper of the Hushlight",
		creature = "jellyphant",
		stage = 2,
		mut = "none",
		hat = "keeper",
		opens = "Journal",
		action = "Read the journal",
		talk = {
			{
				page = 0,
				lines = {
					"Welcome to Skyhaven! It's the biggest piece of the old land still in one piece.",
					"Pim's journal is scattered through the rifts. Bring me a page and I'll light a stone in the Great Ring.",
					"And down below, in the Wilds, the old places still hold echoes of the people who stayed. Go and listen.",
				},
			},
			{ page = 4, lines = { "He played the drums at NIGHT? I knew it. I never forget a noise.", "One more stone lit. Look up! The ring remembers." } },
			{ page = 8, lines = { "I remember it. Third row from the back. I waved, once. I should have gone over.", "Keep reading, dear. It gets sadder before it gets better." } },
			{ page = 12, lines = { "So that's what the hole was. All these years we called it a monster.", 'It said "whoops". Monsters don\'t say whoops.' } },
			{ page = 16, lines = { "On its own, all this time. Mending. Oh, my trunk's gone wobbly.", "If you see it, be gentle. It's only ever been shouted at." } },
			{ page = 20, lines = { "Nine beats. NINE. We were so busy keeping time that we never left any.", "The ring is whole. Listen. Hear how quiet it goes, just before it starts again?" } },
		},
	},
	{
		id = "barnaby",
		name = "Barnaby",
		role = "Market Master",
		creature = "toucanoe",
		stage = 2,
		mut = "none",
		hat = "tophat",
		opens = "Trade",
		action = "Trade",
		talk = {
			{
				page = 0,
				lines = {
					"SQUONK! Set up a stall, or walk up to anyone and press Trade.",
					"House rule: both of you press Ready, and if anything changes, you both press it again. No tricks in my market.",
					"You always keep one of every friend. Nobody trades away their last.",
				},
			},
		},
	},
	{
		id = "velvet",
		name = "Velvet",
		role = "Tailor",
		creature = "cloudcat",
		stage = 2,
		mut = "none",
		hat = "flowercrown",
		opens = "Shop",
		action = "Look around",
		talk = {
			{ page = 0, lines = { "Darling. Your companion is wearing NOTHING on its head.", "Hats, auras, trails. All for show, and what a show." } },
			{ page = 12, lines = { "I sewed a tiny hat for the small round one. In case it ever comes in.", "It would have to be a very quiet hat." } },
		},
	},
	{
		id = "snore",
		name = "Old Snore",
		role = "Oldest of Everhum",
		creature = "snorkle",
		stage = 3,
		mut = "none",
		hat = "nightcap",
		opens = nil,
		action = nil,
		talk = {
			{ page = 0, lines = { "zzz... is it dusk song yet? ...wake me for the good bit... zzz", "zzz... nice big land... lovely... all in one piece... zzz" } },
			{ page = 10, lines = { "zzz... eight beats and a breath... eight beats and a... zzz", "zzz... the little one always sat by me... warm... quiet... zzz" } },
			{ page = 20, lines = { "...oh. You asked it. Good. I'd been meaning to. ...zzz" } },
		},
	},
	{
		id = "nyoom",
		name = "Captain Nyoom",
		role = "Sky Ferry",
		creature = "zoomling",
		stage = 3,
		mut = "none",
		hat = "captain",
		opens = "Travel",
		action = "Take the ferry",
		talk = {
			{
				page = 0,
				lines = {
					"GOTTAGO! Need more traders? There's a whole other Skyhaven just for trading. I fly there. FAST.",
					"I was sent to get help, a while back. Can't remember who for. HOP ON!",
					"Somebody down in the Wilds has built a RACETRACK. Whoever it is, I like them. I like them a LOT. Funny, that.",
				},
			},
		},
	},
	{
		id = "sprocket",
		name = "Sprocket",
		role = "Rift Watcher",
		creature = "glitchpup",
		stage = 2,
		mut = "neon",
		hat = "",
		opens = "Rifts",
		action = "Open a rift",
		talk = {
			{ page = 0, lines = { "W00f! This gate g-goes to the jungle, and to Frostfall, and h-home. Glitch City, I mean. The door is unst-stuck!", "Bring friends in. Rifts like c-company." } },
			{ page = 12, lines = { "Three minutes per r-rift. I counted. Then it f-forgets. I don't f-forget. G00d boy." } },
		},
	},
}

local folkById: { [string]: Townsfolk } = {}
for _, person in folk do
	folkById[person.id] = person
end

local Story = { chapters = chapters, pages = pages, creatures = creatures, folk = folk, folkById = folkById, echoes = echoes, finale = finale, echoById = echoById }

-- What somebody says to a player who has found this many pages.
function Story.lines(person: Townsfolk, found: number): { string }
	local best = person.talk[1].lines
	for _, talk in person.talk do
		if found >= talk.page then
			best = talk.lines
		end
	end
	return best
end

return Story
