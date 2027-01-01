// Islands, grown from a seed. Every machine grows the same one, so only the seed has to be sent.
#pragma once
#include "FFEvents.h"
#include "FFPalette.h"
#include "FFPlane.h"

namespace ff
{
enum class IslandId : uint8_t { Paradise, Military, Jungle, Volcanic, Frozen, Desert, Laboratory, Creatures, Resort, Treasure, Secret, Count };
enum class VaultId : uint8_t { Cave, Temple, Laboratory, Hangar, Count };
enum class PadId : uint8_t { Bounce, Mine, Geyser, Lava, Portal, Count };
enum class NpcId : uint8_t { Passenger, Attendant, Alien, Captain, Trader, Hermit, Scientist, Guest, Count };
enum class CreatureId : uint8_t { Crab, Monkey, Penguin, Boar, Blob, Gremlin, Shade, Count };

struct IslandDef
{
	IslandId Id;
	const char* Name;
	const char* Blurb;
	const char* Trees[3];     // what grows here. The first two are solid
	CreatureId Creature;
	NpcId Local;
	PadId Pad;
	VaultId Vault;
	float Slip;               // 0 grippy, 1 ice
	float Gravity;            // 1 ordinary
	uint8_t Sky[3], Fog[3];
	float Sun;                // 0 to 1, low to high
	std::vector<Paint> Theme; // ground colours
};
const IslandDef& GetIsland(IslandId Id);

struct Loot { ItemId Id; Spot At; bool bPart; };
struct Pad { PadId Id; Spot At; float Radius; int Pair; /* portals */ };
struct Somebody { NpcId Id; Spot At; };

struct Island
{
	IslandId Id = IslandId::Paradise;
	VaultId Vault = VaultId::Cave;
	std::vector<Solid> Solids;
	std::vector<Piece> Pieces;
	std::vector<Placed> Stations;
	std::vector<Loot> Items;
	std::vector<Pad> Pads;
	std::vector<Somebody> People;
	std::vector<Spot> Dens;   // where creatures come from
	std::vector<Spot> Wakes;  // where people wake up
	std::vector<Spot> Posts;  // treasure posts, each pointing at the treasure
	Spot Treasure;            // dig here
	Spot VaultDoor, VaultIn;  // outside the door, and inside it
	float Radius = 9000;
};
/** Places what the broken systems need, plus fuel and a few spares. */
Island GrowIsland(IslandId Id, uint32_t Seed, const std::vector<ItemId>& Needs, int FuelCans);
constexpr float VaultFloor = -4000;
/** Under a roof in the vault, rather than outside. */
inline bool InVault(float Z) { return Z < -3000; }
}
