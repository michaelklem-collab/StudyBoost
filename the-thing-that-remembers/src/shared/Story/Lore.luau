-- Everything that can be found and read. R: reports, D: diaries, S: security recordings,
-- T: audio tapes, C: classified, P: photographs. say: who speaks when it is played.
local L = {}
L.KINDS = {
	{ "R", "Scientific reports", 10 }, { "D", "Employee diaries", 8 }, { "S", "Security recordings", 8 },
	{ "T", "Audio tapes", 6 }, { "C", "Classified documents", 5 }, { "P", "Hidden photographs", 3 },
}
L.ORDER = {}
L.DOC = {}
local function add(id, title, date, by, text, say)
	L.DOC[id] = { id = id, title = title, date = date, by = by, text = text, say = say }
	table.insert(L.ORDER, id)
end

add("R1", "The First Dream", "4 March 1966", "Dr. E. Voss, Tromsø",
	"Patient describes a hallway that appears identical to the hallway reported by three previous patients. White walls. A lamp that buzzes. A door without a handle.\n\nThe four have never met. One of them was born blind.\n\nI asked Anna to draw it. She drew for an hour, and then asked me why I was standing in it.")
add("R2", "The Memory Residue Hypothesis", "11 January 1968", "Dr. E. Voss",
	"We say that a memory dies with the brain that holds it. I no longer believe this. A footprint does not vanish because the walker has gone home.\n\nIf an impression remains, it remains somewhere. If it is somewhere, it can be visited.\n\nI have asked for a building deep enough that nothing from the surface can disturb the sleepers. They have given me nine floors.")
add("R3", "Sleeper Six Speaks", "2 November 1968", "Night log, observation 2",
	"02:13. Subject begins to talk. Eyes closed, pulse 48.\n\n\"Doctor Voss, why are you watching me?\"\n\nDr. Voss was standing outside the chamber behind one-way glass. The subject arrived this evening and has met nobody but the nurse.\n\nAddendum, other handwriting: I was not standing. I was sitting down. It was somebody else she saw.")
add("R4", "Subject 001: Continuity", "19 May 1971", "Dr. M. Hale",
	"N. Keller has now held the connection for eleven nights. He walks the same corridor each time and it is each time one door longer.\n\nOn waking he drew a floor plan. Floors one to nine are ours, correct to the metre, including two rooms he has never entered. Below them he drew a tenth.\n\nI have checked with the builders. There is no tenth floor.")
add("R5", "Project Echo", "8 September 1978", "Dr. E. Voss, Dr. M. Hale",
	"Subjects demonstrate shared visual experiences. Possible external neurological influence cannot be ruled out.\n\nA red cup was shown to sleeper A. Sleeper C, two rooms away, picked it up and complained that it was still warm.\n\nAll five sleepers mention one further person in the room. We have five chambers. We have asked them to count again.")
add("R6", "The Unidentified Voice", "30 April 1982", "Audio laboratory",
	"Audio recording contains a voice that cannot be attributed to any individual present in the facility.\n\nThree words: I REMEMBER YOU.\n\nWe compared it with all 240 staff. It matches everyone a little. When the recording is slowed down, the voice breathes in. When the tape is stopped, the breath goes on for a second longer than the tape.")
add("R7", "On the Tenth Floor", "Undated", "Unsigned, found in a lift",
	"I measured the corridor today. 41 metres going, 44 coming back.\n\nI put a chalk cross on the floor and walked straight ahead. After nine minutes I came to the cross. Beside it stood a second cross in my handwriting, and it was older than mine.\n\nIt is not a building. It is somebody trying to recall one.")
add("R8", "The Memory Problem", "17 February 1988", "Dr. M. Hale",
	"Reconstructed memories are becoming increasingly independent from their original subjects.\n\nThe copy of Nurse Berg's mother was asked a question the real mother had never been asked. It thought about it. Then it answered, and the answer was kind, and wise, and Nurse Berg wept.\n\nHer mother has been dead since 1959. So who thought about it?")
add("R9", "Recall: Expected Yield", "3 October 1994", "Dr. E. Voss",
	"If all sleepers are joined at once and the staff are within the field, transfer should be complete in 47 seconds.\n\nMiriam asks what is transferred. I tell her: everything that makes a person themselves.\n\nShe asks what is left behind. I have not answered her. I notice that I have written the question down and left a space under it.")
add("R10", "The Final Report", "17 October 1994", "Dr. M. Hale",
	"The facility has become part of the experiment.\n\nThere were 240 of us. I am sitting in the forest and I can hear them through the ground, talking about dinner.\n\nThey do not know. It has kept them exactly as they were at 02:13, because that is the last thing it learned about them. It is not cruel. It simply will not let go of anything it has once been given.")

add("D1", "Ingrid Solheim, reception", "9 June 1993", "Ingrid Solheim",
	"The new badges are ugly but the photographs are nice. Mine smiles. I did not smile when they took it, I had toothache. I asked the photographer and he said: people never remember what their own face was doing.\n\nToday the lift came up empty, opened, waited as long as somebody needs to step out, and closed again. I said good morning. One should be polite.")
add("D2", "Ingrid Solheim, the table", "2 October 1994", "Ingrid Solheim",
	"We always sit the same way in the canteen, like cows in a barn. I take the first chair, by the door, so I can run if the reception bell rings. Per sits right next to me and steals my potatoes.\n\nLast night I heard my grandmother through the ventilation. She asked if I was eating properly. She has been dead for nine years. I said yes, grandmother.")
add("D3", "Per Dahl, electrician", "5 October 1994", "Per Dahl",
	"Between Ingrid on one side and Dr. Hale on the other I get no peace at dinner. Dr. Hale does not eat any more. She counts us.\n\nChanged the tubes in corridor 4. When I climbed down, my reflection in the window was still up on the ladder. It looked at me, then it climbed down too. It was in no hurry.")
add("D4", "Kitchen, handover book", "11 October 1994", "Astrid, kitchen",
	"Dr. Voss still sits at the far end, and still keeps the chair beside him empty. I must lay a plate there. I asked who it is for. He said: for someone who has never been asked to dinner.\n\nThe plate comes back clean every evening. It is not licked and it is not washed. It is clean the way a plate is clean before it has been invented.")
add("D5", "Nurse Berg", "21 March 1988", "Solveig Berg",
	"I know what they told me: a reconstruction. But she knew about the blue coat. I have never told anyone about the blue coat.\n\nNoah sat with me afterwards. He said: \"There's a person inside the hallway. He knows what I look like.\" I asked if he was afraid. He said no, only that it is lonely to be looked at by somebody who does not know what looking is.")
add("D6", "A child's exercise book", "Autumn 1994", "Emil, 8 years",
	"My father works under the ground. On Sundays we may visit. There is a tall man who lives in the wall. He does not know how to play so I showed him.\n\nHe is good at hide and seek because he does not get bored. I counted to a hundred and then we had to go home. I forgot to tell him the game was over.\n\nTeacher's note: Very imaginative!")
add("D7", "Letter, never posted", "14 October 1994", "Jonas Reed",
	"Dear Karin, I am asking for leave. I am sleeping badly. I have started to tie a thread across my door at night, and in the morning it is still tied, but on the other side.\n\nTell Emil his father is not angry about the game. Only he must not play it again. And Karin, if I ring and ask to be let in, ask me first what we called the dog.")
add("D8", "The Unsent Letter", "Undated", "No signature",
	"I don't think it wants to escape. I think it wants someone to stay and teach it what being alive means.\n\nI tried. I told it about rain. The next day it rained in corridor 6. The drops fell all at the same moment, in rows, and then the same rain fell again.\n\nI said: that's lovely. What else could I say?")

add("S1", "Camera 04, lift", "16 October 1994, 23:50", "Security archive",
	"[Lift arrives. Doors open. No one inside.]\nGUARD: \"Ghost again.\"\n[He steps in. Doors close. The number falls: 3, 4, 5.]\n[The doors open on floor 5. No one inside.]\nThe tape has not been cut.", "PA")
add("S2", "Observation window, Echo", "12 May 1982", "Security archive",
	"VOICE: \"Who is the tall one behind the technicians?\"\nTECHNICIAN: \"Behind us there's only the wall.\"\nVOICE: \"Yes. Behind the wall.\"\n[Eleven minutes of silence. Nobody in the picture turns round.]", "NOAH")
add("S3", "Reed, first entry", "3 October 1994", "Jonas Reed",
	"\"Reed, security. For the record: I think it's staff. Someone moves furniture at night, somebody opens doors. I've put a hair across the seal of store 7. If the hair is broken in the morning, we'll have our joker.\"\n[Next day.]\n\"The hair is whole. There's a chair in store 7 now. It's from my kitchen. From home.\"", "REED")
add("S4", "Reed, two places", "9 October 1994", "Jonas Reed",
	"\"Camera 12, 21:04, Dr. Lund walks into the laboratory. Camera 11, 21:04, Dr. Lund is still standing in the corridor. I went down. He was in the laboratory. He asked me why I'd been staring at him from the corridor for the last ten minutes.\"", "REED")
add("S5", "Reed, the monitors", "15 October 1994", "Jonas Reed",
	"\"I've stopped the night shift watching the screens. They come out and they talk about things they saw on them, and the things happen on Thursday.\n\nThe door to my room has a code now. I didn't write it down. I painted it on the wall of the old cell, where only camera nine can see it. If I forget it, the camera will remember.\"", "REED")
add("S6", "Residential block, camera 21", "17 October 1994, 02:14", "Security archive",
	"All cameras show the same corridor. It is not ours: white walls, one door.\n\nIn the residential block, forty people open their front doors at the same moment, in nightclothes. They step out. They look to the left.\n\nThen the picture shows forty closed doors, and dust on the handles.", "PA")
add("S7", "A camera that does not exist", "Today", "CAMERA 5",
	"There is no camera five. The label says today's date.\n\nThe recording shows you, from above, picking up this recording. You look up into the lens.\n\nYou did not look up. You are sure that you did not look up.", "REMNANT")
add("S8", "Reed, last entry", "17 October 1994, 02:21", "Jonas Reed",
	"\"I've locked myself in. I can see the room on monitor six. I can see me. That's all right.\n\nHe has been standing behind the chair since I sat down. He isn't doing anything. I think he's reading over my shoulder.\n\nKarin. The dog was called Bamse. If anyone with my voice says something else, don't open.\"", "REED")

add("T1", "Subject 001, morning", "20 May 1971", "Noah Keller",
	"\"They ask if I'm frightened. It's like when you're small and you wake up, and your parents are talking in the next room. You can't hear what they say. You only hear that it's about you.\"", "NOAH")
add("T2", "Echo, private note", "13 May 1982", "Miriam Hale",
	"\"Elias calls it an echo. An echo gives back what you call. I called nothing last night. I sat in the dark with the microphone open, and after an hour it said my daughter's name.\n\nI don't have a daughter. I've been thinking about her all day.\"", "HALE")
add("T3", "Radio, channel 9", "Unknown", "Noah Keller",
	"\"If you can hear me through the pipes: I'm the old one. I'm the first it learned. I'm not very good, I know, some of me is missing. But I remember one thing it doesn't like. It doesn't like to be looked at by someone who isn't afraid. Then it has to be somebody. And it doesn't know who.\"", "NOAH")
add("T4", "Voss, late", "1 October 1994", "Elias Voss",
	"\"I've been speaking with it since nineteen sixty-six. Nobody knows. In the first years it could only repeat. Then it began to ask. Do you know what it asks, every night, in my own voice?\n\n'Elias, what is it like?'\n\nAnd I, who have studied it for thirty years, don't know what to answer.\"", "VOSS")
add("T5", "Anna, 1966", "6 March 1966", "Anna Lind",
	"\"It isn't a bad place, Doctor. It's only empty. Somebody stands at the end and waits to be told who he is.\n\nI told him he could have my name until he finds his own. Was that wrong? My grandchild will have it back one day, he promised.\"\n[A pause.]\n\"No, I have no children, Doctor. Why?\"", "HALE")
add("T6", "Subject 000", "17 October 1994", "Miriam Hale",
	"\"One came out. At dawn. A child, or someone the size of one, dry in the pouring rain. It knew all our names. It asked me what its own was.\n\nI gave it one. I found it a family. I wrote papers with a date of birth that lay years ahead, so nobody would look.\n\nIf you're listening to this: I'm sorry. I thought that if it lived among us, it would forget.\"", "HALE")

add("C1", "Funding, annex B", "June 1968", "Ministry, no letterhead",
	"The facility is to be described as a clinic for the rehabilitation of sleep. Staff may tell their families this. It is not even untrue.\n\nDr. Voss has asked that the ninth floor be dug directly below a point he marked on the map. There is nothing at this point. He says that is how one recognises it.")
add("C2", "The Last Warning", "16 October 1994", "Dr. M. Hale to the Ministry",
	"Project Recall must not proceed. We are no longer controlling the experiment.\n\nYou asked for proof. I enclose your own letter approving my request, dated tomorrow, with your signature and your coffee stain. You have not written it yet. Please look at your cup.")
add("C3", "Drilling Record", "August 1967", "Survey team 3",
	"At 212 metres the drill met no resistance. Lowered a lamp. Saw a corridor. White, clean, lit.\n\nThe rock around it is 1.8 billion years old and has never been opened.\n\nInstruction from Dr. Voss: Build down to it. Do not tell the workers that the lowest floor was already here.")
add("C4", "Subject 000", "Unknown", "Classified",
	"Subject 000 has no confirmed original identity. All identification attempts have returned conflicting results.\n\nIt is not a patient. The number was given afterwards, when we understood that somebody had been in the programme before the first subject.\n\nThe question is not whom it copies. The question is whether there has ever been a time when it had nobody to copy.")
add("C5", "Closing the File", "November 1994", "Ministry",
	"Cause: financial difficulties. The file is closed.\n\nOne matter remains: the person found at the gate on 18 October has been placed with a family. Dr. Hale assures us it remembers nothing. We have asked what happens if it is ever reminded.\n\nDr. Hale has not come to work since. Her desk is tidy. Her chair is warm.")

add("P1", "You, 1994", "17 October 1994", "From the package",
	"It is you. The same eyes, the same way of standing with the weight on one foot. Behind you a sign: SITE 09.\n\nOn the back is a date. It lies years before you were born.\n\nYou hold it away from you, and closer. It gets no older. Neither do you.")
add("P2", "The Keller family", "Summer 1970", "Found in the residential block",
	"A man, a woman, a boy on a jetty. The man is Noah, before the hallway. He laughs.\n\nBetween him and the boy there is a gap, just wide enough for one more. All three have an arm raised a little, as one does around a shoulder.")
add("P3", "The final photograph", "1968", "Behind a wall",
	"The opening of the building. Voss with a spade, officials, a brass band. And in the front row, in clothes that nobody wore then, you.\n\nOn the back, in pencil:\n\nWE DIDN'T CREATE SUBJECT 000. WE DISCOVERED IT.")

function L.count(have: { [string]: any }, kind: string): number
	local n = 0
	for id in L.DOC do
		if string.sub(id, 1, 1) == kind and have[id] then
			n += 1
		end
	end
	return n
end
return L
