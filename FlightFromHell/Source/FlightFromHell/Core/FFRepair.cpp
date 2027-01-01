#include "FFRepair.h"
#include <algorithm>
#include <cmath>

namespace ff
{
Mini::Mini(MiniId InKind, uint32_t Seed, int Level) : Kind(InKind)
{
	Rng Dice(uint64_t{Seed} * 977 + static_cast<uint64_t>(InKind));
	Level = std::max(1, std::min(Level, 4));
	switch (Kind)
	{
	case MiniId::Wires:
		Size = 3 + Level / 2 + (Level > 2);
		for (int I = 0; I < Size; ++I) { Order.push_back(I); }
		do { Dice.Shuffle(Order); } while (std::is_sorted(Order.begin(), Order.end()));
		Joined.assign(static_cast<size_t>(Size), -1);
		break;
	case MiniId::Simon:
		Size = 3 + Level;
		for (int I = 0; I < Size; ++I) { Order.push_back(Dice.Below(4)); }
		Round = 2;
		break;
	case MiniId::Needle:
		Size = 3 + Level;
		Pace = 1.5f + .35f * static_cast<float>(Level);
		High = .5f + (Low = .28f + .3f * Dice.Unit()) - .28f - .06f * static_cast<float>(Level);
		High = std::max(High, Low + .14f);
		break;
	case MiniId::Dials:
	{
		Size = Level > 2 ? 4 : 3;
		Order.assign(static_cast<size_t>(Size), 0);
		for (int Presses = 0; Presses < 3 + Level;)
		{
			Presses = 0;
			for (int I = 0; I < 3 + Level; ++I) { const int D = Dice.Below(Size); for (int K : {D, D + 1}) { if (K < Size) { Order[static_cast<size_t>(K)] = (Order[static_cast<size_t>(K)] + 1) % 4; } } }
			for (int I = 0, Carry = 0; I < Size; ++I) { Carry = (8 - Order[static_cast<size_t>(I)] - Carry) % 4; Presses += Carry; }
		}
		break;
	}
	default: bDone = true;
	}
}

float Mini::NeedleAt(double Time) const { return static_cast<float>(.5 + .5 * std::sin(Time * static_cast<double>(Pace))); }

void Mini::Press(int Button, double Time)
{
	if (bDone) { return; }
	switch (Kind)
	{
	case MiniId::Wires:
		if (Button >= 0 && Button < Size) { Picked = Joined[static_cast<size_t>(Button)] < 0 ? Button : -1; return; }
		Button -= 10;
		if (Picked < 0 || Button < 0 || Button >= Size) { return; }
		if (Order[static_cast<size_t>(Picked)] == Button) { Joined[static_cast<size_t>(Picked)] = Button; }
		else { ++Mistakes; }
		Picked = -1;
		bDone = std::find(Joined.begin(), Joined.end(), -1) == Joined.end();
		break;
	case MiniId::Simon:
		if (Button < 0 || Button > 3) { return; }
		if (Order[static_cast<size_t>(Step)] != Button) { ++Mistakes; Step = 0; ShownAt = Time + .5; return; }
		if (++Step < Round) { return; }
		Step = 0;
		ShownAt = Time + .5;
		bDone = ++Round > Size;
		break;
	case MiniId::Needle:
	{
		const float At = NeedleAt(Time);
		if (At >= Low && At <= High) { bDone = ++Step >= Size; }
		else { ++Mistakes; Step = std::max(0, Step - 1); }
		break;
	}
	case MiniId::Dials:
		if (Button < 0 || Button >= Size) { return; }
		for (int K : {Button, Button + 1}) { if (K < Size) { Order[static_cast<size_t>(K)] = (Order[static_cast<size_t>(K)] + 1) % 4; } }
		bDone = std::all_of(Order.begin(), Order.end(), [](int D) { return D == 0; });
		break;
	default: break;
	}
}

int SolveStep(const Mini& M, double Time)
{
	switch (M.Kind)
	{
	case MiniId::Wires:
		if (M.Picked >= 0) { return 10 + M.Order[static_cast<size_t>(M.Picked)]; }
		for (int I = 0; I < M.Size; ++I) { if (M.Joined[static_cast<size_t>(I)] < 0) { return I; } }
		return -1;
	case MiniId::Simon: return M.Order[static_cast<size_t>(M.Step)];
	case MiniId::Needle: { const float At = M.NeedleAt(Time); return At > M.Low + .02f && At < M.High - .02f ? 0 : -1; }
	case MiniId::Dials: // each press moves a dial and the one after it, so settle them from the left
		for (int I = 0; I < M.Size; ++I) { if (M.Order[static_cast<size_t>(I)] != 0) { return I; } }
		return -1;
	default: return -1;
	}
}

int Task::Wants(ItemId Id) const
{
	for (size_t I = 0; I < Needs.size(); ++I) { if (Needs[I] == Id && !((Fitted >> I) & 1u)) { return static_cast<int>(I); } }
	return -1;
}

Task TaskFor(SystemId System, int Players, Hardness Hard)
{
	using I = ItemId;
	Task T;
	T.System = System;
	T.Level = 1 + static_cast<int>(Hard);
	switch (System)
	{
	case SystemId::EngineL: T.At = StationId::OutEngineL; T.Needs = {I::FanBlade, I::SparkPlug, I::Turbine}; T.Puzzle = MiniId::Needle; break;
	case SystemId::EngineR: T.At = StationId::OutEngineR; T.Needs = {I::Turbine, I::SparkPlug, I::FanBlade}; T.Puzzle = MiniId::Dials; break;
	case SystemId::Wings: T.At = StationId::OutWing; T.Needs = {I::WingPanel, I::Metal, I::Rope}; T.bHold = true; break;
	case SystemId::Electrics: T.At = StationId::FuseBox; T.Needs = {I::WireCoil}; T.Puzzle = MiniId::Wires; T.Level++; break;
	case SystemId::Controls: T.At = StationId::Console; T.Needs = {I::Yoke}; T.Puzzle = MiniId::Simon; break;
	case SystemId::Navigation: T.At = StationId::NavDesk; T.Needs = {I::NavComputer}; T.Puzzle = MiniId::Dials; T.Level++; break;
	case SystemId::Gear: T.At = StationId::OutGear; T.Needs = {I::Wheel}; T.bHold = T.bHelper = true; break;
	default: T.At = StationId::OutHull; T.Needs = {I::Metal, I::Wood}; T.bHold = true; break;
	}
	if (Players <= 2 && T.Needs.size() > 2) { T.Needs.resize(2); }
	return T;
}

std::vector<Task> Smash(Rng& Dice, float (&Health)[Systems], int Players, Hardness Hard, bool bThickHull, bool bGentle)
{
	std::vector<int> Order;
	for (int I = 0; I < Systems; ++I) { Order.push_back(I); }
	Dice.Shuffle(Order);
	// Whatever was already in the worst state goes first, so what you let slide in the air is what you mend on the ground.
	std::stable_sort(Order.begin(), Order.end(), [&Health](int A, int B) { return Health[A] < Health[B] - 25; });
	int Count = 3 + Players / 2 + static_cast<int>(Hard) - (bThickHull ? 1 : 0);
	Count = bGentle ? 1 : std::max(3, std::min(Count, Systems));
	std::vector<Task> Out;
	for (int I = 0; I < Systems; ++I)
	{
		float& H = Health[Order[static_cast<size_t>(I)]];
		if (I < Count) { H = std::min(H, Dice.Range(5, 25)); Out.push_back(TaskFor(static_cast<SystemId>(Order[static_cast<size_t>(I)]), Players, Hard)); }
		else { H = std::max(H, 55.0f); } // a knock, but it'll do
	}
	return Out;
}
}
