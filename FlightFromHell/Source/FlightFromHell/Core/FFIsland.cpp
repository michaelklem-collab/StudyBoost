#include "FFIsland.h"
#include <algorithm>
#include <cmath>

namespace ff
{
const IslandDef& GetIsland(IslandId Id)
{
	using I = IslandId; using C = CreatureId; using N = NpcId; using P = PadId; using V = VaultId;
	static const std::vector<IslandDef> List = {
		{I::Paradise, "Tropical paradise", "Lovely. Suspiciously lovely.", {"palm", "palm_bent", "flower_bush"}, C::Crab, N::Hermit, P::Bounce, V::Cave, 0, 1, {120, 200, 250}, {190, 230, 250}, .7f, {}},
		{I::Military, "Abandoned airbase", "Somebody parked forty aeroplanes here and never came back.", {"pine", "barrier", "bush"}, C::Gremlin, N::Hermit, P::Mine, V::Hangar, 0, 1, {170, 190, 200}, {200, 206, 200}, .5f,
			{{"Sand", 196, 190, 160, .95f, 0, 0}, {"Grass", 132, 146, 92, .95f, 0, 0}, {"Rock", 120, 122, 122, .95f, 0, 0}, {"Sea", 60, 120, 140, .15f, 0, .05f}}},
		{I::Jungle, "Mysterious jungle", "The trees move when you look away.", {"jungle_tree", "giant_mushroom", "fern"}, C::Monkey, N::Hermit, P::Bounce, V::Temple, 0, 1, {110, 190, 150}, {150, 200, 160}, .45f,
			{{"Sand", 170, 140, 96, .95f, 0, 0}, {"Grass", 62, 138, 74, .95f, 0, 0}, {"Rock", 98, 118, 104, .95f, 0, 0}, {"Sea", 36, 130, 130, .15f, 0, .05f}}},
		{I::Volcanic, "Volcanic island", "Warm underfoot. Then hot. Then run.", {"dead_tree", "lava_rock", "ember_bush"}, C::Boar, N::Trader, P::Geyser, V::Cave, 0, 1, {236, 140, 90}, {220, 130, 100}, .2f,
			{{"Sand", 92, 80, 88, .95f, 0, 0}, {"Grass", 112, 92, 92, .95f, 0, 0}, {"Rock", 70, 60, 72, .95f, 0, 0}, {"Sea", 110, 60, 80, .15f, 0, .05f}}},
		{I::Frozen, "Frozen island", "The snow is deep and the penguins are organised.", {"snow_pine", "ice_spike", "snow_mound"}, C::Penguin, N::Scientist, P::Bounce, V::Laboratory, .85f, 1, {170, 210, 240}, {226, 238, 250}, .3f,
			{{"Sand", 216, 232, 244, .6f, 0, 0}, {"Grass", 246, 250, 255, .9f, 0, 0}, {"Rock", 150, 176, 204, .8f, 0, 0}, {"Sea", 70, 130, 170, .1f, 0, .05f}}},
		{I::Desert, "Desert island", "A great deal of beach.", {"saguaro", "desert_arch", "dry_bush"}, C::Boar, N::Trader, P::Portal, V::Temple, 0, 1, {250, 210, 150}, {250, 224, 180}, .85f,
			{{"Sand", 244, 206, 130, .95f, 0, 0}, {"Grass", 236, 190, 112, .95f, 0, 0}, {"Rock", 204, 132, 88, .95f, 0, 0}, {"Sea", 60, 160, 170, .15f, 0, .05f}}},
		{I::Laboratory, "Nothing to see here", "An island with a car park, air vents and no roads.", {"pine", "antenna", "bush"}, C::Blob, N::Scientist, P::Portal, V::Laboratory, 0, 1, {160, 180, 190}, {190, 210, 200}, .4f,
			{{"Sand", 190, 196, 190, .95f, 0, 0}, {"Grass", 130, 172, 130, .95f, 0, 0}, {"Rock", 140, 148, 156, .95f, 0, 0}, {"Sea", 70, 150, 130, .15f, 0, .1f}}},
		{I::Creatures, "Island of strange creatures", "Something has licked the wing.", {"giant_mushroom", "spiral_tree", "eye_flower"}, C::Blob, N::Hermit, P::Bounce, V::Cave, .1f, .7f, {210, 160, 240}, {230, 190, 240}, .35f,
			{{"Sand", 244, 196, 210, .95f, 0, 0}, {"Grass", 130, 190, 200, .95f, 0, 0}, {"Rock", 150, 110, 180, .95f, 0, 0}, {"Sea", 130, 90, 190, .15f, 0, .15f}}},
		{I::Resort, "Abandoned resort", "Closed for the season since 1998.", {"palm", "parasol", "flower_bush"}, C::Monkey, N::Guest, P::Bounce, V::Cave, 0, 1, {250, 190, 150}, {250, 210, 190}, .15f,
			{{"Sand", 250, 216, 176, .95f, 0, 0}, {"Grass", 150, 196, 110, .95f, 0, 0}, {"Rock", 206, 170, 150, .95f, 0, 0}, {"Sea", 40, 170, 180, .15f, 0, .05f}}},
		{I::Treasure, "Island with an X on it", "Full of holes. Somebody has been looking.", {"palm_bent", "skull_rock", "flower_bush"}, C::Crab, N::Trader, P::Mine, V::Temple, 0, 1, {130, 200, 230}, {210, 226, 220}, .6f,
			{{"Sand", 250, 226, 150, .95f, 0, 0}, {"Grass", 164, 184, 88, .95f, 0, 0}, {"Rock", 168, 140, 112, .95f, 0, 0}, {"Sea", 30, 140, 170, .15f, 0, .05f}}},
		{I::Secret, "           ", "This island is not on any map.", {"spiral_tree", "crystal", "eye_flower"}, C::Blob, N::Alien, P::Portal, V::Cave, 0, .55f, {50, 40, 100}, {110, 80, 170}, .1f,
			{{"Sand", 90, 80, 150, .9f, 0, .1f}, {"Grass", 66, 130, 150, .9f, 0, .15f}, {"Rock", 70, 60, 120, .9f, 0, 0}, {"Sea", 180, 90, 220, .15f, 0, .6f}}},
	};
	return List[static_cast<size_t>(Id) % static_cast<size_t>(IslandId::Count)];
}

namespace
{
constexpr float G = Plane::Ground;
constexpr float Pi = 3.14159265f;

struct Grower
{
	Island Out;
	Rng Dice;
	const IslandDef& Def;
	std::vector<Spot> Nooks; // where loot can lie
	std::vector<Spot> Sites;
	Grower(IslandId Id, uint32_t Seed) : Dice(uint64_t{Seed} * 7919 + static_cast<uint64_t>(Id)), Def(GetIsland(Id)) {}

	/** From a site's own frame to the island's. */
	static Spot In(const Spot& S, float X, float Y, float Z = 0, float Yaw = 0)
	{
		const float A = S.Yaw * Pi / 180;
		return {S.X + X * std::cos(A) - Y * std::sin(A), S.Y + X * std::sin(A) + Y * std::cos(A), S.Z + Z, S.Yaw + Yaw};
	}
	void Put(const char* Mesh, const Spot& P, float Scale = 1) { Out.Pieces.push_back({Mesh, P.X, P.Y, P.Z, P.Yaw, Scale}); }
	void Box(const Spot& P, float HX, float HY, float HZ) { Out.Solids.push_back({P.X, P.Y, P.Z + HZ, HX, HY, HZ, P.Yaw}); }
	void Use(StationId Id, const Spot& P) { Out.Stations.push_back({Id, P, When::Ground}); }
	void Nook(const Spot& P) { Nooks.push_back({P.X, P.Y, P.Z + 45, P.Yaw}); }
	void Who(NpcId Id, const Spot& P) { Out.People.push_back({Id, P}); }
	/** A slope up to a flat top, walked up along the site's X. */
	void Ramp(const Spot& From, float Length, float Rise, float HalfWidth)
	{
		const float Angle = std::atan2(Rise, Length), Long = std::sqrt(Length * Length + Rise * Rise) / 2;
		const Spot Mid = In(From, Length / 2 + 10 * std::sin(Angle), 0, Rise / 2 - 10 * std::cos(Angle));
		Out.Solids.push_back({Mid.X, Mid.Y, Mid.Z, Long, HalfWidth, 10, From.Yaw, Angle * 180 / Pi});
	}

	void Steps(const Spot& S) { Put("crate_steps", S); for (int I = 0; I < 3; ++I) { Box(In(S, -130 + 130 * static_cast<float>(I), 0), 65, 60, 45 + 45 * static_cast<float>(I)); } }
	void Hill(const Spot& S)
	{
		Put("hill", S);
		Box(In(S, 200, 0), 420, 420, 150);
		Ramp(In(S, -820, 0), 600, 300, 150);
		Box(In(S, 430, 180, 300), 190, 190, 110);
		Ramp(In(S, -160, 180, 300), 400, 220, 90);
		Nook(In(S, 420, 200, 520));
		Nook(In(S, 380, -260, 300));
		Use(StationId::Crate, In(S, 480, 120, 520, 200));
		if (Dice.Chance(.5f)) { Use(StationId::Totem, In(S, 120, -290, 300)); }
	}
	void Camp(const Spot& S)
	{
		Put("tent", In(S, 260, 260, 0, 200)); Box(In(S, 260, 260, 0, 200), 150, 110, 90);
		Put("tent", In(S, 280, -250, 0, 150)); Box(In(S, 280, -250, 0, 150), 150, 110, 90);
		Put("log", In(S, -150, 120, 0, 40)); Put("log", In(S, -140, -140, 0, -40));
		Use(StationId::Campfire, S);
		Use(StationId::Crate, In(S, 90, 380, 0, 20));
		Who(Def.Local, In(S, 170, 20, 0, 180));
		Nook(In(S, 420, 20)); Nook(In(S, -260, 300));
	}
	void Hut(const Spot& S)
	{
		Put("hut", S);
		Box(In(S, 300, 0), 12, 300, 150); Box(In(S, 0, 300), 300, 12, 150); Box(In(S, 0, -300), 300, 12, 150);
		Box(In(S, -300, 185), 12, 115, 150); Box(In(S, -300, -185), 12, 115, 150);
		Box(In(S, 0, 0, 300), 330, 330, 12);
		Use(StationId::Cupboard, In(S, 250, 120, 0, 180));
		Use(StationId::Crate, In(S, 220, -210, 0, 30));
		Nook(In(S, 120, 210)); Nook(In(S, 0, -220)); Nook(In(S, 460, 0));
		Steps(In(S, 0, 385)); // a way onto the roof
		Nook(In(S, 0, 0, 325));
	}
	void Grove(const Spot& S)
	{
		for (int I = 0; I < 7; ++I)
		{
			const float A = static_cast<float>(I) * 2 * Pi / 7, R = Dice.Range(420, 760);
			const Spot P = In(S, std::cos(A) * R, std::sin(A) * R, 0, Dice.Range(0, 360));
			if (I == 1 || I == 4) { Use(StationId::Tree, P); continue; }
			if (I == 2) { Use(StationId::Vine, P); continue; }
			Put(Def.Trees[I % 2], P, Dice.Range(.85f, 1.25f));
			Box(P, 38, 38, 190);
		}
		Nook(S); Nook(In(S, 200, 190));
		Out.Dens.push_back(In(S, 0, 0));
	}
	void Wreck(const Spot& S)
	{
		Put("wreck_wing", S); Box(In(S, 60, 0), 260, 110, 50);
		Put("wreck_tail", In(S, -240, 420, 0, 30)); Box(In(S, -240, 420, 0, 30), 130, 130, 110);
		Use(StationId::Scrap, In(S, 300, -330, 0, 20)); Use(StationId::Scrap, In(S, 380, 300, 0, 80));
		Nook(In(S, -60, -230)); Nook(In(S, 160, 230)); Nook(In(S, -420, 60));
	}
	void Pond(const Spot& S)
	{
		Put("pond", S);
		Put("rock_a", In(S, 430, 120)); Box(In(S, 430, 120), 95, 85, 70);
		Put("rock_b", In(S, -390, -240, 0, 70)); Box(In(S, -390, -240, 0, 70), 120, 90, 110);
		for (int I = 0; I < 3; ++I) { Out.Items.push_back({ItemId::Fish, In(S, Dice.Range(-180, 180), Dice.Range(-180, 180), 50), false}); }
		Use(StationId::DigSpot, In(S, 60, 560));
		Nook(In(S, -500, 200));
	}
	void Tower(const Spot& S)
	{
		Put("tower", S);
		for (const float X : {-190.0f, 190.0f}) { for (const float Y : {-190.0f, 190.0f}) { Box(In(S, X, Y), 16, 16, 300); } }
		Box(In(S, 0, 0, 600), 230, 230, 12);
		// Two flights of ramp, with a landing between them
		Ramp(In(S, -900, 330), 700, 300, 75);
		Box(In(S, -100, 250, 276), 100, 160, 12);
		Ramp(In(S, 0, 330, 300, 0), 560, 312, 75);
		Box(In(S, 660, 250, 600), 100, 160, 12);
		Box(In(S, 400, 165, 600), 170, 75, 12);
		Nook(In(S, 60, 0, 624)); Use(StationId::Chest, In(S, -140, 0, 624));
	}
	void Ruin(const Spot& S)
	{
		Put("ruin", S);
		for (int I = 0; I < 4; ++I) { const float A = static_cast<float>(I) * Pi / 2 + Pi / 4; Box(In(S, std::cos(A) * 340, std::sin(A) * 340), 42, 42, 190); }
		Box(In(S, 0, 0), 190, 190, 30);
		Use(StationId::Totem, In(S, 0, 0, 60)); Use(StationId::DigSpot, In(S, -470, 0)); Use(StationId::DigSpot, In(S, 120, 520));
		Nook(In(S, 430, -60)); Nook(In(S, 120, -120, 60));
	}
	void Rocks(const Spot& S)
	{
		Put("rock_arch", In(S, 0, 0));
		Box(In(S, 0, 260), 130, 90, 200); Box(In(S, 0, -260), 130, 90, 200);
		Put("rock_b", In(S, 420, 180, 0, 30)); Box(In(S, 420, 180, 0, 30), 120, 90, 110);
		Put("rock_a", In(S, -380, -300)); Box(In(S, -380, -300), 95, 85, 70);
		Nook(S); Nook(In(S, 560, 180)); Use(StationId::DigSpot, In(S, 300, -250));
		Out.Dens.push_back(In(S, -300, 200));
	}
	/** The one thing only this island has. */
	void Special(const Spot& S)
	{
		switch (Out.Id)
		{
		case IslandId::Military:
			Put("old_plane", In(S, 200, -520, 0, 20)); Box(In(S, 200, -520, 0, 20), 420, 90, 120);
			Put("old_plane", In(S, 260, 520, 0, -25)); Box(In(S, 260, 520, 0, -25), 420, 90, 120);
			Put("old_plane", In(S, 900, 0, 0, 90)); Box(In(S, 900, 0, 0, 90), 420, 90, 120);
			Use(StationId::Flag, S); Use(StationId::Scrap, In(S, 500, 60)); Nook(In(S, 300, 0));
			break;
		case IslandId::Resort:
			Put("pool", S); Put("deckchairs", In(S, 0, 560, 0, 90)); Put("bar_hut", In(S, 560, -260, 0, 180)); Box(In(S, 560, -260), 120, 190, 130);
			Who(NpcId::Guest, In(S, -60, 540, 0, -90)); Who(NpcId::Guest, In(S, 380, -260, 0, 180)); Who(NpcId::Guest, In(S, -500, -200, 0, 30));
			Nook(In(S, 0, 0)); Nook(In(S, 520, 60));
			break;
		case IslandId::Creatures:
			Put("big_beast", In(S, 200, 0, 0, 180)); Box(In(S, 200, 0), 260, 230, 210); Nook(In(S, 200, 0, 430)); Out.Dens.push_back(In(S, -300, 300));
			Out.Pads.push_back({PadId::Bounce, In(S, -160, 300), 90, -1});
			break;
		case IslandId::Volcanic: case IslandId::Treasure: case IslandId::Paradise:
			Put(Out.Id == IslandId::Volcanic ? "lava_pool" : Out.Id == IslandId::Treasure ? "shipwreck" : "beach_bar", S);
			if (Out.Id == IslandId::Volcanic) { Out.Pads.push_back({PadId::Lava, S, 330, -1}); }
			else if (Out.Id == IslandId::Treasure) { Box(In(S, 0, 0), 430, 150, 110); Use(StationId::Chest, In(S, -100, 0, 220)); Steps(In(S, 100, 215)); }
			else { Box(In(S, 0, 0), 130, 210, 70); Who(NpcId::Hermit, In(S, 190, 0, 0, 0)); }
			Nook(In(S, -520, 120)); Nook(In(S, 480, 260));
			break;
		case IslandId::Secret:
			for (int I = 0; I < 4; ++I) { const float A = static_cast<float>(I) * Pi / 2; Use(StationId::Totem, In(S, std::cos(A) * 620, std::sin(A) * 620, 0, static_cast<float>(I) * 90)); }
			Use(StationId::Beacon, S); Put("monolith", In(S, 340, 0)); Box(In(S, 340, 0), 50, 120, 260); Who(NpcId::Alien, In(S, -250, 160, 0, 200));
			break;
		default: // laboratory, frozen, jungle, desert
			Put(Out.Id == IslandId::Frozen ? "igloo" : Out.Id == IslandId::Laboratory ? "air_vents" : Out.Id == IslandId::Desert ? "pyramid" : "idol", S);
			Box(S, 210, 210, Out.Id == IslandId::Laboratory ? 90.0f : 160.0f);
			Use(StationId::Crate, In(S, -420, 90)); Nook(In(S, 420, 0)); Nook(In(S, 0, 430)); Who(Def.Local, In(S, -330, -60, 0, 180));
		}
	}

	void Vault()
	{
		const Spot V = {0, 0, VaultFloor, 0};
		static const char* const Shell[] = {"vault_cave", "vault_temple", "vault_lab", "vault_hangar"};
		Put(Shell[static_cast<int>(Out.Vault)], V);
		Out.Solids.push_back({0, 0, VaultFloor - 20, 1300, 900, 20});
		Box(In(V, 1300, 0), 20, 900, 300); Box(In(V, -1300, 0), 20, 900, 300); Box(In(V, 0, 900), 1300, 20, 300); Box(In(V, 0, -900), 1300, 20, 300); Box(In(V, 0, 0, 600), 1300, 900, 20);
		Out.Stations.push_back({StationId::VaultExit, In(V, -1240, 0, 0, 0), When::Ground});
		Use(StationId::VaultPuzzle, In(V, 120, 0, 0, 180));
		Use(StationId::Chest, In(V, 1120, -560, 0, 180));
		Use(StationId::Crate, In(V, -300, 700)); Use(StationId::Crate, In(V, 500, -720));
		if (Out.Vault == VaultId::Laboratory) { Use(StationId::LabMachine, In(V, 1080, 260, 0, 180)); Who(NpcId::Scientist, In(V, 700, 420, 0, 180)); }
		if (Out.Vault == VaultId::Hangar) { Use(StationId::HangarLever, In(V, 900, 760, 0, 180)); Use(StationId::HangarLever, In(V, 900, -250, 0, 180)); }
		if (Out.Vault == VaultId::Cave) { Put("glow_shrooms", In(V, -700, 600)); Put("glow_shrooms", In(V, 700, 640, 0, 90)); Put("glow_shrooms", In(V, 200, -700, 0, 200)); }
		// Two blocks to climb, with something on top
		Box(In(V, 620, -300), 110, 110, 45); Put("vault_block", In(V, 620, -300));
		Nooks.push_back(In(V, 620, -300, 140)); Nooks.push_back(In(V, -500, -500, 50)); Nooks.push_back(In(V, 900, 500, 50));
		Out.VaultIn = In(V, -1080, 0, 100, 0);
	}

	Island Grow(const std::vector<ItemId>& Needs, int FuelCans)
	{
		Out.Id = Def.Id;
		Out.Vault = Def.Vault;
		Put("island_ground", {0, 0, G, 0});
		for (int I = 0; I < 4; ++I) { Out.Solids.push_back({0, 0, G - 60, 8700, 3600, 60, static_cast<float>(I) * 45}); }
		for (int I = 0; I < 6; ++I) { Out.Wakes.push_back({900 + 170 * static_cast<float>(I), 1050 + 130 * static_cast<float>(I % 2), G + 100, 200 + 25 * static_cast<float>(I)}); }

		// Eight sites in a ring, shuffled, with the special one and the door always among them
		using Make = void (Grower::*)(const Spot&);
		std::vector<Make> Ring = {&Grower::Hill, &Grower::Hut, &Grower::Grove, &Grower::Wreck, &Grower::Pond, &Grower::Tower, &Grower::Ruin, &Grower::Rocks};
		Dice.Shuffle(Ring);
		Ring.resize(5);
		Ring.push_back(&Grower::Camp);
		Ring.push_back(&Grower::Special);
		Dice.Shuffle(Ring);
		const float Turn = Dice.Range(0, 360);
		const int Count = static_cast<int>(Ring.size()) + 1;
		for (int I = 0; I < Count; ++I)
		{
			const float A = (Turn + 360.0f * static_cast<float>(I) / static_cast<float>(Count)) * Pi / 180, R = Dice.Range(5300, 6700);
			const Spot S = {std::cos(A) * R, std::sin(A) * R, G, A * 180 / Pi + Dice.Range(-25, 25)};
			Sites.push_back(S);
			if (I + 1 < Count) { (this->*Ring[static_cast<size_t>(I)])(S); continue; }
			// The mountain with the door in it
			Put("mountain", S); Box(In(S, 500, 0), 480, 620, 500);
			Use(StationId::VaultDoor, In(S, -20, 0, 0, 180));
			Out.VaultDoor = In(S, -230, 0, 100, 180);
			Out.Dens.push_back(In(S, -200, 600));
		}
		Vault();

		// Scattered trees, rocks and things to jump on, away from the sites and the aeroplane
		const auto Free = [this](float X, float Y, float Room) {
			if (std::fabs(X) < 2600 + Room && std::fabs(Y) < 2400 + Room) { return false; }
			return std::all_of(Sites.begin(), Sites.end(), [&](const Spot& S) { return std::hypot(S.X - X, S.Y - Y) > 1150 + Room; });
		};
		for (int I = 0, Done = 0; I < 400 && Done < 46; ++I)
		{
			const float A = Dice.Range(0, 2 * Pi), R = Dice.Range(2700, 8300);
			const Spot P = {std::cos(A) * R, std::sin(A) * R, G, Dice.Range(0, 360)};
			if (!Free(P.X, P.Y, 0)) { continue; }
			const int Kind = Done % 3;
			Put(Def.Trees[Kind], P, Dice.Range(.8f, 1.3f));
			if (Kind != 2) { Box(P, 36, 36, 170); }
			++Done;
		}
		int Pads = 0;
		for (int I = 0; I < 200 && Pads < 6; ++I)
		{
			const float A = Dice.Range(0, 2 * Pi), R = Dice.Range(3000, 7600);
			const Spot P = {std::cos(A) * R, std::sin(A) * R, G, 0};
			if (!Free(P.X, P.Y, -150)) { continue; }
			Out.Pads.push_back({Def.Pad, P, Def.Pad == PadId::Bounce ? 110.0f : 80.0f, -1});
			++Pads;
		}
		if (Def.Pad == PadId::Portal)
		{
			std::vector<int> Mine;
			for (size_t I = 0; I < Out.Pads.size(); ++I) { if (Out.Pads[I].Id == PadId::Portal) { Mine.push_back(static_cast<int>(I)); } }
			if (Mine.size() % 2) { Out.Pads.pop_back(); Mine.pop_back(); }
			for (size_t I = 0; I + 1 < Mine.size(); I += 2) { Out.Pads[static_cast<size_t>(Mine[I])].Pair = Mine[I + 1]; Out.Pads[static_cast<size_t>(Mine[I + 1])].Pair = Mine[I]; }
		}

		// The treasure is in a clear spot, and three posts far apart point at it
		for (int I = 0; I < 200; ++I)
		{
			const float A = Dice.Range(0, 2 * Pi), R = Dice.Range(3400, 7800);
			Out.Treasure = {std::cos(A) * R, std::sin(A) * R, G, 0};
			if (Free(Out.Treasure.X, Out.Treasure.Y, -300)) { break; }
		}
		const float First = Dice.Range(0, 2 * Pi);
		for (int I = 0; I < 3; ++I)
		{
			const float A = First + static_cast<float>(I) * 2 * Pi / 3;
			const float X = std::cos(A) * 3900, Y = std::sin(A) * 3900;
			Out.Posts.push_back({X, Y, G, std::atan2(Out.Treasure.Y - Y, Out.Treasure.X - X) * 180 / Pi});
		}

		// Loot. Parts that are needed first, one to a nook, then fuel, then nice things
		Dice.Shuffle(Nooks);
		size_t At = 0;
		const auto Next = [&]() { Spot S = Nooks[At % Nooks.size()]; if (At >= Nooks.size()) { S.X += 70; S.Y -= 50; S.Z += 20; } ++At; return S; };
		for (const ItemId Id : Needs)
		{
			if (GetItem(Id).Kind == ItemKind::Resource) { continue; } // gathered, not found
			Out.Items.push_back({Id, Next(), true});
		}
		for (int I = 0; I < FuelCans; ++I) { Out.Items.push_back({ItemId::FuelCan, Next(), true}); }
		static const ItemId Nice[] = {ItemId::Medkit, ItemId::Flare, ItemId::Wrench, ItemId::Extinguisher, ItemId::Coconut, ItemId::Banana, ItemId::Trumpet, ItemId::PartyBall, ItemId::Umbrella, ItemId::Gnome, ItemId::BowlingBall, ItemId::Metal, ItemId::Rope, ItemId::Wood};
		for (int I = 0; I < 5; ++I) { Out.Items.push_back({Nice[Dice.Below(14)], Next(), false}); }
		Out.Items.push_back({ItemId::Journal, Next(), false});
		Out.Items.push_back({Dice.Chance(.5f) ? ItemId::MapPiece : ItemId::PilotHat, Next(), false});
		if (Out.Id == IslandId::Military || Dice.Chance(.25f)) { Out.Items.push_back({ItemId::Keycard, Next(), false}); }
		if (Out.Id == IslandId::Creatures || Dice.Chance(.2f)) { Out.Items.push_back({ItemId::GlowOrb, Next(), false}); }
		if (Dice.Chance(.08f)) { Out.Items.push_back({ItemId::GoldenDuck, Next(), false}); }
		return std::move(Out);
	}
};
}

Island GrowIsland(IslandId Id, uint32_t Seed, const std::vector<ItemId>& Needs, int FuelCans) { return Grower(Id, Seed).Grow(Needs, FuelCans); }
}
