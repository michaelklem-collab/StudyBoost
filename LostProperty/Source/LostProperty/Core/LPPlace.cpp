#include "LPPlace.h"
#include <algorithm>
#include <cmath>

namespace lp
{
const std::vector<PlaceDef>& Places()
{
	static const std::vector<PlaceDef> List = {
		{PlaceId::Central, "Central Station", "Solid floor. Ordinary gravity. Enjoy it.", "Welcome back to Central. The floor has stopped moving.", 0, 1, false, 0},
		{PlaceId::NightExpress, "The Night Express", "Lost property, on a moving train. Everything slides on the bends. So do you.", "You are now aboard the Night Express. Please hold on to something, preferably yours.", 0, 1, true, 20},
		{PlaceId::Moon, "Moonbase Halt", "A third of the gravity. Three times the throwing distance.", "Welcome to Moonbase Halt. What goes up is no longer our responsibility.", 1, .3f, false, 30},
	};
	return List;
}

const PlaceDef& GetPlace(int Id) { return Places()[Id > 0 && Id < static_cast<int>(Places().size()) ? static_cast<size_t>(Id) : 0]; }
bool PlaceIsOpen(int Id, int Day) { return Id >= 0 && Id < static_cast<int>(PlaceId::Count) && Day - 1 >= GetPlace(Id).Shifts; }

const std::vector<Piece>& PiecesAt(PlaceId Id)
{
	// The other places are Central with its outside walls changed.
	const auto Rebuilt = [](const std::string& Wall) {
		std::vector<Piece> Out;
		for (const Piece& P : Station::Pieces())
		{
			const std::string Mesh = P.Mesh;
			if (Mesh == "platform" || Mesh == "plant") { continue; }
			Out.push_back(P);
			if (Mesh == "wall_arch") { Out.back().Mesh = Wall == "train" ? "wall_train" : "wall_moon"; }
		}
		return Out;
	};
	static const std::vector<Piece> Train = Rebuilt("train"), Moon = Rebuilt("moon");
	return Id == PlaceId::NightExpress ? Train : Id == PlaceId::Moon ? Moon : Station::Pieces();
}

const std::vector<Outside>& ViewFrom(PlaceId Id)
{
	static const std::vector<Outside> None;
	static const std::vector<Outside> Country = [] {
		std::vector<Outside> Out = {{"night_ground", 0, 0, -100, 0, 1, false}, {"sky_stars", 0, 0, 0, 0, 1, false}, {"big_moon", 2600, 8200, 2300, -100, 1, false}};
		static const char* const Kinds[] = {"pine", "pine", "pole", "pine", "cottage", "pine"};
		for (int I = 0; I < 36; ++I)
		{
			const float Side = I % 2 ? 1.0f : -1.0f;
			const int K = I / 2;
			const char* Mesh = Kinds[K % 6];
			const float Far = Kinds[K % 6] == Kinds[2] ? 1250.0f : 1700.0f + static_cast<float>(K * 617 % 1900);
			Out.push_back({Mesh, -ViewLength / 2 + static_cast<float>(K) * ViewLength / 18, Side * Far, -100, static_cast<float>(K * 77 % 360), .9f + static_cast<float>(K * 31 % 60) / 100, true});
		}
		return Out;
	}();
	static const std::vector<Outside> Lunar = {
		{"moon_ground", 0, 0, -40, 0, 1, false}, {"sky_stars", 0, 0, 0, 0, 1, false}, {"earth", -4600, 5800, 1350, -52, 1.4f, false},
		{"rover", -620, 1250, -36, 200, 1, false}, {"lander", 700, 1750, -36, -100, 1, false}, {"moon_flag", 130, 1150, -36, -90, 1, false},
		{"lander", -900, -1900, -36, 80, 1.2f, false}, {"rover", 500, -1400, -36, 40, 1, false},
	};
	return Id == PlaceId::NightExpress ? Country : Id == PlaceId::Moon ? Lunar : None;
}

bool PlacePaint(PlaceId Id, const std::string& Slot, Paint& Out)
{
	static const std::vector<Paint> Train = {
		{"Wall", 132, 46, 54, .7f, 0, 0}, {"Teal", 52, 62, 112, .6f, 0, 0}, {"TealDark", 32, 38, 78, .6f, 0, 0}, {"Terracotta", 232, 163, 52, .35f, .6f, 0},
		{"FloorA", 158, 98, 60, .55f, 0, 0}, {"FloorB", 130, 76, 46, .55f, 0, 0}, {"Ice", 40, 46, 84, .2f, 0, 0}};
	static const std::vector<Paint> Moon = {
		{"Wall", 224, 231, 240, .5f, 0, 0}, {"Teal", 142, 160, 188, .45f, 0, 0}, {"TealDark", 84, 98, 128, .45f, 0, 0}, {"Terracotta", 246, 138, 40, .5f, 0, 0},
		{"FloorA", 236, 240, 246, .4f, 0, 0}, {"FloorB", 186, 198, 218, .4f, 0, 0}, {"Ice", 24, 26, 52, .15f, 0, 0}};
	if (Id == PlaceId::Central) { return false; }
	for (const Paint& P : Id == PlaceId::NightExpress ? Train : Moon)
	{
		if (Slot == P.Slot) { Out = P; return true; }
	}
	return false;
}

float Lean(double Seconds)
{
	// Straight, a bend one way, straight, a bend the other way.
	constexpr double Lap = 28, Bend = 7;
	const double T = Seconds - Lap * std::floor(Seconds / Lap);
	const auto Bump = [](double U) { return U <= 0 || U >= 1 ? 0.0 : std::sin(U * 3.14159265358979) * std::sin(U * 3.14159265358979); };
	return static_cast<float>(Bump((T - 7) / Bend) - Bump((T - 21) / Bend));
}

namespace Cannon
{
static float Rad(float Degrees) { return Degrees * 3.14159265f / 180; }
float YawAt(double Seconds) { return MaxYaw * static_cast<float>(std::sin(Seconds * 1.15)); }
// The cannon faces the counter, which is towards -Y, and positive yaw swings it west.
Vec3 Muzzle(float Yaw)
{
	const float Flat = Barrel * std::cos(Rad(Pitch));
	return {At.X - std::sin(Rad(Yaw)) * Flat, At.Y - PivotAhead - std::cos(Rad(Yaw)) * Flat, At.Z + PivotUp + Barrel * std::sin(Rad(Pitch))};
}
Vec3 Shot(float Yaw, float Gravity)
{
	const Vec3 From = Muzzle(Yaw);
	const float Far = (From.Y - (Station::QueueY + 25)) / std::cos(Rad(Yaw)); // along the floor, to the customers' side of the counter
	const float Drop = From.Z - 138, C = std::cos(Rad(Pitch)), T = std::tan(Rad(Pitch));
	const float Speed = std::sqrt(std::max(1.0f, Gravity) * Far * Far / (2 * C * C * (Far * T + Drop)));
	return {-std::sin(Rad(Yaw)) * C * Speed, -std::cos(Rad(Yaw)) * C * Speed, std::sin(Rad(Pitch)) * Speed};
}
}
}
