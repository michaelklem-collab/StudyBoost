#pragma once
#include "LPClues.h"

namespace lp
{
enum class BeatKind : uint8_t { Train, Customer, Event };
struct Beat
{
	float Time = 0;
	BeatKind Kind = BeatKind::Customer;
	int Amount = 0; // Train: how many objects
	EventId Which = EventId::PowerCut;
};

struct ShiftPlan
{
	int Day = 1;
	int Players = 1;
	float Duration = 300;
	int Customers = 0;
	std::vector<Beat> Beats; // sorted by time
};

/** Lays out one shift. Same inputs, same shift. */
ShiftPlan PlanShift(uint64_t Seed, int Day, int Players);

/** Picks what is in a delivery. At least one pair is easy to confuse, so inspecting always matters. */
std::vector<ItemKey> PackTrain(Rng& R, int Amount, int Day);

/** Ducks. */
std::vector<ItemKey> PackDucks(Rng& R, int Amount);

/** Live objects allowed in the room. Keeps physics and bandwidth predictable. */
constexpr int MaxLiveItems = 64;

enum class Verdict : uint8_t { Right, RightButBroken, Wrong, NobodyThere };

struct Report
{
	int Served = 0, Wrong = 0, LeftUnhappy = 0, Broken = 0, OnFloor = 0;
	int Fees = 0, Tips = 0, Fines = 0, Bonus = 0, Pay = 0;
	int BestRun = 0; // most returned in a row without a slip
	int Reputation = 0;
	int Score = 0; // 0 to 100
	char Grade = 'D';
	std::string Headline;
};

/** Keeps the books for one shift. The server owns the only one; clients see copies of its results. */
class Ledger
{
public:
	static constexpr int Windows = 3;

	/** Empty windows, or -1. */
	int FreeWindow() const;
	bool Open(int Window, const Request& R);
	const Request* At(int Window) const;
	/** Runs patience down. Returns the windows whose customers gave up (now empty). */
	std::vector<Request> Tick(float Dt);
	Verdict Deliver(int Window, const ItemKey& Item, bool bBroken, Request* OutServed = nullptr);
	bool AskMore(int Window);
	void NoteBroken() { ++Books.Broken; }
	void NoteFine(int Pounds) { Books.Fines += Pounds; }
	void NoteTip(int Pounds) { Books.Tips += Pounds; }
	void NoteBonus(int Pounds) { Books.Bonus += Pounds; }
	/** Closes up. Anyone still waiting goes home unhappy. */
	Report Close(int ItemsOnFloor);
	const Report& SoFar() const { return Books; }
	/** How many have been right since the last mistake, breakage handed over, or customer lost. */
	static constexpr int AirMailTip = 6; // for anything that reaches a customer without touching the counter
	int InARow() const { return Run; }
	/** Extra tip for the next one, given how many are already in a row. */
	static int RunBonus(int Already) { return Already < 2 ? 0 : Already > 6 ? 10 : 2 * (Already - 1); }

private:
	struct Desk { bool bBusy = false; Request Who; };
	Desk Desks[Windows];
	Report Books;
	float PatienceLeftSum = 0;
	int Run = 0;
};
}
