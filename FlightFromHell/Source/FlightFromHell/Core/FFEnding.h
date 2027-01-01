// Twenty ways it can end, and one way it can just stop. Each is its own little film: a set, actors who move, cameras,
// lines and sounds. The game plays this data, and Tools/blender/endings.py can draw it.
#pragma once
#include "FFTypes.h"

namespace ff
{
constexpr int EndingCount = 20;
enum EndingNumber
{
	EndNone = -1, EndDisaster = 0, EndPerfect = 1, EndEscape, EndEmergency, EndWrongPlace, EndLegend, EndChickens, EndForever, EndMechanics, EndBathroom, EndRich,
	EndAbduction, EndLaboratory, EndCaptain, EndHangar, EndSecretIsland, EndBetrayal, EndHero, EndLastSecond, EndKingdom, EndMystery
};
enum class EndKind : uint8_t { Normal, Funny, Secret, Chaotic, Disaster };
enum class Act : uint8_t { Stand, Wave, Dance, Cheer, Scream, Sit, Flap, Tumble, Sad, Bow, Hover, Spin, Point };

/** Who is "crew0" to "crew5" (players; crew0 is the star), a body such as "captain", or "m:mesh" for a thing. */
struct Actor { const char* Who; Act Does; float X, Y, Z, Yaw; float ToX, ToY, ToZ; float From = 0, To = 0; float Scale = 1; };
struct Shot { float At; float Eye[3], EyeTo[3]; float Look[3], LookTo[3]; float Lens = 60; };
struct Line { float At; const char* Who; const char* Text; }; // %s is the star's name
struct Cue { float At; const char* Sound; int Burst; float X = 0, Y = 0, Z = 0; }; // Burst is an EFFBurst, or -1
struct Scene
{
	int Number;
	const char* Name;
	EndKind Kind;
	const char* Blurb;   // shown in the book once it's been seen
	const char* Clue;    // shown in the book before that. Never says how
	const char* Badge;
	int Coins;
	const char* Music;
	uint8_t Sky[3];
	float Sun;           // 0 night, 1 noon
	float Seconds;
	std::vector<Piece> Set;
	std::vector<Actor> Cast;
	std::vector<Shot> Shots;
	std::vector<Line> Script;
	std::vector<Cue> Cues;
	std::vector<const char*> Credits;
};
const Scene& GetEnding(int Number);
const char* KindName(EndKind K);
}
