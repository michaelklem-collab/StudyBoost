#include "bots.h"
#include "FFGrab.h"
#include "FFMesh.h"
#include <algorithm>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <map>
#include <queue>
#include <set>
using namespace ff;
static int Failures = 0, Checks = 0;
#define EXPECT(X) do { ++Checks; if (!(X)) { ++Failures; if (Failures < 60) { std::printf("FAILED %s:%d  %s\n", __FILE__, __LINE__, #X); } } } while (0)
#define EXPECT_(X, ...) do { ++Checks; if (!(X)) { ++Failures; if (Failures < 60) { std::printf("FAILED line %d  %s  ", __LINE__, #X); std::printf(__VA_ARGS__); std::printf("\n"); } } } while (0)

static void Tables()
{
	for (size_t I = 0; I < Items().size(); ++I) { const ItemDef& D = Items()[I]; EXPECT(static_cast<size_t>(D.Id) == I); EXPECT(D.Body != Shape::Capsule || D.HalfZ > D.HalfX); EXPECT(D.Kg > 0); }
	EXPECT(Items().size() == static_cast<size_t>(ItemId::Count));
	for (int I = 0; I < static_cast<int>(StationId::Count); ++I) { EXPECT(static_cast<int>(GetStation(static_cast<StationId>(I)).Id) == I); }
	for (int I = 0; I < static_cast<int>(EventId::Count); ++I) { EXPECT(static_cast<int>(GetEvent(static_cast<EventId>(I)).Id) == I); }
	for (int I = 0; I < static_cast<int>(TroubleId::Count); ++I) { EXPECT(static_cast<int>(GetTrouble(static_cast<TroubleId>(I)).Id) == I); }
	for (int I = 0; I < static_cast<int>(IslandId::Count); ++I) { EXPECT(static_cast<int>(GetIsland(static_cast<IslandId>(I)).Id) == I); }
	for (int I = 0; I < static_cast<int>(RoleId::Count); ++I)
	{
		EXPECT(static_cast<int>(GetRole(static_cast<RoleId>(I)).Id) == I);
		int Own = 0;
		for (const MissionDef& M : Missions()) { Own += M.Role == I; }
		EXPECT(Own >= 1);
	}
	EXPECT(Wardrobe().size() <= 64 && Awards().size() <= 64 && Upgrades().size() == static_cast<size_t>(UpgradeId::Count));
	std::set<std::string> Names, Badges;
	for (int I = 0; I <= EndingCount; ++I)
	{
		const Scene& S = GetEnding(I);
		EXPECT(S.Number == I);
		EXPECT(Names.insert(S.Name).second);
		EXPECT(Badges.insert(S.Badge).second);
		EXPECT(S.Shots.size() >= 3 && S.Script.size() >= 4 && S.Cast.size() >= 3 && S.Cues.size() >= 2 && S.Credits.size() >= 2);
		EXPECT(S.Shots[0].At == 0);
		EXPECT(I == 0 || std::strlen(S.Clue) > 5);
		std::set<std::string> Who;
		for (const Actor& A : S.Cast) { Who.insert(A.Who); }
		for (size_t K = 0; K < S.Script.size(); ++K)
		{
			EXPECT_(Who.count(S.Script[K].Who), "ending %d: %s isn't there", I, S.Script[K].Who);
			EXPECT(K == 0 || S.Script[K].At > S.Script[K - 1].At);
			EXPECT_(S.Script[K].At + 1.4f < S.Seconds, "ending %d", I);
		}
		for (const Shot& T : S.Shots) { EXPECT(T.At < S.Seconds - 1.5f); }
	}
}

static void People()
{
	Rng Dice(5);
	for (int N = 1; N <= 6; ++N)
	{
		for (int I = 0; I < 200; ++I)
		{
			const auto R = DealRoles(Dice, N, ModeId::Normal);
			EXPECT(static_cast<int>(R.size()) == N);
			EXPECT(std::set<RoleId>(R.begin(), R.end()).size() == R.size());
			EXPECT((std::find(R.begin(), R.end(), RoleId::Saboteur) != R.end()) == (N >= 3));
			for (const RoleId One : R) { const auto M = DealMissions(Dice, One, ModeId::Versus); EXPECT(M.size() == 4); EXPECT(std::set<int>(M.begin(), M.end()).size() == 4); }
		}
	}
	Profile P;
	Repair(P);
	EXPECT(P.Owns(P.Character) && P.Owns(P.Skin));
	EXPECT(!P.BuyUpgrade(UpgradeId::Engines));
	std::vector<int> Round(static_cast<size_t>(StatCount), 0);
	Round[static_cast<size_t>(Stat::Landings)] = 1;
	const auto New = P.Bank(Round, 1000, 1);
	EXPECT(New.size() == 1 && P.Coins == 1050 && P.Totals[static_cast<size_t>(Stat::Endings)] == 1);
	EXPECT(P.BuyUpgrade(UpgradeId::Engines) && P.Has(UpgradeId::Engines) && P.Coins == 870);
	for (size_t I = 0; I < Wardrobe().size(); ++I)
	{
		const WearDef& W = Wardrobe()[I];
		if (W.Ending >= 0) { Profile Q; EXPECT(!Q.Owns(static_cast<int>(I)) && !Q.BuyWear(static_cast<int>(I))); Q.Endings = 1u << W.Ending; EXPECT(Q.Owns(static_cast<int>(I))); }
	}
	// Every ending pays, and a good half of them hand over something to wear
	Profile Broken; Broken.Hat = 999; Broken.Character = -4; Broken.Colour = 77; Broken.Totals.clear(); Broken.Coins = -5; Repair(Broken);
	EXPECT(Broken.Hat == -1 && Broken.Character == 0 && Broken.Colour == 0 && Broken.Coins == 0 && Broken.Totals.size() == static_cast<size_t>(StatCount));
}

static void Puzzles()
{
	for (int K = 1; K < static_cast<int>(MiniId::Count); ++K)
	{
		for (int Level = 1; Level <= 4; ++Level)
		{
			for (uint32_t Seed = 0; Seed < 300; ++Seed)
			{
				Mini M(static_cast<MiniId>(K), Seed, Level), Twin(static_cast<MiniId>(K), Seed, Level);
				EXPECT(!M.bDone);
				double T = 0;
				int Presses = 0;
				for (; !M.bDone && T < 90; T += .05) { const int B = SolveStep(M, T); if (B >= 0) { M.Press(B, T); Twin.Press(B, T); ++Presses; } }
				EXPECT(M.bDone && Twin.bDone && M.Mistakes == 0);
				EXPECT(Presses >= 3); // never one button
				Mini Wrong(static_cast<MiniId>(K), Seed, Level);
				if (M.Kind == MiniId::Simon) { Wrong.Press((Wrong.Order[0] + 1) % 4, 0); EXPECT(Wrong.Mistakes == 1); }
				if (M.Kind == MiniId::Wires) { Wrong.Press(0, 0); Wrong.Press(10 + (Wrong.Order[0] + 1) % Wrong.Size, 0); EXPECT(Wrong.Mistakes == 1 && Wrong.Picked == -1); }
				for (int I = -3; I < 30; ++I) { Wrong.Press(I, I); } // nonsense is harmless
			}
		}
	}
	// Everything a broken aeroplane asks for can be had on an island
	Rng Dice(9);
	for (int I = 0; I < 400; ++I)
	{
		float H[Systems];
		for (float& V : H) { V = Dice.Range(0, 100); }
		const auto T = Smash(Dice, H, 1 + I % 6, static_cast<Hardness>(I % 3), I % 2, I % 7 == 0);
		EXPECT(!T.empty());
		std::set<StationId> Places;
		for (const Task& One : T) { EXPECT(Places.insert(One.At).second); EXPECT(!One.Needs.empty()); EXPECT(One.bHold || One.Puzzle != MiniId::None); for (const ItemId Id : One.Needs) { EXPECT(GetItem(Id).Kind == ItemKind::Part || GetItem(Id).Kind == ItemKind::Resource); } }
	}
}

static void Flying()
{
	Flight F;
	for (int I = 0; I < 60 * 300; ++I) { F.Step(1 / 60.0f, false, 0, 0, 1); }
	EXPECT(F.Altitude > 8000 && std::fabs(F.Course) < 10); // a healthy aeroplane flies itself
	F.Health[0] = 0;
	int T = 0;
	while (F.Altitude > 0 && T < 60 * 900) { F.Step(1 / 60.0f, false, 0, 0, 1); ++T; }
	EXPECT(T > 60 * 60 && T < 60 * 500);
	Flight G; G.Health[0] = G.Health[1] = 4;
	T = 0;
	while (G.Altitude > 0) { G.Step(1 / 60.0f, false, 0, 0, 1); ++T; }
	EXPECT_(T > 60 * 45 && T < 60 * 150, "%d s", T / 60);
	Flight Roll;
	for (int I = 0; I < 60 * 6; ++I) { Roll.Step(1 / 60.0f, true, 1, 0, 1); }
	EXPECT(Roll.bRolled);
	// Landing hands off, with everything down, is a mess but not always a disaster; landing well is possible
	Flight L; L.BeginLanding(100); L.bGear = L.bFlaps = true;
	while (!L.bDown) { const float Want = -std::max(-20.0f, std::min(20.0f, L.Offset * .7f)); L.Step(1 / 60.0f, true, (Want - L.Bank) * .08f, L.Altitude < 220 && L.Climb < -20 ? 1.0f : 0.0f, 1); }
	EXPECT_(L.Score >= 84, "score %d offset %.0f", L.Score, double(L.Offset));
	Flight N; N.BeginLanding(150);
	while (!N.bDown) { N.Step(1 / 60.0f, false, 0, 0, 1); }
	EXPECT(N.Score < 35);
	for (float M : {1.f, 10.f, 30.f}) { const Vec3 P = Grab::Pull({0, 0, 0}, {100, 0, 0}, {0, 0, 0}, M, 1, 1 / 60.0f); EXPECT(P.X > 0); }
}

// Can everything be walked to? A flood over a grid of standing places, with steps, slopes, jumps and drops. ------------
struct Walker
{
	static constexpr float Cell = 30, Step = 45, Jump = 95, Tall = 150, Half = 24;
	const std::vector<Solid>& S;
	std::map<std::pair<int, int>, std::vector<float>> Reached;
	std::map<std::pair<int, int>, std::vector<float>> Cache;
	std::map<std::pair<int, int>, std::vector<size_t>> Near;
	explicit Walker(const std::vector<Solid>& In) : S(In)
	{
		for (size_t I = 0; I < S.size(); ++I)
		{
			const float R = std::hypot(S[I].HalfX, S[I].HalfY) + 400;
			for (int X = Big(S[I].X - R); X <= Big(S[I].X + R); ++X) { for (int Y = Big(S[I].Y - R); Y <= Big(S[I].Y + R); ++Y) { Near[{X, Y}].push_back(I); } }
		}
	}
	static int Big(float V) { return static_cast<int>(std::floor(V / 800)); }
	/** The span of heights a solid fills over a point, grown by the walker's width. */
	static bool Column(const Solid& B, float X, float Y, float Grow, float& Low, float& High)
	{
		const float A = -B.Yaw * 3.14159265f / 180, DX = X - B.X, DY = Y - B.Y, LX = DX * std::cos(A) - DY * std::sin(A), LY = DX * std::sin(A) + DY * std::cos(A);
		const float P = B.Pitch * 3.14159265f / 180, C = std::cos(P), T = std::tan(P);
		if (std::fabs(LY) > B.HalfY + Grow || std::fabs(LX) > B.HalfX * C + B.HalfZ * std::fabs(std::sin(P)) + Grow) { return false; }
		const float Mid = B.Z + LX * T;
		Low = Mid - B.HalfZ / C; High = Mid + B.HalfZ / C;
		return true;
	}
	const std::vector<float>& Floors(int I, int J)
	{
		const auto Key = std::make_pair(I, J);
		if (const auto It = Cache.find(Key); It != Cache.end()) { return It->second; }
		const float X = static_cast<float>(I) * Cell, Y = static_cast<float>(J) * Cell;
		std::vector<float> Out;
		const auto It = Near.find({Big(X), Big(Y)});
		if (It != Near.end())
		{
			for (const size_t K : It->second)
			{
				float L, H;
				if (!Column(S[K], X, Y, 4, L, H)) { continue; }
				bool bFree = true;
				for (const size_t Q : It->second)
				{
					float L2, H2;
					if (Column(S[Q], X, Y, Half, L2, H2) && H2 > H + Step && L2 < H + Tall) { bFree = false; break; }
				}
				if (bFree) { Out.push_back(H); }
			}
		}
		std::sort(Out.begin(), Out.end());
		return Cache[Key] = Out;
	}
	void Flood(float X, float Y, float Z)
	{
		std::queue<std::tuple<int, int, float>> Q;
		const auto Push = [&](int I, int J, float H) { auto& R = Reached[{I, J}]; for (const float V : R) { if (std::fabs(V - H) < 2) { return; } } R.push_back(H); Q.push({I, J, H}); };
		const int SI = static_cast<int>(std::lround(X / Cell)), SJ = static_cast<int>(std::lround(Y / Cell));
		for (const float H : Floors(SI, SJ)) { if (H <= Z + Step && H > Z - 300) { Push(SI, SJ, H); } }
		while (!Q.empty())
		{
			const auto [I, J, H] = Q.front(); Q.pop();
			for (const auto& [DI, DJ] : {std::pair{1, 0}, {-1, 0}, {0, 1}, {0, -1}})
			{
				float Best = -1e9f;
				for (const float F : Floors(I + DI, J + DJ)) { if (F <= H + Jump) { Best = std::max(Best, F); } }
				if (Best > -1e8f) { Push(I + DI, J + DJ, Best); }
				// A hop onto something a little further off, unless there's a wall between
				bool bWall = false;
				const float MX = static_cast<float>(I + DI) * Cell, MY = static_cast<float>(J + DJ) * Cell;
				const auto It = Near.find({Big(MX), Big(MY)});
				if (It != Near.end()) { for (const size_t K : It->second) { float L, T; if (Column(S[K], MX, MY, 0, L, T) && T > H + Jump && L < H + Tall) { bWall = true; break; } } }
				if (bWall) { continue; }
				Best = -1e9f;
				for (const float F : Floors(I + 2 * DI, J + 2 * DJ)) { if (F <= H + Jump && F > H - 20) { Best = std::max(Best, F); } }
				if (Best > -1e8f) { Push(I + 2 * DI, J + 2 * DJ, Best); }
			}
		}
	}
	bool Near2(float X, float Y, float Z, float Reach, float Up) const
	{
		const int R = static_cast<int>(Reach / Cell) + 1, CI = static_cast<int>(std::lround(X / Cell)), CJ = static_cast<int>(std::lround(Y / Cell));
		for (int I = CI - R; I <= CI + R; ++I) { for (int J = CJ - R; J <= CJ + R; ++J)
		{
			if (std::hypot(static_cast<float>(I) * Cell - X, static_cast<float>(J) * Cell - Y) > Reach) { continue; }
			const auto It = Reached.find({I, J});
			if (It != Reached.end()) { for (const float H : It->second) { if (Z - H < Up && H - Z < 120) { return true; } } }
		} }
		return false;
	}
};
static void AddStations(std::vector<Solid>& All, const std::vector<Placed>& P, When W)
{
	for (const Placed& One : P)
	{
		const StationDef& D = GetStation(One.Id);
		if (D.bSolid && (One.Shown == When::Always || One.Shown == W)) { All.push_back({One.At.X, One.At.Y, One.At.Z + D.Up, D.HalfX, D.HalfY, D.HalfZ, One.At.Yaw}); }
	}
}
static void Walking()
{
	// In the air, from the middle of the aisle
	std::vector<Solid> Air = Plane::Solids();
	for (const Solid& S : Plane::DoorSolids()) { Air.push_back(S); }
	std::vector<Placed> Inside;
	for (const Placed& P : Plane::Stations()) { if (P.Id != StationId::TailPanel && P.Id != StationId::AvionicsPanel) { Inside.push_back(P); } }
	AddStations(Air, Inside, When::Air);
	Walker W(Air);
	W.Flood(1000, 0, 0);
	for (const Placed& P : Plane::Stations()) { if (P.Shown != When::Ground) { const StationDef& D = GetStation(P.Id); EXPECT_(W.Near2(P.At.X, P.At.Y, P.At.Z + D.Up, 190, 260), "%s at %.0f %.0f %.0f", D.Name, double(P.At.X), double(P.At.Y), double(P.At.Z)); } }
	for (const Spot& P : Plane::Corners()) { EXPECT_(W.Near2(P.X, P.Y, P.Z, 90, 60), "corner %.0f %.0f %.0f", double(P.X), double(P.Y), double(P.Z)); }
	for (const Spot& P : Plane::Leaks()) { EXPECT_(W.Near2(P.X, P.Y, P.Z, 190, 200), "leak %.0f %.0f", double(P.X), double(P.Y)); }
	for (const Spot& P : Plane::Starts) { EXPECT(W.Near2(P.X, P.Y, P.Z, 40, 40)); }
	for (const auto& [Where, Hs] : W.Reached) { for (const float H : Hs) { EXPECT_(H < 250 && std::abs(Where.second) * 30 < 300 && std::abs(Where.first) * 30 < 2010, "escaped at %d %d %.0f", Where.first * 30, Where.second * 30, double(H)); if (Failures > 50) { return; } } }

	// On every island, from where people wake up
	for (int Id = 0; Id < static_cast<int>(IslandId::Count); ++Id)
	{
		for (uint32_t Seed = 1; Seed <= 6; ++Seed)
		{
			const std::vector<ItemId> Needs = {ItemId::Turbine, ItemId::SparkPlug, ItemId::FanBlade, ItemId::WingPanel, ItemId::WireCoil, ItemId::NavComputer, ItemId::Yoke, ItemId::Wheel, ItemId::Metal};
			const Island I = GrowIsland(static_cast<IslandId>(Id), Seed, Needs, 6);
			std::vector<Solid> All = Plane::Solids();
			for (const Solid& S : Plane::GroundSolids()) { All.push_back(S); }
			for (const Solid& S : I.Solids) { All.push_back(S); }
			AddStations(All, Inside, When::Ground);
			AddStations(All, I.Stations, When::Ground);
			Walker G(All);
			for (const Spot& P : I.Wakes) { G.Flood(P.X, P.Y, P.Z); EXPECT(!G.Reached.empty()); break; }
			for (const Spot& P : I.Wakes) { EXPECT_(G.Near2(P.X, P.Y, P.Z, 50, 130), "wake %d", Id); }
			EXPECT_(G.Near2(Plane::PilotSeat.X, 0, 0, 90, 40), "can't get back aboard, island %d", Id);
			EXPECT_(G.Near2(0, 0, Plane::CargoFloor, 60, 30), "cargo, island %d", Id);
			EXPECT(G.Near2(I.VaultDoor.X, I.VaultDoor.Y, I.VaultDoor.Z, 60, 140));
			G.Flood(I.VaultIn.X, I.VaultIn.Y, I.VaultIn.Z);
			for (const Placed& P : I.Stations) { const StationDef& D = GetStation(P.Id); EXPECT_(G.Near2(P.At.X, P.At.Y, P.At.Z + std::min(D.Up, 100.0f), 190, 220), "%s on island %d seed %u at %.0f %.0f %.0f", D.Name, Id, Seed, double(P.At.X), double(P.At.Y), double(P.At.Z)); }
			for (const Placed& P : Plane::Stations()) { if (P.Shown == When::Ground) { EXPECT_(G.Near2(P.At.X, P.At.Y, P.At.Z + 60, 190, 200), "%s island %d", GetStation(P.Id).Name, Id); } }
			int Parts = 0;
			for (const Loot& L : I.Items) { Parts += L.bPart; const bool bBouncy = std::any_of(I.Pads.begin(), I.Pads.end(), [&L](const Pad& P) { return P.Id == PadId::Bounce && std::hypot(P.At.X - L.At.X, P.At.Y - L.At.Y) < 600; }); EXPECT_(bBouncy || G.Near2(L.At.X, L.At.Y, L.At.Z, 150, 130), "%s on island %d seed %u at %.0f %.0f %.0f", GetItem(L.Id).Name, Id, Seed, double(L.At.X), double(L.At.Y), double(L.At.Z)); }
			EXPECT(Parts == 8 + 6);
			for (const Pad& P : I.Pads) { EXPECT(P.Id != PadId::Portal || (P.Pair >= 0 && I.Pads[static_cast<size_t>(P.Pair)].Pair >= 0)); }
			for (const Somebody& P : I.People) { EXPECT_(G.Near2(P.At.X, P.At.Y, P.At.Z, 90, 130), "person %d on island %d", static_cast<int>(P.Id), Id); }
			EXPECT(G.Near2(I.Treasure.X, I.Treasure.Y, I.Treasure.Z, 120, 130));
			for (const Spot& P : I.Posts) { EXPECT(G.Near2(P.X, P.Y, P.Z, 150, 130)); }
		}
	}
}

static int Try(const char* Name, int Want, int Tries, const std::function<void(Bots&)>& Prepare, int Players = 3, ModeId Mode = ModeId::Normal, float Skill = 1, uint32_t Up = 0, int Map = 0)
{
	int Got = 0;
	for (int I = 0; I < Tries; ++I)
	{
		Bots B(static_cast<uint32_t>(1000 + I * 17 + Want * 5000), Players, Skill, Mode, Hardness::Normal, Up, Map);
		Prepare(B);
		B.Play(5400);
		Got += B.R.Ending == Want;
	}
	EXPECT_(Got > 0, "ending %d (%s) never happened", Want, Name);
	std::printf("  ending %2d %-26s %d of %d tries\n", Want, Name, Got, Tries);
	return Got;
}
static void Endings()
{
	const int N = 30;
	const auto Nothing = [](Bots&) {};
	Try("disaster", EndDisaster, N, [](Bots& B) { B.bPilot = true; B.bLevers = false; B.Skill = .1f; B.bEvents = false; }, 1);
	Try("perfect landing", EndPerfect, N, Nothing, 6, ModeId::Normal, 1, 0xFFFFFFFFu);
	Try("island escape", EndEscape, N, Nothing, 3, ModeId::Survival, .8f);
	Try("emergency landing", EndEmergency, 120, [](Bots& B) { B.bEvents = false; }, 2, ModeId::Normal, .8f);
	Try("wrong destination", EndWrongPlace, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Flight && Q.R.Airtime < 110 && Q.R.Airtime > 40) { const float Goal = Q.R.Air.Course < 60 ? 20.0f : 0.0f; Q.Roll = (Goal - Q.R.Air.Bank) * .05f; } }; });
	Try("legendary pilot", EndLegend, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Flight && !Q.R.Air.bRolled && Q.R.Air.Altitude > 7000) { Q.Roll = 1; } }; });
	Try("chicken airline", EndChickens, 60, [](Bots& B) { B.bEvents = false; B.bPilot = false; });
	Try("infinite flight", EndForever, N, Nothing, 4, ModeId::Endless, 1, 0xFFFFFFFFu);
	Try("infinite, in circles", EndForever, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Flight) { Q.Roll = (28 - Q.R.Air.Bank) * .05f; } }; });
	Try("worst mechanics", EndMechanics, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Island) { Q.bRepair = Q.R.Undone() > 2 || Q.R.Air.Thrust() < .25f; } else { Q.bRepair = true; } }; });
	Try("bathroom", EndBathroom, N, [](Bots& B) { B.Plan = [](Bots& Q) { for (Member& M : Q.R.Crew) { M.In = Q.R.Airtime > 100 && Q.R.Now == Phase::Flight ? Room::BathroomL : Room::Cabin; } }; });
	Try("rich islanders", EndRich, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Island && Q.R.PhaseTime > 60) { Q.R.DugTreasure(0); Q.R.Want(0, EndRich); Q.R.Want(1, EndRich); } }; });
	Try("alien abduction", EndAbduction, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Event == EventId::Alien) { Q.R.Give(0, NpcId::Alien, ItemId::GlowOrb); } }; });
	Try("secret laboratory", EndLaboratory, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Island && GetIsland(Q.R.Where).Vault == VaultId::Laboratory) { Q.R.SolveVault(0); Q.R.Want(0, EndLaboratory); Q.R.Want(2, EndLaboratory); } }; });
	Try("mysterious pilot", EndCaptain, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Island && Q.R.bCaptainHere && !Q.R.bCaptainHome) { Q.R.Give(0, NpcId::Captain, ItemId::PilotHat); } }; });
	Try("hidden airport", EndHangar, 60, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Island && Q.R.Where == IslandId::Military) { Q.R.PullHangar(0, 0); Q.R.PullHangar(1, 1); } }; });
	Try("secret island", EndSecretIsland, N, [](Bots& B) { B.Plan = [](Bots& Q) {
		if (Q.R.Now == Phase::Flight) { Q.Roll = ((Q.R.Air.Course < 88 ? 18.0f : Q.R.Air.Course > 92 ? -18.0f : 0.0f) - Q.R.Air.Bank) * .08f; }
		if (Q.R.Now == Phase::Island && Q.R.Where == IslandId::Secret) { for (const int T : std::vector<int>(Q.R.TotemOrder)) { Q.R.TouchTotem(0, T); } Q.R.Want(0, EndSecretIsland); Q.R.Want(1, EndSecretIsland); }
	}; }, 3, ModeId::Normal, 1, 0, 15);
	Try("betrayal", EndBetrayal, 60, [](Bots& B) { B.Plan = [](Bots& Q) { for (int I = 0; I < 4; ++I) { for (const StationId S : {StationId::PanelL, StationId::PanelR, StationId::FuseBox}) { Q.R.Sabotage(I, S); } } }; }, 4, ModeId::Normal, .6f);
	Try("unexpected hero", EndHero, 60, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Airtime > 60 && Q.R.Crew[0].Get(Stat::Mistakes) < 9) { Q.R.Count(0, Stat::Mistakes); } }; });
	Try("last second escape", EndLastSecond, 60, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Island && Q.R.Trouble == TroubleId::Volcano) { Q.bLeave = Q.R.TroubleLeft < 25; } else { Q.bLeave = true; } }; }, 4);
	Try("aeroplane kingdom", EndKingdom, 60, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Now == Phase::Island && Q.R.Where == IslandId::Military) { for (int I = 0; I < 4; ++I) { Q.R.GiveFlag(0, ItemId::Wood); } Q.R.Want(0, EndKingdom); Q.R.Want(1, EndKingdom); } }; });
	Try("mystery continues", EndMystery, N, [](Bots& B) { B.Plan = [](Bots& Q) { if (Q.R.Airtime > 60 && Q.R.Journals < 3) { Q.R.FindSecret(1, ItemId::Journal); } }; });
	// One of six can't decide for everybody
	Bots One(3, 6, 1, ModeId::Survival, Hardness::Normal);
	One.R.DugTreasure(0); One.R.Want(0, EndRich); EXPECT(One.R.Ending == EndNone); One.R.Want(1, EndRich); One.R.Want(2, EndRich); EXPECT(One.R.Ending == EndNone); One.R.Want(3, EndRich); EXPECT(One.R.Ending == EndRich);
}

static void Chaos()
{
	// Every event and every trouble turns up, and random button-mashing never breaks the rules
	std::set<int> Events, Troubles, Places;
	Rng Dice(44);
	for (uint32_t Seed = 0; Seed < 120; ++Seed)
	{
		Bots B(Seed, 1 + static_cast<int>(Seed % 6), .6f, static_cast<ModeId>(Seed % 5), static_cast<Hardness>(Seed % 3), Seed % 2 ? 0xFFu : 0u);
		B.Plan = [&](Bots& Q) {
			Round& R = Q.R;
			if (R.Event != EventId::None) { Events.insert(static_cast<int>(R.Event)); }
			if (R.Trouble != TroubleId::None) { Troubles.insert(static_cast<int>(R.Trouble)); }
			if (R.Now == Phase::Island) { Places.insert(static_cast<int>(R.Where)); }
			for (const float H : R.Air.Health) { EXPECT(H >= 0 && H <= 100); }
			EXPECT(std::isfinite(R.Air.Bank) && std::isfinite(R.Air.Altitude) && R.Air.Fuel >= 0 && R.Air.Fuel <= 100);
			if (!Dice.Chance(.01f)) { return; }
			const int P = Dice.Below(Q.Players);
			const StationId S = static_cast<StationId>(Dice.Below(static_cast<int>(StationId::Count)));
			switch (Dice.Below(9))
			{
			case 0: R.Sabotage(P, S); break; case 1: R.Accuse(P, Dice.Below(6)); break; case 2: R.PressRed(P); break; case 3: R.Fit(P, S, static_cast<ItemId>(Dice.Below(static_cast<int>(ItemId::Count)))); break;
			case 4: if (R.OpenMini(P, S)) { R.PressMini(P, Dice.Below(14), 1); } break; case 5: R.Hold(P, S, .1f, 1 + Dice.Below(3), true); break; case 6: R.Count(P, static_cast<Stat>(Dice.Below(StatCount))); break;
			case 7: R.Progress(P, static_cast<EventId>(Dice.Below(16)), 1); break; default: if (Dice.Chance(.1f)) { R.Leave(5); R.Join(5); } break;
			}
		};
		B.Play(3600);
		for (int I = 0; I < 6; ++I) { EXPECT(B.R.Pay(I) >= 0); }
	}
	EXPECT_(Events.size() == 16, "%zu events seen", Events.size());
	EXPECT_(Troubles.size() == 8, "%zu troubles seen", Troubles.size());
	EXPECT_(Places.size() >= 10, "%zu islands seen", Places.size());
}

/** Every mesh and sound the rules name exists, and every slot is a paint the game knows. */
static void Content()
{
	const std::filesystem::path Dir = std::filesystem::path(CONTENT) / "Meshes";
	std::set<std::string> Need;
	const auto Pieces = [&](const std::vector<Piece>& L) { for (const Piece& P : L) { Need.insert(P.Mesh); } };
	Pieces(Plane::Pieces()); Pieces(Plane::AirPieces()); Pieces(Plane::GroundPieces());
	for (int I = 0; I < static_cast<int>(StationId::Count); ++I) { Need.insert(GetStation(static_cast<StationId>(I)).Mesh); }
	for (const ItemDef& D : Items()) { Need.insert(D.Mesh); }
	for (int I = 0; I < static_cast<int>(IslandId::Count); ++I) { for (uint32_t S = 0; S < 12; ++S) { Pieces(GrowIsland(static_cast<IslandId>(I), S, {}, 1).Pieces); } }
	for (const WearDef& W : Wardrobe()) { if (W.Kind == WearKind::Character) { Need.insert(std::string("body_") + W.Mesh); Need.insert(std::string("head_") + W.Mesh); } if (W.Kind == WearKind::Hat) { Need.insert(W.Mesh); } }
	std::set<std::string> Sounds;
	for (int I = 0; I <= EndingCount; ++I)
	{
		const Scene& S = GetEnding(I);
		Pieces(S.Set);
		for (const Actor& A : S.Cast) { const std::string W = A.Who; if (W.rfind("m:", 0) == 0) { Need.insert(W.substr(2)); } else if (W.rfind("crew", 0) != 0) { Need.insert("body_" + W); Need.insert("head_" + W); } }
		for (const Cue& C : S.Cues) { Sounds.insert(C.Sound); }
		Sounds.insert(S.Music);
	}
	std::string Missing;
	for (const std::string& M : Need) { ++Checks; if (!std::filesystem::exists(Dir / (M + ".ffm"))) { Missing += " " + M; ++Failures; } }
	if (!Missing.empty()) { std::printf("MISSING MESHES%s\n", Missing.c_str()); }
	Missing.clear();
	for (const std::string& M : Sounds) { ++Checks; if (!std::filesystem::exists(std::filesystem::path(CONTENT) / "Audio" / (M + ".wav"))) { Missing += " " + M; ++Failures; } }
	if (!Missing.empty()) { std::printf("MISSING SOUNDS%s\n", Missing.c_str()); }
	size_t Triangles = 0;
	if (std::filesystem::exists(Dir)) { for (const auto& E : std::filesystem::directory_iterator(Dir))
	{
		std::FILE* F = std::fopen(E.path().string().c_str(), "rb");
		std::vector<uint8_t> Bytes(static_cast<size_t>(E.file_size()));
		EXPECT(F && std::fread(Bytes.data(), 1, Bytes.size(), F) == Bytes.size());
		if (F) { std::fclose(F); }
		MeshData M;
		EXPECT_(ReadMesh(Bytes.data(), Bytes.size(), M), "%s", E.path().filename().string().c_str());
		Triangles += M.TriangleSlot.size();
		for (const std::string& S : M.Slots) { EXPECT_(S == "Tint" || S == "TintDark" || S == "Skin" || FindPaint(S.c_str()), "%s uses %s", E.path().filename().string().c_str(), S.c_str()); }
	} }
	std::printf("  %zu meshes named, %zu triangles in all\n", Need.size(), Triangles);
}

int main(int Argc, char** Argv)
{
	const auto On = [&](const char* N) { return Argc < 2 || !std::strcmp(Argv[1], N); };
	if (On("tables")) { Tables(); } if (On("people")) { People(); } if (On("puzzles")) { Puzzles(); } if (On("flying")) { Flying(); }
	if (On("walking")) { Walking(); } if (On("endings")) { Endings(); } if (On("chaos")) { Chaos(); } if (On("content")) { Content(); }
	std::printf("%d checks, %d failed\n", Checks, Failures);
	return Failures != 0;
}
