// Lost Property rules core. Standard C++ only, so it can be built and tested without Unreal (see Tests/).
#pragma once
#include <cstdint>
#include <string>
#include <vector>

namespace lp
{
/** Small deterministic generator (SplitMix64). The same seed gives the same shift on every platform. */
class Rng
{
public:
	explicit Rng(uint64_t Seed = 1) : State(Seed) {}
	uint32_t Next()
	{
		State += 0x9E3779B97F4A7C15ull;
		uint64_t Z = State;
		Z = (Z ^ (Z >> 30)) * 0xBF58476D1CE4E5B9ull;
		Z = (Z ^ (Z >> 27)) * 0x94D049BB133111EBull;
		return static_cast<uint32_t>((Z ^ (Z >> 31)) >> 32);
	}
	/** Whole number in [0, Count). Count of 0 gives 0. */
	int Below(int Count) { return Count > 0 ? static_cast<int>(Next() % static_cast<uint32_t>(Count)) : 0; }
	int Between(int Low, int High) { return Low + Below(High - Low + 1); }
	float Unit() { return static_cast<float>(Next() >> 8) / 16777216.0f; }
	float Range(float Low, float High) { return Low + (High - Low) * Unit(); }
	bool Chance(float P) { return Unit() < P; }

private:
	uint64_t State;
};

/** Facts about an object. Bit positions are replicated and saved, so only ever add to the end. */
enum class Trait : uint8_t
{
	// Seen by looking
	Round, Boxy, Long, Handle, Shiny, Small,
	// Heard by shaking
	Rattles, Sloshes, Ticks, Silent,
	// Found by poking
	Honks, WontStayShut, Floats, FullOfBags, Prickly, Sings, Smells, Unmoved,
	// Read off the scale
	Light, Middling, Heavy, ChangesWeight,
	// Noticed when it misbehaves
	Mimics, MovesThings, Leaks, PullsMetal, Fragile,
	// Added later. The order can't change, so MethodFor says how these are found
	MovesUnseen, ComesBack, GoesOff, StartsParty,
	Count
};
static_assert(static_cast<int>(Trait::Count) <= 31, "trait sets are sent as a signed 32-bit number");
using TraitSet = uint32_t;
constexpr TraitSet Bit(Trait T) { return 1u << static_cast<uint32_t>(T); }
constexpr bool Has(TraitSet S, Trait T) { return (S & Bit(T)) != 0; }

/** How staff can find a trait out. */
enum class Method : uint8_t { Look, Shake, Poke, Weigh, Watch, Count };

enum class Colour : uint8_t { Red, Yellow, Blue, Green, Purple, Cream, Count };
enum class Shape : uint8_t { Box, Sphere, Capsule };
enum class Material : uint8_t { Rubber, Leather, Wood, Metal, Glass, Card, Count };

/** Which piece of game code drives the object. "None" objects are honest, ordinary decoys. */
enum class Behaviour : uint8_t
{
	None, LoudDuck, StubbornLid, ShiftingWeight, Floaty, Copycat, OrbitClock, BagOfBags, Nervous, Magnetic, Leaky, Horn, Songbird, Spiky, Shy, Loyal, Jet, Party,
	Count
};

struct ItemDef
{
	const char* Id;          // also the mesh name: SM_<Id>
	const char* Name;        // shown once staff have worked out what it is
	const char* VagueName;   // shown before that
	Shape Body;
	float HalfX, HalfY, HalfZ; // cm. Sphere uses X as radius; capsule uses X as radius, Z as half height
	float MassKg;
	float Bounce, Friction;
	Material Feel;
	Behaviour Acts;
	TraitSet Declared;
	int Oddness;             // 0 ordinary, 1 quirky, 2 trouble. Gates which days it can turn up
	int Value;               // pounds paid for its return
};

struct Clue
{
	bool bIsColour = false;
	Trait What = Trait::Round;
	Colour Hue = Colour::Red;
	Colour OrHue = Colour::Red; // equals Hue unless the customer is unsure. One of the two is always right
	std::string Text;
};

struct ItemKey
{
	int Def = 0;
	Colour Hue = Colour::Red;
	bool operator==(const ItemKey& O) const { return Def == O.Def && Hue == O.Hue; }
};
}
