#include "FFRound.h"
#include <algorithm>
#include <cmath>

namespace ff
{
namespace
{
size_t At(SystemId S) { return static_cast<size_t>(S); }
constexpr StationId NoStation = StationId::Count;
}

void Round::Tell(NoteId Id, int A, int B, std::string Text) { Notes.push_back({Id, A, B, std::move(Text)}); }
void Round::Go(Phase To) { Now = To; PhaseTime = 0; Tell(NoteId::PhaseChange, static_cast<int>(To)); }
int Round::Here() const { int N = 0; for (const Member& M : Crew) { N += M.bHere; } return N; }
int Round::Undone() const { int N = 0; for (const Task& T : Tasks) { N += !T.bDone; } return N; }
float Round::Distance() const { return GetMode(Setup.Mode).Distance; }

void Round::Begin(const RoundSetup& In, const std::vector<int>& Players)
{
	*this = Round();
	Setup = In;
	Dice = Rng(uint64_t{In.Seed} + 77);
	const std::vector<RoleId> Roles = DealRoles(Dice, static_cast<int>(Players.size()), In.Mode);
	for (size_t I = 0; I < Players.size() && I < Roles.size(); ++I)
	{
		Member& M = Crew[Players[I]];
		M.bHere = true;
		M.Role = Roles[I];
		M.Missions = DealMissions(Dice, M.Role, In.Mode);
		++M.Stats[static_cast<size_t>(Stat::Flights)];
	}
	Air.Help = {Has(UpgradeId::Engines), Has(UpgradeId::Wings), Has(UpgradeId::Navigation), Has(UpgradeId::Tank), Has(UpgradeId::Cockpit)};
	for (int I = 0; I < static_cast<int>(IslandId::Secret); ++I) { IslandDeck.push_back(static_cast<IslandId>(I)); }
	Dice.Shuffle(IslandDeck);
	if (In.Mode == ModeId::Survival && In.bSecretKnown && Dice.Chance(.35f)) { IslandDeck.push_back(IslandId::Secret); }
	DoomAt = Distance() > 0 ? Distance() * Dice.Range(.38f, .55f) : 240;
	// The first minutes: one event, then the pilot goes
	Deck = {EventId::MissingPilot};
	NextEvent = 28;
	Air.Altitude = 2500;
	if (In.Mode == ModeId::Survival)
	{
		DoomAt = 1e9f;
		bPilotGone = true;
		Air.bAutopilot = false;
		for (float& H : Air.Health) { H = Dice.Range(30, 80); }
		++Crashes;
		Smashed(false);
		return;
	}
	Go(Phase::Takeoff);
}

void Round::Join(int Player)
{
	Member& M = Crew[Player];
	if (M.bHere) { return; }
	M = Member();
	M.bHere = true;
	M.Role = static_cast<RoleId>(Dice.Below(2) ? static_cast<int>(RoleId::Mechanic) : static_cast<int>(RoleId::Medic));
	M.Missions = DealMissions(Dice, M.Role, Setup.Mode);
}
void Round::Leave(int Player) { Crew[Player].bHere = false; }

void Round::Count(int Player, Stat S, int By)
{
	if (Player < 0 || Player >= MostPlayers || !Crew[Player].bHere) { return; }
	Member& M = Crew[Player];
	M.Stats[static_cast<size_t>(S)] += By;
	for (size_t I = 0; I < M.Missions.size(); ++I)
	{
		const MissionDef& D = Missions()[static_cast<size_t>(M.Missions[I])];
		if (D.What == S && !((M.MissionsDone >> I) & 1u) && M.Get(S) >= D.Count)
		{
			M.MissionsDone |= 1u << I;
			M.Coins += D.Coins;
			Tell(NoteId::MissionDone, Player, M.Missions[I]);
		}
	}
}

// Mending ------------------------------------------------------------------------------------------------------------

Task* Round::Find(StationId Where2) { for (Task& T : Tasks) { if (T.At == Where2) { return &T; } } return nullptr; }
const Task* Round::TaskAt(StationId Where2) const { for (const Task& T : Tasks) { if (T.At == Where2 && !T.bDone) { return &T; } } return nullptr; }

SystemId Round::SystemAt(StationId Place) const
{
	switch (Place)
	{
	case StationId::PanelL: case StationId::OutEngineL: return SystemId::EngineL;
	case StationId::PanelR: case StationId::OutEngineR: return SystemId::EngineR;
	case StationId::FuseBox: return SystemId::Electrics;
	case StationId::Console: return SystemId::Controls;
	case StationId::NavDesk: return SystemId::Navigation;
	case StationId::OutWing: return SystemId::Wings;
	case StationId::OutGear: return SystemId::Gear;
	case StationId::OutHull: return SystemId::Hull;
	default: return SystemId::Count;
	}
}

std::string Round::Wants(StationId Place) const
{
	const SystemId S = SystemAt(Place);
	if (S == SystemId::Count) { return {}; }
	if (Now == Phase::Island)
	{
		const Task* T = TaskAt(Place);
		if (!T) { return {}; }
		std::string Text;
		for (size_t I = 0; I < T->Needs.size(); ++I)
		{
			if (!((T->Fitted >> I) & 1u)) { Text += (Text.empty() ? "Needs: " : ", ") + std::string(GetItem(T->Needs[I]).Name); }
		}
		if (!Text.empty()) { return Text; }
		return T->bHold ? (T->bHelper ? "Hold E together. One lifts, one tightens" : "Hold E. Quicker together") : "Everything's in. Press E to connect it";
	}
	if (Now == Phase::Lobby || Air.Health[At(S)] >= 55) { return {}; }
	switch (Place) { case StationId::PanelL: case StationId::PanelR: case StationId::FuseBox: case StationId::Console: case StationId::NavDesk: return "Press E to mend it"; default: return {}; }
}

bool Round::OpenMini(int Player, StationId Place)
{
	Member& M = Crew[Player];
	const SystemId S = SystemAt(Place);
	MiniId Kind = MiniId::None;
	int Level = 1 + static_cast<int>(Setup.Hard);
	if (Place == StationId::VaultPuzzle && Now == Phase::Island && !bVaultOpen) { Kind = Dice.Chance(.5f) ? MiniId::Simon : MiniId::Dials; }
	else if (S == SystemId::Count) { return false; }
	else if (Now == Phase::Island)
	{
		const Task* T = TaskAt(Place);
		if (!T || T->bHold || !T->HasEverything()) { return false; }
		Kind = T->Puzzle;
		Level = T->Level;
	}
	else if ((Now == Phase::Flight || Now == Phase::Landing || Now == Phase::Takeoff) && Air.Health[At(S)] < 55) { Kind = TaskFor(S, 1, Setup.Hard).Puzzle; }
	if (Kind == MiniId::None) { return false; }
	M.MiniAt = Place;
	M.MiniSeed = Dice.Next();
	M.MiniLevel = std::max(1, Level - (M.Role == RoleId::Mechanic ? 1 : 0));
	M.Puzzle = Mini(Kind, M.MiniSeed, M.MiniLevel);
	return true;
}
void Round::CloseMini(int Player) { Crew[Player].MiniAt = NoStation; Crew[Player].Puzzle = Mini(); }

void Round::PressMini(int Player, int Button, double Time)
{
	Member& M = Crew[Player];
	if (M.MiniAt == NoStation) { return; }
	const int Before = M.Puzzle.Mistakes;
	M.Puzzle.Press(Button, Time);
	if (M.Puzzle.Mistakes > Before) { Mistake(Player, M.MiniAt); }
	if (!M.Puzzle.bDone) { return; }
	const StationId Place = M.MiniAt;
	CloseMini(Player);
	if (Place == StationId::VaultPuzzle) { SolveVault(Player); return; }
	if (Now == Phase::Island) { if (Task* T = Find(Place); T && !T->bDone) { Done(*T, Player); } return; }
	const SystemId S = SystemAt(Place);
	if (S == SystemId::Count || Air.Health[At(S)] >= 55) { return; }
	// Right after the big one, an engine can only be bodged. Both of them, quickly, might just be enough
	Air.Mend(S, S <= SystemId::EngineR && Crashes == 0 && bDoomed && Total - DoomedAt < 75 ? 27.0f : 82.0f);
	Count(Player, Stat::Repairs);
	Tell(NoteId::Mended, static_cast<int>(S), Player);
}

void Round::Mistake(int Player, StationId Place)
{
	Count(Player, Stat::Mistakes);
	++IslandMistakes;
	const int What = Dice.Below(6);
	Tell(NoteId::Mishap, Player, What, Say(Chat::Mishap, Dice.Below(50)));
	if (Now == Phase::Island)
	{
		// Sometimes what you just put in comes flying back out
		Task* T = Find(Place);
		if (T && What == 0 && T->Fitted)
		{
			const int I = Dice.Below(static_cast<int>(T->Needs.size()));
			if ((T->Fitted >> I) & 1u) { T->Fitted &= ~(1u << I); Tell(NoteId::PartPopped, static_cast<int>(T->Needs[static_cast<size_t>(I)]), static_cast<int>(T - Tasks.data())); CloseMini(Player); }
		}
	}
	else if (What == 1) { Air.Hurt(SystemId::Electrics, 12); }
	else if (What == 2) { Air.Bank += Dice.Chance(.5f) ? 35.0f : -35.0f; }
}

bool Round::Fit(int Player, StationId Place, ItemId Id)
{
	Task* T = Find(Place);
	if (Now != Phase::Island || !T || T->bDone) { return false; }
	const int I = T->Wants(Id);
	if (I < 0) { return false; }
	T->Fitted |= 1u << I;
	Crew[Player < 0 ? 0 : Player].Coins += Player < 0 ? 0 : 5;
	Tell(NoteId::Fitted, static_cast<int>(T - Tasks.data()), Player);
	return true;
}

bool Round::Hold(int Player, StationId Place, float Dt, int Helpers, bool bWrench)
{
	Task* T = Find(Place);
	if (Now != Phase::Island || !T || T->bDone || !T->bHold || !T->HasEverything()) { return false; }
	float Rate = Crew[Player].Role == RoleId::Mechanic ? 2.0f : 1.0f;
	if (bWrench) { Rate *= 1.5f; }
	// Two people are what it's built for. One person on their own manages, slowly, if they're the only one playing
	if (T->bHelper && Helpers < 2) { Rate *= Here() < 2 ? .5f : .12f; }
	else if (Helpers > 1) { Rate *= 1.25f; }
	T->Work += Dt * Rate;
	if (T->Work >= 10 + 4 * static_cast<float>(Setup.Hard)) { Done(*T, Player); }
	return true;
}

void Round::Done(Task& T, int Player)
{
	T.bDone = true;
	Air.Mend(T.System, 90);
	Count(Player, Stat::Repairs);
	for (int I = 0; I < MostPlayers; ++I) { if (Crew[I].bHere) { Crew[I].Coins += 8; } }
	Tell(NoteId::Mended, static_cast<int>(T.System), Player);
	if (Undone() == 0) { Tell(NoteId::Tannoy, 0, 0, "That's everything! Get aboard, and somebody get in the pilot's seat."); }
}

bool Round::Pour(int Player)
{
	if (Now != Phase::Island || Air.Fuel >= 98) { return false; }
	Air.Fuel = std::min(100.0f, Air.Fuel + 34);
	Crew[Player].Coins += 5;
	return true;
}
bool Round::Plug(int Player, int Leak, float Dt)
{
	if (Leak < 0 || !((Leaks >> Leak) & 1u)) { return false; }
	if (!Dice.Chance(Dt / (Crew[Player].Role == RoleId::Mechanic ? 1.6f : 3.0f))) { return true; }
	Leaks &= ~(1u << Leak);
	Count(Player, Stat::Repairs);
	return true;
}
void Round::Pump(float Dt) { Air.Water = std::max(0.0f, Air.Water - Dt * .07f); }

// Mischief -----------------------------------------------------------------------------------------------------------

bool Round::Sabotage(int Player, StationId Place)
{
	Member& M = Crew[Player];
	const SystemId S = SystemAt(Place);
	if (M.Role != RoleId::Saboteur || M.bOuted || M.SabotageWait > 0 || S == SystemId::Count) { return false; }
	if (Now == Phase::Island)
	{
		Task* T = Find(Place);
		if (T && !T->bDone) { return false; }
		if (!T) { Tasks.push_back(TaskFor(S, Here(), Setup.Hard)); T = &Tasks.back(); T->Fitted = (1u << T->Needs.size()) - 1; }
		else { T->bDone = false; T->Work = 0; }
	}
	else if (Now != Phase::Flight || Air.Health[At(S)] < 55) { return false; }
	Air.Health[At(S)] = 16;
	M.SabotageWait = 28;
	Count(Player, Stat::Sabotages);
	Tell(NoteId::Broke, static_cast<int>(S), Player);
	return true;
}

bool Round::Accuse(int Player, int Target)
{
	if (Target < 0 || Target >= MostPlayers || !Crew[Target].bHere || Crew[Target].bOuted || Player == Target) { return false; }
	Crew[Player].Vote = Target;
	int Votes = 0;
	for (const Member& M : Crew) { Votes += M.bHere && M.Vote == Target; }
	if (Votes * 2 <= Here() - 1) { Tell(NoteId::Tannoy, 0, 0, "Somebody has been accused. Hold T to vote."); return true; }
	const bool bGuilty = Crew[Target].Role == RoleId::Saboteur;
	Crew[Target].bOuted = bGuilty;
	for (Member& M : Crew)
	{
		if (M.bHere && M.Vote == Target) { M.Coins += bGuilty ? 40 : -10; }
		M.Vote = -1;
	}
	if (!bGuilty) { Crew[Target].Coins += 30; } // an apology
	Tell(NoteId::Voted, Target, bGuilty);
	return true;
}

void Round::PullLever(bool bGear)
{
	if (Now != Phase::Landing) { Air.Bank += bGear ? 0.0f : 18.0f; return; }
	(bGear ? Air.bGear : Air.bFlaps) = true;
}

void Round::PressRed(int Player)
{
	Count(Player, Stat::Buttons);
	if (Now == Phase::Island || Now == Phase::Lobby) { return; }
	switch (Dice.Below(5))
	{
	case 0: Air.Bank += 90; Tell(NoteId::Tannoy, 0, 0, "You pressed it. We're going sideways."); break;
	case 1: Air.Altitude += 900; Tell(NoteId::Tannoy, 0, 0, "You pressed it. Up we go, apparently."); break;
	case 2: Air.Hurt(static_cast<SystemId>(Dice.Below(Systems)), 45); Tell(NoteId::Tannoy, 0, 0, "You pressed it. Something has fallen off."); break;
	case 3: if (Event == EventId::None) { NextEvent = 0; } Tell(NoteId::Tannoy, 0, 0, "You pressed it. It said NOT to press it."); break;
	default: Air.Mend(static_cast<SystemId>(Dice.Below(Systems)), 95); Tell(NoteId::Tannoy, 0, 0, "You pressed it. And it HELPED?"); break;
	}
}

bool Round::Want(int Player, int Which)
{
	if (Now != Phase::Island || Which < 0 || Which > EndingCount) { return false; }
	if ((Which == EndRich && !bTreasure) || (Which == EndLaboratory && !bVaultOpen) || (Which == EndKingdom && FlagStuff < 4) || (Which == EndSecretIsland && TotemStep < 4)) { return false; }
	Wanting[Which] |= 1u << Player;
	int Votes = 0;
	for (int I = 0; I < MostPlayers; ++I) { Votes += Crew[I].bHere && ((Wanting[Which] >> I) & 1u); }
	Tell(NoteId::Choice, Which, Votes);
	if (Votes * 2 > Here()) { Finish(Which, Player); }
	return true;
}

bool Round::Give(int Player, NpcId To, ItemId Id)
{
	if (To == NpcId::Alien && Id == ItemId::GlowOrb) { Count(Player, Stat::Secrets); Finish(EndAbduction, Player); return true; }
	if (To == NpcId::Captain && Id == ItemId::PilotHat && !bCaptainHome)
	{
		bCaptainHome = true;
		Count(Player, Stat::Secrets);
		Tell(NoteId::Tannoy, 0, 0, Say(Chat::CaptainHat, 0));
		return true;
	}
	return false;
}
bool Round::GiveFlag(int Player, ItemId Id)
{
	if (Now != Phase::Island || FlagStuff >= 4 || GetItem(Id).Kind != ItemKind::Resource) { return false; }
	++FlagStuff;
	Crew[Player].Coins += 3;
	Tell(NoteId::Tannoy, 0, 0, FlagStuff < 4 ? "The flagpole gets sturdier." : "It's practically a country. Touch the flagpole to stay for ever.");
	return true;
}
bool Round::SolveVault(int Player)
{
	if (bVaultOpen) { return false; }
	bVaultOpen = true;
	Count(Player, Stat::Secrets);
	Tell(NoteId::Tannoy, 0, 0, "Something heavy clicks. The chest is open.");
	if (Trouble == TroubleId::Temple || Trouble == TroubleId::Laboratory) { EndTrouble(true); }
	return true;
}
bool Round::PullHangar(int Player, int Which)
{
	if (Now != Phase::Island || Which < 0 || Which > 1) { return false; }
	HangarPulled[Which] = Total;
	if (std::fabs(HangarPulled[0] - HangarPulled[1]) < (Here() < 2 ? 12.0f : 3.0f)) { Finish(EndHangar, Player); }
	else { Tell(NoteId::Tannoy, 0, 0, "The mountain groans. There's another lever. Both at once."); }
	return true;
}
bool Round::TouchTotem(int Player, int Which)
{
	if (Where != IslandId::Secret) { return false; }
	if (TotemStep >= 4) { return true; }
	if (TotemOrder[static_cast<size_t>(TotemStep)] == Which) { if (++TotemStep == 4) { Count(Player, Stat::Secrets); Tell(NoteId::Tannoy, 0, 0, "All four totems hum together. The plinth is listening."); } return true; }
	TotemStep = TotemOrder[0] == Which ? 1 : 0;
	return false;
}
void Round::FindSecret(int Player, ItemId Id)
{
	Count(Player, Stat::Secrets);
	Crew[Player].Coins += 15;
	if (Id == ItemId::Journal) { ++Journals; }
	if (Id == ItemId::MapPiece) { for (int I = 0; I < 4; ++I) { if (!((Setup.MapPieces >> I) & 1)) { Setup.MapPieces |= 1 << I; break; } } }
	Tell(NoteId::Secret, Player, static_cast<int>(Id));
}
void Round::DugTreasure(int Player)
{
	if (bTreasure) { return; }
	bTreasure = true;
	Count(Player, Stat::Treasures);
	for (Member& M : Crew) { if (M.bHere) { M.Coins += M.Role == RoleId::Hunter ? 80 : 40; } }
	if (Trouble == TroubleId::Treasure) { EndTrouble(true); }
	Tell(NoteId::Tannoy, 0, 0, "GOLD! You could all just stay here and be rich. Press E on the chest if you'd like to.");
}
void Round::CrabHit(int Player)
{
	Count(Player, Stat::CreaturesHit);
	if (Trouble == TroubleId::Crab && --EventCount <= 0) { EndTrouble(true); }
}

// Endings ------------------------------------------------------------------------------------------------------------

int Round::MostMistakes() const
{
	int Best = -1, Most = 5, Second = 0;
	for (int I = 0; I < MostPlayers; ++I)
	{
		if (!Crew[I].bHere) { continue; }
		const int N = Crew[I].Get(Stat::Mistakes) + Crew[I].Get(Stat::Buttons) / 2;
		if (N > Most) { Second = Most; Most = N; Best = I; } else { Second = std::max(Second, N); }
	}
	return Most > Second ? Best : -1;
}
int Round::TopPilot() const
{
	int Best = 0;
	for (int I = 1; I < MostPlayers; ++I) { if (Crew[I].bHere && Crew[I].PilotTime > Crew[Best].PilotTime) { Best = I; } }
	return Best;
}
void Round::Finish(int Number, int InStar)
{
	if (Ending != EndNone) { return; }
	Ending = Number;
	Star = InStar >= 0 && InStar < MostPlayers && Crew[InStar].bHere ? InStar : 0;
	while (Star < MostPlayers - 1 && !Crew[Star].bHere) { ++Star; }
	Go(Phase::Ending);
	Tell(NoteId::Ending, Number);
}
int Round::Pay(int Player) const
{
	const Member& M = Crew[Player];
	int Sum = std::max(0, M.Coins) + 20 + 4 * M.Get(Stat::Repairs) + 6 * M.Get(Stat::Rescues) + 10 * M.Get(Stat::Secrets) + std::min(40, M.Get(Stat::Chickens) / 2);
	if (Ending >= 0) { Sum += GetEnding(Ending).Coins / (Ending == EndBetrayal && Player != Star ? 4 : 1); }
	return static_cast<int>(static_cast<float>(Sum) * (Setup.Hard == Hardness::Hell ? 1.5f : Setup.Hard == Hardness::Gentle ? .75f : 1));
}

void Round::Land()
{
	const int S = Air.Score, Pilot = TopPilot();
	for (int I = 0; I < MostPlayers; ++I) { if (I == Pilot && S >= 35) { Count(I, Stat::Landings); } }
	if (S < 35)
	{
		Tell(NoteId::Bang);
		++Crashes;
		for (int I = 0; I < MostPlayers; ++I) { Count(I, Stat::Crashes); }
		if (Crashes > MaxCrashes()) { Finish(EndDisaster); return; }
		Air.Progress *= .72f;
		Smashed(false);
		return;
	}
	if (bEmergency)
	{
		if (Air.Average() < 70 && Airtime > 300) { Finish(EndEmergency, Pilot); return; }
		Tell(NoteId::Tannoy, 0, 0, "We're down! It isn't an airport, but it's very flat. Mend what you can.");
		Smashed(true);
		return;
	}
	const int Hero = MostMistakes();
	if (Hero >= 0 && Hero == Pilot) { Finish(EndHero, Hero); return; }
	if (Air.bRolled && S >= 82) { Finish(EndLegend, Pilot); return; }
	if (OffCourse > 40) { Finish(EndWrongPlace, Pilot); return; }
	if (Journals >= 3) { Finish(EndMystery, Pilot); return; }
	if (Air.Average() < 50) { Finish(EndEmergency, Pilot); return; }
	if (Crashes == 0 || (S >= 85 && Air.Average() >= 75)) { Finish(EndPerfect, Pilot); return; }
	Finish(EndEscape, Pilot);
}

// Time ---------------------------------------------------------------------------------------------------------------

void Round::StartEvent(EventId Id)
{
	const EventDef& D = GetEvent(Id);
	Event = Id;
	EventLeft = D.Seconds * (Setup.Mode == ModeId::Chaos ? .85f : 1);
	EventCount = 0;
	const float Harder = Setup.Hard == Hardness::Hell ? 1.3f : Setup.Hard == Hardness::Gentle ? .6f : 1;
	switch (Id)
	{
	case EventId::Chickens: EventCount = 200; break;
	case EventId::Alien: EventCount = 3; break;
	case EventId::MissingPilot: bPilotGone = true; Air.bAutopilot = false; EventCount = 8; break;
	case EventId::Flood: for (int I = 0; I < 3; ++I) { Leaks |= 1u << Dice.Below(static_cast<int>(Plane::Leaks().size())); } break;
	case EventId::Attendant: EventCount = 3; break;
	case EventId::EngineFailure: { const SystemId S = Dice.Chance(.5f) ? SystemId::EngineL : SystemId::EngineR; Air.Health[At(S)] = Has(UpgradeId::Engines) ? 24.0f : 8.0f; Tell(NoteId::Broke, static_cast<int>(S), -1); break; }
	case EventId::LightsOut: Air.Health[At(SystemId::Electrics)] = 10; Tell(NoteId::Broke, static_cast<int>(SystemId::Electrics), -1); break;
	case EventId::Gremlin: EventCount = 1; break;
	case EventId::Panic: EventCount = 6; break;
	case EventId::Cockpit: Air.Health[At(SystemId::Controls)] = 12; Tell(NoteId::Broke, static_cast<int>(SystemId::Controls), -1); break;
	case EventId::Noise: EventCount = 1; break;
	case EventId::Baggage: Air.Hurt(SystemId::Hull, 12 * Harder); break;
	case EventId::EmergencyLanding: bEmergency = true; break;
	default: break;
	}
	Tell(NoteId::EventStart, static_cast<int>(Id));
}

void Round::StopEvent(bool bSolved)
{
	const EventId Id = Event;
	Event = EventId::None;
	EventLeft = 0;
	Air.Rough = 0;
	Air.Pull = 0;
	const ModeDef& M = GetMode(Setup.Mode);
	NextEvent = Dice.Range(M.GapLow, M.GapHigh) * (Setup.Hard == Hardness::Hell ? .75f : Setup.Hard == Hardness::Gentle ? 1.25f : 1);
	if (Id == EventId::Chickens) { ChickensLoose = EventCount; }
	if (bSolved) { for (Member& C : Crew) { if (C.bHere) { C.Coins += 10; } } }
	else
	{
		switch (Id)
		{
		case EventId::Alien: case EventId::Gremlin: { const SystemId S = static_cast<SystemId>(Dice.Below(Systems)); Air.Hurt(S, 50); Tell(NoteId::Broke, static_cast<int>(S), -1); break; }
		case EventId::Panic: Air.Hurt(SystemId::Hull, 22); break;
		case EventId::Noise: Air.Hurt(SystemId::Wings, 20); break;
		default: break;
		}
	}
	Tell(NoteId::EventEnd, static_cast<int>(Id), bSolved);
}

void Round::Progress(int Player, EventId Which, int By)
{
	if (Which == EventId::Chickens) { Count(Player, Stat::Chickens, By); if (Event != Which) { ChickensLoose = std::max(0, ChickensLoose - By); return; } }
	if (Event != Which) { return; }
	EventCount = std::max(0, EventCount - By);
	if (EventCount <= (Which == EventId::Chickens ? 20 : 0)) { StopEvent(true); }
}

void Round::StepFlight(float Dt, int Pilot, float Roll, float PitchInput)
{
	const bool bHands = Pilot >= 0 && Pilot < MostPlayers && Crew[Pilot].bHere;
	if (bHands)
	{
		Crew[Pilot].PilotTime += Dt;
		if (static_cast<int>(Crew[Pilot].PilotTime) != static_cast<int>(Crew[Pilot].PilotTime - Dt)) { Count(Pilot, Stat::PilotSeconds); }
	}
	Airtime += Dt;
	const float Harder = Setup.Hard == Hardness::Hell ? 1.35f : Setup.Hard == Hardness::Gentle ? .55f : 1;

	// What the event does to the aeroplane
	Air.Rough = Event == EventId::Turbulence ? .95f * Harder : Event == EventId::Weather ? .7f * Harder : Air.IsBroken(SystemId::Hull) ? .25f : .05f;
	Air.Pull = Event == EventId::Weather ? 9 * Harder * std::sin(PhaseTime * .2f) : Air.Health[0] < 30 && Air.Health[1] > 50 ? -4.0f : Air.Health[1] < 30 && Air.Health[0] > 50 ? 4.0f : 0.0f;
	if (Event == EventId::Turbulence) { Air.Hurt(SystemId::Wings, Dt * .55f * Harder); Air.Hurt(SystemId::Hull, Dt * .4f * Harder); }
	if (Event == EventId::Weather && Dice.Chance(Dt * .1f * Harder)) { const SystemId S = static_cast<SystemId>(Dice.Below(Systems)); Air.Hurt(S, 22); Tell(NoteId::Bang, 1); }
	if (Event == EventId::Gremlin && Dice.Chance(Dt * .045f * Harder)) { const SystemId S = static_cast<SystemId>(Dice.Below(Systems)); Air.Hurt(S, 40); Tell(NoteId::Broke, static_cast<int>(S), -1); }
	if (Event == EventId::Chickens || ChickensLoose > 60) { Air.Hurt(SystemId::Electrics, Dt * .2f); }
	int Running = 0;
	for (int I = 0; I < 8; ++I) { Running += (Leaks >> I) & 1u; }
	Air.Water = std::min(1.0f, Air.Water + static_cast<float>(Running) * Dt * .0042f * Harder);
	if (Air.Water > .6f) { Air.Hurt(SystemId::Electrics, Dt * 1.2f); }

	const float Skill = bHands && Crew[Pilot].Role == RoleId::Pilot ? 1.35f : 1;
	const bool bWasOk = !Air.IsBroken(SystemId::EngineL) && !Air.IsBroken(SystemId::EngineR);
	Air.Step(Dt, bHands, Roll, PitchInput, Skill);
	if (Air.Fuel <= 0 && bWasOk && Airtime - std::floor(Airtime / 20) * 20 < Dt) { Tell(NoteId::Tannoy, 0, 0, "We're out of fuel. This is a glider now."); }
	// Once the excitement is over, an elderly autopilot takes over when nobody is flying
	if (!bHands && !Air.bAutopilot && bPilotGone && Event != EventId::MissingPilot && Setup.Hard != Hardness::Hell) { Air.bAutopilot = true; }

	if (Now == Phase::Landing)
	{
		if (Air.bDown) { Land(); }
		return;
	}

	// Events come and go
	if (Event != EventId::None)
	{
		EventLeft -= Dt;
		const float* H = Air.Health;
		bool bOver = false;
		switch (Event)
		{
		case EventId::MissingPilot: if (bHands) { EventCount = 0; bOver = EventLeft < 20; } break;
		case EventId::Flood: bOver = Leaks == 0 && Air.Water < .05f; break;
		case EventId::EngineFailure: bOver = H[0] >= 55 && H[1] >= 55; break;
		case EventId::LightsOut: bOver = H[At(SystemId::Electrics)] >= 55; break;
		case EventId::Cockpit: bOver = H[At(SystemId::Controls)] >= 55; break;
		case EventId::EmergencyLanding: bOver = false; break;
		default: break;
		}
		if (Event == EventId::EmergencyLanding && EventLeft <= 0) { StopEvent(true); Air.BeginLanding(Dice.Range(-150, 150)); Go(Phase::Landing); return; }
		if (bOver) { StopEvent(true); }
		else if (EventLeft <= 0) { StopEvent(Event == EventId::ZeroGravity || Event == EventId::Turbulence || Event == EventId::Weather || Event == EventId::Baggage || (Event == EventId::MissingPilot && EventCount == 0)); }
	}
	else if ((NextEvent -= Dt) <= 0)
	{
		if (Deck.empty())
		{
			for (int I = 0; I < static_cast<int>(EventId::Count); ++I) { if (static_cast<EventId>(I) != EventId::MissingPilot) { Deck.push_back(static_cast<EventId>(I)); } }
			Dice.Shuffle(Deck);
		}
		// Landing in an emergency only makes sense part of the way there
		const float D = Distance();
		for (size_t I = 0; I < Deck.size(); ++I)
		{
			const EventId E = Deck[I];
			if (E == EventId::EmergencyLanding && (bEmergency || D <= 0 || Air.Progress < D * .3f || Air.Progress > D * .85f)) { continue; }
			Deck.erase(Deck.begin() + static_cast<long>(I));
			StartEvent(E);
			break;
		}
	}
	if ((NextTannoy -= Dt) <= 0) { NextTannoy = Dice.Range(35, 60); if (Event == EventId::None) { Tell(NoteId::Tannoy, 0, 0, Say(Chat::Tannoy, Dice.Below(99))); } }

	// The big one: a while into the first flight, both engines go
	if (!bDoomed && Crashes == 0 && (Distance() > 0 ? Air.Progress : Airtime) > DoomAt)
	{
		bDoomed = true;
		DoomedAt = Total;
		Air.Health[0] = Air.Health[1] = Has(UpgradeId::Engines) ? 26.0f : 4.0f;
		Air.Health[At(SystemId::Navigation)] = std::min(Air.Health[At(SystemId::Navigation)], 28.0f);
		Air.Altitude = std::min(Air.Altitude, 1900.0f);
		Tell(NoteId::Bang);
		Tell(NoteId::Broke, 0, -1);
		Tell(NoteId::Broke, 1, -1);
		Tell(NoteId::Tannoy, 0, 0, "BOTH engines have stopped. Sit down. Hold something. Hold somebody.");
	}

	// Ways for a flight to end that nobody wrote on the ticket
	OffCourse += std::fabs(Air.Course) > 45 ? Dt : 0;
	if (std::fabs(Air.Turned) > 1080) { Finish(EndForever, TopPilot()); return; }
	if (Setup.Mode == ModeId::Endless && Airtime > 1260) { Finish(EndForever, TopPilot()); return; }
	SecretCourse = Setup.MapPieces == 15 && Air.Course > 72 && Air.Course < 108 ? SecretCourse + Dt : 0;
	if (SecretCourse > 20)
	{
		SecretCourse = 0;
		IslandDeck.push_back(IslandId::Secret);
		Tell(NoteId::Tannoy, 0, 0, "There's an island below us that the map denies. It's pulling us down. Gently.");
		Smashed(true);
		return;
	}
	bool bAllInside = Here() > 0;
	for (const Member& M : Crew) { bAllInside &= !M.bHere || M.In == Room::BathroomL || M.In == Room::BathroomR; }
	BathroomTime = bAllInside ? BathroomTime + Dt : 0;
	if (BathroomTime > 15) { Finish(EndBathroom); return; }
	ChickenTime = ChickensLoose > 110 && !bHands ? ChickenTime + Dt : 0;
	if (ChickenTime > 30) { Finish(EndChickens); return; }
	if (PendingEnding != EndNone && (PendingIn -= Dt) <= 0) { Finish(PendingEnding, Pilot); return; }

	if (Air.Altitude <= 0)
	{
		if (Has(UpgradeId::Parachute) && !ParachuteUsed)
		{
			ParachuteUsed = 1;
			Air.Altitude = 3500;
			Air.Mend(SystemId::EngineL, 60);
			Tell(NoteId::Parachute);
			Tell(NoteId::Tannoy, 0, 0, "The giant parachute has opened. It's got ducks on it.");
			return;
		}
		if (Event != EventId::None) { StopEvent(false); }
		Go(Phase::Falling);
		return;
	}
	if (Distance() > 0 && Air.Progress >= Distance())
	{
		if (Event != EventId::None) { StopEvent(true); }
		bEmergency = false;
		Air.BeginLanding(Dice.Range(-170, 170));
		Tell(NoteId::Tannoy, 0, 0, "That's the runway! Wheels down, flaps down, and aim for the middle.");
		Go(Phase::Landing);
	}
}

void Round::Smashed(bool bGentle)
{
	Where = IslandDeck.empty() ? static_cast<IslandId>(Dice.Below(10)) : IslandDeck.back();
	if (!IslandDeck.empty()) { IslandDeck.pop_back(); }
	IslandSeed = Dice.Next();
	Tasks = Smash(Dice, Air.Health, std::max(1, Here()), Setup.Hard, Has(UpgradeId::Hull), bGentle);
	if (Where == IslandId::Secret) { Tasks.clear(); for (float& H : Air.Health) { H = std::max(H, 70.0f); } }
	Air.Fuel = std::min(Air.Fuel, bGentle ? 60.0f : Dice.Range(4, 14));
	if (Where == IslandId::Secret) { Air.Fuel = std::max(Air.Fuel, 60.0f); }
	Air.Water = 0;
	Air.Bank = Air.Pitch = Air.Course = 0;
	Air.bLanding = Air.bDown = Air.bRolled = false;
	Leaks = 0;
	ChickensLoose = 0;
	IslandMistakes = 0;
	bEmergency = false;
	bVaultOpen = bTreasure = bCrabHasIt = false;
	FlagStuff = TotemStep = 0;
	LeaveHeld = 0;
	HangarPulled[0] = HangarPulled[1] = -100;
	std::fill(std::begin(Wanting), std::end(Wanting), 0u);
	TotemOrder = {0, 1, 2, 3};
	Dice.Shuffle(TotemOrder);
	bCaptainHere = bPilotGone && !bCaptainHome && Dice.Chance(.55f);
	for (int I = 0; I < MostPlayers; ++I) { CloseMini(I); }

	const VaultId V = GetIsland(Where).Vault;
	TroubleDeck.clear();
	for (const TroubleId T : {TroubleId::Crab, TroubleId::Trader, TroubleId::Animals, TroubleId::Treasure, TroubleId::Nightmare}) { TroubleDeck.push_back(T); }
	if (V == VaultId::Temple) { TroubleDeck.push_back(TroubleId::Temple); }
	if (V == VaultId::Laboratory) { TroubleDeck.push_back(TroubleId::Laboratory); }
	if (Where != IslandId::Volcanic && Dice.Chance(.2f)) { TroubleDeck.push_back(TroubleId::Volcano); }
	Dice.Shuffle(TroubleDeck);
	if (Where == IslandId::Treasure) { TroubleDeck.push_back(TroubleId::Treasure); }
	if (Where == IslandId::Volcanic) { TroubleDeck.push_back(TroubleId::Volcano); } // taken from the back
	if (Where == IslandId::Secret) { TroubleDeck.clear(); }
	Trouble = TroubleId::None;
	NextTrouble = Setup.Mode == ModeId::Chaos ? 15.0f : 32.0f;
	Go(Phase::Island);
}

bool Round::CanLeave() const { return Now == Phase::Island && Air.Fuel >= 25 && Air.Thrust() > .2f; }

void Round::EndTrouble(bool bSolved)
{
	const TroubleId T = Trouble;
	Trouble = TroubleId::None;
	NextTrouble = Setup.Mode == ModeId::Chaos ? Dice.Range(15, 30) : Dice.Range(45, 75);
	if (T == TroubleId::Crab) { bCrabHasIt = false; }
	if (T == TroubleId::Nightmare) { for (int I = 0; I < MostPlayers; ++I) { Count(I, Stat::NightsSurvived); } }
	Tell(NoteId::TroubleEnd, static_cast<int>(T), bSolved);
}

void Round::StepIsland(float Dt, int Pilot, float PitchInput)
{
	if (Trouble == TroubleId::None)
	{
		if (!TroubleDeck.empty() && (NextTrouble -= Dt) <= 0)
		{
			Trouble = TroubleDeck.back();
			TroubleDeck.pop_back();
			TroubleLeft = GetTrouble(Trouble).Seconds;
			if (Trouble == TroubleId::Volcano) { TroubleLeft *= Setup.Hard == Hardness::Gentle ? 1.5f : Setup.Hard == Hardness::Hell ? .85f : 1; }
			EventCount = Trouble == TroubleId::Crab ? 3 : 0;
			bCrabHasIt = Trouble == TroubleId::Crab;
			Tell(NoteId::TroubleStart, static_cast<int>(Trouble));
		}
	}
	else if (GetTrouble(Trouble).Seconds > 0 && (TroubleLeft -= Dt) <= 0)
	{
		if (Trouble == TroubleId::Volcano)
		{
			// It goes off. Nobody's out, but something you mended comes undone
			Tell(NoteId::Bang, 2);
			for (Task& T : Tasks) { if (T.bDone) { T.bDone = false; T.Work = 0; Air.Health[At(T.System)] = 20; break; } }
			Tell(NoteId::Tannoy, 0, 0, "It has erupted. You're fine! The aeroplane is less fine.");
			EndTrouble(false);
		}
		else { EndTrouble(true); }
	}
	else if (GetTrouble(Trouble).Seconds <= 0)
	{
		// Open-ended troubles don't hold up the next one for ever
		TroubleLeft += Dt;
		if (TroubleLeft > 110 && Trouble != TroubleId::Crab) { EndTrouble(false); }
	}

	// Leaving: somebody at the wheel, pulling back, and everybody aboard
	int Ashore = 0;
	for (const Member& M : Crew) { Ashore += M.bHere && !M.bAboard; }
	const bool bHands = Pilot >= 0 && Crew[Pilot].bHere;
	if (bHands && PitchInput > .5f && CanLeave())
	{
		LeaveHeld += Dt;
		if (LeaveHeld > (Ashore ? 9.0f : 3.0f)) // or nine seconds, and the slow ones are dragged aboard by the ankles
		{
			const int Left = Undone();
			const bool bHot = Trouble == TroubleId::Volcano && TroubleLeft <= 35;
			if (Trouble != TroubleId::None) { EndTrouble(true); }
			Air.Altitude = 2500;
			Air.Pitch = 6;
			Air.bAutopilot = Setup.Hard != Hardness::Hell;
			PendingEnding = EndNone;
			if (bCaptainHome) { PendingEnding = EndCaptain; PendingIn = 9; }
			else if (bHot && Left == 0) { PendingEnding = EndLastSecond; PendingIn = 6; }
			else if (Left >= 2 || (Left >= 1 && IslandMistakes >= 7)) { PendingEnding = EndMechanics; PendingIn = 12; }
			Deck.erase(std::remove(Deck.begin(), Deck.end(), EventId::MissingPilot), Deck.end());
			NextEvent = Dice.Range(25, 45);
			Go(Phase::Takeoff);
		}
	}
	else { LeaveHeld = std::max(0.0f, LeaveHeld - Dt * 2); }
}

void Round::Step(float Dt, int Pilot, float Roll, float PitchInput)
{
	PhaseTime += Dt;
	Total += Dt;
	for (Member& M : Crew) { M.SabotageWait = std::max(0.0f, M.SabotageWait - Dt); }
	switch (Now)
	{
	case Phase::Takeoff:
		Air.Altitude = std::min(9000.0f, 2500 + PhaseTime * 260);
		if (PhaseTime > 12) { Air.Pitch = 4; Go(Phase::Flight); }
		break;
	case Phase::Flight: case Phase::Landing:
		StepFlight(Dt, Pilot, Roll, PitchInput);
		break;
	case Phase::Falling:
		if (PhaseTime < 9) { break; }
		Tell(NoteId::Bang);
		++Crashes;
		bDoomed = true;
		for (int I = 0; I < MostPlayers; ++I)
		{
			Count(I, Stat::Crashes);
			if (Ending == EndNone && Crew[I].bHere && Crew[I].Role == RoleId::Saboteur && !Crew[I].bOuted && Crew[I].Get(Stat::Sabotages) >= 3) { Finish(EndBetrayal, I); }
		}
		if (Ending != EndNone) { break; }
		if (Crashes > MaxCrashes()) { Finish(EndDisaster); break; }
		Smashed(false);
		break;
	case Phase::Island: StepIsland(Dt, Pilot, PitchInput); break;
	default: break;
	}
}
}
