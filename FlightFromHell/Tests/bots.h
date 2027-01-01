// A crew of pretend players, good or bad, who play whole rounds against the real rules.
#pragma once
#include "FFRound.h"
#include <cmath>
#include <functional>

struct Bots
{
	ff::Round R;
	ff::Rng Dice;
	float Skill;         // 0 hopeless, 1 excellent
	float Busy[6] = {};  // seconds until each is free
	int Doing[6] = {};
	double Clock = 0;
	float FuelWait = 0;
	std::function<void(Bots&)> Plan; // extra behaviour for the odd endings
	bool bPilot = true, bLevers = true, bRepair = true, bEvents = true, bLeave = true;
	float Roll = 0, Pitch = 0;
	int Players;

	Bots(uint32_t Seed, int InPlayers, float InSkill, ff::ModeId Mode, ff::Hardness Hard, uint32_t Upgrades = 0, int Map = 0) : Dice(Seed * 31 + 7), Skill(InSkill), Players(InPlayers)
	{
		std::vector<int> Who;
		for (int I = 0; I < InPlayers; ++I) { Who.push_back(I); }
		ff::RoundSetup S;
		S.Seed = Seed; S.Mode = Mode; S.Hard = Hard; S.Upgrades = Upgrades; S.MapPieces = Map;
		R.Begin(S, Who);
	}
	void Mend(int Who, ff::StationId At)
	{
		using namespace ff;
		if (!R.OpenMini(Who, At)) { return; }
		Member& M = R.Crew[Who];
		for (int Guard = 0; M.MiniAt != StationId::Count && Guard < 400; ++Guard)
		{
			Clock += .13;
			int B = SolveStep(M.Puzzle, Clock);
			if (B < 0) { continue; }
			if (Dice.Chance(.16f * (1 - Skill))) { B = Dice.Below(4) + (Dice.Chance(.5f) ? 10 : 0); }
			R.PressMini(Who, B, Clock);
		}
	}
	void Air(float Dt)
	{
		using namespace ff;
		const int Pilot = 0;
		const float* H = R.Air.Health;
		for (int I = 0; I < Players; ++I)
		{
			if ((Busy[I] -= Dt) > 0) { continue; }
			if (I == Pilot && Players > 1 && R.Event != EventId::None && Dice.Chance(.9f)) { continue; }
			if (!bRepair && !bEvents) { continue; }
			const float Slow = (I == 0 && Players == 1 ? 1.4f : 1) * (1.6f - .8f * Skill);
			struct Job { StationId At; SystemId S; };
			bool bFound = false;
			for (const Job J : {Job{StationId::PanelL, SystemId::EngineL}, {StationId::PanelR, SystemId::EngineR}, {StationId::Console, SystemId::Controls}, {StationId::FuseBox, SystemId::Electrics}, {StationId::NavDesk, SystemId::Navigation}})
			{
				if (!bRepair || H[static_cast<int>(J.S)] >= 50) { continue; }
				if (Doing[I] == 1) { Mend(I, J.At); Doing[I] = 0; }
				else { Doing[I] = 1; Busy[I] = Dice.Range(14, 34) * Slow; }
				bFound = true;
				break;
			}
			if (bFound || !bEvents) { continue; }
			Busy[I] = .5f;
			switch (R.Event)
			{
			case EventId::Chickens: R.Progress(I, EventId::Chickens, Dice.Below(3)); break;
			case EventId::Alien: case EventId::Panic: case EventId::Attendant: if (Dice.Chance(.05f + .05f * Skill)) { R.Progress(I, R.Event); } break;
			case EventId::Gremlin: case EventId::Noise: if (Dice.Chance(.015f + .02f * Skill)) { R.Progress(I, R.Event); } break;
			case EventId::Flood: for (int L = 0; L < 6; ++L) { R.Plug(I, L, .2f); } if (!R.Leaks) { R.Pump(.5f); } break;
			default: break;
			}
		}
		if (R.Now == Phase::Landing && bLevers && R.PhaseTime > 12 + 8 * (1 - Skill)) { R.PullLever(true); if (Dice.Chance(Dt * (.1f + Skill))) { R.PullLever(false); } }
	}
	void Ground(float Dt)
	{
		using namespace ff;
		R.Crew[0].bAboard = true;
		for (int I = 1; I < Players; ++I) { R.Crew[I].bAboard = R.Undone() == 0 && R.CanLeave(); }
		FuelWait -= Dt;
		for (int I = 0; I < Players; ++I)
		{
			if ((Busy[I] -= Dt) > 0) { continue; }
			Busy[I] = .5f;
			bool bWork = false;
			for (Task& T : R.Tasks)
			{
				if (!bRepair || T.bDone) { continue; }
				bWork = true;
				if (!T.HasEverything())
				{
					for (size_t N = 0; N < T.Needs.size(); ++N) { if (!((T.Fitted >> N) & 1u) && Dice.Chance(.6f)) { R.Fit(I, T.At, T.Needs[N]); Busy[I] = Dice.Range(24, 60) * (1.5f - .6f * Skill); break; } }
				}
				else if (T.bHold) { R.Hold(I, T.At, .5f, Players > 1 ? 2 : 1, false); }
				else { Mend(I, T.At); Busy[I] = Dice.Range(8, 20); }
				break;
			}
			if (!bWork && R.Air.Fuel < 75 && FuelWait <= 0) { R.Pour(I); FuelWait = Dice.Range(15, 35) / static_cast<float>(Players); }
			if (R.Trouble == TroubleId::Crab && Dice.Chance(.04f)) { R.CrabHit(I); }
		}
	}
	/** Plays until it ends, or until MaxTime. */
	void Play(float MaxTime = 5400)
	{
		using namespace ff;
		const float Dt = 1.0f / 15;
		while (R.Now != Phase::Ending && R.Total < MaxTime)
		{
			Clock += static_cast<double>(Dt);
			bool bHands = bPilot;
			Roll = Pitch = 0;
			if (Players == 1 && bPilot) { bHands = Doing[0] == 0 && !(R.Event != EventId::None && Busy[0] > 0); } // one person can't be in two places
			if (R.Now == Phase::Flight && R.PhaseTime < 30 && !R.bPilotGone) { bHands = false; }
			if (R.Now == Phase::Landing)
			{
				const float Want = R.Air.Offset > 5 ? -1.0f : R.Air.Offset < -5 ? 1.0f : 0.0f;
				const float Goal = Want * std::min(25.0f, std::fabs(R.Air.Offset) * .6f);
				Roll = (Goal - R.Air.Bank) * .05f;
				Pitch = R.Air.Altitude < 260 && R.Air.Climb < -22 ? 1.0f : 0.0f;
				if (Skill < .5f) { Roll += Dice.Range(-1, 1) * (1 - Skill); Pitch = Dice.Range(-1, 1) * .5f; }
			}
			else { const float Goal = -std::max(-25.0f, std::min(25.0f, R.Air.Course)); Roll = (Goal - R.Air.Bank) * .05f + Dice.Range(-1, 1) * (1 - Skill); Pitch = R.Air.Altitude < 8000 ? .7f : 0; }
			if (R.Now == Phase::Flight || R.Now == Phase::Landing) { Air(Dt); }
			else if (R.Now == Phase::Island) { Ground(Dt); bHands = bLeave; Pitch = (R.Undone() == 0 || !bRepair) && R.CanLeave() && bLeave ? 1.0f : 0.0f; }
			if (Plan) { Plan(*this); }
			R.Step(Dt, bHands ? 0 : -1, std::max(-1.0f, std::min(1.0f, Roll)), Pitch);
			R.Notes.clear();
		}
	}
};
