#include "FFEvents.h"

namespace ff
{
const EventDef& GetEvent(EventId Id)
{
	using E = EventId;
	static const EventDef List[] = {
		{E::ZeroGravity, "Zero gravity", "Ladies and gentlemen, gravity is unavailable today.", "Swim about. Get near the floor before it comes back", 26},
		{E::Chickens, "Chicken invasion", "Would the owner of two hundred chickens please return to the hold.", "Catch chickens with E before they reach the cockpit", 55},
		{E::Alien, "Strange passenger", "The gentleman in 7B has asked for a window seat on the outside.", "Talk to them three times. Don't stand too close", 50},
		{E::Turbulence, "Crazy turbulence", "A little bumpiness. And then a lot.", "Sit down, hold on, and keep her level", 26},
		{E::MissingPilot, "Missing pilot", "Hello. This is the captain's chair speaking. He's gone.", "Somebody fly the aeroplane!", 30},
		{E::Flood, "Flood warning", "The sea has arrived early. It's in the cargo hold.", "Plug the leaks below, then pump it out in maintenance", 80},
		{E::Attendant, "Evil flight attendant", "Our cabin crew will now be coming for you.", "Run. Or hit her with three things", 50},
		{E::EngineFailure, "Engine failure", "You may notice one fewer engine.", "Mend it from the engine room hatch", 70},
		{E::LightsOut, "Lights out", "We have turned off the lights so that you can't see what's wrong.", "Mend the fuses in maintenance", 60},
		{E::Weather, "Crazy weather", "We're flying through a storm, because it was there.", "Hold her level until you're through", 42},
		{E::Baggage, "Baggage explosion", "Please take care when opening the lockers. Too late.", "Duck. Then tidy up, or don't", 20},
		{E::Gremlin, "Secret saboteur", "Something aboard is breaking things on purpose.", "Catch the gremlin. Or hold T and accuse a friend", 60},
		{E::Panic, "Passenger panic", "Please panic in an orderly fashion.", "Talk to passengers to calm them down", 50},
		{E::Cockpit, "Cockpit malfunction", "Left is now right. Up is now also right.", "Mend the flight controls in the cockpit", 60},
		{E::Noise, "Mysterious noise", "Can anybody else hear knocking? From inside the walls?", "Follow the knocking and find it", 60},
		{E::EmergencyLanding, "Emergency landing", "We'll be landing now. Somewhere. Brace.", "One flies, one does the wheels, one does the flaps", 10}};
	return List[static_cast<size_t>(Id) % static_cast<size_t>(EventId::Count)];
}
const TroubleDef& GetTrouble(TroubleId Id)
{
	using T = TroubleId;
	static const TroubleDef List[] = {
		{T::Crab, "The giant crab", "A giant crab has taken a part of your aeroplane!", "Chase it. Hit it three times and it'll drop it", 0},
		{T::Temple, "Ancient temple", "The ground shakes. Somewhere, a stone door grinds open.", "Find the door and solve the lock inside", 0},
		{T::Volcano, "Volcano!", "The mountain has had enough of you.", "Finish the repairs and go, before it erupts", 210},
		{T::Laboratory, "Secret laboratory", "A lamp comes on in the rock. There's a door behind it.", "Find the door. Scientists leave good parts lying about", 0},
		{T::Trader, "Mysterious trader", "Somebody's opened a shop. Here. Why is there a shop here?", "Bring metal, wood or rope and swap it for parts", 0},
		{T::Animals, "Wild animals", "The wildlife has noticed your sandwiches.", "Throw things at them, or hide on the aeroplane", 60},
		{T::Treasure, "Treasure hunt", "A map blows past. X marks something.", "Find the three posts, then dig where they point", 0},
		{T::Nightmare, "Nightmare night", "The sun goes down all at once. Something giggles.", "Stay near a campfire or a flare until morning", 95}};
	return List[static_cast<size_t>(Id) % static_cast<size_t>(TroubleId::Count)];
}

const std::vector<const char*>& Lines(Chat Kind)
{
	static const std::vector<const char*> List[] = {
		{"Is it meant to do that?", "I paid extra for this seat.", "I asked for the vegetarian option and they gave me a cactus.", "My ears popped. Then the window did.", "I'm going to leave such a review.", "Are we nearly there?", "I've flown forty times and only crashed eleven.",
			"That wing is flapping. Should it be flapping?", "I can hold my breath until we land.", "Excuse me, there's a toilet in my toilet.", "I was told there'd be a film.", "You don't look like crew.", "I've eaten the safety card.", "Could you turn the sky down?", "The seat belt sign is on fire."},
		{"WE'RE ALL GOING TO BE LATE!", "I LEFT THE OVEN ON!", "EVERYBODY RUN TO THE BACK!", "I WANT TO SPEAK TO THE SKY'S MANAGER!", "MY SANDWICH ISN'T INSURED!", "IS THERE A DOCTOR? OR A PLUMBER?", "TELL MY CAT I LOVED HIM!"},
		{"Chicken, or BEEF?", "You will take your SEAT.", "Would you care for some PAIN au chocolat?", "That bag does NOT go there.", "I have been awake for NINE DAYS.", "Your tray table is NOT stowed.", "Hot towel?"},
		{"GREETINGS. I AM A NORMAL AGE.", "I HAVE TWO LUNGS, AS IS CUSTOMARY.", "THIS AIR IS VERY GAS.", "WHICH OF YOU IS THE LARGEST EGG?", "I TOO ENJOY PAYING FOR LUGGAGE.", "MY SKIN IS ON CORRECTLY."},
		{"DID A SMALL HUMMING ORB FALL OUT OF MY SHIP?", "I AM LOOKING FOR AN ORB. ROUND. GLOWS. MINE.", "RETURN THE ORB AND I WILL GIVE YOU ALL A LIFT."},
		{"Oh. You found me. I don't suppose you've seen my hat?", "I only stepped out for a moment. Three years ago, it turns out.", "I can't fly without the hat. It's a whole thing.", "They fly themselves, you know. Mostly downwards."},
		{"My HAT! Right. Everybody aboard. I know a short cut."},
		{"Two bits of junk for one bit of aeroplane. Lovely junk you've got.", "Don't ask where I got it.", "No refunds. No returns. No island after Thursday.", "You crash here often?"},
		{"Forty years alone. Do you know what the score was?", "The coconuts have a leader now.", "There's a door in the rock. I don't knock any more.", "Dig where the ground's loose. That's not advice, it's poetry.", "They used to land planes here. On purpose!", "If it hums, somebody wants it back."},
		{"We weren't experimenting on your aeroplane. We were experimenting on YOU.", "Please don't touch the big machine. Unless you're going to touch it properly.", "The crabs were smaller on Monday.", "It was never a flight path. It was a maze."},
		{"Is this the pool bar?", "I've been waiting for room service since 1998.", "Towels are by reservation only.", "The lifeguard married a dolphin. We all went.", "Don't use the lift. There isn't one."},
		{"*curious wobbling*", "*happy gurgle*", "*it salutes you*", "*a noise like a slide whistle*"},
		{"Tee hee!", "Ooh, what does this wire do?", "Not me! Was not me!", "Loose! Now it's loose!"},
		{"OW!", "Oof!", "My face!", "Not the knees!", "Wagh!", "I felt that in my luggage!"},
		{"WAAAAAAGH!", "WHEEEE-no-no-no!", "TELL THEM I WAS BRAVE!", "I REGRET EVERYTHING!", "I CAN SEE MY HOUSE!"},
		{"The captain has turned on the seat belt sign. And then eaten it.", "If you look out of the left side, please describe what you see to the pilot.", "Duty free will be passing through the cabin at around forty miles an hour.", "We'd like to thank you for flying with us. We'd like to, but we're busy.",
			"Our arrival time is now a philosophical question.", "Please keep your arms and legs inside the aeroplane. For as long as it has an inside.", "We've reached our cruising altitude. We're as surprised as you are.", "For your comfort, the smoke is non-smoking."},
		{"That was the wrong wire. It's the horn now.", "Something important rolled away.", "Sparks! Lovely sparks!", "You've fixed the seat belt sign. Nobody asked you to.", "It's leaking. It didn't use to have anything to leak.", "The part has popped back out.", "Now the wipers won't stop."},
		{"'Day 12. The flight path isn't a path. We keep passing the same island.'", "'Day 30. The machine under the rock moves aeroplanes the way you'd move a salt cellar.'", "'Day 31. Two levers. Two people. A mountain that opens. I only have one of me.'",
			"'The gentleman in 7B lost something that hums. It fell in the tail, behind a loose wall.'", "'Four scraps of map. Put them together and it's a bearing, not a place. Ninety degrees from sense.'", "'The captain isn't missing. He's hiding. He won't fly without that hat.'", "'Whoever reads this at the airport: don't take the next flight.'"},
		{"The edges line up with the other scraps. It isn't a place, it's a direction: due RIGHT of where you're meant to go.", "An island no map admits to. Fly ninety degrees off course, and keep going."},
		{"You found something!", "Secret!", "Nobody was meant to see that."},
		{"The cactus is being supportive."},
	};
	static_assert(sizeof(List) / sizeof(List[0]) == static_cast<size_t>(Chat::Count), "one list for each kind");
	return List[static_cast<size_t>(Kind) % static_cast<size_t>(Chat::Count)];
}
}
