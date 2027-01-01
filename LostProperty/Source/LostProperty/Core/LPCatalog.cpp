#include "LPCatalog.h"

namespace lp
{
namespace
{
constexpr TraitSet T(Trait A) { return Bit(A); }
template <typename... Rest> constexpr TraitSet T(Trait A, Rest... Others) { return Bit(A) | T(Others...); }
using Tr = Trait;
using Be = Behaviour;
using Ma = Material;
}

const std::vector<ItemDef>& Items()
{
	// Id, name, vague name, body, half size, kg, bounce, friction, feel, behaviour, traits, oddness, value
	static const std::vector<ItemDef> List = {
		{"rubber_duck", "Rubber duck", "Squeaky-looking thing", Shape::Sphere, 17, 17, 17, 1.2f, .85f, .5f, Ma::Rubber, Be::LoudDuck, T(Tr::Round, Tr::Small, Tr::Honks), 1, 14},
		{"suitcase", "Stubborn suitcase", "Travelling case", Shape::Box, 34, 14, 25, 11, .15f, .6f, Ma::Leather, Be::StubbornLid, T(Tr::Boxy, Tr::Handle, Tr::Rattles, Tr::WontStayShut), 1, 22},
		{"briefcase", "Briefcase", "Travelling case", Shape::Box, 28, 9, 20, 5, .1f, .6f, Ma::Leather, Be::None, T(Tr::Boxy, Tr::Handle, Tr::Rattles), 0, 14},
		{"shifty_box", "Indecisive box", "Plain box", Shape::Box, 23, 23, 21, 6, .1f, .7f, Ma::Card, Be::ShiftingWeight, T(Tr::Boxy, Tr::ChangesWeight), 2, 30},
		{"umbrella", "Ambitious umbrella", "Pointy thing with a handle", Shape::Capsule, 9, 9, 48, 1.6f, .2f, .5f, Ma::Leather, Be::Floaty, T(Tr::Long, Tr::Handle, Tr::Floats), 1, 20},
		{"toy_robot", "Copycat robot", "Toy of some kind", Shape::Box, 13, 11, 20, 3.5f, .2f, .45f, Ma::Metal, Be::Copycat, T(Tr::Small, Tr::Shiny, Tr::Rattles, Tr::Mimics), 2, 30},
		{"clock", "Meddling clock", "Round thing with a face", Shape::Sphere, 17, 17, 17, 3.2f, .3f, .6f, Ma::Metal, Be::OrbitClock, T(Tr::Round, Tr::Ticks, Tr::MovesThings), 2, 28},
		{"bag", "Bag of bags", "Bag", Shape::Box, 24, 15, 20, 4, .1f, .8f, Ma::Leather, Be::BagOfBags, T(Tr::Handle, Tr::FullOfBags), 1, 18},
		{"vase", "Nervous vase", "Ornament", Shape::Capsule, 13, 13, 25, 4.2f, .05f, .5f, Ma::Glass, Be::Nervous, T(Tr::Long, Tr::Fragile), 2, 34},
		{"magnet", "Clingy magnet", "Bent metal thing", Shape::Box, 8, 21, 20, 9, .1f, .6f, Ma::Metal, Be::Magnetic, T(Tr::Shiny, Tr::PullsMetal), 2, 26},
		{"slime_jar", "Leaky jar", "Jar of something", Shape::Capsule, 14, 14, 20, 4.5f, .15f, .5f, Ma::Glass, Be::Leaky, T(Tr::Small, Tr::Sloshes, Tr::Leaks), 1, 22},
		{"snow_globe", "Snow globe", "Round shiny thing", Shape::Sphere, 15, 15, 15, 2.4f, .3f, .5f, Ma::Glass, Be::None, T(Tr::Round, Tr::Small, Tr::Shiny, Tr::Sloshes), 0, 14},
		{"trumpet", "Trumpet", "Bent metal thing", Shape::Box, 32, 10, 11, 2.2f, .25f, .45f, Ma::Metal, Be::Horn, T(Tr::Long, Tr::Shiny, Tr::Honks), 0, 16},
		{"bowling_ball", "Bowling ball", "Round thing", Shape::Sphere, 16, 16, 16, 9.5f, .1f, .25f, Ma::Rubber, Be::None, T(Tr::Round, Tr::Shiny), 0, 14},
		{"teapot", "Teapot", "Round thing with a handle", Shape::Sphere, 17, 17, 17, 2.1f, .15f, .5f, Ma::Metal, Be::None, T(Tr::Round, Tr::Handle, Tr::Rattles), 0, 14},
		{"birdcage", "Empty birdcage", "Cage", Shape::Capsule, 19, 19, 31, 3.4f, .2f, .5f, Ma::Metal, Be::Songbird, T(Tr::Handle, Tr::Shiny, Tr::Sings), 1, 22},
		{"cactus", "Cactus", "Potted something", Shape::Capsule, 14, 14, 24, 3.8f, .1f, .7f, Ma::Card, Be::Spiky, T(Tr::Long, Tr::Prickly), 1, 18},
		{"boot", "Single boot", "Item of footwear", Shape::Box, 17, 9, 17, 1.4f, .3f, .8f, Ma::Leather, Be::None, T(Tr::Small, Tr::Smells), 0, 10},
		{"gnome", "Shy gnome", "Garden ornament", Shape::Capsule, 14, 14, 27, 5.5f, .1f, .6f, Ma::Glass, Be::Shy, T(Tr::Long, Tr::MovesUnseen), 2, 32},
		{"boomerang", "Loyal boomerang", "Bent wooden thing", Shape::Box, 17, 25, 5, .9f, .2f, .5f, Ma::Wood, Be::Loyal, T(Tr::Small, Tr::ComesBack), 1, 20},
		{"extinguisher", "Excitable extinguisher", "Canister", Shape::Capsule, 12, 12, 29, 7, .15f, .5f, Ma::Metal, Be::Jet, T(Tr::Long, Tr::Handle, Tr::GoesOff), 2, 28},
		{"party_ball", "Party ball", "Round shiny thing", Shape::Sphere, 17, 17, 17, 3.4f, .35f, .5f, Ma::Glass, Be::Party, T(Tr::Round, Tr::Shiny, Tr::StartsParty), 1, 24},
	};
	return List;
}

int FindItem(const std::string& Id)
{
	const std::vector<ItemDef>& All = Items();
	for (size_t I = 0; I < All.size(); ++I)
	{
		if (Id == All[I].Id) { return static_cast<int>(I); }
	}
	return -1;
}

Method MethodFor(Trait What)
{
	if (What == Trait::GoesOff || What == Trait::StartsParty) { return Method::Poke; }
	if (What <= Trait::Small) { return Method::Look; }
	if (What <= Trait::Silent) { return Method::Shake; }
	if (What <= Trait::Unmoved) { return Method::Poke; }
	if (What <= Trait::ChangesWeight) { return Method::Weigh; }
	return Method::Watch;
}

TraitSet TraitsFoundBy(Method How)
{
	TraitSet Out = 0;
	for (int I = 0; I < static_cast<int>(Trait::Count); ++I)
	{
		if (MethodFor(static_cast<Trait>(I)) == How) { Out |= 1u << I; }
	}
	return Out;
}

TraitSet TraitsOf(int Def)
{
	const ItemDef& D = Items()[static_cast<size_t>(Def)];
	TraitSet S = D.Declared;
	// Every test gives an answer, so trying one is never a wasted action.
	if (!(S & TraitsFoundBy(Method::Shake))) { S |= Bit(Trait::Silent); }
	if (!(S & TraitsFoundBy(Method::Poke))) { S |= Bit(Trait::Unmoved); }
	if (!(S & TraitsFoundBy(Method::Weigh))) { S |= Bit(D.MassKg < 3 ? Trait::Light : D.MassKg >= 8 ? Trait::Heavy : Trait::Middling); }
	return S;
}

const char* TraitLabel(Trait What)
{
	static const char* const Labels[] = {
		"Round", "Box-shaped", "Long", "Has a handle", "Shiny", "Small",
		"Rattles", "Sloshes", "Ticks", "Makes no sound",
		"Honks", "Won't stay shut", "Tries to fly", "Full of bags", "Prickly", "Sings", "Smells", "Ignores poking",
		"Light", "Average weight", "Heavy", "Changes weight",
		"Copies people", "Moves other things", "Leaks", "Pulls metal", "Easily upset",
		"Moves when nobody looks", "Comes back", "Goes off", "Starts a party"};
	static_assert(sizeof(Labels) / sizeof(Labels[0]) == static_cast<size_t>(Trait::Count), "one label per trait");
	return Labels[static_cast<size_t>(What)];
}

const char* ColourName(Colour C)
{
	static const char* const Names[] = {"red", "yellow", "blue", "green", "purple", "cream"};
	return Names[static_cast<size_t>(C)];
}

const char* MethodHint(Method M)
{
	static const char* const Hints[] = {"Look at it", "Shake it", "Poke it", "Weigh it", "Watch it"};
	return Hints[static_cast<size_t>(M)];
}

const std::vector<const char*>& TraitPhrases(Trait What)
{
	static const std::vector<std::vector<const char*>> All = {
		/* Round */ {"It's round. Roughly. Rounder than me.", "It rolls off tables. I've lost four that way.", "Think of a potato, but more confident."},
		/* Boxy */ {"It has corners. Good ones.", "It's rectangular, like a very short door.", "It stacks beautifully."},
		/* Long */ {"It's longer than it is wide, which I respect.", "It never fits in the overhead rack.", "Sort of a tall shape."},
		/* Handle */ {"You can carry it by the handle. That's what the handle's for.", "It has a handle. I miss the handle most.", "There's a bit for your hand."},
		/* Shiny */ {"It's shiny. I check my teeth in it.", "It catches the light. And the eye. And once, a magpie.", "You could signal ships with it."},
		/* Small */ {"It's only little.", "It would fit in a large hat.", "Not big. Don't let it tell you otherwise."},
		/* Rattles */ {"It rattles when I shake it. It didn't used to.", "Something's loose inside. I've stopped asking what.", "It makes a noise like cutlery falling downstairs."},
		/* Sloshes */ {"There's liquid in it. I'd rather not say.", "It sloshes. Please don't drink it.", "Tip it and you can hear the tide."},
		/* Ticks */ {"It ticks. It's fine. It's always ticked.", "It's been counting down to something for years.", "You can hear it thinking. Tick, tick."},
		/* Silent */ {"It's very quiet. Even when shaken. Especially then.", "It makes no sound at all, which I find rude.", "Shake it and nothing happens. That's how you'll know."},
		/* Honks */ {"It honks. Not on purpose, I think.", "It's very loud for what it is.", "Squeeze it and the neighbours complain."},
		/* WontStayShut */ {"It won't stay closed. We've had words about it.", "I shut it. It opens. That's our whole relationship.", "Mind the lid. The lid has opinions."},
		/* Floats */ {"It keeps trying to fly away.", "Hold on tight or you'll need a ladder.", "It goes up. Everything else I own goes down."},
		/* FullOfBags */ {"There's a bag inside it. And in that one. And so on.", "I packed it with bags. For my bags.", "I've never found the bottom of it."},
		/* Prickly */ {"It hurts to touch, but it means well.", "I'd wear gloves.", "We don't hug any more. You'll see."},
		/* Sings */ {"It sings. There's nothing in it, but it sings.", "It knows one song. You'll learn it too.", "Give it a poke and it performs."},
		/* Smells */ {"You'll smell it before you see it.", "It has a bouquet. Swimming baths, mostly.", "It smells like a decision I regret."},
		/* Unmoved */ {"Poke it all you like. It's got no reaction.", "It doesn't do anything. That's what I like about it.", "It's perfectly normal. It's the only normal thing I own."},
		/* Light */ {"It weighs next to nothing.", "I didn't notice it was gone. That's how light it is.", "A breeze could have it."},
		/* Middling */ {"It weighs a sensible amount.", "Neither heavy nor light. I had it checked.", "It's about as heavy as a cat that's cross with you."},
		/* Heavy */ {"It's heavy. My doctor asked me to lose it.", "You'll want a friend to help lift it.", "The floor doesn't care for it."},
		/* ChangesWeight */ {"Some days it's light. Some days it isn't. Mondays are bad.", "It can't decide how much it weighs.", "Pick it up quickly, before it makes its mind up."},
		/* Mimics */ {"It copies me. It does a cruel impression.", "Walk about a bit. If it does too, that's mine.", "It moves when I move. I've stopped dancing."},
		/* MovesThings */ {"Things near it wander off.", "I put it on a shelf and the shelf rearranged itself.", "Nothing stays put around it. I used to have a neighbour."},
		/* Leaks */ {"It drips. The drips are a colour.", "Follow the puddles.", "I'd check your shoes, if it's here."},
		/* PullsMetal */ {"Cutlery follows it home.", "Keep it away from your keys. And your fillings.", "It's very attached to metal."},
		/* Fragile */ {"It's delicate. Emotionally as well.", "Please don't shout near it.", "It's never been dropped. I'd like to keep saying that."},
		/* MovesUnseen */ {"Don't turn your back on it. I did.", "It's never where I left it. It's always closer.", "It only moves when you blink."},
		/* ComesBack */ {"I've thrown it away nine times.", "It comes back. This time it hasn't, and I'm worried.", "Throw it. Go on. You'll see."},
		/* GoesOff */ {"Don't press it. Everyone presses it.", "It goes off. So do you, if you're holding it.", "It's for emergencies. It also causes them."},
		/* StartsParty */ {"Wherever it goes, there's dancing.", "Give it a tap and clear some floor.", "It was asked to leave a funeral."},
	};
	return All[static_cast<size_t>(What)];
}

const std::vector<Persona>& Personas()
{
	static const std::vector<Persona> List = {
		{"pensioner", {"Mrs. Applethwaite", "Mr. Dunnock", "Old Mr. Pell", "Mrs. Crimble"},
			{"Hello dear. I've lost something.", "I'll only be a moment. I've brought a sandwich.", "I left it on the 4:15. In 1987."},
			{"Oh, you ARE clever.", "There you are, you little menace.", "I knew you'd turn up. I'd given up on the last lot."},
			{"No, dear. Try again.", "That isn't it, but it's lovely to see it.", "Have another look. I'll hold your lamp."},
			{"I'll come back tomorrow, dear.", "My sandwich is finished and so am I."}, 1.45f, .7f, 2, true, 0, 1.15f, 1},
		{"commuter", {"Gavin", "Priti", "Stefan", "Lorraine"},
			{"Quick quick quick, my train's in a minute.", "Lost property? Good. I've lost property.", "I have a connection to make."},
			{"Yes! That! Bye!", "Perfect. Didn't see me run.", "Lifesaver. Must dash."},
			{"What? No. No!", "Is that a joke? I've a train!", "Wrong. Next. Faster."},
			{"That was my train. THAT was my train.", "Forget it, I'll buy another."}, .8f, 1.3f, 3, false, 1, 1.0f, 1},
		{"child", {"Milo", "Bee", "Small Otis", "Juniper"},
			{"I'm allowed to be here.", "I lost my thing.", "My mum says you have to help me."},
			{"IT'S MY THING!", "You're the best grown-up.", "I love it and I love you."},
			{"That's not my thing. That's YOUR thing.", "Eww.", "You're not very good at this."},
			{"I'm telling.", "You're a bad shop."}, 1.1f, .6f, 1, true, 2, 1.55f, 1},
		{"executive", {"Ms. Vantage", "Mr. Sterling-Hoop", "Dr. Prince"},
			{"I'm extremely important. Find my item.", "I'll be brief. You be quick.", "Do you know who I am? I have it written down somewhere."},
			{"Adequate.", "You'll go far. Well, you'll stay here.", "I shall tell someone about this. Positively."},
			{"Unacceptable. And also wrong.", "I'm writing that down.", "Is this a prank department?"},
			{"You'll hear from my people. All of them.", "I'm leaving a review. It has pictures."}, .75f, 1.8f, 2, false, 3, .82f, 2},
		{"magician", {"The Great Umberto", "Mystic Carol", "Presto Jenkins"},
			{"Behold! I have misplaced something.", "It vanished. That part was the trick. This part isn't.", "Pick an item, any item. No, mine."},
			{"Ta-daa! Thank you. Ta-daa.", "And for my next trick: leaving.", "Is THIS my item? It is!"},
			{"Is this my card? No. It isn't even a card.", "That's not magic. That's a mistake.", "Boo. I'm allowed to say it."},
			{"I shall disappear. Through the door.", "The show's over."}, 1.0f, 1.2f, 1, false, 4, .95f, 2},
		{"ghost", {"A Gentleman", "Somebody", "Nobody In Particular"},
			{"I am a living person and I have lost an object.", "I've waited some time. Since the fire.", "Good evening. It is evening somewhere. It is always evening."},
			{"At last. I can leave. By the door, like the living do.", "Thank you. I felt that. Which is unusual.", "How warm it is. How nice."},
			{"That is not mine. Mine was from my own century.", "Wrong. The lights may flicker. That's unrelated.", "Ooooh. No. I mean, no thank you."},
			{"I'll wait. I'm good at it.", "I shall be under the floor. Under the stairs, I mean."}, 1.6f, 1.0f, 1, true, 5, .7f, 3},
	};
	return List;
}

const std::vector<EventDef>& Events()
{
	static const std::vector<EventDef> List = {
		{EventId::BeltOverdrive, "Belt overdrive", "The conveyor would like to try something.", "Catch what you can", 5, 18, 10, 1},
		{EventId::MysteryShipment, "Mystery shipment", "The next delivery has been wrapped. We don't know by whom.", "Poke parcels to unwrap them", 5, 1, 9, 1},
		{EventId::PowerCut, "Power cut", "We're expecting a brief darkness.", "Hold the breaker on the west wall", 5, 40, 10, 2},
		{EventId::BumperTrain, "Bumper train", "A long train is approaching. It's very full. We're sorry.", "Clear some floor", 8, 1, 8, 2},
		{EventId::ShelfCollapse, "Shelf trouble", "That creaking is a shelf.", "Hold the shelf up to mend it", 6, 1, 9, 2},
		{EventId::GravityHiccup, "Gravity hiccup", "Please hold on to something. Anything.", "Hold on. It passes", 5, 9, 8, 3},
		{EventId::Inspection, "Inspection", "An inspector is on the way. Pretend this is normal.", "Get things off the floor", 5, 45, 8, 3},
		{EventId::WetFloor, "Wet floor", "The floor has been polished. Nobody asked for this.", "Slide. It dries", 5, 20, 8, 2},
		{EventId::Ducks, "Ducks", "A crate of ducks has come open. All of them are fine. All of them are coming here.", "Catch the ducks", 6, 14, 7, 2},
		{EventId::Raccoon, "Raccoon", "A raccoon has been seen near the belt. It has been seen everywhere. It is quick.", "Hit it or grab your things back", 5, 26, 9, 1},
	};
	return List;
}

const EventDef& GetEvent(EventId Id)
{
	for (const EventDef& E : Events())
	{
		if (E.Id == Id) { return E; }
	}
	return Events().front();
}

const std::vector<UpgradeDef>& Upgrades()
{
	static const std::vector<UpgradeDef> List = {
		{UpgradeId::Trolley, "Trolley", "Carries six things at once. Also a colleague.", 200, 0, false},
		{UpgradeId::QuietCupboard, "Quiet cupboard", "Padded. Nothing inside can hear, or be heard.", 320, 20, false},
		{UpgradeId::ScannerArch, "Scanner arch", "Sits over the belt and works out one secret about everything that passes.", 520, 45, false},
		{UpgradeId::SpareFuse, "Spare fuse", "Power comes back by itself in a few seconds.", 450, 70, false},
		{UpgradeId::HatBowler, "Bowler hat", "Never collected. Yours now.", 90, 0, true},
		{UpgradeId::HatTraffic, "Traffic cone", "For being seen, if not respected.", 150, 15, true},
		{UpgradeId::HatPlant, "Pot plant", "It likes you.", 220, 40, true},
		{UpgradeId::HatPropeller, "Propeller cap", "It does nothing. It does it beautifully.", 400, 80, true},
	};
	return List;
}
}
