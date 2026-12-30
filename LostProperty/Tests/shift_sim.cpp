// Plays thousands of shifts with pretend staff, using the real rules, to see whether the difficulty is sane.
// It says nothing about whether carrying things feels good. Only people can say that.
#include "LPProfile.h"
#include <cstdio>
#include <cstring>
#include <memory>
#include <algorithm>
using namespace lp;

struct Skill { const char* Name; float Pace; float Think; float Slip; bool bAsks; };
struct Object { ItemKey Key; TraitSet Known = 0; bool bGone = false; bool bHeld = false; };
struct Worker { float Busy = 0; int Item = -1; int Window = -1; int Job = 0; bool bScale = false; };

static Report Play(uint64_t Seed, int Day, int Players, const Skill& S)
{
	Rng R(Seed ^ 0xABCDEF);
	const ShiftPlan Plan = PlanShift(Seed, Day, Players);
	Ledger L;
	std::vector<Object> Room;
	std::vector<Worker> Staff(static_cast<size_t>(Players));
	size_t Next = 0;
	int Waiting = 0, Ids = 0;
	float Slow = 0;
	const float Dt = .25f;
	for (float T = 0; T < Plan.Duration; T += Dt)
	{
		for (; Next < Plan.Beats.size() && Plan.Beats[Next].Time <= T; ++Next)
		{
			const Beat& B = Plan.Beats[Next];
			if (B.Kind == BeatKind::Train) { for (const ItemKey& K : PackTrain(R, B.Amount, Day)) { Object O; O.Key = K; O.Known = TraitsFoundBy(Method::Look); Room.push_back(O); } }
			if (B.Kind == BeatKind::Customer) { ++Waiting; }
			if (B.Kind == BeatKind::Event) { Slow = 14; }
		}
		Slow -= Dt;
		if (Waiting && L.FreeWindow() >= 0)
		{
			std::vector<ItemKey> Around; std::vector<ItemKey> Free;
			for (const Object& O : Room)
			{
				if (O.bGone) { continue; }
				Around.push_back(O.Key);
				bool bTaken = false;
				for (int W = 0; W < Ledger::Windows; ++W) { bTaken |= L.At(W) && L.At(W)->Wanted == O.Key; }
				if (!bTaken) { Free.push_back(O.Key); }
			}
			if (!Free.empty()) { L.Open(L.FreeWindow(), MakeRequest(R, ++Ids, Free[static_cast<size_t>(R.Below(static_cast<int>(Free.size())))], Around, Day, Players)); --Waiting; }
		}
		L.Tick(Dt);
		for (Worker& W : Staff)
		{
			W.Busy -= Dt * (Slow > 0 ? .55f : 1.f);
			if (W.Busy > 0) { continue; }
			if (W.Item >= 0) // finish what we were doing
			{
				Object& O = Room[static_cast<size_t>(W.Item)];
				O.bHeld = false;
				if (W.Job == 1)
				{
					O.Known |= TraitsFoundBy(Method::Shake) | TraitsFoundBy(Method::Poke);
					if (W.bScale) { O.Known |= TraitsFoundBy(Method::Weigh); }
					if (W.bScale || R.Chance(.7f)) { O.Known |= TraitsFoundBy(Method::Watch); }
				}
				else if (L.At(W.Window)) { const Verdict V = L.Deliver(W.Window, O.Key, R.Chance(.03f)); O.bGone = V != Verdict::Wrong; }
				W.Item = -1;
				W.Busy = S.Think * R.Range(.5f, 1.5f);
				continue;
			}
			// Choose the customer in most trouble nobody else is serving, then the likeliest object.
			int Best = -1;
			for (int I = 0; I < Ledger::Windows; ++I)
			{
				const Request* Q = L.At(I);
				bool bCovered = false;
				for (const Worker& O : Staff) { bCovered |= O.Item >= 0 && O.Window == I && O.Job == 2; }
				if (Q && !bCovered && (Best < 0 || Q->Patience < L.At(Best)->Patience)) { Best = I; }
			}
			if (Best < 0) { W.Busy = 1; continue; }
			const Request* Q = L.At(Best);
			std::vector<int> Sure, Maybe;
			for (size_t I = 0; I < Room.size(); ++I)
			{
				const Object& O = Room[I];
				if (O.bGone || O.bHeld) { continue; }
				bool bNo = false, bUnknown = false;
				for (int C = 0; C < Q->Told; ++C)
				{
					const Clue& K = Q->Clues[static_cast<size_t>(C)];
					if (!K.bIsColour && !(O.Known & Bit(K.What))) { bUnknown = true; } else if (!Fits(K, O.Key)) { bNo = true; }
				}
				if (!bNo) { (bUnknown ? Maybe : Sure).push_back(static_cast<int>(I)); }
			}
			if (Sure.size() > 1 && S.bAsks && Q->Told < static_cast<int>(Q->Clues.size())) { L.AskMore(Best); W.Busy = 3; continue; }
			const bool bGuess = R.Chance(S.Slip);
			const std::vector<int>& From = !Sure.empty() ? Sure : Maybe;
			if (From.empty()) { W.Busy = 1; continue; }
			W.Item = From[static_cast<size_t>(R.Below(static_cast<int>(From.size())))];
			W.Window = Best;
			W.Job = (!Sure.empty() || bGuess) ? 2 : 1;
			Room[static_cast<size_t>(W.Item)].bHeld = true;
			// Shaking and poking happen where the object lies. The scale is a walk, taken when that's all that is left to try.
			W.bScale = Has(Room[static_cast<size_t>(W.Item)].Known, Trait::Rattles);
			W.Busy = (W.Job == 2 ? R.Range(7, 13) : W.bScale ? R.Range(6, 9) : R.Range(2.5f, 5)) * S.Pace;
		}
	}
	int Left = 0;
	for (const Object& O : Room) { Left += !O.bGone; }
	return L.Close(static_cast<int>(static_cast<float>(Left) * (.35f * S.Pace)));
}

int main(int Argc, char** Argv)
{
	const bool bCheck = Argc > 1 && !std::strcmp(Argv[1], "--check");
	const Skill Skills[] = {{"new", 1.6f, 4, .3f, false}, {"average", 1.15f, 2, .1f, true}, {"sharp", .85f, 1, .02f, true}, {"guesser", .85f, 1, 1.f, true}};
	bool bOk = true;
	std::printf("%-8s %3s %7s | %5s %5s %6s %6s | grades S/A/B/C/D %%\n", "staff", "day", "players", "score", "pay", "served", "left");
	double Sharp[16] = {}, SharpPay[16] = {};
	int Slot = 0;
	for (const Skill& S : Skills) for (const int Day : {1, 3, 6, 10}) for (int Players = 1; Players <= 4; ++Players)
	{
		Slot %= 16;
		const int N = 400;
		double Score = 0, Pay = 0, Served = 0, Gone = 0;
		int G[5] = {};
		for (int I = 0; I < N; ++I)
		{
			const Report B = Play(static_cast<uint64_t>(I) + 1, Day, Players, S);
			Score += B.Score; Pay += B.Pay; Served += B.Served; Gone += B.LeftUnhappy;
			++G[std::strchr("SABCD", B.Grade) - "SABCD"];
		}
		Score /= N; Pay /= N;
		std::printf("%-8s %3d %7d | %5.1f %5.0f %6.1f %6.1f | %d/%d/%d/%d/%d\n", S.Name, Day, Players, Score, Pay, Served / N, Gone / N, G[0] * 100 / N, G[1] * 100 / N, G[2] * 100 / N, G[3] * 100 / N, G[4] * 100 / N);
		// Limits: a new solo player shouldn't be crushed on day 1; an average one should pass; sharp play should always beat average.
		if (Day == 1 && Score < 50) { bOk = false; std::printf("  ^ too hard for a first day\n"); }
		// Pretend staff never fumble, so real people will land a grade or so lower than this.
		if (!std::strcmp(S.Name, "average") && (Score < 60 || Score > 95)) { bOk = false; std::printf("  ^ average staff should land between 60 and 95\n"); }
		if (!std::strcmp(S.Name, "sharp")) { Sharp[Slot] = Score; SharpPay[Slot] = Pay; }
		if (!std::strcmp(S.Name, "guesser") && (Score > Sharp[Slot] - 5 || Pay > SharpPay[Slot])) { bOk = false; std::printf("  ^ guessing should be clearly worse than investigating\n"); }
		++Slot;
		if (!std::strcmp(S.Name, "sharp") && Score < 70) { bOk = false; std::printf("  ^ sharp staff should do well\n"); }
	}
	// How long until the first upgrades?
	for (const Skill& S : Skills)
	{
		Profile P;
		std::printf("%-8s duo buys:", S.Name);
		for (int Shift = 0; Shift < 12; ++Shift)
		{
			BankShift(P, Play(77 + static_cast<uint64_t>(Shift), P.Day, 2, S));
			for (const UpgradeDef& U : Upgrades()) { if (Buy(P, U.Id) == BuyResult::Bought) { std::printf(" %s@%d", U.Name, Shift + 1); } }
		}
		std::printf("\n");
	}
	return bCheck && !bOk ? 1 : 0;
}
