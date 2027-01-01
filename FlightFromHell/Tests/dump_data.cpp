// Prints layouts, people and endings as JSON for the art tools.
#include "FFEnding.h"
#include "FFIsland.h"
#include "FFItems.h"
#include <cstdio>
#include <string>
using namespace ff;
static const char* Sep = "";
static std::string Quote(const char* T) { std::string O = "\""; for (; *T; ++T) { if (*T == '"' || *T == '\\') { O += '\\'; } O += *T; } return O + "\""; }
static void Row(const char* M, float X, float Y, float Z, float Yaw, float S = 1) { std::printf("%s[\"%s\",%g,%g,%g,%g,%g]", Sep, M, double(X), double(Y), double(Z), double(Yaw), double(S)); Sep = ",\n"; }
static void Open(const char* N) { std::printf("\"%s\": [\n", N); Sep = ""; }
static void Close() { std::printf("],\n"); }
static void Colour(const char* N, const Paint& P) { std::printf("%s\"%s\": [%d,%d,%d,%g,%g,%g]", Sep, N, P.R, P.G, P.B, double(P.Rough), double(P.Metal), double(P.Glow)); Sep = ",\n"; }
static void Places(const std::vector<Placed>& L, bool bGround) { for (const Placed& P : L) { if (P.Shown == When::Always || (P.Shown == When::Ground) == bGround) { Row(GetStation(P.Id).Mesh, P.At.X, P.At.Y, P.At.Z, P.At.Yaw); } } }
int main()
{
	std::printf("{\n");
	Open("plane"); for (const Piece& P : Plane::Pieces()) { Row(P.Mesh, P.X, P.Y, P.Z, P.Yaw, P.Scale); } Close();
	Open("plane_air"); for (const Piece& P : Plane::AirPieces()) { Row(P.Mesh, P.X, P.Y, P.Z, P.Yaw); } Places(Plane::Stations(), false); Close();
	Open("plane_ground"); for (const Piece& P : Plane::GroundPieces()) { Row(P.Mesh, P.X, P.Y, P.Z, P.Yaw); } Places(Plane::Stations(), true); Close();
	for (int I = 0; I < static_cast<int>(IslandId::Count); ++I)
	{
		const Island L = GrowIsland(static_cast<IslandId>(I), 4, {ItemId::Turbine, ItemId::Wheel, ItemId::WingPanel, ItemId::WireCoil}, 4);
		const std::string N = "island_" + std::to_string(I);
		Open(N.c_str()); for (const Piece& P : L.Pieces) { Row(P.Mesh, P.X, P.Y, P.Z, P.Yaw, P.Scale); } Places(L.Stations, true); for (const Loot& P : L.Items) { Row(GetItem(P.Id).Mesh, P.At.X, P.At.Y, P.At.Z - 45 + GetItem(P.Id).HalfZ, P.At.Yaw); } Close();
		const IslandDef& D = GetIsland(static_cast<IslandId>(I));
		std::printf("\"sky_%d\": [%d,%d,%d,%g],\n\"paint_%d\": {", I, D.Sky[0], D.Sky[1], D.Sky[2], double(D.Sun), I); Sep = ""; for (const Paint& P : D.Theme) { Colour(P.Slot, P); } std::printf("},\n");
	}
	for (int S = 0; S < 7; ++S) { std::printf("\"skin_%d\": {", S); Sep = ""; for (const Paint& P : Paints()) { Paint O; if (SkinPaint(S, P.Slot, O)) { Colour(O.Slot, O); } } std::printf("},\n"); }
	Open("endings");
	for (int I = 0; I <= EndingCount; ++I)
	{
		const Scene& S = GetEnding(I);
		std::printf("%s{\"name\": %s, \"sky\": [%d,%d,%d,%g], \"seconds\": %g, \"set\": [", I ? ",\n" : "", Quote(S.Name).c_str(), S.Sky[0], S.Sky[1], S.Sky[2], double(S.Sun), double(S.Seconds)); Sep = "";
		for (const Piece& P : S.Set) { Row(P.Mesh, P.X, P.Y, P.Z, P.Yaw, P.Scale); }
		std::printf("], \"cast\": ["); Sep = "";
		for (const Actor& A : S.Cast) { std::printf("%s[\"%s\",%d,%g,%g,%g,%g,%g,%g,%g,%g,%g,%g]", Sep, A.Who, static_cast<int>(A.Does), double(A.X), double(A.Y), double(A.Z), double(A.Yaw), double(A.ToX), double(A.ToY), double(A.ToZ), double(A.From), double(A.To), double(A.Scale)); Sep = ","; }
		std::printf("], \"shots\": ["); Sep = "";
		for (const Shot& T : S.Shots) { std::printf("%s[%g", Sep, double(T.At)); for (const auto* V : {T.Eye, T.EyeTo, T.Look, T.LookTo}) { std::printf(",[%g,%g,%g]", double(V[0]), double(V[1]), double(V[2])); } std::printf(",%g]", double(T.Lens)); Sep = ","; }
		std::printf("], \"script\": ["); Sep = "";
		for (const Line& T : S.Script) { std::printf("%s[%g,\"%s\",%s]", Sep, double(T.At), T.Who, Quote(T.Text).c_str()); Sep = ","; }
		std::printf("]}");
	}
	Close();
	std::printf("\"items\": ["); Sep = ""; for (const ItemDef& D : Items()) { std::printf("%s{\"id\":\"%s\",\"name\":%s,\"shape\":%d,\"half\":[%g,%g,%g]}", Sep, D.Mesh, Quote(D.Name).c_str(), static_cast<int>(D.Body), double(D.HalfX), double(D.HalfY), double(D.HalfZ)); Sep = ",\n"; } Close();
	std::printf("\"paints\": {\n"); Sep = "";
	for (const Paint& P : Paints()) { Colour(P.Slot, P); }
	for (int I = 0; I < static_cast<int>(Hue::Count); ++I) { Colour((std::string("Hue") + HuePaint(static_cast<Hue>(I)).Slot).c_str(), HuePaint(static_cast<Hue>(I))); }
	for (int I = 0; I < 6; ++I) { std::printf(",\n\"Skin%d\": [%d,%d,%d,0.6,0,0]", I, SkinTones[I][0], SkinTones[I][1], SkinTones[I][2]); }
	std::printf("\n}\n}\n");
}
