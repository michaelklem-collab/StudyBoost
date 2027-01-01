// Everything that can be picked up.
#pragma once
#include "FFTypes.h"

namespace ff
{
enum class ItemId : uint8_t
{
	// Aeroplane parts
	Turbine, SparkPlug, FanBlade, FuelCan, WingPanel, WireCoil, NavComputer, Yoke, Wheel, Toolbox,
	// Resources
	Metal, Wood, Rope,
	// Food
	Fish, Coconut, Sandwich, Banana, Pie, Coffee,
	// Useful
	Extinguisher, Medkit, Flare, Wrench, Trumpet,
	// Cabin clutter
	Suitcase, Briefcase, Duck, Teapot, BowlingBall, Cactus, Pillow, LifeJacket, Umbrella, PartyBall, Boot, Gnome, Chair, BananaPeel,
	// Secrets
	GlowOrb, PilotHat, MapPiece, Journal, GoldBar, Keycard, GoldenDuck,
	Count
};
enum class ItemKind : uint8_t { Part, Resource, Food, Tool, Junk, Secret };
/** What happens when it's used in the hand. */
enum class ItemUse : uint8_t { None, Eat, Peel, Spray, Heal, Light, Honk, Squeak, Party, Read };

struct ItemDef
{
	ItemId Id;
	const char* Mesh;
	const char* Name;
	ItemKind Kind;
	Shape Body;
	float HalfX, HalfY, HalfZ; // cm. Sphere uses X as radius; capsule uses X as radius, Z as half height
	float Kg, Bounce, Friction;
	Material Feel;
	ItemUse Use;
	const char* Hint; // what using it does
};
const std::vector<ItemDef>& Items();
const ItemDef& GetItem(ItemId Id);
/** A random thing of a kind. */
ItemId PickItem(Rng& Dice, ItemKind Kind);
}
