// Mending things: what each broken system needs, and the small puzzles that stand between you and a working aeroplane.
#pragma once
#include "FFItems.h"
#include "FFPlane.h"

namespace ff
{
enum class MiniId : uint8_t { None, Wires, Simon, Needle, Dials, Count };

/** One puzzle. The same seed makes the same puzzle, so the server and the player agree what was on the screen. */
class Mini
{
public:
	Mini() = default;
	Mini(MiniId InKind, uint32_t Seed, int Level);
	/** Wires: a left end (0..), then a right end (10..). Simon: a colour. Needle: anything. Dials: a dial. */
	void Press(int Button, double Time);
	MiniId Kind = MiniId::None;
	int Size = 0;            // wires, colours to remember, hits needed, or dials
	std::vector<int> Order;  // Wires: which right end each left end belongs to. Simon: the tune. Dials: where each points, 0 is right
	std::vector<int> Joined; // Wires: the right end each left end is on, or -1
	int Picked = -1;         // Wires: the left end in hand
	int Step = 0;            // Simon: notes right so far this round. Needle: hits so far
	int Round = 1;           // Simon: how much of the tune is being asked for
	double ShownAt = 0;      // Simon: when the tune started playing
	int Mistakes = 0;
	bool bDone = false;
	/** Where the needle is, 0 to 1. Green is between Low and High. */
	float NeedleAt(double Time) const;
	float Low = .4f, High = .6f;

private:
	float Pace = 1;
};
/** What to press next to solve it. Used by the tests, and by nobody else, honestly. */
int SolveStep(const Mini& M, double Time);

struct Task
{
	SystemId System = SystemId::Hull;
	StationId At = StationId::OutHull;
	std::vector<ItemId> Needs;
	uint32_t Fitted = 0; // one bit for each need
	MiniId Puzzle = MiniId::None;
	int Level = 1;
	bool bHold = false;  // mended by holding E, and quicker together
	bool bHelper = false; // somebody has to hold the part in place while somebody else tightens it
	float Work = 0;      // seconds of holding
	bool bDone = false;
	bool HasEverything() const { return Fitted == (1u << Needs.size()) - 1; }
	/** Which need this would fill, or -1. */
	int Wants(ItemId Id) const;
};
/** After a crash: what broke. Health is changed to match. */
std::vector<Task> Smash(Rng& Dice, float (&Health)[Systems], int Players, Hardness Hard, bool bThickHull, bool bGentle);
Task TaskFor(SystemId System, int Players, Hardness Hard);
}
