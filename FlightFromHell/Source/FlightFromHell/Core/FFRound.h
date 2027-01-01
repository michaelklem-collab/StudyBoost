// One whole game, from take-off to the credits. The server owns one of these. The world tells it who is where and what
// they did, and it says what happens next. No Unreal in here, so the tests can play thousands of rounds.
#pragma once
#include "FFCrew.h"
#include "FFEnding.h"
#include "FFEvents.h"
#include "FFFlight.h"
#include "FFIsland.h"
#include "FFRepair.h"

namespace ff
{
/** Things the world has to show or say. */
enum class NoteId : uint8_t
{
	Tannoy,       // Text
	PhaseChange,  // A phase
	EventStart, EventEnd,     // A event, B 1 if it was dealt with
	TroubleStart, TroubleEnd, // A trouble, B 1 if it was dealt with
	Broke, Mended,            // A system, B player or -1
	Mishap,       // A player, B which
	PartPopped,   // A item, B task
	Fitted,       // A task, B player
	MissionDone,  // A player, B mission
	Voted,        // A player thrown out, B 1 if they were guilty
	Choice,       // A ending, B how many want it
	Parachute, Bang, Secret, // A player for Secret
	Ending        // A ending
};
struct Note { NoteId Id; int A = 0, B = 0; std::string Text; };

struct Member
{
	bool bHere = false;
	RoleId Role = RoleId::Pilot;
	std::vector<int> Missions;
	uint32_t MissionsDone = 0;
	std::vector<int> Stats = std::vector<int>(static_cast<size_t>(StatCount), 0);
	int Coins = 0;
	Room In = Room::Cabin;
	bool bAboard = true;
	bool bOuted = false;
	int Vote = -1;
	float SabotageWait = 0;
	float PilotTime = 0;
	// The puzzle they're working on
	StationId MiniAt = StationId::Count;
	Mini Puzzle;
	uint32_t MiniSeed = 0;
	int MiniLevel = 1;
	int Get(Stat S) const { return Stats[static_cast<size_t>(S)]; }
};

struct RoundSetup
{
	uint32_t Seed = 1;
	ModeId Mode = ModeId::Normal;
	Hardness Hard = Hardness::Normal;
	uint32_t Upgrades = 0;
	int MapPieces = 0;       // what the crew has found in all their flights
	bool bSecretKnown = false;
};

class Round
{
public:
	// How things stand
	RoundSetup Setup;
	Phase Now = Phase::Lobby;
	float PhaseTime = 0, Total = 0, Airtime = 0;
	Member Crew[MostPlayers];
	Flight Air;
	EventId Event = EventId::None;
	float EventLeft = 0;
	int EventCount = 0;            // chickens left, passengers still panicking, hits taken: whatever this event counts
	uint32_t Leaks = 0;            // bits of Plane::Leaks()
	IslandId Where = IslandId::Paradise;
	uint32_t IslandSeed = 0;
	TroubleId Trouble = TroubleId::None;
	float TroubleLeft = 0;
	std::vector<Task> Tasks;
	int Crashes = 0, Ending = EndNone, Star = 0;
	bool bPilotGone = false, bCaptainHome = false, bCaptainHere = false, bEmergency = false, bVaultOpen = false, bTreasure = false, bCrabHasIt = false, bDoomed = false;
	int Journals = 0, FlagStuff = 0, TotemStep = 0;
	std::vector<int> TotemOrder;
	float LeaveHeld = 0;
	std::vector<Note> Notes;       // the world reads and clears these

	void Begin(const RoundSetup& In, const std::vector<int>& Players);
	void Join(int Player);
	void Leave(int Player);
	void Step(float Dt, int Pilot, float Roll, float Pitch);

	// What people do. Each returns whether it counted
	void Count(int Player, Stat S, int By = 1);
	bool OpenMini(int Player, StationId At);
	void CloseMini(int Player);
	void PressMini(int Player, int Button, double Time);
	bool Fit(int Player, StationId At, ItemId Id);
	/** Holding E on a repair. Helpers is how many people are holding it, this player included. */
	bool Hold(int Player, StationId At, float Dt, int Helpers, bool bWrench);
	bool Pour(int Player);
	bool Plug(int Player, int Leak, float Dt);
	void Pump(float Dt);
	/** Chickens caught, passengers calmed, alien chatted to, attendant hit, gremlin caught, noise found. */
	void Progress(int Player, EventId Which, int By = 1);
	bool Sabotage(int Player, StationId At);
	bool Accuse(int Player, int Target);
	void PullLever(bool bGear);
	void PressRed(int Player);
	bool Want(int Player, int WhichEnding);
	bool Give(int Player, NpcId To, ItemId Id);
	bool GiveFlag(int Player, ItemId Id);
	bool SolveVault(int Player);
	bool PullHangar(int Player, int Which);
	bool TouchTotem(int Player, int Which);
	void FindSecret(int Player, ItemId Id);
	void DugTreasure(int Player);
	void CrabHit(int Player);
	void EndTrouble(bool bSolved);

	int Here() const;
	bool CanLeave() const;
	int Undone() const;
	const Task* TaskAt(StationId At) const;
	/** What a broken thing wants, in words. Empty when there's nothing to do there. */
	std::string Wants(StationId At) const;
	float Distance() const;
	bool Lit() const { return Air.Health[static_cast<int>(SystemId::Electrics)] >= 30; }
	bool Has(UpgradeId U) const { return (Setup.Upgrades >> static_cast<int>(U)) & 1u; }
	int MaxCrashes() const { return Setup.Hard == Hardness::Gentle ? 6 : Setup.Hard == Hardness::Normal ? 4 : 3; }
	/** Coins for a player at the end. */
	int Pay(int Player) const;
	Rng Dice{1};

private:
	std::vector<EventId> Deck;
	std::vector<TroubleId> TroubleDeck;
	std::vector<IslandId> IslandDeck;
	float NextEvent = 30, NextTrouble = 25, DoomAt = 0, DoomedAt = 0, OffCourse = 0, BathroomTime = 0, SecretCourse = 0, ChickenTime = 0, NextTannoy = 20;
	float HangarPulled[2] = {-100, -100};
	int IslandMistakes = 0, ParachuteUsed = 0, ChickensLoose = 0;
	uint32_t Wanting[EndingCount + 1] = {};
	int PendingEnding = EndNone;
	float PendingIn = 0;

	void Tell(NoteId Id, int A = 0, int B = 0, std::string Text = {});
	void Go(Phase To);
	void StepFlight(float Dt, int Pilot, float Roll, float Pitch);
	void StepIsland(float Dt, int Pilot, float Pitch);
	void StartEvent(EventId Id);
	void StopEvent(bool bSolved);
	void Smashed(bool bGentle);
	void Land();
	void Finish(int Number, int InStar = -1);
	void Mistake(int Player, StationId At);
	Task* Find(StationId At);
	SystemId SystemAt(StationId At) const;
	void Done(Task& T, int Player);
	int MostMistakes() const;
	int TopPilot() const;
};
}
