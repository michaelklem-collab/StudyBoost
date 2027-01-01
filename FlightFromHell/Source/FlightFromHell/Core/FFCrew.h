// Players: what they look like, what they're secretly up to, what they've done, and what they've earned.
#pragma once
#include "FFTypes.h"

namespace ff
{
/** Counted for every player. Missions and achievements are all "do this many of that", so new ones are one line. */
enum class Stat : uint8_t
{
	Throws, ThrownPeople, Carried, Rescues, Bonked, Slaps, DanceSeconds, Repairs, Mistakes, Chickens, Sabotages, PilotSeconds,
	PartsFound, PartsSunk, Dug, Treasures, Crashes, Landings, Eaten, Flushes, Buttons, Secrets, Talks, Slips, Tripped, HitWithThrow,
	BathroomSeconds, Searched, CreaturesHit, PiesLanded, Endings, Flights, LuggageTossed, NightsSurvived, Honks, Seated,
	Count
};
constexpr int StatCount = static_cast<int>(Stat::Count);

enum class RoleId : uint8_t { Pilot, Mechanic, Detective, Saboteur, Explorer, Medic, Hunter, Count };
struct RoleDef { RoleId Id; const char* Name; const char* Blurb; Hue Colour; };
const RoleDef& GetRole(RoleId Id);
/** One role each, in joining order. A saboteur needs at least three people, or two in Chaos and Friends vs friends. */
std::vector<RoleId> DealRoles(Rng& Dice, int Players, ModeId Mode);

struct MissionDef { const char* Text; Stat What; int Count; int Role; /* -1 anybody */ int Coins; };
const std::vector<MissionDef>& Missions();
/** Two secret missions: one that suits the role if there is one, and one that suits nobody. */
std::vector<int> DealMissions(Rng& Dice, RoleId Role, ModeId Mode);

struct AwardDef { const char* Name; const char* Text; Stat What; int Count; int Coins; };
const std::vector<AwardDef>& Awards();

enum class WearKind : uint8_t { Character, Hat, Skin, Emote };
struct WearDef
{
	WearKind Kind;
	const char* Mesh; // body_<Mesh>, hat mesh, skin number or emote name
	const char* Name;
	int Cost;         // coins. 0 is free
	int Ending;       // needs this ending instead of coins, or -1
};
const std::vector<WearDef>& Wardrobe();
/** First entry of a kind, which everybody owns. */
int FirstWear(WearKind Kind);
/** The number of an emote, hat, skin or character among its own kind, or -1. */
int WearAt(WearKind Kind, int Index);

enum class UpgradeId : uint8_t { Engines, Wings, Navigation, Tank, Emergency, Hull, Cockpit, Storage, Parachute, Count };
struct UpgradeDef { UpgradeId Id; const char* Name; const char* Blurb; int Cost; };
const std::vector<UpgradeDef>& Upgrades();

/** Saved on the player's own PC. */
struct Profile
{
	int Coins = 0;
	int Character = 0, Hat = -1, Colour = 0, Skin = 0; // wardrobe entries, except Colour
	uint64_t Owned = 0;    // wardrobe bits
	uint32_t Upgrades = 0; // the host's are used
	uint32_t Endings = 0;
	uint64_t Awards = 0;
	int MapPieces = 0;     // bits
	std::vector<int> Totals = std::vector<int>(static_cast<size_t>(StatCount), 0);

	bool Owns(int Wear) const;
	bool Has(UpgradeId Id) const { return (Upgrades >> static_cast<int>(Id)) & 1u; }
	bool BuyWear(int Wear);
	bool BuyUpgrade(UpgradeId Id);
	/** Adds a round. Returns the awards newly earned, already paid. */
	std::vector<int> Bank(const std::vector<int>& Round, int CoinsEarned, int Ending);
};
/** Makes a damaged or edited save safe to use. */
void Repair(Profile& P);
}
