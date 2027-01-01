#include "FFItems.h"

namespace ff
{
const std::vector<ItemDef>& Items()
{
	using I = ItemId; using K = ItemKind; using U = ItemUse; using M = Material;
	static const std::vector<ItemDef> List = {
		{I::Turbine, "turbine", "Turbine", K::Part, Shape::Capsule, 26, 26, 34, 24, .1f, .7f, M::Metal, U::None, ""},
		{I::SparkPlug, "spark_plug", "Giant spark plug", K::Part, Shape::Capsule, 9, 9, 24, 2, .3f, .5f, M::Metal, U::None, ""},
		{I::FanBlade, "fan_blade", "Fan blade", K::Part, Shape::Box, 44, 13, 6, 8, .2f, .5f, M::Metal, U::None, ""},
		{I::FuelCan, "fuel_can", "Can of fuel", K::Part, Shape::Box, 15, 24, 28, 13, .1f, .7f, M::Metal, U::None, ""},
		{I::WingPanel, "wing_panel", "Wing panel", K::Part, Shape::Box, 62, 40, 5, 20, .1f, .6f, M::Metal, U::None, ""},
		{I::WireCoil, "wire_coil", "Coil of wire", K::Part, Shape::Capsule, 18, 18, 19, 4, .3f, .7f, M::Rubber, U::None, ""},
		{I::NavComputer, "nav_computer", "Navigation computer", K::Part, Shape::Box, 18, 24, 19, 8, .1f, .6f, M::Metal, U::None, ""},
		{I::Yoke, "yoke", "Steering yoke", K::Part, Shape::Box, 12, 24, 14, 4, .2f, .5f, M::Metal, U::None, ""},
		{I::Wheel, "wheel", "Landing wheel", K::Part, Shape::Capsule, 30, 30, 31, 22, .6f, .8f, M::Rubber, U::None, ""},
		{I::Toolbox, "toolbox", "Toolbox", K::Part, Shape::Box, 15, 30, 17, 9, .1f, .6f, M::Metal, U::None, ""},
		{I::Metal, "metal", "Scrap metal", K::Resource, Shape::Box, 28, 20, 8, 8, .2f, .6f, M::Metal, U::None, ""},
		{I::Wood, "wood", "Planks", K::Resource, Shape::Box, 42, 14, 9, 7, .2f, .6f, M::Wood, U::None, ""},
		{I::Rope, "rope", "Rope", K::Resource, Shape::Capsule, 18, 18, 19, 3, .1f, .9f, M::Leather, U::None, ""},
		{I::Fish, "fish", "Suspicious fish", K::Food, Shape::Box, 25, 7, 10, 2, .5f, .15f, M::Rubber, U::Eat, "Eat it"},
		{I::Coconut, "coconut", "Coconut", K::Food, Shape::Sphere, 13, 13, 13, 2.5f, .4f, .5f, M::Wood, U::Eat, "Eat it"},
		{I::Sandwich, "sandwich", "Airline sandwich", K::Food, Shape::Box, 16, 14, 8, .8f, .1f, .8f, M::Card, U::Eat, "Eat it, if you dare"},
		{I::Banana, "banana", "Banana", K::Food, Shape::Box, 15, 8, 6, .6f, .2f, .5f, M::Rubber, U::Peel, "Eat it and leave the peel for a friend"},
		{I::Pie, "pie", "Cream pie", K::Food, Shape::Box, 17, 17, 9, 1, 0, .9f, M::Rubber, U::Eat, "Eat it. Or throw it at somebody"},
		{I::Coffee, "coffee", "Coffee", K::Food, Shape::Capsule, 9, 9, 13, .8f, .1f, .6f, M::Glass, U::Eat, "Drink it"},
		{I::Extinguisher, "extinguisher", "Extinguisher", K::Tool, Shape::Capsule, 12, 12, 29, 7, .15f, .5f, M::Metal, U::Spray, "Spray it. It pushes back"},
		{I::Medkit, "medkit", "First aid kit", K::Tool, Shape::Box, 11, 23, 17, 3, .1f, .6f, M::Card, U::Heal, "Heal yourself and anybody near"},
		{I::Flare, "flare", "Flare", K::Tool, Shape::Capsule, 6, 6, 21, 1, .2f, .6f, M::Card, U::Light, "Light it. Monsters hate it"},
		{I::Wrench, "wrench", "Wrench", K::Tool, Shape::Box, 6, 9, 28, 3, .2f, .5f, M::Metal, U::None, "Holding it makes repairs quicker"},
		{I::Trumpet, "trumpet", "Trumpet", K::Tool, Shape::Box, 32, 10, 11, 2.2f, .25f, .45f, M::Metal, U::Honk, "Blow it at somebody"},
		{I::Suitcase, "suitcase", "Suitcase", K::Junk, Shape::Box, 34, 14, 25, 11, .15f, .6f, M::Leather, U::None, ""},
		{I::Briefcase, "briefcase", "Briefcase", K::Junk, Shape::Box, 28, 9, 20, 5, .1f, .6f, M::Leather, U::None, ""},
		{I::Duck, "rubber_duck", "Rubber duck", K::Junk, Shape::Sphere, 17, 17, 17, 1.2f, .85f, .5f, M::Rubber, U::Squeak, "Squeeze it"},
		{I::Teapot, "teapot", "Teapot", K::Junk, Shape::Sphere, 17, 17, 17, 2.1f, .15f, .5f, M::Metal, U::None, ""},
		{I::BowlingBall, "bowling_ball", "Bowling ball", K::Junk, Shape::Sphere, 16, 16, 16, 9.5f, .1f, .25f, M::Rubber, U::None, ""},
		{I::Cactus, "cactus", "Emotional support cactus", K::Junk, Shape::Capsule, 14, 14, 24, 3.8f, .1f, .7f, M::Card, U::None, ""},
		{I::Pillow, "pillow", "Travel pillow", K::Junk, Shape::Box, 18, 24, 8, .5f, .5f, .9f, M::Leather, U::None, ""},
		{I::LifeJacket, "life_jacket", "Life jacket", K::Junk, Shape::Box, 10, 24, 28, 1, .2f, .9f, M::Leather, U::None, ""},
		{I::Umbrella, "umbrella", "Umbrella", K::Junk, Shape::Capsule, 9, 9, 48, 1.6f, .2f, .5f, M::Leather, U::None, "Hold it while you fall"},
		{I::PartyBall, "party_ball", "Party ball", K::Junk, Shape::Sphere, 17, 17, 17, 3.4f, .35f, .5f, M::Glass, U::Party, "Everybody dances"},
		{I::Boot, "boot", "Single boot", K::Junk, Shape::Box, 17, 9, 17, 1.4f, .3f, .8f, M::Leather, U::None, ""},
		{I::Gnome, "gnome", "Gnome", K::Junk, Shape::Capsule, 14, 14, 27, 5.5f, .1f, .6f, M::Glass, U::None, ""},
		{I::Chair, "folding_chair", "Folding chair", K::Junk, Shape::Box, 22, 22, 40, 5, .2f, .5f, M::Metal, U::None, ""},
		{I::BananaPeel, "banana_peel", "Banana peel", K::Junk, Shape::Box, 15, 15, 5, .3f, 0, .6f, M::Rubber, U::None, ""},
		{I::GlowOrb, "glow_orb", "Humming orb", K::Secret, Shape::Sphere, 15, 15, 15, 2, .6f, .4f, M::Glass, U::None, "Somebody on this flight would like this"},
		{I::PilotHat, "pilot_hat", "A pilot's hat", K::Secret, Shape::Box, 20, 20, 11, .5f, .1f, .8f, M::Leather, U::None, "The label says: if found, return to the captain"},
		{I::MapPiece, "map_piece", "Torn piece of a map", K::Secret, Shape::Box, 17, 14, 4, .2f, 0, .9f, M::Card, U::Read, "Study it"},
		{I::Journal, "journal", "Page of a journal", K::Secret, Shape::Box, 15, 12, 4, .4f, 0, .9f, M::Card, U::Read, "Read it"},
		{I::GoldBar, "gold_bar", "Gold bar", K::Secret, Shape::Box, 18, 9, 7, 12, .05f, .6f, M::Metal, U::None, ""},
		{I::Keycard, "keycard", "Keycard", K::Secret, Shape::Box, 13, 9, 3, .1f, .1f, .8f, M::Card, U::None, "Opens something in a mountain"},
		{I::GoldenDuck, "golden_duck", "The golden duck", K::Secret, Shape::Sphere, 17, 17, 17, 4, .7f, .5f, M::Metal, U::Squeak, "Squeeze it, respectfully"},
	};
	return List;
}
const ItemDef& GetItem(ItemId Id) { return Items()[static_cast<size_t>(Id) < Items().size() ? static_cast<size_t>(Id) : 0]; }
ItemId PickItem(Rng& Dice, ItemKind Kind)
{
	std::vector<ItemId> Of;
	for (const ItemDef& D : Items()) { if (D.Kind == Kind && D.Id != ItemId::BananaPeel) { Of.push_back(D.Id); } }
	return Of[static_cast<size_t>(Dice.Below(static_cast<int>(Of.size())))];
}
}
