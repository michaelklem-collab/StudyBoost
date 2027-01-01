#include "LPGrab.h"
#include "LPLayout.h"
#include "LPMesh.h"
#include "LPPlace.h"
#include "LPPalette.h"
#include "LPProfile.h"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <set>
using namespace lp;
static int Failures = 0, Checks = 0;
#define EXPECT(X) do { ++Checks; if (!(X)) { ++Failures; std::printf("FAILED %s:%d  %s\n", __FILE__, __LINE__, #X); } } while (0)

static void Catalogue()
{
	std::set<std::string> Ids;
	for (int I = 0; I < static_cast<int>(Items().size()); ++I)
	{
		const ItemDef& D = Items()[static_cast<size_t>(I)];
		EXPECT(Ids.insert(D.Id).second);
		EXPECT(FindItem(D.Id) == I);
		for (int M = 0; M < static_cast<int>(Method::Watch); ++M) { EXPECT(TraitsOf(I) & TraitsFoundBy(static_cast<Method>(M))); } // every test answers something
		EXPECT(D.MassKg > 0 && D.HalfX > 0 && D.HalfZ > 0 && D.Value > 0);
		EXPECT(D.Body != Shape::Capsule || D.HalfZ > D.HalfX);
		EXPECT((D.Oddness > 0) == (D.Acts != Behaviour::None && D.Acts != Behaviour::Horn));
		// No two objects are the same set of facts, or clues could never separate them.
		for (int J = 0; J < I; ++J) { EXPECT(TraitsOf(I) != TraitsOf(J)); }
	}
	EXPECT(FindItem("nope") == -1);
	for (int T = 0; T < static_cast<int>(Trait::Count); ++T)
	{
		EXPECT(TraitPhrases(static_cast<Trait>(T)).size() >= 3);
		bool bUsed = false;
		for (size_t I = 0; I < Items().size(); ++I) { bUsed |= Has(TraitsOf(static_cast<int>(I)), static_cast<Trait>(T)); }
		EXPECT(bUsed);
	}
	EXPECT(Events().size() == static_cast<size_t>(EventId::Count));
	EXPECT(Upgrades().size() == static_cast<size_t>(UpgradeId::Count));
	for (const EventDef& E : Events()) { EXPECT(E.Warning >= 5); } // nothing hits without a warning
}

static void Clues()
{
	int Told = 0, Requests = 0, Followups = 0, Tested = 0;
	for (uint64_t Seed = 0; Seed < 20000; ++Seed)
	{
		Rng R(Seed);
		const int Day = R.Between(1, 12), Players = R.Between(1, 4);
		std::vector<ItemKey> Room = PackTrain(R, R.Between(5, 40), Day);
		const ItemKey Wanted = Room[static_cast<size_t>(R.Below(static_cast<int>(Room.size())))];
		Request Q = MakeRequest(R, 1, Wanted, Room, Day, Players);
		EXPECT(Q.Told >= 1 && Q.Told <= static_cast<int>(Q.Clues.size()));
		EXPECT(Q.PatienceMax >= 55);
		for (const Clue& C : Q.Clues) { EXPECT(Fits(C, Wanted)); EXPECT(!C.Text.empty()); } // customers are vague but never lie
		if (!Q.Clues[0].bIsColour) { ++Tested; }
		Told += Q.Told; ++Requests;
		// A wrong delivery always rules that object out, if it's a different object.
		for (const ItemKey& K : Room)
		{
			Request Copy = Q;
			if (!(K == Wanted) && FitsTold(Copy, K)) { EXPECT(LearnFromMistake(Copy, K)); EXPECT(!FitsTold(Copy, K)); EXPECT(FitsTold(Copy, Wanted)); }
		}
		while (TellMore(Q)) { ++Followups; }
		for (const ItemKey& K : Room) { EXPECT(FitsTold(Q, K) == (K == Wanted)); } // the full story names exactly one object
	}
	EXPECT(Tested > Requests * 9 / 10); // nearly everyone opens with something you have to test for
	std::printf("clues: %.2f told up front, %.2f more on asking\n", double(Told) / Requests, double(Followups) / Requests);
}

static void Plans()
{
	for (uint64_t Seed = 0; Seed < 3000; ++Seed)
	{
		const int Day = static_cast<int>(Seed % 15) + 1, Players = static_cast<int>(Seed % 4) + 1;
		const ShiftPlan P = PlanShift(Seed, Day, Players);
		const ShiftPlan Again = PlanShift(Seed, Day, Players);
		EXPECT(P.Beats.size() == Again.Beats.size());
		int Customers = 0, Objects = 0;
		float LastEvent = -100;
		EventId Prev = EventId::Count;
		for (size_t I = 0; I < P.Beats.size(); ++I)
		{
			const Beat& B = P.Beats[I];
			EXPECT(B.Time == Again.Beats[I].Time && B.Which == Again.Beats[I].Which);
			EXPECT(B.Time >= 0 && B.Time < P.Duration - 20);
			EXPECT(I == 0 || B.Time >= P.Beats[I - 1].Time);
			if (B.Kind == BeatKind::Customer) { ++Customers; }
			if (B.Kind == BeatKind::Train) { Objects += B.Amount; }
			if (B.Kind == BeatKind::Event)
			{
				EXPECT(GetEvent(B.Which).MinDay <= Day);
				EXPECT(B.Time - LastEvent >= 25);
				EXPECT(B.Which != Prev);
				LastEvent = B.Time; Prev = B.Which;
			}
		}
		EXPECT(P.Beats[0].Kind == BeatKind::Train);
		EXPECT(Customers == P.Customers && Objects > Customers);
		EXPECT(Objects <= MaxLiveItems);
		Rng R(Seed);
		int Trouble = 0;
		for (const ItemKey& K : PackTrain(R, 14, Day)) { const int O = Items()[static_cast<size_t>(K.Def)].Oddness; Trouble += O == 2; EXPECT(Day > 1 || O < 2); }
		EXPECT(Trouble <= 2 + Day / 2);
	}
}

static void Books()
{
	Rng R(5);
	const std::vector<ItemKey> Room = {{FindItem("umbrella"), Colour::Red}, {FindItem("umbrella"), Colour::Blue}, {FindItem("vase"), Colour::Red}};
	Ledger L;
	EXPECT(L.FreeWindow() == 0);
	const Request Q = MakeRequest(R, 1, Room[0], Room, 2, 1);
	EXPECT(L.Open(0, Q) && !L.Open(0, Q) && L.FreeWindow() == 1);
	EXPECT(L.Deliver(1, Room[0], false) == Verdict::NobodyThere);
	EXPECT(L.Deliver(0, Room[1], false) == Verdict::Wrong);
	EXPECT(L.At(0)->Patience < Q.PatienceMax && L.At(0)->Patience > 0);
	EXPECT(!FitsTold(*L.At(0), Room[1]));
	for (int I = 0; I < 30; ++I) { L.Deliver(0, Room[2], false); }
	EXPECT(L.At(0) && L.At(0)->Patience > 0); // mistakes alone never end a customer
	EXPECT(L.Deliver(0, Room[0], false) == Verdict::Right && !L.At(0));
	EXPECT(L.Open(2, MakeRequest(R, 2, Room[2], Room, 2, 1)));
	EXPECT(L.Deliver(2, Room[2], true) == Verdict::RightButBroken); // breaking it is a loss, not a dead end
	EXPECT(L.Open(1, Q));
	EXPECT(L.Tick(1).empty() && L.Tick(9999).size() == 1 && L.FreeWindow() == 0);
	const Report End = L.Close(3);
	EXPECT(End.Served == 2 && End.LeftUnhappy == 1 && End.Wrong == 31 && End.Pay >= 10);

	// Three or more in a row pays extra, and any slip starts the count again.
	Ledger Good;
	int Before = 0;
	for (int I = 0; I < 8; ++I)
	{
		EXPECT(Good.Open(0, Q) && Good.Deliver(0, Room[0], false) == Verdict::Right && Good.InARow() == I + 1);
		const int Tip = Good.SoFar().Tips - Before;
		Before = Good.SoFar().Tips;
		EXPECT(Tip >= Ledger::RunBonus(I));
	}
	EXPECT(Ledger::RunBonus(0) == 0 && Ledger::RunBonus(1) == 0 && Ledger::RunBonus(2) == 2 && Ledger::RunBonus(6) == 10 && Ledger::RunBonus(60) == 10);
	EXPECT(Good.Open(0, Q) && Good.Deliver(0, Room[2], false) == Verdict::Wrong && Good.InARow() == 0);
	EXPECT(Good.Deliver(0, Room[0], false) == Verdict::Right && Good.InARow() == 1);
	EXPECT(Good.Open(0, Q) && Good.Tick(9999).size() == 1 && Good.InARow() == 0);
	EXPECT(Good.Close(0).BestRun == 8);
	EXPECT(PackDucks(R, 9).size() == 9 && PackDucks(R, 1)[0].Def == FindItem("rubber_duck"));

	Ledger Idle;
	const Report Nothing = Idle.Close(0);
	EXPECT(Nothing.Score == 0 && Nothing.Grade == 'D' && Nothing.Pay == 10);

	Profile P;
	EXPECT(Buy(P, UpgradeId::Trolley) == BuyResult::TooDear);
	P.Money = 1000;
	EXPECT(Buy(P, UpgradeId::ScannerArch) == BuyResult::NotTrustedYet);
	EXPECT(Buy(P, UpgradeId::Trolley) == BuyResult::Bought && P.Money == 800 && Owns(P, UpgradeId::Trolley));
	EXPECT(Buy(P, UpgradeId::Trolley) == BuyResult::AlreadyOwned && P.Money == 800);
	EXPECT(Buy(P, UpgradeId::HatBowler) == BuyResult::Bought && P.Hat == static_cast<int>(UpgradeId::HatBowler));
	BankShift(P, End);
	EXPECT(P.Day == 2 && P.Money == 710 + End.Pay);
	Profile Bad; Bad.Day = -4; Bad.Money = -1; Bad.Owned = 0xFFFFFFFF; Bad.Hat = 99;
	Repair(Bad);
	EXPECT(Bad.Day == 1 && Bad.Money == 0 && Bad.Hat == -1 && Bad.Owned == 0xFF);
}

struct Lifted { float Height, Error, Shake; };
static Lifted Carry(float Kg, int Holders, float Dt)
{
	Vec3 At{0, 0, 20}, V{};
	const Vec3 Goal{120, 0, 120};
	float Shake = 0;
	for (float T = 0; T < 4; T += Dt)
	{
		Vec3 Sum = V;
		for (int H = 0; H < Holders; ++H) { Sum = Sum + Grab::Pull(At, Goal, V, Kg, Holders, Dt); }
		V = Sum;
		V.Z -= Grab::Gravity * Dt;
		At = At + V * Dt;
		if (At.Z < 20) { At.Z = 20; V.Z = std::max(0.f, V.Z); V.X *= std::max(0.f, 1 - 6 * Dt); }
		if (T > 3) { Shake = std::max(Shake, V.Size()); }
	}
	return {At.Z, (At - Goal).Size(), Shake};
}

static void Carrying()
{
	for (const float Dt : {1 / 20.f, 1 / 30.f, 1 / 60.f, 1 / 144.f})
	{
		for (const float Kg : {1.2f, 5.f, 11.f}) { const Lifted L = Carry(Kg, 1, Dt); EXPECT(L.Error < 6 && L.Shake < 5); }
		EXPECT(Carry(50, 1, Dt).Height < 25);  // too heavy alone: it drags
		EXPECT(Carry(50, 2, Dt).Height > 100); // lifts with a friend
		EXPECT(Carry(50, 4, Dt).Shake < 5);
	}
	for (const ItemDef& D : Items()) { EXPECT(Carry(D.MassKg, 1, 1 / 60.f).Height > 100); } // nobody is stuck in solo
	EXPECT(Grab::WalkScale(1, 1) > .95f && Grab::WalkScale(60, 1) >= .4f && Grab::WalkScale(40, 2) > Grab::WalkScale(40, 1));
}

static void PlacesAndCannon()
{
	EXPECT(Places().size() == static_cast<size_t>(PlaceId::Count));
	for (size_t I = 0; I < Places().size(); ++I) { EXPECT(static_cast<size_t>(Places()[I].Id) == I && Places()[I].Gravity > 0); }
	EXPECT(PlaceIsOpen(0, 1) && PlaceIsOpen(1, 1) && !PlaceIsOpen(2, 1) && PlaceIsOpen(2, 2) && !PlaceIsOpen(3, 99) && !PlaceIsOpen(-1, 99));
	Profile Far; Far.Place = 2; Repair(Far); EXPECT(Far.Place == 0);
	Far.Day = 2; Far.Place = 2; Repair(Far); EXPECT(Far.Place == 2);
	for (const PlaceDef& P : Places())
	{
		int Windows = 0;
		for (const Piece& Q : PiecesAt(P.Id)) { Windows += std::string(Q.Mesh) == "counter_window"; }
		EXPECT(Windows == 3);
		for (const Outside& Q : ViewFrom(P.Id)) { EXPECT(std::fabs(Q.X) <= ViewLength / 2 && Q.Size > 0); if (Q.bPasses) { EXPECT(std::fabs(Q.Y) > 1100); } }
	}
	// The train leans both ways, by the same amount, with time in between to put things back.
	double Sum = 0; float Most = 0, Least = 0; int Calm = 0;
	for (int I = 0; I < 2800; ++I)
	{
		const float L = Lean(I * .01);
		EXPECT(std::fabs(L - Lean(I * .01 + 2800)) < .01f && std::fabs(L - Lean(I * .01 + .01)) < .02f);
		Sum += double(L); Most = std::max(Most, L); Least = std::min(Least, L); Calm += L == 0;
	}
	EXPECT(std::fabs(Sum) < 1 && Most > .99f && Least < -.99f && Calm >= 1390);

	// Fired at any of the three windows, everything arrives through the gap between the counter and the sign above it.
	for (const float G : {980.0f, 294.0f}) for (const float X : Station::WindowX) for (const float R : {5.0f, 14.0f, 27.0f})
	{
		const float Yaw = std::atan2(Cannon::At.X - X, Cannon::At.Y - Cannon::PivotAhead - Station::CounterY - 30) * 57.29578f;
		EXPECT(std::fabs(Yaw) <= Cannon::MaxYaw);
		Vec3 At = Cannon::Muzzle(Yaw), V = Cannon::Shot(Yaw, G);
		EXPECT(At.Y > Station::CounterY + 200 && V.Size() < 1500);
		bool bCaught = false, bHit = false;
		for (int Step = 0; Step < 2000 && !bCaught && !bHit; ++Step)
		{
			At = At + V * .002f; V.Z -= G * .002f;
			for (const Solid& S : Station::Solids())
			{
				bHit |= std::fabs(At.X - S.X) < S.HalfX + R && std::fabs(At.Y - S.Y) < S.HalfY + R && std::fabs(At.Z - S.Z) < S.HalfZ + R;
			}
			bCaught = At.Y < Station::CounterY - 45 && At.Y > Station::QueueY - 55 && std::fabs(At.X - X) < 105 && At.Z > 60 && At.Z < 215; // the test in CheckTrays
		}
		if (!bCaught || bHit) { std::printf("cannon misses: gravity %.0f window %.0f size %.0f at %.0f %.0f %.0f\n", double(G), double(X), double(R), double(At.X), double(At.Y), double(At.Z)); }
		EXPECT(bCaught && !bHit);
	}
	// Nobody starts a shift stuck inside it, and it doesn't touch the belt.
	for (const Spot& Start : Station::Starts) { EXPECT(std::fabs(Start.X - Cannon::At.X) > 84 || std::fabs(Start.Y - Cannon::At.Y) > 110); }
	EXPECT(Cannon::At.Y + 74 < Station::BeltY - 52);
	float Left = 0, Right = 0;
	for (int I = 0; I < 700; ++I) { const float Y = Cannon::YawAt(I * .01); Left = std::min(Left, Y); Right = std::max(Right, Y); }
	EXPECT(Left < -39 && Right > 39);
}

static std::vector<uint8_t> Slurp(const std::string& Path)
{
	std::vector<uint8_t> Out;
	if (FILE* F = std::fopen(Path.c_str(), "rb"))
	{
		uint8_t Block[65536];
		for (size_t N; (N = std::fread(Block, 1, sizeof Block, F)) > 0;) { Out.insert(Out.end(), Block, Block + N); }
		std::fclose(F);
	}
	return Out;
}

static void Art()
{
	std::set<std::string> Paint = {"Tint", "TintDark", "Skin"};
	for (const lp::Paint& P : Paints()) { Paint.insert(P.Slot); }
	std::vector<std::string> Names = {"hand", "foot", "eyes", "mouth", "bubble", "stars", "staff_body", "staff_head", "hat_cap", "hat_bowler", "hat_traffic", "hat_plant", "hat_propeller", "propeller",
		"body_inspector", "head_inspector", "suitcase_open", "umbrella_open", "bag_small", "parcel", "bits_box", "slime_puddle", "belt_slat", "shelf", "shelf_plank", "scale", "breaker", "breaker_lever",
		"cupboard", "scanner_arch", "trolley", "bell", "clock_hand", "train",
		"bit_shard", "bit_star", "bit_puff", "bit_confetti", "bit_line", "bit_coin", "bit_note", "pointer"};
	for (const char* N : {"cannon_base", "cannon_barrel", "raccoon"}) { Names.push_back(N); }
	for (const PlaceDef& P : Places())
	{
		for (const Piece& Q : PiecesAt(P.Id)) { if (std::find(Names.begin(), Names.end(), Q.Mesh) == Names.end()) { Names.push_back(Q.Mesh); } }
		for (const Outside& Q : ViewFrom(P.Id)) { if (std::find(Names.begin(), Names.end(), Q.Mesh) == Names.end()) { Names.push_back(Q.Mesh); } }
	}
	for (const Persona& P : Personas()) { Names.push_back(std::string("body_") + P.Id); Names.push_back(std::string("head_") + P.Id); }
	for (const ItemDef& D : Items()) { Names.push_back(D.Id); }
	size_t Triangles = 0;
	for (const std::string& Name : Names)
	{
		const std::vector<uint8_t> Raw = Slurp(std::string(CONTENT) + "/Meshes/" + Name + ".lpm");
		MeshData M;
		const bool bRead = ReadMesh(Raw.data(), Raw.size(), M);
		if (!bRead) { std::printf("missing or damaged mesh: %s\n", Name.c_str()); }
		EXPECT(bRead);
		if (!bRead) { continue; }
		Triangles += M.TriangleSlot.size();
		for (const std::string& S : M.Slots) { EXPECT(Paint.count(S)); }
		// Unreal draws the side a triangle's (C-A)x(B-A) points out of. If this agrees with the normals, nothing is inside out.
		size_t Backwards = 0;
		float Low[3] = {1e9f, 1e9f, 1e9f}, High[3] = {-1e9f, -1e9f, -1e9f};
		for (size_t T = 0; T < M.TriangleSlot.size(); ++T)
		{
			const MeshData::Vertex& A = M.Vertices[M.Indices[T * 3]], &B = M.Vertices[M.Indices[T * 3 + 1]], &C = M.Vertices[M.Indices[T * 3 + 2]];
			const float Ux = C.Px - A.Px, Uy = C.Py - A.Py, Uz = C.Pz - A.Pz, Vx = B.Px - A.Px, Vy = B.Py - A.Py, Vz = B.Pz - A.Pz;
			const float Dot = (Uy * Vz - Uz * Vy) * (A.Nx + B.Nx + C.Nx) + (Uz * Vx - Ux * Vz) * (A.Ny + B.Ny + C.Ny) + (Ux * Vy - Uy * Vx) * (A.Nz + B.Nz + C.Nz);
			Backwards += Dot < 0;
		}
		if (Backwards * 100 > M.TriangleSlot.size()) { std::printf("%s: %zu of %zu triangles face the wrong way\n", Name.c_str(), Backwards, M.TriangleSlot.size()); }
		EXPECT(Backwards * 100 <= M.TriangleSlot.size());
		for (const MeshData::Vertex& V : M.Vertices) { const float P[3] = {V.Px, V.Py, V.Pz}; for (int K = 0; K < 3; ++K) { Low[K] = std::min(Low[K], P[K]); High[K] = std::max(High[K], P[K]); } }
		// What you see has to match what you bump into.
		const int Item = FindItem(Name);
		if (Item >= 0)
		{
			const ItemDef& D = Items()[static_cast<size_t>(Item)];
			const float Half[3] = {D.HalfX, D.Body == Shape::Box ? D.HalfY : D.HalfX, D.Body == Shape::Sphere ? D.HalfX : D.HalfZ};
			const float Slack = 7.5f;
			bool bFits = std::fabs(-Low[2] - Half[2]) < 4; // sits on the ground
			for (int K = 0; K < 3; ++K) { bFits = bFits && High[K] < Half[K] + Slack && Low[K] > -Half[K] - Slack && High[K] - Low[K] > Half[K] * 1.2f; }
			if (!bFits) { std::printf("%s: mesh x %.0f..%.0f y %.0f..%.0f z %.0f..%.0f, shape %.0f %.0f %.0f\n", Name.c_str(), double(Low[0]), double(High[0]), double(Low[1]), double(High[1]), double(Low[2]), double(High[2]), double(Half[0]), double(Half[1]), double(Half[2])); }
			EXPECT(bFits);
		}
		// Damaged files are refused, never half read.
		if (Name == "rubber_duck")
		{
			Rng R(9);
			for (int K = 0; K < 3000; ++K)
			{
				std::vector<uint8_t> Bad = Raw;
				if (K % 2) { Bad.resize(static_cast<size_t>(R.Below(static_cast<int>(Bad.size())))); EXPECT(!ReadMesh(Bad.data(), Bad.size(), M)); }
				else
				{
					for (int J = 0; J < 4; ++J) { Bad[static_cast<size_t>(R.Below(J < 2 ? 80 : static_cast<int>(Bad.size())))] = static_cast<uint8_t>(R.Next()); }
					if (ReadMesh(Bad.data(), Bad.size(), M)) { for (const uint32_t I : M.Indices) { if (I >= M.Vertices.size()) { EXPECT(false); } } }
				}
			}
		}
	}
	std::printf("%zu meshes, %zu triangles\n", Names.size(), Triangles);
}

static void Sounds()
{
	int Files = 0;
	double Seconds = 0;
	for (const auto& File : std::filesystem::directory_iterator(std::string(CONTENT) + "/Audio"))
	{
		std::vector<uint8_t> Raw = Slurp(File.path().string());
		Sound Wave;
		const bool bRead = ReadWav(Raw.data(), Raw.size(), Wave);
		if (!bRead) { std::printf("unreadable sound: %s\n", File.path().string().c_str()); }
		EXPECT(bRead);
		if (!bRead) { continue; }
		++Files;
		Seconds += static_cast<double>(Wave.Samples.size()) / (Wave.Rate * Wave.Channels);
		int Peak = 0;
		for (const int16_t V : Wave.Samples) { Peak = std::max(Peak, std::abs(static_cast<int>(V))); }
		EXPECT(Wave.Rate >= 22050 && (Wave.Channels == 1 || Wave.Channels == 2));
		EXPECT(Peak > 2000 && Peak < 32767); // neither silent nor clipped
		// Cut short, it must be refused or read safely, never run off the end.
		for (size_t Cut = 0; Cut < 64; ++Cut) { Sound Part; ReadWav(Raw.data(), Raw.size() * Cut / 64, Part); EXPECT(Part.Samples.size() <= Wave.Samples.size()); }
	}
	EXPECT(Files >= 54);
	std::printf("%d sounds, %.0f seconds\n", Files, Seconds);
}

int main()
{
	Catalogue(); Clues(); Plans(); Books(); Carrying(); PlacesAndCannon(); Art(); Sounds();
	std::printf("%d checks, %d failed\n", Checks, Failures);
	return Failures ? 1 : 0;
}
