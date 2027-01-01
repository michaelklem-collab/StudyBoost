// Prints the layout and item list as JSON for the art tools.
#include "LPCatalog.h"
#include "LPLayout.h"
#include "LPPalette.h"
#include "LPPlace.h"
#include <cstdio>
int main()
{
	std::printf("{\n\"pieces\": [\n");
	const char* Sep = "";
	const auto Row = [&Sep](const char* Mesh, float X, float Y, float Z, float Yaw) { std::printf("%s [\"%s\", %g, %g, %g, %g]", Sep, Mesh, double(X), double(Y), double(Z), double(Yaw)); Sep = ",\n"; };
	for (const lp::Piece& P : lp::Station::Pieces()) { Row(P.Mesh, P.X, P.Y, P.Z, P.Yaw); }
	const auto Put = [&Row](const char* Mesh, const lp::Spot& S) { Row(Mesh, S.X, S.Y, S.Z, S.Yaw); };
	for (const lp::Spot& S : lp::Station::Shelves) { Put("shelf", S); for (const float Z : lp::Station::ShelfPlankZ) { Row("shelf_plank", S.X, S.Y, Z, S.Yaw); } }
	Put("scale", lp::Station::Scale); Put("breaker", lp::Station::Breaker); Put("cupboard", lp::Station::Cupboard);
	Put("bell", lp::Station::Bell); Put("trolley", lp::Station::Trolley); Put("scanner_arch", lp::Station::Arch);
	for (const lp::PlaceDef& Where : lp::Places())
	{
		std::printf("\n],\n\"pieces_%d\": [\n", int(Where.Id)); Sep = "";
		for (const lp::Piece& P : lp::PiecesAt(Where.Id)) { Row(P.Mesh, P.X, P.Y, P.Z, P.Yaw); }
		std::printf("\n],\n\"view_%d\": [\n", int(Where.Id)); Sep = "";
		for (const lp::Outside& P : lp::ViewFrom(Where.Id)) { std::printf("%s [\"%s\", %g, %g, %g, %g, %g]", Sep, P.Mesh, double(P.X), double(P.Y), double(P.Z), double(P.Yaw), double(P.Size)); Sep = ",\n"; }
		std::printf("\n],\n\"paint_%d\": {", int(Where.Id)); Sep = "";
		for (const lp::Paint& Plain : lp::Paints()) { lp::Paint P; if (lp::PlacePaint(Where.Id, Plain.Slot, P)) { std::printf("%s\"%s\": [%d, %d, %d, %g, %g, %g]", Sep, P.Slot, P.R, P.G, P.B, double(P.Rough), double(P.Metal), double(P.Glow)); Sep = ", "; } }
		std::printf("},\n\"end_%d\": [", int(Where.Id)); Sep = "";
	}
	std::printf("\n],\n\"solids\": [\n"); Sep = "";
	for (const lp::Solid& S : lp::Station::Solids()) { std::printf("%s [%g, %g, %g, %g, %g, %g]", Sep, double(S.X), double(S.Y), double(S.Z), double(S.HalfX), double(S.HalfY), double(S.HalfZ)); Sep = ",\n"; }
	std::printf("\n],\n\"items\": [\n"); Sep = "";
	for (const lp::ItemDef& D : lp::Items()) { std::printf("%s {\"id\": \"%s\", \"name\": \"%s\", \"shape\": %d, \"half\": [%g, %g, %g]}", Sep, D.Id, D.Name, int(D.Body), double(D.HalfX), double(D.HalfY), double(D.HalfZ)); Sep = ",\n"; }
	std::printf("\n],\n\"paints\": {\n"); Sep = "";
	const auto Colour = [&Sep](const lp::Paint& P, const char* Before) { std::printf("%s \"%s%s\": [%d, %d, %d, %g, %g, %g]", Sep, Before, P.Slot, P.R, P.G, P.B, double(P.Rough), double(P.Metal), double(P.Glow)); Sep = ",\n"; };
	for (const lp::Paint& P : lp::Paints()) { Colour(P, ""); }
	for (int I = 0; I < int(lp::Colour::Count); ++I) { Colour(lp::HuePaint(static_cast<lp::Colour>(I)), "Hue"); }
	for (int I = 0; I < 6; ++I) { std::printf(",\n \"Skin%d\": [%d, %d, %d, 0.6, 0, 0]", I, lp::SkinTones[I][0], lp::SkinTones[I][1], lp::SkinTones[I][2]); }
	std::printf("\n}\n}\n");
}
