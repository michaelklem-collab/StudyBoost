#include "FFCrew.h"
#include <algorithm>

namespace ff
{
const RoleDef& GetRole(RoleId Id)
{
	static const RoleDef List[] = {
		{RoleId::Pilot, "Pilot", "You fly straighter than anybody else, and the controls fight you less.", Hue::Blue},
		{RoleId::Mechanic, "Mechanic", "You repair things twice as quickly.", Hue::Orange},
		{RoleId::Detective, "Detective", "You can tell when something was broken on purpose, and by whom if you look quickly.", Hue::Purple},
		{RoleId::Saboteur, "Saboteur", "Hold E on healthy equipment to break it. Three, without being voted out, and you win.", Hue::Red},
		{RoleId::Explorer, "Explorer", "You see hidden places marked on islands.", Hue::Green},
		{RoleId::Medic, "Medic", "You get people back on their feet in a second, and they stay up.", Hue::Pink},
		{RoleId::Hunter, "Treasure hunter", "You hear treasure. It pays you double.", Hue::Yellow}};
	return List[static_cast<int>(Id) % static_cast<int>(RoleId::Count)];
}

std::vector<RoleId> DealRoles(Rng& Dice, int Players, ModeId Mode)
{
	std::vector<RoleId> Honest = {RoleId::Mechanic, RoleId::Detective, RoleId::Explorer, RoleId::Medic, RoleId::Hunter};
	Dice.Shuffle(Honest);
	std::vector<RoleId> Out = {RoleId::Pilot};
	const int Needed = Mode == ModeId::Chaos || Mode == ModeId::Versus ? 2 : 3;
	if (Players >= Needed) { Out.push_back(RoleId::Saboteur); }
	for (const RoleId R : Honest) { Out.push_back(R); }
	Out.resize(static_cast<size_t>(std::max(0, std::min(Players, static_cast<int>(Out.size())))));
	Dice.Shuffle(Out);
	return Out;
}

const std::vector<MissionDef>& Missions()
{
	constexpr int P = static_cast<int>(RoleId::Pilot), M = static_cast<int>(RoleId::Mechanic), D = static_cast<int>(RoleId::Detective), S = static_cast<int>(RoleId::Saboteur),
		X = static_cast<int>(RoleId::Explorer), R = static_cast<int>(RoleId::Medic), H = static_cast<int>(RoleId::Hunter);
	static const std::vector<MissionDef> List = {
		{"Fly for 90 seconds", Stat::PilotSeconds, 90, P, 40}, {"Land, with style or without", Stat::Landings, 1, P, 40},
		{"Finish 3 repairs", Stat::Repairs, 3, M, 40}, {"Finish 5 repairs", Stat::Repairs, 5, M, 60},
		{"Search 6 cupboards", Stat::Searched, 6, D, 40}, {"Question 4 strange people", Stat::Talks, 4, D, 40},
		{"Break 3 healthy things. Don't get caught", Stat::Sabotages, 3, S, 90}, {"Lose 2 aeroplane parts in the sea", Stat::PartsSunk, 2, S, 60},
		{"Find 2 secrets", Stat::Secrets, 2, X, 50}, {"Find 4 aeroplane parts", Stat::PartsFound, 4, X, 40},
		{"Get 2 people back on their feet", Stat::Rescues, 2, R, 40}, {"Carry somebody 3 times", Stat::Carried, 3, R, 30},
		{"Dig up 1 treasure", Stat::Treasures, 1, H, 60}, {"Dig 3 holes", Stat::Dug, 3, H, 30},
		// Nobody's job, and everybody's problem
		{"Throw a friend 3 times", Stat::ThrownPeople, 3, -1, 30}, {"Dance for 20 seconds", Stat::DanceSeconds, 20, -1, 20}, {"Slap 5 people", Stat::Slaps, 5, -1, 25},
		{"Get knocked over 5 times", Stat::Bonked, 5, -1, 25}, {"Press 4 mystery buttons", Stat::Buttons, 4, -1, 30}, {"Flush 5 toilets", Stat::Flushes, 5, -1, 20},
		{"Eat 4 things", Stat::Eaten, 4, -1, 20}, {"Make somebody slip on a peel", Stat::Tripped, 1, -1, 40}, {"Hit 3 people with things", Stat::HitWithThrow, 3, -1, 30},
		{"Put a pie in a face", Stat::PiesLanded, 1, -1, 40}, {"Throw 8 suitcases", Stat::LuggageTossed, 8, -1, 25}, {"Honk a trumpet 6 times", Stat::Honks, 6, -1, 25},
		{"Spend 30 seconds in a toilet", Stat::BathroomSeconds, 30, -1, 20}, {"Catch 15 chickens", Stat::Chickens, 15, -1, 30}, {"Get 3 repairs wrong", Stat::Mistakes, 3, -1, 30},
		{"Hit 3 creatures", Stat::CreaturesHit, 3, -1, 25}, {"Sit down 4 times", Stat::Seated, 4, -1, 15}, {"Slip over 2 times", Stat::Slips, 2, -1, 30},
	};
	return List;
}

std::vector<int> DealMissions(Rng& Dice, RoleId Role, ModeId Mode)
{
	std::vector<int> Mine, Any;
	for (size_t I = 0; I < Missions().size(); ++I)
	{
		const int R = Missions()[I].Role;
		if (R == static_cast<int>(Role)) { Mine.push_back(static_cast<int>(I)); }
		else if (R < 0) { Any.push_back(static_cast<int>(I)); }
	}
	Dice.Shuffle(Any);
	std::vector<int> Out = {Role == RoleId::Saboteur ? Mine[0] : Mine[static_cast<size_t>(Dice.Below(static_cast<int>(Mine.size())))], Any[0]};
	if (Mode == ModeId::Versus) { Out.push_back(Any[1]); Out.push_back(Any[2]); }
	return Out;
}

const std::vector<AwardDef>& Awards()
{
	static const std::vector<AwardDef> List = {
		{"Frequent flyer", "Take 5 flights", Stat::Flights, 5, 50}, {"Platinum member", "Take 25 flights", Stat::Flights, 25, 200},
		{"Any landing you can walk away from", "Land once", Stat::Landings, 1, 50}, {"Captain", "Land 10 times", Stat::Landings, 10, 200},
		{"Gravity's favourite", "Crash 3 times", Stat::Crashes, 3, 30}, {"Professional crasher", "Crash 20 times", Stat::Crashes, 20, 150},
		{"Percussive maintenance", "Make 10 repairs", Stat::Repairs, 10, 60}, {"Warranty void", "Make 60 repairs", Stat::Repairs, 60, 200},
		{"That was supposed to happen", "Get 10 repairs wrong", Stat::Mistakes, 10, 40}, {"Baggage handler", "Throw 50 suitcases", Stat::LuggageTossed, 50, 80},
		{"Friend catapult", "Throw 15 friends", Stat::ThrownPeople, 15, 80}, {"Guardian angel", "Rescue 10 people", Stat::Rescues, 10, 100},
		{"Head injury", "Get knocked over 50 times", Stat::Bonked, 50, 80}, {"Slapstick", "Slap 50 people", Stat::Slaps, 50, 60},
		{"Dance floor at 30,000 feet", "Dance for 5 minutes", Stat::DanceSeconds, 300, 80}, {"Chicken whisperer", "Catch 200 chickens", Stat::Chickens, 200, 120},
		{"Snakes on a... no, chickens", "Catch 30 chickens", Stat::Chickens, 30, 40}, {"Fine dining", "Eat 25 things", Stat::Eaten, 25, 50},
		{"What does this do?", "Press 20 mystery buttons", Stat::Buttons, 20, 70}, {"Regular", "Flush 30 toilets", Stat::Flushes, 30, 50},
		{"Archaeologist", "Dig up 5 treasures", Stat::Treasures, 5, 120}, {"Curious", "Find 5 secrets", Stat::Secrets, 5, 80}, {"Conspiracy theorist", "Find 25 secrets", Stat::Secrets, 25, 250},
		{"Inside job", "Sabotage 10 things", Stat::Sabotages, 10, 100}, {"Butterfingers", "Lose 10 parts in the sea", Stat::PartsSunk, 10, 60},
		{"Pie in the sky", "Land 5 pies in faces", Stat::PiesLanded, 5, 70}, {"Classic", "Trip 5 people with a peel", Stat::Tripped, 5, 70},
		{"Crab botherer", "Hit 30 creatures", Stat::CreaturesHit, 30, 80}, {"Still here in the morning", "Survive 3 nightmare nights", Stat::NightsSurvived, 3, 90},
		{"Brass section", "Honk 100 times", Stat::Honks, 100, 60}, {"Storyteller", "See 5 different endings", Stat::Endings, 5, 150}, {"The whole story", "See 20 different endings", Stat::Endings, 20, 1000},
	};
	return List;
}

const std::vector<WearDef>& Wardrobe()
{
	using W = WearKind;
	static const std::vector<WearDef> List = {
		{W::Character, "staff", "Cabin crew", 0, -1}, {W::Character, "pensioner", "Somebody's gran", 0, -1}, {W::Character, "commuter", "Commuter", 0, -1}, {W::Character, "child", "Unaccompanied minor", 0, -1},
		{W::Character, "executive", "Business class", 120, -1}, {W::Character, "magician", "Magician", 200, -1}, {W::Character, "pilot", "The captain", 0, 5}, {W::Character, "chicken", "Chicken", 0, 6},
		{W::Character, "alien", "Definitely human", 0, 11}, {W::Character, "ghost", "Former passenger", 0, 9}, {W::Character, "inspector", "Detective", 260, -1},
		{W::Hat, "hat_cap", "Crew cap", 0, -1}, {W::Hat, "hat_bowler", "Bowler", 60, -1}, {W::Hat, "hat_traffic", "Runway cone", 80, -1}, {W::Hat, "hat_plant", "Pot plant", 90, -1}, {W::Hat, "hat_propeller", "Emergency propeller", 110, -1},
		{W::Hat, "hat_pilot", "Captain's hat", 0, 1}, {W::Hat, "hat_crown", "Crown of scrap", 0, 19}, {W::Hat, "hat_ufo", "Small UFO", 0, 11}, {W::Hat, "hat_toilet", "Toilet seat", 0, 9}, {W::Hat, "hat_coconut", "Coconut shell", 0, 2},
		{W::Hat, "hat_chef", "Chef's hat", 100, -1}, {W::Hat, "hat_lava", "Warm rock", 0, 18}, {W::Hat, "hat_halo", "Halo", 0, 17}, {W::Hat, "hat_horns", "Horns", 0, 16}, {W::Hat, "hat_gold", "Solid gold bowler", 0, 10},
		{W::Skin, "0", "Hell Air red", 0, -1}, {W::Skin, "1", "Budget yellow", 100, -1}, {W::Skin, "2", "Ocean blue", 150, -1}, {W::Skin, "3", "Night flight", 220, -1}, {W::Skin, "4", "Chicken Airlines", 0, 6}, {W::Skin, "5", "Solid gold", 0, 10}, {W::Skin, "6", "Not of this world", 0, 12},
		{W::Emote, "wave", "Wave", 0, -1}, {W::Emote, "groove", "Groove", 0, -1}, {W::Emote, "flap", "Chicken flap", 0, -1}, {W::Emote, "scream", "Scream", 0, -1}, {W::Emote, "spin", "Helicopter", 70, -1}, {W::Emote, "worm", "The worm", 120, -1},
		{W::Emote, "robot", "Robot", 90, -1}, {W::Emote, "bow", "Take a bow", 0, 20},
	};
	return List;
}
int FirstWear(WearKind Kind)
{
	for (size_t I = 0; I < Wardrobe().size(); ++I) { if (Wardrobe()[I].Kind == Kind) { return static_cast<int>(I); } }
	return 0;
}
int WearAt(WearKind Kind, int Index)
{
	const int At = FirstWear(Kind) + Index;
	return Index >= 0 && At < static_cast<int>(Wardrobe().size()) && Wardrobe()[static_cast<size_t>(At)].Kind == Kind ? At : -1;
}

const std::vector<UpgradeDef>& Upgrades()
{
	static const std::vector<UpgradeDef> List = {
		{UpgradeId::Engines, "Stronger engines", "They fail less, and one is almost enough.", 180}, {UpgradeId::Wings, "Better wings", "You fall more slowly.", 160},
		{UpgradeId::Navigation, "Better navigation", "A map from this century.", 120}, {UpgradeId::Tank, "Bigger tank", "Half as much fuel again.", 120},
		{UpgradeId::Emergency, "Emergency locker", "First aid, flares and extinguishers on every flight.", 90}, {UpgradeId::Hull, "Thicker hull", "Fewer things break in a crash.", 220},
		{UpgradeId::Cockpit, "Power steering", "The controls answer faster.", 140}, {UpgradeId::Storage, "Spares shelf", "Two spare parts in the hold on every flight.", 200},
		{UpgradeId::Parachute, "Giant parachute", "Once a flight, it catches you before you hit the ground.", 400}};
	return List;
}

bool Profile::Owns(int Wear) const
{
	if (Wear < 0 || Wear >= static_cast<int>(Wardrobe().size())) { return false; }
	const WearDef& W = Wardrobe()[static_cast<size_t>(Wear)];
	if (W.Ending >= 0) { return (Endings >> W.Ending) & 1u; }
	return W.Cost == 0 || ((Owned >> Wear) & 1u);
}
bool Profile::BuyWear(int Wear)
{
	if (Wear < 0 || Wear >= static_cast<int>(Wardrobe().size()) || Owns(Wear)) { return false; }
	const WearDef& W = Wardrobe()[static_cast<size_t>(Wear)];
	if (W.Ending >= 0 || Coins < W.Cost) { return false; }
	Coins -= W.Cost;
	Owned |= uint64_t{1} << Wear;
	return true;
}
bool Profile::BuyUpgrade(UpgradeId Id)
{
	if (Id >= UpgradeId::Count || Has(Id) || Coins < ff::Upgrades()[static_cast<size_t>(Id)].Cost) { return false; }
	Coins -= ff::Upgrades()[static_cast<size_t>(Id)].Cost;
	Upgrades |= 1u << static_cast<int>(Id);
	return true;
}
std::vector<int> Profile::Bank(const std::vector<int>& Round, int CoinsEarned, int Ending)
{
	Coins += std::max(0, CoinsEarned);
	for (size_t I = 0; I < Totals.size() && I < Round.size(); ++I) { Totals[I] += std::max(0, Round[I]); }
	if (Ending >= 0 && Ending < 32) { Endings |= 1u << Ending; }
	int Seen = 0;
	for (int I = 1; I <= 20; ++I) { Seen += static_cast<int>((Endings >> I) & 1u); }
	Totals[static_cast<size_t>(Stat::Endings)] = Seen;
	std::vector<int> New;
	for (size_t I = 0; I < ff::Awards().size(); ++I)
	{
		const AwardDef& A = ff::Awards()[I];
		if (!((Awards >> I) & 1u) && Totals[static_cast<size_t>(A.What)] >= A.Count)
		{
			Awards |= uint64_t{1} << I;
			Coins += A.Coins;
			New.push_back(static_cast<int>(I));
		}
	}
	return New;
}
void Repair(Profile& P)
{
	P.Coins = std::max(0, std::min(P.Coins, 9999999));
	P.Totals.resize(static_cast<size_t>(StatCount), 0);
	for (int& T : P.Totals) { T = std::max(0, T); }
	P.Upgrades &= (1u << static_cast<int>(UpgradeId::Count)) - 1;
	const auto Is = [&P](int Wear, WearKind Kind) { return P.Owns(Wear) && Wardrobe()[static_cast<size_t>(Wear)].Kind == Kind; };
	if (!Is(P.Character, WearKind::Character)) { P.Character = 0; }
	if (!Is(P.Hat, WearKind::Hat)) { P.Hat = -1; }
	if (!Is(P.Skin, WearKind::Skin)) { P.Skin = FirstWear(WearKind::Skin); }
	P.Colour = P.Colour < 0 || P.Colour >= static_cast<int>(Hue::Count) ? 0 : P.Colour;
}
}
