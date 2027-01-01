// The Flight From Hell rules core. Standard C++ only, so it can be built and tested without Unreal (see Tests/).
#pragma once
#include <cstdint>
#include <string>
#include <vector>

namespace ff
{
/** Small deterministic generator (SplitMix64). The same seed gives the same island on every machine. */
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
	template <class T> void Shuffle(std::vector<T>& List)
	{
		for (int I = static_cast<int>(List.size()) - 1; I > 0; --I) { std::swap(List[static_cast<size_t>(I)], List[static_cast<size_t>(Below(I + 1))]); }
	}

private:
	uint64_t State;
};

enum class Phase : uint8_t { Lobby, Takeoff, Flight, Falling, Island, Landing, Ending };
enum class ModeId : uint8_t { Normal, Endless, Chaos, Versus, Survival, Count };
enum class Hardness : uint8_t { Gentle, Normal, Hell, Count };
enum class SystemId : uint8_t { EngineL, EngineR, Wings, Electrics, Controls, Navigation, Gear, Hull, Count };
constexpr int Systems = static_cast<int>(SystemId::Count);
constexpr int MostPlayers = 6;
inline const char* SystemName(SystemId S)
{
	static const char* const Names[] = {"Left engine", "Right engine", "Wings", "Electrics", "Controls", "Navigation", "Landing gear", "Hull"};
	return Names[static_cast<int>(S)];
}

struct ModeDef { const char* Name; const char* Blurb; float GapLow, GapHigh; /* seconds between events */ float Distance; /* seconds of healthy flying, 0 never ends */ };
inline const ModeDef& GetMode(ModeId M)
{
	static const ModeDef List[] = {
		{"Normal flight", "A random adventure: events, crashes, islands, repairs.", 55, 100, 560},
		{"Endless flight", "No destination. See how long you last.", 45, 85, 0},
		{"Chaos mode", "Disasters every few seconds. Wobblier physics.", 18, 38, 480},
		{"Friends vs friends", "Secret challenges. The most points wins, if anybody survives.", 50, 90, 480},
		{"Island survival", "You've already crashed. Good luck.", 55, 100, 260}};
	return List[static_cast<int>(M) % static_cast<int>(ModeId::Count)];
}
inline const char* HardnessName(Hardness H) { static const char* const N[] = {"Gentle", "Normal", "Hell"}; return N[static_cast<int>(H) % 3]; }

enum class Hue : uint8_t { Red, Yellow, Blue, Green, Purple, Cream, Orange, Pink, Count };
enum class Shape : uint8_t { Box, Sphere, Capsule };
enum class Material : uint8_t { Rubber, Leather, Wood, Metal, Glass, Card, Count };

/** Something solid. Boxes only: cheap, predictable, and the same everywhere. Yaw then pitch, in degrees. */
struct Solid { float X, Y, Z, HalfX, HalfY, HalfZ, Yaw = 0, Pitch = 0; };
struct Piece { const char* Mesh; float X, Y, Z, Yaw = 0, Scale = 1; };
struct Spot { float X = 0, Y = 0, Z = 0, Yaw = 0; };
}
