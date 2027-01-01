#include "FFEnding.h"

namespace ff
{
const char* KindName(EndKind K) { static const char* const N[] = {"Normal", "Funny", "Secret", "Chaotic", "Disaster"}; return N[static_cast<int>(K)]; }

namespace
{
enum { Puff, Stars, Shards, Confetti, Coins, LinesB, Notes };
using A = Act;
/** Players stand in a row. */
std::vector<Actor> Row(A Does, float X, float Y, float Z, float Yaw, float Gap, std::vector<Actor> Rest)
{
	static const char* const Crew[] = {"crew0", "crew1", "crew2", "crew3", "crew4", "crew5"};
	for (int I = 0; I < 6; ++I)
	{
		const float Side = (I % 2 ? -1.0f : 1.0f) * static_cast<float>((I + 1) / 2) * Gap;
		Rest.push_back({Crew[I], Does, X + (I % 2 ? 20.0f : 0.0f), Y + Side, Z, Yaw, X + (I % 2 ? 20.0f : 0.0f), Y + Side, Z});
	}
	return Rest;
}
std::vector<Scene> Make()
{
	std::vector<Scene> L;
	L.push_back({EndDisaster, "The Flight From Hell", EndKind::Disaster, "You didn't get there. Nobody has ever not got there quite like you.", "", "Frequent faller", 30, "music_sad", {120, 140, 170}, .35f, 20,
		{{"stage_sea", 0, 0, 0}, {"wreck_tail", 300, -200, -60, 20, 2}, {"cloud", 2400, 1200, 900}, {"cloud", 2600, -900, 1100}},
		Row(A::Sad, 0, 0, 10, 180, 130, {{"m:raft", A::Hover, 20, 0, 0, 0, 20, 0, 0, 0, 0, 2}, {"attendant", A::Stand, 130, 260, 10, 200, 130, 260, 10}, {"m:chicken", A::Flap, -120, -120, 30, 200, -120, -120, 30}}),
		{{0, {-900, -500, 260}, {-700, -260, 180}, {0, 0, 90}, {0, 0, 90}}, {8, {-330, 60, 130}, {-300, -60, 130}, {60, 0, 90}, {60, 0, 90}}, {14, {-700, 0, 300}, {-2600, 0, 1200}, {0, 0, 60}, {0, 0, 0}}},
		{{1, "attendant", "On behalf of the crew, sorry about the aeroplane."}, {5, "crew0", "Which one?"}, {7.5f, "attendant", "All of them."}, {11, "crew1", "Are we at least near the airport?"}, {15, "attendant", "We ARE the airport now."}},
		{{.5f, "splash", Puff, 300, -200, 60}, {14, "horn_sad", -1}},
		{"The aeroplane .......... itself, briefly", "The sea .......... the sea", "No passengers were refunded"}});

	L.push_back({EndPerfect, "Perfect landing", EndKind::Normal, "Everybody survived, the aeroplane's in one piece, and you're where the ticket said.", "Arrive. Gently. All of you.", "Gold wings", 400, "music_win", {130, 205, 250}, .8f, 24,
		{{"stage_runway", 0, 0, 0}, {"airport", 2600, 0, 0, 180}, {"cloud", 4200, 2600, 1700}, {"cloud", 4200, -2400, 1500}, {"red_carpet", 700, 0, 2}, {"balloons", 620, 420, 0}, {"balloons", 620, -420, 0}},
		Row(A::Cheer, 620, 0, 0, 180, 110, {{"m:plane_whole", A::Stand, -6500, 0, 700, 0, -700, 0, 130, 0, 7}, {"pensioner", A::Dance, 900, 380, 0, 200, 900, 380, 0}, {"commuter", A::Cheer, 940, 250, 0, 190, 940, 250, 0}, {"child", A::Cheer, 920, -260, 0, 170, 920, -260, 0}, {"executive", A::Dance, 900, -400, 0, 160, 900, -400, 0}, {"captain", A::Bow, 480, -250, 0, 150, 480, -250, 0}}),
		{{0, {900, -1500, 200}, {500, -1300, 220}, {-3200, 0, 500}, {-700, 0, 150}}, {7.5f, {-100, -420, 190}, {-60, 420, 190}, {660, 0, 100}, {660, 0, 100}}, {15, {220, 60, 130}, {300, 0, 140}, {620, 0, 120}, {620, 0, 120}}, {20, {-600, -900, 500}, {-1500, -1900, 1100}, {500, 0, 100}, {300, 0, 100}}},
		{{1, "captain", "And we're... down? We're DOWN!"}, {8, "pensioner", "We landed! On PURPOSE!"}, {12, "child", "Can we do it again?"}, {15.5f, "crew0", "Absolutely not."}, {20, "captain", "Thank you for flying. We've no idea how you did it."}},
		{{6.5f, "screech", Puff, -900, 0, 20}, {8, "cheer", Confetti, 620, 0, 260}, {12, "pop", Confetti, 620, 300, 260}, {16, "cheer", Confetti, 620, -300, 260}, {20, "fanfare", Stars, 620, 0, 220}},
		{"Chief pilot .......... whoever was holding the stick", "Passengers' nerves .......... destroyed", "Luggage .......... in Norway"}});

	L.push_back({EndEscape, "Island escape", EndKind::Normal, "You crashed, you found every last part, you put it back together, and you left.", "What falls down can go up again.", "Coconut medal", 320, "music_island", {250, 190, 140}, .25f, 23,
		{{"stage_sea", 0, 0, -60}, {"isle", 0, 0, -40}, {"palm", -260, 320, 40, 20}, {"palm_bent", -120, -380, 40, 200}, {"campfire_set", -60, 60, 40}, {"cloud", 3800, 900, 800}, {"cloud", 3800, -1500, 1000}},
		{{"m:plane_patched", A::Stand, 300, 0, 260, 0, 6800, 0, 1900, 5, 20}, {"hermit", A::Wave, -140, 130, 40, 20, -140, 130, 40}, {"m:crab", A::Dance, -230, -110, 40, 10, -230, -110, 40, 0, 0, .7f}, {"m:monkey", A::Dance, -60, -190, 40, 20, -60, -190, 40}, {"crew0", A::Wave, 350, -40, 395, 180, 6850, -40, 2035, 5, 20}, {"crew1", A::Wave, 250, 40, 395, 180, 6750, 40, 2035, 5, 20}},
		{{0, {-900, -700, 260}, {-760, -420, 220}, {250, 0, 220}, {250, 0, 260}}, {6, {-520, 320, 130}, {-480, 200, 130}, {900, 0, 330}, {2600, 0, 800}}, {13, {-330, 160, 150}, {-320, 120, 150}, {-130, 120, 130}, {-130, 120, 130}}, {18, {-700, 0, 400}, {-1200, 0, 700}, {2000, 0, 800}, {3500, 0, 1000}}},
		{{1, "crew0", "Is that the last bolt?"}, {3.5f, "crew1", "It's the last bolt we FOUND."}, {7, "crew0", "WE'RE FLYING! It's mostly rope!"}, {13.5f, "hermit", "Forty years. And they only stayed a day."}, {17.5f, "hermit", "...they took my kettle."}},
		{{4.5f, "engine_start", Puff, 200, 0, 150}, {7, "cheer", Puff, 500, 0, 80}, {18, "fanfare", Stars, -140, 130, 220}},
		{"Glue .......... hope", "Rope .......... more rope", "The hermit's kettle .......... missing"}});

	L.push_back({EndEmergency, "Emergency landing", EndKind::Normal, "Half the aeroplane landed safely. Nobody's sure whose garden it is.", "Down is down.", "Bent wings", 260, "music_silly", {160, 215, 240}, .6f, 22,
		{{"stage_field", 0, 0, 0}, {"farmhouse", 900, 600, 0, 200}, {"fence", -300, 560, 0}, {"fence", 100, 560, 0}, {"scarecrow", 560, -420, 0, 160}, {"cow", 500, 250, 0, 200}, {"cow", 760, -160, 0, 150}, {"cloud", 3800, 300, 1200}},
		Row(A::Stand, 60, -180, 0, 20, 100, {{"m:plane_broken", A::Stand, -4200, 120, 900, 0, -500, 120, 110, 0, 5}, {"hermit", A::Point, 420, 30, 0, 190, 420, 30, 0}, {"attendant", A::Scream, -480, 60, 250, 0, 40, 60, 0, 4.4f, 5.4f}, {"commuter", A::Tumble, -500, -200, 300, 0, 150, -380, 20, 4.6f, 6}}),
		{{0, {700, -900, 180}, {600, -700, 200}, {-2400, 100, 600}, {-500, 100, 120}}, {6, {200, -560, 160}, {300, -420, 150}, {200, -60, 100}, {260, -30, 100}}, {13, {760, 190, 190}, {680, 150, 190}, {60, -130, 110}, {60, -130, 110}}, {18, {-300, -1400, 500}, {-500, -2200, 1000}, {0, 0, 50}, {0, 0, 50}}},
		{{1, "attendant", "Brace! Or don't! It's very soon!"}, {6.5f, "hermit", "That's my turnip field."}, {9.5f, "crew0", "Is this the airport?"}, {12, "hermit", "It's a TURNIP FIELD."}, {15, "crew1", "So no duty free, then."}, {18.5f, "hermit", "I've got turnips."}},
		{{4.8f, "crash", Shards, -500, 120, 60}, {5.2f, "thud", Puff, -350, 120, 20}, {10, "moo", -1}, {18, "moo", -1}},
		{"Turnips harmed .......... 412", "Cows alarmed .......... 2", "Parking fine .......... pending"}});

	L.push_back({EndWrongPlace, "Wrong destination", EndKind::Normal, "A lovely landing, in the wrong country.", "North is only a suggestion.", "Upside-down map", 260, "music_silly", {190, 220, 245}, .4f, 21,
		{{"stage_ice", 0, 0, 0}, {"snow_airport", 1000, 0, 0, 180}, {"snow_pine", 600, 700, 0}, {"snow_pine", 820, -640, 0}, {"ice_spike", -300, 720, 0}, {"plane_whole", -900, -500, 130, 20}},
		Row(A::Stand, 120, 0, 0, 0, 105, {{"m:penguin", A::Stand, 480, 90, 0, 180, 480, 90, 0, 0, 0, 1.2f}, {"m:penguin", A::Dance, 540, -60, 0, 180, 540, -60, 0}, {"m:penguin", A::Flap, 560, 210, 0, 180, 560, 210, 0}, {"m:penguin", A::Stand, 1200, -300, 0, 180, 420, -260, 0, 3, 14}, {"guest", A::Scream, -60, -230, 0, 10, -60, -230, 0}}),
		{{0, {-700, 500, 300}, {-560, 300, 240}, {200, 0, 100}, {300, 0, 100}}, {6, {330, -200, 130}, {350, -140, 130}, {100, 30, 110}, {100, 30, 110}}, {11, {180, 200, 130}, {220, 190, 120}, {500, 60, 60}, {500, 60, 60}}, {16, {-400, 0, 220}, {-900, 0, 500}, {600, 0, 100}, {600, 0, 100}}},
		{{1, "crew0", "Welcome to sunny Majorca!"}, {4, "guest", "I packed SANDALS!"}, {6.5f, "crew1", "Who was doing the map?"}, {9, "crew0", "There was a MAP?"}, {11.5f, "m:penguin", "Passports."}, {16, "m:penguin", "Anything to declare? Fish? You should have fish."}},
		{{11, "honk", -1}, {16, "honk", Notes, 480, 90, 120}},
		{"Navigator .......... nobody", "Sun cream used .......... 0 ml", "Customs officers .......... flightless"}});

	L.push_back({EndLegend, "Legendary pilot", EndKind::Normal, "One pilot, one aeroplane, one barrel roll, one perfect landing. They're naming a sandwich after you.", "Show off. Then land it.", "Diamond moustache", 500, "music_win", {70, 60, 120}, .1f, 23,
		{{"stage_runway", 0, 0, 0}, {"statue_base", 420, 0, 0}, {"airport", 2600, 0, 0, 180}, {"spotlight", 200, 520, 0, -60}, {"spotlight", 200, -520, 0, 60}, {"balloons", 700, 500, 0}, {"balloons", 700, -500, 0}},
		{{"m:plane_whole", A::Spin, -5000, -900, 1500, 0, 5000, 900, 1700, 0, 6}, {"crew0", A::Stand, 160, 0, 0, 180, 160, 0, 0}, {"m:statue_pilot", A::Stand, 420, 0, 90, 180, 420, 0, 90, 0, 0, 1.6f}, {"crew1", A::Cheer, 40, 260, 0, 120, 40, 260, 0}, {"crew2", A::Cheer, 40, -260, 0, 240, 40, -260, 0}, {"crew3", A::Dance, 130, 370, 0, 130, 130, 370, 0}, {"crew4", A::Dance, 130, -370, 0, 230, 130, -370, 0},
			{"executive", A::Cheer, 300, 300, 0, 200, 300, 300, 0}, {"commuter", A::Point, 60, -430, 0, 200, 60, -430, 0}, {"child", A::Cheer, 300, -280, 0, 160, 300, -280, 0}, {"captain", A::Bow, 250, 150, 0, 200, 250, 150, 0}},
		{{0, {0, -2200, 300}, {0, -2000, 300}, {-3000, -500, 1500}, {3000, 500, 1600}}, {6.5f, {-420, -240, 170}, {-400, 200, 170}, {250, 0, 130}, {250, 0, 130}}, {13, {-120, 30, 150}, {-60, 10, 150}, {160, 0, 140}, {160, 0, 140}}, {18, {-500, 0, 90}, {-420, 0, 60}, {400, 0, 260}, {400, 0, 330}}},
		{{1, "commuter", "Is the pilot doing a LOOP?"}, {7, "captain", "In thirty years I've never seen flying like it. Mostly I had my eyes shut."}, {12.5f, "child", "%s! Sign my sick bag!"}, {15.5f, "crew0", "I thought that lever was the windscreen wipers."}, {19, "captain", "To %s! The Legendary!"}},
		{{6, "whoosh", LinesB, 0, 0, 900}, {7, "cheer", Confetti, 200, 0, 300}, {13, "camera", Stars, 160, 0, 200}, {14, "camera", Stars, 160, 60, 180}, {19, "fanfare", Confetti, 400, 0, 500}},
		{"The Legendary .......... %s", "Stunts .......... accidental", "Statue .......... slightly too big on purpose"}});

	L.push_back({EndChickens, "Chicken airline", EndKind::Funny, "They were better at it than you. They've kept the aeroplane.", "Somebody ought to be at the front. Anybody.", "Golden egg", 300, "music_chicken", {140, 210, 250}, .7f, 23,
		{{"set_cockpit", 0, 0, 0}, {"cloud", 1500, 300, 100}, {"cloud", 1700, -350, 220}, {"cloud", 1600, 0, -60}},
		{{"m:chicken_captain", A::Sit, 120, -60, 60, 180, 120, -60, 60, 0, 0, 1.5f}, {"m:chicken", A::Flap, 120, 90, 60, 180, 120, 90, 60, 0, 0, 1.3f}, {"m:chicken", A::Flap, -60, 160, 0, 200, -60, 160, 0}, {"m:chicken", A::Dance, -100, -170, 0, 160, -100, -170, 0}, {"m:chicken", A::Flap, -160, 60, 0, 180, -160, 60, 0}, {"m:chicken", A::Dance, -240, 120, 0, 190, -240, 120, 0},
			{"crew0", A::Sad, -320, -70, 0, 20, -320, -70, 0}, {"crew1", A::Sad, -340, 60, 0, 0, -340, 60, 0}, {"crew2", A::Sad, -420, -160, 0, 10, -420, -160, 0}, {"crew3", A::Sad, -430, 150, 0, 0, -430, 150, 0}, {"crew4", A::Sad, -500, 0, 0, 0, -500, 0, 0}, {"crew5", A::Sad, -510, 100, 0, 0, -510, 100, 0}},
		{{0, {-330, 160, 170}, {-220, 130, 150}, {120, 0, 90}, {120, -30, 90}}, {6, {195, -190, 130}, {215, -120, 125}, {122, -60, 95}, {122, -60, 95}}, {11, {-60, 0, 160}, {-130, 20, 155}, {-380, 0, 115}, {-380, 0, 115}}, {16, {-560, 200, 230}, {-200, 250, 220}, {80, 0, 80}, {60, 0, 80}}},
		{{1, "crew0", "Excuse me, that's the pilot's seat."}, {4, "m:chicken_captain", "Bok."}, {6.5f, "m:chicken_captain", "BOK. Bok bok. Bok."}, {11.5f, "crew1", "It says we're ahead of schedule."}, {14, "crew0", "It says sit DOWN."}, {17, "m:chicken_captain", "Bok bok bok bok. (Thank you for flying Chicken Airlines.)"}, {20.5f, "crew0", "Honestly? Smoothest flight all day."}},
		{{4, "cluck", -1}, {6.5f, "cluck", Shards, 130, -60, 120}, {9, "cluck", -1}, {17, "cluck", Notes, 120, 0, 150}},
		{"Captain .......... Bok", "First officer .......... Bok bok", "In-flight meal .......... definitely not chicken"}});

	L.push_back({EndForever, "Infinite flight", EndKind::Funny, "You never did arrive. The film's on its nine thousandth showing.", "Round, and round, and round.", "Dusty boarding pass", 300, "music_lounge", {240, 150, 130}, .15f, 24,
		{{"set_cabin", 0, 0, 0}, {"cobweb", -120, 240, 200}, {"cobweb", 260, -240, 210, 90}},
		{{"crew0", A::Sit, 0, -120, 45, 180, 0, -120, 45}, {"crew1", A::Sit, 0, 120, 45, 180, 0, 120, 45}, {"crew2", A::Sit, 160, -120, 45, 180, 160, -120, 45}, {"crew3", A::Sit, 160, 120, 45, 180, 160, 120, 45}, {"pensioner", A::Dance, 330, 0, 0, 180, 330, 0, 0}, {"attendant", A::Stand, 700, 0, 0, 180, -200, 0, 0, 3, 20}, {"m:cactus", A::Stand, 160, -60, 46, 0, 160, -60, 46, 0, 0, 1.6f}},
		{{0, {-420, 30, 170}, {-340, 0, 160}, {160, 0, 100}, {160, 0, 100}}, {7, {-260, -60, 180}, {-225, -70, 180}, {0, -120, 150}, {0, -120, 150}}, {13, {-260, 60, 180}, {-225, 70, 180}, {0, 120, 150}, {0, 120, 150}}, {18, {-300, 0, 150}, {-700, 0, 260}, {200, 0, 110}, {200, 0, 110}}},
		{{1, "attendant", "Good evening. Or morning. We've stopped checking."}, {5, "attendant", "We'll be landing in approximately."}, {8, "crew0", "How long have we been up here?"}, {11, "crew1", "I came aboard as a child."}, {14, "crew1", "My cactus has grandchildren."}, {18.5f, "attendant", "Chicken or beef? It's the same chicken. He's called Martin."}},
		{{5, "bell", -1}, {18, "bell", Notes, -100, 0, 180}},
		{"Hours .......... yes", "Destination .......... no", "Films shown .......... one"}});

	L.push_back({EndMechanics, "Worst mechanics ever", EndKind::Funny, "It took off, which was the nice part.", "Nearly finished is a kind of finished.", "Left-over bolt", 260, "music_silly", {130, 200, 245}, .7f, 21,
		{{"cloud", 1600, 900, 300}, {"cloud", 2000, -900, -100}, {"cloud", 600, 1500, -300}},
		{{"m:plane_patched", A::Hover, 0, 0, 0, 0, 0, 0, 0}, {"m:jet", A::Tumble, 60, 420, -40, 0, -900, 900, -1800, 5, 9}, {"m:door_main", A::Tumble, 220, 90, 60, 0, -1400, 900, 300, 8, 11}, {"m:wheel", A::Tumble, 100, -40, -60, 0, -300, -200, -1600, 10, 13, 1.5f}, {"m:toilet", A::Tumble, -260, 0, 60, 0, -1600, -400, 700, 12, 15}, {"crew0", A::Scream, 120, 0, 190, 180, 120, 0, 190}, {"crew1", A::Point, -40, 0, 190, 20, -40, 0, 190}},
		{{0, {-700, -1100, 260}, {-400, -900, 200}, {0, 0, 40}, {0, 0, 60}}, {5, {500, 1100, 120}, {500, 1000, 160}, {60, 360, -40}, {0, 300, -300}}, {8, {420, 380, 300}, {380, 300, 280}, {40, 0, 120}, {40, 0, 120}}, {15, {-900, 300, 360}, {-1800, 600, 700}, {0, 0, 60}, {0, 0, 0}}},
		{{1, "crew0", "See? Good as new!"}, {3.5f, "crew1", "What are all these bolts for?"}, {6, "crew0", "That's fine. We've got another one."}, {9, "crew1", "The DOOR's gone."}, {11, "crew0", "Fresh air!"}, {13, "crew1", "WAS THAT THE TOILET?"}, {16, "crew0", "...somebody was in there."}},
		{{5, "pop", Shards, 60, 420, -40}, {8, "pop", Shards, 220, 90, 60}, {10, "pop", Puff, 100, -40, -60}, {12, "flush", Puff, -260, 0, 60}, {16, "horn_sad", -1}},
		{"Repairs .......... cosmetic", "Bolts left over .......... 61", "Person in the toilet .......... doing fine"}});

	L.push_back({EndBathroom, "Occupied", EndKind::Funny, "The whole crew got stuck in the toilets. The aeroplane landed itself, out of embarrassment.", "A very small meeting.", "Last sheet", 280, "music_lounge", {150, 210, 240}, .6f, 21,
		{{"set_bathroom", 0, 0, 0}},
		{{"crew0", A::Stand, 0, -40, 0, 180, 0, -40, 0}, {"crew1", A::Stand, 30, 60, 0, 180, 30, 60, 0}, {"crew2", A::Sit, 110, 0, 45, 180, 110, 0, 45}, {"crew3", A::Stand, 90, -95, 0, 170, 90, -95, 0}, {"crew4", A::Stand, 100, 100, 0, 190, 100, 100, 0}, {"crew5", A::Wave, 40, 0, 0, 180, 40, 0, 0}, {"attendant", A::Stand, -420, 200, 0, 0, -420, 200, 0}, {"pensioner", A::Dance, -460, 330, 0, 0, -460, 330, 0}, {"commuter", A::Dance, -490, 430, 0, 0, -490, 430, 0}},
		{{0, {-700, 320, 180}, {-640, 300, 170}, {-380, 250, 110}, {-380, 250, 110}}, {5, {-150, -20, 165}, {-140, 20, 160}, {60, 0, 110}, {60, 0, 110}}, {12, {-130, 60, 120}, {-120, 40, 120}, {60, -40, 120}, {60, -40, 120}}, {17, {-700, 320, 200}, {-900, 360, 260}, {-380, 250, 110}, {-380, 250, 110}}},
		{{1, "attendant", "They've been in there for forty minutes."}, {5.5f, "crew0", "The door opens INWARDS."}, {8, "crew1", "There isn't any inwards LEFT."}, {10.5f, "crew2", "Can everybody look at the ceiling, please?"}, {14, "crew0", "Wait. Who's flying?"}, {17.5f, "attendant", "We landed twenty minutes ago."}},
		{{3, "knock", -1}, {12.5f, "flush", Puff, 110, 0, 60}, {17, "knock", -1}},
		{"Elbows .......... everywhere", "Flushes .......... too many", "Queue .......... still there"}});

	L.push_back({EndRich, "Rich islanders", EndKind::Funny, "You found the treasure and decided that arriving is for poor people.", "You could leave. Or you could not.", "Diamond flip-flop", 600, "music_island", {110, 200, 240}, .8f, 22,
		{{"stage_sea", 0, 0, -60}, {"isle", 0, 0, -40, 0, 1.6f}, {"mansion", 420, 0, 40, 180}, {"pool", -120, 0, 42, 0, .6f}, {"palm", 200, 560, 40}, {"palm", 200, -560, 40}, {"gold_pile", 150, 300, 40}, {"gold_pile", 150, -330, 40, 90}, {"plane_planter", -620, 520, 40, 40}},
		{{"crew0", A::Dance, -120, 0, 62, 180, -120, 0, 62}, {"crew1", A::Wave, -40, 230, 40, 190, -40, 230, 40}, {"crew2", A::Dance, -40, -230, 40, 170, -40, -230, 40}, {"crew3", A::Cheer, 60, 130, 40, 180, 60, 130, 40}, {"crew4", A::Dance, 60, -130, 40, 180, 60, -130, 40}, {"crew5", A::Dance, 120, 0, 40, 180, 120, 0, 40}, {"attendant", A::Bow, -260, 300, 40, 230, -260, 300, 40}, {"m:crab", A::Dance, -260, -300, 40, 130, -260, -300, 40, 0, 0, .6f}},
		{{0, {-1500, -900, 500}, {-900, -500, 300}, {0, 0, 120}, {0, 0, 100}}, {7, {-500, 130, 190}, {-470, -130, 190}, {-80, 0, 150}, {-80, 0, 150}}, {13, {-620, 300, 190}, {-580, 260, 190}, {-240, 200, 135}, {-240, 200, 135}}, {17, {-700, 0, 200}, {-1800, 0, 900}, {0, 0, 100}, {0, 0, 0}}},
		{{1, "crew0", "Shouldn't we fix the aeroplane?"}, {4, "crew1", "It's a flower bed now. It's very happy."}, {7.5f, "crew0", "I've bought the sea."}, {10, "crew2", "Which one?"}, {11.5f, "crew0", "I didn't ask."}, {13.5f, "attendant", "Chicken or beef, your majesty?"}, {17, "crew1", "We did have a hundred other passengers, didn't we?"}},
		{{2, "coins", Coins, 150, 300, 160}, {7, "splash", Coins, -120, 0, 120}, {15, "coins", Coins, 150, -330, 160}},
		{"Net worth .......... one island", "Gold polish .......... the crab", "Passengers .......... they'll be fine"}});

	L.push_back({EndAbduction, "Alien abduction", EndKind::Secret, "The gentleman in 7B only wanted to go home. He's taken you with him.", "He lost something round.", "Lunar lapel pin", 700, "music_space", {16, 14, 44}, .05f, 25,
		{{"stage_moon", 0, 0, 0}, {"earth_far", 3200, -1600, 1500}, {"ufo", 300, 0, 520, 0, 2.2f}, {"crystal", 500, 520, 0}, {"crystal", 600, -600, 0, 40}},
		{{"m:plane_whole", A::Hover, -1600, 900, 1300, 20, 300, 0, 900, 0, 7, .5f}, {"alien", A::Wave, 200, 0, 0, 180, 200, 0, 0}, {"alien", A::Dance, 280, 170, 0, 190, 280, 170, 0}, {"alien", A::Dance, 280, -170, 0, 170, 280, -170, 0}, {"alien", A::Bow, 380, 60, 0, 180, 380, 60, 0, 0, 0, 1.3f}, {"crew0", A::Stand, -60, 0, 0, 0, -60, 0, 0}, {"crew1", A::Stand, -90, 120, 0, 0, -90, 120, 0}, {"crew2", A::Stand, -90, -120, 0, 0, -90, -120, 0}, {"crew3", A::Hover, -140, 240, 60, 0, -140, 240, 90}, {"crew4", A::Hover, -140, -240, 60, 0, -140, -240, 90}, {"crew5", A::Hover, -200, 0, 90, 0, -200, 0, 120}},
		{{0, {-1100, -900, 300}, {-900, -500, 260}, {-400, 300, 900}, {300, 0, 700}}, {7.5f, {-360, -200, 170}, {-330, -80, 160}, {160, 0, 110}, {160, 0, 110}}, {14, {40, 0, 130}, {70, 0, 130}, {200, 0, 120}, {200, 0, 120}}, {19, {-500, 300, 200}, {-1900, 900, 900}, {200, 0, 200}, {200, 0, 300}}},
		{{1, "crew0", "Is that the airport?"}, {4, "crew1", "It's got a beam."}, {8, "alien", "THANK YOU FOR FINDING MY CAR KEY."}, {11.5f, "crew0", "That orb was a CAR KEY?"}, {14.5f, "alien", "THE FLIGHT WAS MINE FROM THE START. I WANTED COMPANY."}, {19, "alien", "ALSO YOU ARE NOW EMPLOYEES. ORIENTATION IS NINE HUNDRED YEARS."}},
		{{5, "beam", LinesB, 300, 0, 600}, {8, "alien", Stars, 200, 0, 180}, {19, "alien", Confetti, 200, 0, 300}},
		{"Driver .......... 7B", "Parking .......... the Moon", "Snacks .......... beamed aboard"}});

	L.push_back({EndLaboratory, "The secret laboratory", EndKind::Secret, "The flight path was a maze and you were the mice. You've switched off the cheese.", "It isn't weather if somebody's making it.", "Visitor's badge", 700, "music_mystery", {20, 40, 44}, .3f, 24,
		{{"vault_lab", 0, 0, 0}, {"lab_machine", 620, 0, 0, 180, 1.5f}, {"maze_table", 120, 0, 0}, {"screens", 560, 520, 0, 210}, {"screens", 560, -520, 0, 150}},
		{{"scientist", A::Point, 260, 190, 0, 200, 260, 190, 0}, {"scientist", A::Scream, 380, -260, 0, 170, -900, -500, 0, 15, 20}, {"scientist", A::Scream, 420, 330, 0, 170, -900, 500, 0, 15, 21}, {"crew0", A::Stand, -150, 0, 0, 0, -150, 0, 0}, {"crew1", A::Stand, -180, 130, 0, 0, -180, 130, 0}, {"crew2", A::Stand, -180, -130, 0, 0, -180, -130, 0}, {"crew3", A::Point, -260, 230, 0, 0, -260, 230, 0}, {"crew4", A::Point, -260, -230, 0, 0, -260, -230, 0}, {"m:plane_whole", A::Hover, 120, 0, 150, 30, 120, 0, 150, 0, 0, .06f}},
		{{0, {-600, 300, 260}, {-420, 200, 220}, {300, 0, 120}, {300, 0, 120}}, {6, {-60, -220, 210}, {-40, -160, 200}, {120, 0, 110}, {120, 0, 110}}, {11, {20, 110, 140}, {40, 90, 140}, {260, 190, 125}, {260, 190, 125}}, {15, {-500, -420, 330}, {-560, 300, 330}, {300, 0, 130}, {300, 0, 130}}},
		{{1, "scientist", "Subjects are out of the maze. I repeat, the subjects are IN THE ROOM."}, {6.5f, "crew0", "That's our aeroplane. On a little stick."}, {9, "crew1", "And those are our little CHAIRS."}, {11.5f, "scientist", "Flight 404 was the longest study we've ever run. You were supposed to find the cheese."}, {15.5f, "crew0", "What happens if I unplug this?"}, {18, "scientist", "NO! Gravity's on the same socket!"}},
		{{15, "alarm", Shards, 620, 0, 200}, {16, "zap", Stars, 620, 0, 260}, {20, "crash", Puff, 620, 0, 160}},
		{"Subjects .......... you", "Control group .......... the chickens", "Cheese .......... real"}});

	L.push_back({EndCaptain, "The mysterious pilot", EndKind::Secret, "He'd been on that island all along. He wouldn't fly without the hat.", "He's very particular about headwear.", "The captain's moustache", 650, "music_island", {250, 180, 130}, .2f, 23,
		{{"stage_sea", 0, 0, -60}, {"isle", 0, 0, -40, 0, 1.4f}, {"captain_hut", 300, 260, 40, 200}, {"palm", 360, -260, 40}, {"palm_bent", -360, 420, 40}, {"campfire_set", 40, -120, 40}, {"plane_patched", -700, -820, 180, 60}},
		{{"captain", A::Bow, 140, 60, 40, 190, 140, 60, 40}, {"m:chicken", A::Dance, 240, -40, 40, 190, 240, -40, 40}, {"crew0", A::Stand, -90, 20, 40, 10, -90, 20, 40}, {"crew1", A::Stand, -130, 140, 40, 0, -130, 140, 40}, {"crew2", A::Stand, -130, -110, 40, 10, -130, -110, 40}, {"crew3", A::Cheer, -220, 220, 40, 0, -220, 220, 40}, {"crew4", A::Cheer, -220, -190, 40, 10, -220, -190, 40}, {"crew5", A::Cheer, -260, 40, 40, 0, -260, 40, 40}},
		{{0, {-700, 300, 240}, {-460, 200, 190}, {100, 50, 110}, {100, 50, 110}}, {5.5f, {-90, 190, 190}, {-50, 180, 190}, {140, 60, 150}, {140, 60, 150}}, {13, {190, -110, 190}, {170, -60, 190}, {-120, 20, 130}, {-120, 20, 130}}, {18, {-800, 600, 300}, {-1600, 1100, 700}, {0, 0, 100}, {0, 0, 80}}},
		{{1, "crew0", "You jumped out of a moving aeroplane."}, {3.5f, "captain", "I stepped out. For a hat."}, {6, "captain", "I've had a lot of time to think. Mostly about the hat."}, {10, "captain", "And now I'm ready to take you home."}, {13.5f, "crew1", "Do you know the way?"}, {15.5f, "captain", "I know A way."}, {18.5f, "captain", "Seat belts on! Does it have seats?"}},
		{{6, "wind", -1}, {10, "fanfare", Stars, 140, 60, 220}, {18.5f, "engine_start", Puff, -700, -820, 200}},
		{"Captain .......... reunited", "Hat .......... itself", "Years of back pay .......... three"}});

	L.push_back({EndHangar, "The hidden airport", EndKind::Secret, "There's been an airport inside the mountain the whole time. With a coffee shop.", "A mountain is a building if you have the card.", "Staff pass", 700, "music_mystery", {40, 46, 60}, .4f, 23,
		{{"vault_hangar", 0, 0, 0, 0, 1.3f}, {"plane_whole", 560, -560, 130, 150, .8f}, {"old_plane", 760, 560, 0, 200}, {"coffee_shop", 260, 640, 0, -90}, {"departures", 980, 0, 0, 180}},
		{{"executive", A::Wave, 380, 80, 0, 180, 380, 80, 0}, {"attendant", A::Bow, 360, -120, 0, 170, 360, -120, 0}, {"hermit", A::Stand, 900, 300, 0, 200, 100, 380, 0, 2, 20}, {"trader", A::Stand, 900, -260, 0, 200, 60, -360, 0, 1, 18}, {"alien", A::Stand, 1100, 120, 0, 200, 250, 300, 0, 6, 22}, {"crew0", A::Stand, -150, 0, 0, 0, -150, 0, 0}, {"crew1", A::Stand, -180, 130, 0, 0, -180, 130, 0}, {"crew2", A::Stand, -180, -130, 0, 0, -180, -130, 0}, {"crew3", A::Point, -280, 220, 0, 0, -280, 220, 0}, {"crew4", A::Point, -280, -220, 0, 0, -280, -220, 0}},
		{{0, {-700, 0, 130}, {-500, 0, 180}, {400, 0, 100}, {400, 0, 220}}, {6, {80, 20, 150}, {110, 10, 150}, {380, 20, 130}, {380, 20, 130}}, {13, {-20, 60, 140}, {0, 40, 140}, {-170, 0, 120}, {-170, 0, 120}}, {18, {-300, -600, 420}, {100, -700, 480}, {400, 100, 50}, {500, 100, 50}}},
		{{1, "crew0", "It's an airport. In a mountain."}, {3.5f, "crew1", "It's got a better coffee shop than ours."}, {6.5f, "executive", "Welcome to Gate Zero. All our missing flights arrive here in the end."}, {10.5f, "executive", "You're only three years late."}, {13.5f, "crew0", "Is my suitcase here?"}, {15.5f, "executive", "ALL the suitcases are here."}, {19, "attendant", "Now boarding: everywhere that isn't on a map."}},
		{{1, "door_big", LinesB, 0, 0, 200}, {6, "bell", -1}, {19, "bell", Confetti, 300, 0, 260}},
		{"Gate .......... 0", "Lost luggage .......... found", "Flat white .......... surprisingly good"}});

	L.push_back({EndSecretIsland, "The island on no map", EndKind::Secret, "Ninety degrees from sense, there's an island that hums. It's been waiting for people who can count to four.", "Four scraps make a direction.", "Blank map", 900, "music_space", {60, 40, 120}, .1f, 25,
		{{"stage_sea", 0, 0, -60}, {"isle", 0, 0, -40, 0, 1.8f}, {"monolith", 420, 0, 40, 180, 1.4f}, {"spiral_tree", 260, 520, 40}, {"spiral_tree", 240, -540, 40, 90}, {"crystal", -240, 560, 40}, {"crystal", -260, -560, 40, 120}, {"big_moon", 3200, 1200, 1500}},
		{{"m:big_beast", A::Hover, 420, 0, -700, 180, 420, 0, 60, 6, 11, 1.4f}, {"m:blob", A::Dance, 60, 260, 40, 200, 60, 260, 40}, {"m:blob", A::Dance, 60, -260, 40, 160, 60, -260, 40}, {"alien", A::Bow, 120, 150, 40, 190, 120, 150, 40}, {"crew0", A::Stand, -160, 0, 40, 0, -160, 0, 40}, {"crew1", A::Stand, -190, 130, 40, 0, -190, 130, 40}, {"crew2", A::Stand, -190, -130, 40, 0, -190, -130, 40}, {"crew3", A::Hover, -280, 230, 80, 0, -280, 230, 110}, {"crew4", A::Hover, -280, -230, 80, 0, -280, -230, 110}, {"crew5", A::Hover, -330, 0, 90, 0, -330, 0, 130}},
		{{0, {-1100, 700, 400}, {-800, 400, 260}, {200, 0, 150}, {300, 0, 150}}, {6, {-620, -140, 200}, {-700, -60, 190}, {300, 0, 260}, {420, 0, 360}}, {12, {20, 30, 190}, {0, 20, 190}, {-190, 0, 140}, {-190, 0, 140}}, {18, {-700, 0, 220}, {-2400, 0, 1300}, {300, 0, 200}, {300, 0, 200}}},
		{{1, "crew0", "The humming's stopped."}, {3.5f, "alien", "IT WAS NOT HUMMING. IT WAS SNORING."}, {8, "crew1", "The island's getting UP."}, {12.5f, "crew0", "Nobody is going to believe this."}, {15, "alien", "IT LIKES YOU. IT WILL CARRY YOUR AEROPLANE NOW."}, {19, "crew0", "So THIS is the real flight."}},
		{{6, "rumble", Puff, 420, 0, 60}, {9, "rumble", Stars, 420, 0, 300}, {12, "alien", Notes, 300, 0, 300}, {19, "fanfare", Confetti, 0, 0, 400}},
		{"The island .......... Susan", "Nap .......... nine thousand years", "Next adventure .......... Island survival"}});

	L.push_back({EndBetrayal, "Betrayal", EndKind::Chaotic, "It was one of you. It was always one of you.", "Trust everybody. That's what they'd want.", "Cracked mask", 450, "music_villain", {130, 50, 60}, .1f, 23,
		{{"stage_sea", 0, 0, -60}, {"isle", 0, 0, -40, 0, 1.3f}, {"wreck_wing", 420, 260, 40, 30}, {"wreck_tail", 480, -320, 40, 200}, {"dead_tree", -340, 420, 40}, {"cloud", 2400, 900, 900}, {"cloud", 2400, -900, 1000}},
		{{"crew0", A::Bow, 260, 0, 40, 180, 260, 0, 40}, {"crew1", A::Point, -60, 80, 40, 0, -60, 80, 40}, {"crew2", A::Point, -60, -80, 40, 0, -60, -80, 40}, {"crew3", A::Sad, -140, 190, 40, 0, -140, 190, 40}, {"crew4", A::Sad, -140, -190, 40, 0, -140, -190, 40}, {"crew5", A::Scream, -200, 0, 40, 0, -200, 0, 40}, {"m:jet_boat", A::Hover, 260, 420, 10, 0, 3000, 900, 10, 16, 22}, {"attendant", A::Stand, -40, 260, 40, 330, -40, 260, 40}},
		{{0, {-420, 200, 190}, {-380, -120, 190}, {100, 0, 110}, {100, 0, 110}}, {6, {30, -30, 190}, {70, -20, 190}, {260, 0, 155}, {260, 0, 155}}, {12, {200, 90, 200}, {170, 60, 200}, {-90, 0, 130}, {-90, 0, 130}}, {17, {-500, -400, 260}, {-800, -600, 500}, {300, 200, 60}, {2200, 700, 60}}},
		{{1, "crew1", "The wires were CUT. With scissors. From the CRAFT drawer."}, {5, "crew2", "Only one person had the craft drawer."}, {6.5f, "crew0", "Ah."}, {8.5f, "crew0", "I did it for the mileage points. ALL of the mileage points."}, {12.5f, "crew1", "%s! We shared a SANDWICH!"}, {17, "crew0", "It was a good sandwich! Goodbye!"}},
		{{6, "sting", LinesB, 260, 0, 160}, {12, "sting", -1}, {17, "engine_start", Puff, 260, 420, 40}},
		{"The traitor .......... %s", "Motive .......... points", "The sandwich .......... innocent"}});

	L.push_back({EndHero, "The unexpected hero", EndKind::Chaotic, "The one who broke nearly everything was the one who saved everybody. Nobody knows how to feel.", "Let them try. Just once more.", "Medal with a dent", 480, "music_win", {250, 200, 150}, .3f, 23,
		{{"stage_runway", 0, 0, 0}, {"podium", 240, 0, 0, 180}, {"airport", 2600, 0, 0, 180}, {"plane_broken", -200, 1200, 110, 330}, {"balloons", 420, 380, 0}},
		{{"crew0", A::Wave, 240, 0, 100, 180, 240, 0, 100}, {"captain", A::Stand, 180, 130, 0, 200, 180, 130, 0}, {"crew1", A::Sad, -60, 90, 0, 0, -60, 90, 0}, {"crew2", A::Sad, -60, -90, 0, 0, -60, -90, 0}, {"crew3", A::Stand, -120, 200, 0, 0, -120, 200, 0}, {"crew4", A::Stand, -120, -200, 0, 0, -120, -200, 0}, {"crew5", A::Stand, -150, 0, 0, 0, -150, 0, 0}, {"pensioner", A::Cheer, 60, -300, 0, 60, 60, -300, 0}, {"child", A::Cheer, 60, 320, 0, 300, 60, 320, 0}, {"m:medal", A::Hover, 190, 100, 130, 180, 190, 20, 230, 10, 13, 2}},
		{{0, {-420, -260, 200}, {-320, -120, 190}, {200, 0, 130}, {200, 0, 150}}, {6, {-30, 20, 260}, {10, 10, 260}, {240, 0, 235}, {240, 0, 235}}, {13, {170, 10, 300}, {160, 0, 290}, {-90, 0, 115}, {-90, 0, 115}}, {18, {-600, 300, 260}, {-1100, 600, 500}, {200, 0, 120}, {200, 0, 120}}},
		{{1, "captain", "%s. You broke the engine. Twice. You broke the OTHER engine."}, {6, "crew0", "I also broke the toilet."}, {8, "captain", "And then you pressed one more button, and it was the right one."}, {11, "captain", "Nobody is more surprised than this medal."}, {13.5f, "crew1", "I've got a burn in the shape of their face."}, {18, "crew0", "I'd like to thank the instructions. I've still got them. Unopened."}},
		{{6, "camera", Stars, 240, 0, 260}, {11, "fanfare", Confetti, 240, 0, 300}, {18, "crash", Shards, -200, 1200, 200}, {19, "horn_sad", -1}},
		{"Hero .......... %s", "Cause of most problems .......... also %s", "Insurance .......... cancelled"}});

	L.push_back({EndLastSecond, "Last second escape", EndKind::Chaotic, "The mountain exploded behind you. You didn't look back, mostly because the rear window had melted.", "Cut it finer.", "Singed eyebrow", 550, "music_chase", {236, 110, 70}, .1f, 22,
		{{"stage_sea", 0, 0, -60}, {"volcano_far", -4400, 0, -60, 0, 2}, {"lava_rock", -500, 500, -30}, {"lava_rock", -700, -600, -30, 40}},
		{{"m:plane_patched", A::Stand, -1500, 0, 160, 0, 3400, 0, 900, 0, 13}, {"m:lava_ball", A::Tumble, -4300, 0, 1500, 0, 300, 500, -60, 2, 5}, {"m:lava_ball", A::Tumble, -4300, 0, 1500, 0, 900, -500, -60, 4, 7}, {"m:lava_ball", A::Tumble, -4300, 0, 1500, 0, 1800, 300, -60, 6, 9}, {"m:lava_ball", A::Tumble, -4300, 0, 1500, 0, 2600, -200, -60, 8, 11}, {"crew0", A::Scream, -1440, 0, 295, 180, 3460, 0, 1035, 0, 13}, {"crew1", A::Scream, -1560, 0, 295, 180, 3340, 0, 1035, 0, 13}, {"m:crab", A::Dance, -900, 300, -20, 0, -900, 300, -20}},
		{{0, {400, -900, 160}, {700, -700, 200}, {-1400, 0, 300}, {0, 0, 300}}, {5, {1400, 700, 300}, {1800, 600, 400}, {300, 0, 350}, {1200, 0, 500}}, {9.5f, {2560, -420, 980}, {3900, -420, 1230}, {2080, 0, 830}, {3420, 0, 1020}}, {14.5f, {-500, 250, 90}, {-560, 250, 80}, {-900, 300, 30}, {-900, 300, 30}}},
		{{1, "crew0", "GO GO GO GO GO!"}, {3.5f, "crew1", "The wheels are STILL ON FIRE!"}, {6, "crew0", "That's what makes them GO!"}, {10, "crew1", "Did anybody get the crab?"}, {12, "crew0", "WHAT crab?"}, {15.5f, "m:crab", "..."}, {18.5f, "m:crab", "(The crab was fine. The crab is always fine.)"}},
		{{2, "explode", Shards, -4300, 0, 1500}, {5, "explode", Puff, 300, 500, 40}, {7, "explode", Puff, 900, -500, 40}, {9, "splash", Puff, 1800, 300, 20}, {11, "splash", Puff, 2600, -200, 20}, {14.5f, "horn_sad", -1}},
		{"Time left .......... no", "Eyebrows .......... no", "Crab .......... yes"}});

	L.push_back({EndKingdom, "The aeroplane kingdom", EndKind::Chaotic, "Forty dead aeroplanes, one flag, and a king with a colander on.", "Everybody else stopped here. Why not you?", "Colander crown", 550, "music_win", {140, 200, 240}, .6f, 23,
		{{"stage_field", 0, 0, 0}, {"old_plane", 500, -600, 0, 30}, {"old_plane", 600, 600, 0, 330}, {"old_plane", 1000, 0, 0, 90}, {"throne", 320, 0, 0, 180}, {"flag_pole", 420, 220, 0}, {"flag_pole", 420, -220, 0}, {"campfire_set", -120, 0, 0}, {"market_stall", -60, 560, 0, 250}, {"hut", 200, -900, 0, 120}},
		{{"crew0", A::Sit, 300, 0, 95, 180, 300, 0, 95}, {"crew1", A::Bow, 60, 170, 0, 330, 60, 170, 0}, {"crew2", A::Bow, 60, -170, 0, 30, 60, -170, 0}, {"crew3", A::Cheer, -40, 260, 0, 330, -40, 260, 0}, {"crew4", A::Cheer, -40, -260, 0, 30, -40, -260, 0}, {"crew5", A::Dance, -220, 0, 0, 0, -220, 0, 0}, {"pensioner", A::Dance, -200, 220, 0, 330, -200, 220, 0}, {"commuter", A::Dance, -210, -220, 0, 30, -210, -220, 0}, {"trader", A::Wave, 0, 480, 0, 290, 0, 480, 0}, {"hermit", A::Cheer, 240, 300, 0, 230, 240, 300, 0}, {"m:crab", A::Dance, 180, -320, 0, 150, 180, -320, 0, 0, 0, .7f}},
		{{0, {-900, -900, 600}, {-600, -500, 360}, {300, 0, 100}, {300, 0, 120}}, {7, {10, 40, 220}, {60, 20, 225}, {310, 0, 215}, {310, 0, 215}}, {13, {250, 60, 200}, {230, -60, 200}, {-60, 0, 90}, {-60, 0, 90}}, {18, {-300, 0, 250}, {-1900, 0, 1300}, {300, 0, 100}, {300, 0, 0}}},
		{{1, "hermit", "All rise for the first sovereign of Wreckland!"}, {4.5f, "crew1", "It's %s. They've got a colander on."}, {7.5f, "crew0", "My first law: no more flying."}, {10.5f, "crew0", "My second law: bring back the sandwiches."}, {13.5f, "crew2", "Is it a monarchy or a car park?"}, {18, "hermit", "LONG MAY IT RUST!"}},
		{{4, "fanfare", Confetti, 300, 0, 300}, {13, "cheer", Notes, -60, 0, 160}, {18, "cheer", Confetti, 300, 0, 350}},
		{"Population .......... everybody", "National dish .......... airline sandwich", "Exports .......... wings"}});

	L.push_back({EndMystery, "The mystery continues", EndKind::Chaotic, "You landed. There was a message waiting. It was in your handwriting.", "Read everything. Then arrive.", "Boarding pass, tomorrow's", 650, "music_mystery", {54, 60, 96}, .08f, 25,
		{{"set_terminal", 0, 0, 0}, {"departures", 560, 0, 0, 180}, {"bench", 60, 360, 0, -60}, {"bench", 60, -360, 0, 60}, {"trolley", 260, 420, 0, 200}},
		{{"crew0", A::Stand, 160, 0, 0, 0, 160, 0, 0}, {"crew1", A::Stand, 90, 120, 0, 0, 90, 120, 0}, {"crew2", A::Stand, 90, -120, 0, 0, 90, -120, 0}, {"crew3", A::Stand, 0, 210, 0, 0, 0, 210, 0}, {"crew4", A::Stand, 0, -210, 0, 0, 0, -210, 0}, {"crew5", A::Stand, -60, 0, 0, 0, -60, 0, 0}, {"attendant", A::Stand, 900, -400, 0, 150, 330, -130, 0, 13, 18}, {"m:paper", A::Hover, 300, 0, 260, 180, 230, 0, 120, 5, 9, 2}},
		{{0, {-600, 0, 180}, {-420, 0, 170}, {300, 0, 150}, {500, 0, 200}}, {5, {380, -230, 160}, {350, -200, 155}, {180, 0, 130}, {180, 0, 130}}, {12.5f, {230, 190, 170}, {220, 150, 170}, {330, -130, 130}, {330, -130, 130}}, {19, {300, 0, 200}, {420, 0, 240}, {560, 0, 250}, {560, 0, 250}}},
		{{1, "crew0", "We made it. We actually made it."}, {3.5f, "crew1", "Why's there nobody here?"}, {7, "crew0", "'Don't take the next flight.' It's... my handwriting."}, {13.5f, "attendant", "There you are. We've been holding the aeroplane."}, {16.5f, "crew0", "What aeroplane?"}, {19.5f, "attendant", "The same one. It's ALWAYS the same one."}, {22.5f, "attendant", "Chicken, or beef?"}},
		{{5, "sting", -1}, {13, "bell", -1}, {19, "sting", LinesB, 560, 0, 260}, {22.5f, "sting", -1}},
		{"Flight .......... 404", "Next departure .......... now", "To be continued .......... already"}});
	return L;
}
}
const Scene& GetEnding(int Number)
{
	static const std::vector<Scene> List = Make();
	return List[static_cast<size_t>(Number >= 0 && Number <= EndingCount ? Number : 0)];
}
}
