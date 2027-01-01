#include "FFPlane.h"
#include "FFPalette.h"
#include <cmath>

namespace ff
{
const char* RoomName(Room R)
{
	static const char* const N[] = {"Cockpit", "Galley", "Cabin", "Left toilet", "Right toilet", "Emergency store", "Maintenance", "Engine room", "A room that isn't on the plans", "Corridor", "Cargo hold", "Under the cockpit", "Outside"};
	return N[static_cast<int>(R)];
}
Room RoomAt(float X, float Y, float Z)
{
	if (std::fabs(Y) > 300 || X < Plane::Tail || X > Plane::Nose + 20 || Z < Plane::CargoFloor - 20 || Z > Plane::Ceiling + 10) { return Room::Outside; }
	if (Z < -20) { return X > 1200 ? Room::Avionics : X < -1700 ? Room::Outside : Room::Cargo; }
	if (X > 1600) { return Room::Cockpit; }
	if (X > 1200) { return Room::Galley; }
	if (X > -400) { return Room::Cabin; }
	if (X > -800) { return Y < -80 ? Room::BathroomL : Y > 80 ? Room::BathroomR : Room::Corridor; }
	if (X > -1200) { return Y < -80 ? Room::Store : Y > 80 ? Room::Maintenance : Room::Corridor; }
	return X > -1700 ? Room::EngineRoom : Room::TailRoom;
}

const StationDef& GetStation(StationId Id)
{
	using S = StationId;
	static const StationDef List[] = {
		{S::PilotSeat, "pilot_seat", "Pilot's seat", "Sit down and fly", 34, 34, 55, 55, false}, {S::CopilotSeat, "pilot_seat", "Co-pilot's seat", "Sit down and look busy", 34, 34, 55, 55, false},
		{S::Console, "panel_console", "Flight controls", "Fix the controls", 20, 62, 35, 75, true}, {S::NavDesk, "nav_desk", "Navigation", "Fix the navigation", 30, 50, 55, 55, true},
		{S::GearLever, "lever", "Landing gear", "Wheels down", 12, 14, 26, 26, false}, {S::FlapLever, "lever", "Flaps", "Flaps down", 12, 14, 26, 26, false},
		{S::Radio, "radio", "Radio", "Call for help", 14, 24, 18, 18, false}, {S::RedButton, "red_button", "DO NOT PRESS", "Press it", 14, 14, 14, 14, false},
		{S::Seat, "seat_pair", "Seats", "Sit down", 34, 88, 55, 55, true}, {S::Cupboard, "cupboard", "Cupboard", "Look inside", 26, 46, 40, 40, true}, {S::Oven, "oven", "Oven", "Cook something", 30, 40, 48, 48, true},
		{S::Board, "board", "Departures", "Choose a flight", 8, 75, 50, 0, false}, {S::Mirror, "mirror", "Mirror", "Change your look", 8, 40, 75, 75, false}, {S::Shop, "shop", "Aeroplane shop", "Spend your coins", 24, 50, 70, 70, true},
		{S::EndingBook, "ending_book", "Book of endings", "See how it ends", 20, 26, 55, 55, true}, {S::MysteryButton, "mystery_button", "Unlabelled button", "Press it", 10, 14, 14, 0, false},
		{S::ToiletL, "toilet", "Toilet", "Flush", 36, 26, 45, 45, true}, {S::ToiletR, "toilet", "Toilet", "Flush", 36, 26, 45, 45, true},
		{S::FuseBox, "fuse_box", "Fuse box", "Mend the fuses", 10, 44, 56, 0, false}, {S::Pump, "pump", "Water pump", "Hold E to pump", 34, 30, 50, 50, true},
		{S::PanelL, "engine_panel", "Left engine hatch", "Mend the left engine", 14, 62, 62, 0, false}, {S::PanelR, "engine_panel", "Right engine hatch", "Mend the right engine", 14, 62, 62, 0, false},
		{S::TailPanel, "hidden_panel", "Wall", "This panel is loose", 10, 67, 115, 115, true}, {S::AvionicsPanel, "hidden_panel", "Wall", "This panel is loose", 10, 67, 115, 115, true},
		{S::Leak, "leak", "Leak", "Hold E to plug it", 20, 26, 26, 0, false},
		{S::OutEngineL, "repair_point", "Left engine", "Mend the left engine", 46, 46, 75, 75, false}, {S::OutEngineR, "repair_point", "Right engine", "Mend the right engine", 46, 46, 75, 75, false},
		{S::OutWing, "repair_point", "Wing", "Mend the wing", 46, 46, 75, 75, false}, {S::OutGear, "repair_point", "Landing gear", "Mend the landing gear", 46, 46, 75, 75, false},
		{S::OutHull, "repair_point", "Hull", "Mend the hull", 46, 46, 75, 75, false}, {S::FuelPort, "fuel_port", "Fuel tank", "Pour fuel in", 30, 36, 60, 60, true},
		{S::Tree, "gather_tree", "Wobbly tree", "Shake some planks loose", 40, 40, 110, 110, true}, {S::Scrap, "gather_scrap", "Wreckage", "Pull off some metal", 60, 50, 40, 40, true},
		{S::Vine, "gather_vine", "Vines", "Pull down some rope", 40, 40, 110, 110, true}, {S::Crate, "crate", "Crate", "Open it", 40, 40, 38, 38, true}, {S::DigSpot, "dig_spot", "Loose ground", "Hold E to dig", 60, 60, 16, 8, false},
		{S::Campfire, "campfire", "Campfire", "Warm up", 45, 45, 30, 30, false}, {S::VaultDoor, "vault_door", "Strange door", "Go in", 30, 90, 130, 130, true}, {S::VaultExit, "vault_door", "Way out", "Go back outside", 30, 90, 130, 130, true},
		{S::VaultPuzzle, "puzzle_pillar", "Ancient lock", "Try the lock", 36, 36, 62, 62, true}, {S::LabMachine, "lab_machine", "Aeroplane improver", "Switch it on", 90, 150, 120, 120, true},
		{S::Chest, "chest", "Chest", "Open it", 40, 56, 40, 40, true}, {S::HangarLever, "floor_lever", "Lever", "Hold it down", 20, 20, 60, 60, true}, {S::Totem, "totem", "Totem", "Touch it", 50, 50, 170, 170, true},
		{S::Flag, "flag_pole", "Flagpole", "Found a kingdom", 30, 30, 120, 120, true}, {S::Beacon, "beacon", "Humming plinth", "Listen", 36, 36, 60, 60, true}};
	static_assert(sizeof(List) / sizeof(List[0]) == static_cast<size_t>(StationId::Count), "one row for each station");
	return List[static_cast<size_t>(Id) % static_cast<size_t>(StationId::Count)];
}

namespace Plane
{
static Solid Span(float X0, float X1, float Y0, float Y1, float Z0, float Z1) { return {(X0 + X1) / 2, (Y0 + Y1) / 2, (Z0 + Z1) / 2, (X1 - X0) / 2, (Y1 - Y0) / 2, (Z1 - Z0) / 2}; }
/** A wall across the aeroplane with a doorway in it. */
static void Across(std::vector<Solid>& Out, float X, float Y0, float Y1, float Door0, float Door1, float Z0, float Z1, float DoorTop)
{
	Out.push_back(Span(X - 8, X + 8, Y0, Door0, Z0, Z1));
	Out.push_back(Span(X - 8, X + 8, Door1, Y1, Z0, Z1));
	Out.push_back(Span(X - 8, X + 8, Door0, Door1, DoorTop, Z1));
}
/** And one along it. */
static void Along(std::vector<Solid>& Out, float Y, float X0, float X1, float Door0, float Door1, float Z0, float Z1, float DoorTop, float Half = 8)
{
	Out.push_back(Span(X0, Door0, Y - Half, Y + Half, Z0, Z1));
	Out.push_back(Span(Door1, X1, Y - Half, Y + Half, Z0, Z1));
	Out.push_back(Span(Door0, Door1, Y - Half, Y + Half, DoorTop, Z1));
}
/** A slope whose top surface runs between two heights along X, or along Y when Yaw is 90. */
static Solid Slope(float X, float Y, float From, float Length, float Drop, float HalfWidth, float Yaw)
{
	const float Angle = std::atan2(Drop, Length), Long = std::sqrt(Drop * Drop + Length * Length), Thick = 8;
	const float R = Yaw * 3.14159265f / 180, Mid = Length / 2 - Thick * std::sin(Angle);
	return {X + std::cos(R) * Mid, Y + std::sin(R) * Mid, From - Drop / 2 - Thick * std::cos(Angle), Long / 2, HalfWidth, Thick, Yaw, -Angle * 57.29578f};
}

const std::vector<Solid>& Solids()
{
	static const std::vector<Solid> List = [] {
		std::vector<Solid> O;
		// Cabin floor, with two holes for the ramps down
		O.push_back(Span(-2000, -1690, -300, 300, -30, 0));
		O.push_back(Span(-1690, -1200, -135, 300, -30, 0));
		O.push_back(Span(-1200, 1610, -300, 300, -30, 0));
		O.push_back(Span(1610, 2000, -135, 300, -30, 0));
		O.push_back(Span(1930, 2000, -300, -135, -30, 0));
		// Both ramps run backwards, down into the hold
		O.push_back(Slope(-1200, -212, 0, 470, 330, 72, 180));
		O.push_back(Slope(1930, -212, 0, 470, 330, 72, 180));
		O.push_back(Span(-1700, 2000, -300, 300, -350, -330)); // cargo floor
		O.push_back(Span(-2000, 2000, -310, 310, 310, 330));   // roof
		// Sides. The right has the cabin door, the left has the cargo door
		Along(O, 295, -2000, 2000, 1330, 1470, -350, 310, 220, 10);
		O.push_back(Span(1330, 1470, 285, 305, -350, -2));
		Along(O, -295, -2000, 2000, 420, 780, -350, 310, -60, 10);
		O.push_back(Span(-2020, -2000, -300, 300, -30, 310)); // tail
		O.push_back(Span(2000, 2020, -300, 300, -350, 310));  // nose
		// Rooms
		Across(O, 1600, -285, 285, -75, 75, 0, 310, 230);
		Across(O, 1200, -285, 285, -130, 130, 0, 310, 250);
		Across(O, -400, -285, 285, -72, 72, 0, 310, 230);
		Across(O, -1200, -285, 285, -72, 72, 0, 310, 230);
		Across(O, -1700, -285, 285, 58, 192, 0, 310, 230);
		for (const float Side : {-1.0f, 1.0f})
		{
			Along(O, Side * 80, -800, -400, -660, -540, 0, 310, 230);
			Along(O, Side * 80, -1200, -800, -1070, -930, 0, 310, 230);
			O.push_back(Side < 0 ? Span(-808, -792, -285, -88, 0, 310) : Span(-808, -792, 88, 285, 0, 310));
		}
		O.push_back(Span(-1716, -1700, -285, 285, -330, -30)); // back of the cargo hold
		Across(O, 1200, -285, 285, 58, 202, -330, -30, -100);
		// Furniture that never moves
		O.push_back(Span(1940, 1990, -60, 285, 0, 88));   // instruments
		O.push_back(Span(1230, 1570, -285, -215, 0, 92)); // galley worktop
		O.push_back(Span(-150, -30, 140, 285, -330, -230)); // crates lashed down in the hold
		O.push_back(Span(-900, -760, -285, -150, -330, -200));
		O.push_back(Span(820, 980, 120, 285, -330, -220));
		// Wings and engines, which can be climbed on
		for (const float Side : {-1.0f, 1.0f})
		{
			O.push_back({120, Side * 700, -170, 330, 400, 18});
			O.push_back({-80, Side * 1550, -150, 210, 450, 14});
			O.push_back({360, Side * 850, -245, 150, 80, 78});
		}
		return O;
	}();
	return List;
}
const std::vector<Solid>& DoorSolids()
{
	static const std::vector<Solid> List = {Span(1330, 1470, 285, 305, 0, 220), Span(420, 780, -305, -285, -330, -60)};
	return List;
}
const std::vector<Solid>& GroundSolids()
{
	static const std::vector<Solid> List = {Slope(1400, 303, 0, 510, -Ground, 66, 90), Slope(600, -300, CargoFloor, 90, 30, 240, -90)};
	return List;
}

Spot SeatAt(int Row, int Side) { return {-240 + 160 * static_cast<float>(Row), Side ? 190.0f : -190.0f, 0, 0}; }

const std::vector<Piece>& Pieces()
{
	static const std::vector<Piece> List = [] {
		std::vector<Piece> O;
		for (int I = 0; I < 10; ++I)
		{
			const float X = -1800 + 400 * static_cast<float>(I);
			O.push_back({"hull_roof", X, 0, 0});
			O.push_back({"hull_belly", X, 0, 0});
			O.push_back({I == 8 ? "hull_side_door" : "hull_side", X, 0, 0, 0});
			O.push_back({I == 6 ? "hull_side_cargo" : "hull_side", X, 0, 0, 180});
			O.push_back({I == 0 ? "floor_short" : I == 1 ? "floor_ramp_a" : I == 9 ? "floor_ramp_b" : "floor", X, 0, 0});
			if (I > 0) { O.push_back({"cargo_floor", X, 0, 0}); }
		}
		for (const Piece& P : {Piece{"hull_nose", 2000, 0, 0}, {"hull_tail", -2000, 0, 0}, {"wing_right", 0, 300, -170}, {"wing_left", 0, -300, -170}, {"jet", 360, 850, -245}, {"jet", 360, -850, -245},
			{"ramp", -1200, -212, 0, 180}, {"ramp", 1930, -212, 0, 180}, {"bulkhead", 1600, 0, 0}, {"bulkhead_wide", 1200, 0, 0}, {"bulkhead", -400, 0, 0}, {"bulkhead", -1200, 0, 0}, {"bulkhead_tail", -1700, 0, 0},
			{"wall_bath", -600, -80, 0, 180}, {"wall_bath", -600, 80, 0}, {"wall_bath", -1000, -80, 0, 180}, {"wall_bath", -1000, 80, 0}, {"wall_plain", -800, 186, 0}, {"wall_plain", -800, -186, 0},
			{"cargo_wall", -1708, 0, -330}, {"cargo_wall_door", 1200, 0, -330}, {"instruments", 1965, 112, 0}, {"galley_top", 1400, -250, 0},
			{"cargo_stack", -90, 212, -330}, {"cargo_stack", -830, -217, -330, 90}, {"cargo_stack", 900, 202, -330}, {"cargo_net", 300, 270, -330}, {"bath_sink", -470, -262, 0, 90}, {"bath_sink", -470, 262, 0, -90},
			{"sign_exit", 1210, 0, 268}, {"sign_exit", -392, 0, 250}, {"sign_wc", -540, 0, 268}, {"ceiling_lamp", 1000, 0, 306}, {"ceiling_lamp", 500, 0, 306}, {"ceiling_lamp", 0, 0, 306}, {"ceiling_lamp", -600, 0, 306}, {"ceiling_lamp", -1000, 0, 306},
			{"ceiling_lamp", 1400, 0, 306}, {"ceiling_lamp", 1800, 40, 306}, {"ceiling_lamp", -1450, 80, 306}, {"ceiling_lamp", -600, 180, 306}, {"ceiling_lamp", -600, -180, 306}, {"cargo_lamp", -1200, 100, -32}, {"cargo_lamp", -400, 0, -32}, {"cargo_lamp", 400, 0, -32}, {"cargo_lamp", 1000, 0, -32}, {"cargo_lamp", 1500, 100, -32},
			{"lockers", 1000, 230, 232}, {"lockers", 600, 230, 232}, {"lockers", 200, 230, 232}, {"lockers", -200, 230, 232}, {"lockers", 1000, -230, 232, 180}, {"lockers", 600, -230, 232, 180}, {"lockers", 200, -230, 232, 180}, {"lockers", -200, -230, 232, 180},
			{"shrine", -1930, 0, 0}, {"poster_hell", -1188, 180, 160}, {"poster_hell", -388, -190, 160}})
		{
			O.push_back(P);
		}
		return O;
	}();
	return List;
}
const std::vector<Piece>& AirPieces()
{
	static const std::vector<Piece> List = {{"door_main", 1400, 295, 0}, {"door_cargo", 600, -295, -330}};
	return List;
}
const std::vector<Piece>& GroundPieces()
{
	static const std::vector<Piece> List = {{"stairs", 1400, 303, 0, 90}};
	return List;
}

const std::vector<Placed>& Stations()
{
	using S = StationId;
	static const std::vector<Placed> List = [] {
		std::vector<Placed> O = {
			{S::PilotSeat, PilotSeat, When::Always}, {S::CopilotSeat, {1790, 160, 0, 0}, When::Always}, {S::Console, {1925, 20, 0, 180}, When::Always}, {S::NavDesk, {1650, 235, 0, 180}, When::Always},
			{S::GearLever, {1960, 110, 88, 180}, When::Always}, {S::FlapLever, {1960, 150, 88, 180}, When::Always}, {S::Radio, {1960, 210, 88, 180}, When::Always}, {S::RedButton, {1960, 262, 88, 180}, When::Always},
			{S::Cupboard, {1290, -262, 150, 90}, When::Always}, {S::Cupboard, {1400, -262, 150, 90}, When::Always}, {S::Oven, {1540, -245, 0, 90}, When::Always},
			{S::Cupboard, {-1120, -262, 0, 90}, When::Always}, {S::Cupboard, {-1010, -262, 0, 90}, When::Always}, {S::Cupboard, {-900, -262, 0, 90}, When::Always},
			{S::Cupboard, {-870, 262, 0, -90}, When::Always}, {S::Cupboard, {600, 255, CargoFloor, -90}, When::Always}, {S::Cupboard, {-1400, 255, CargoFloor, -90}, When::Always}, {S::Cupboard, {-1960, -200, 0, 0}, When::Always},
			{S::Board, {1214, -205, 150, 0}, When::Always}, {S::Mirror, {-1186, -200, 0, 0}, When::Always}, {S::Shop, {1260, 235, 0, 180}, When::Always}, {S::EndingBook, {1180, 235, 0, 180}, When::Always},
			{S::ToiletL, {-730, -235, 0, 0}, When::Always}, {S::ToiletR, {-730, 235, 0, 0}, When::Always},
			{S::FuseBox, {-1000, 276, 140, -90}, When::Always}, {S::Pump, {-1130, 235, 0, 0}, When::Always}, {S::PanelL, {-1540, 276, 130, -90}, When::Air}, {S::PanelR, {-1330, 276, 130, -90}, When::Air},
			{S::TailPanel, {-1700, 125, 0, 0}, When::Always}, {S::AvionicsPanel, {1200, 130, CargoFloor, 180}, When::Always},
			{S::MysteryButton, {-1690, -60, 140, 0}, When::Always}, {S::MysteryButton, {1700, 282, 150, -90}, When::Always}, {S::MysteryButton, {1700, 0, CargoFloor + 130, 180}, When::Always},
			{S::OutEngineL, {610, -850, Ground, 0}, When::Ground}, {S::OutEngineR, {610, 850, Ground, 0}, When::Ground}, {S::OutWing, {-420, 1350, Ground, 180}, When::Ground}, {S::OutGear, {1700, -420, Ground, -90}, When::Ground},
			{S::OutHull, {-1200, -420, Ground, -90}, When::Ground}, {S::FuelPort, {-700, 400, Ground, 90}, When::Ground}};
		for (int Row = 0; Row < SeatRows; ++Row) { for (int Side = 0; Side < 2; ++Side) { O.push_back({S::Seat, SeatAt(Row, Side), When::Always}); } }
		return O;
	}();
	return List;
}

const std::vector<Spot>& Corners()
{
	static const std::vector<Spot> List = {
		{-600, -200, 0, 0}, {-600, 200, 0, 0}, {-1000, -180, 0, 0}, {-1600, 200, 0, 0}, {-1850, 100, 0, 0}, {-1300, 200, CargoFloor, 0}, {-400, -200, CargoFloor, 0}, {200, 200, CargoFloor, 0}, {1100, -200, CargoFloor, 0}, {1800, 150, CargoFloor, 0},
		{1320, 180, 0, 0}, {700, 0, 0, 0}, {-1600, -100, CargoFloor, 0}};
	return List;
}
const std::vector<Spot>& Leaks()
{
	static const std::vector<Spot> List = {{-1000, -283, -240, 90}, {-300, 283, -200, -90}, {700, 283, -250, -90}, {-1500, 283, -220, -90}, {0, -283, -230, 90}, {1050, -283, -210, 90}};
	return List;
}
}

bool SkinPaint(int Skin, const char* Slot, Paint& Out)
{
	static const std::vector<std::vector<Paint>> Skins = {
		{},
		{{"Body", 250, 206, 60, .4f, 0, 0}, {"Stripe", 43, 45, 66, .5f, 0, 0}, {"Trim", 250, 250, 246, .5f, 0, 0}, {"SeatA", 43, 45, 66, .8f, 0, 0}, {"SeatB", 250, 206, 60, .8f, 0, 0}, {"Carpet", 110, 110, 120, .9f, 0, 0}},
		{{"Body", 112, 196, 226, .35f, 0, 0}, {"Stripe", 250, 250, 246, .4f, 0, 0}, {"Trim", 30, 90, 160, .4f, 0, 0}, {"SeatA", 30, 90, 160, .8f, 0, 0}, {"SeatB", 246, 220, 160, .8f, 0, 0}, {"Carpet", 40, 70, 110, .9f, 0, 0}},
		{{"Body", 46, 46, 78, .3f, .2f, 0}, {"Stripe", 170, 110, 240, .4f, 0, .6f}, {"Trim", 120, 240, 220, .4f, 0, .6f}, {"SeatA", 90, 60, 150, .8f, 0, 0}, {"SeatB", 60, 150, 160, .8f, 0, 0}, {"Carpet", 36, 34, 60, .9f, 0, 0}, {"Inner", 196, 190, 220, .7f, 0, 0}},
		{{"Body", 252, 248, 236, .7f, 0, 0}, {"Stripe", 250, 150, 40, .5f, 0, 0}, {"Trim", 226, 60, 50, .5f, 0, 0}, {"SeatA", 250, 204, 60, .8f, 0, 0}, {"SeatB", 226, 60, 50, .8f, 0, 0}, {"Carpet", 214, 180, 110, .95f, 0, 0}},
		{{"Body", 255, 206, 80, .18f, .9f, 0}, {"Stripe", 255, 236, 170, .2f, .9f, 0}, {"Trim", 250, 250, 246, .3f, 0, 0}, {"SeatA", 130, 20, 40, .7f, 0, 0}, {"SeatB", 255, 206, 80, .3f, .7f, 0}, {"Carpet", 130, 20, 40, .9f, 0, 0}},
		{{"Body", 120, 130, 120, .25f, .6f, 0}, {"Stripe", 120, 255, 120, .4f, 0, 2}, {"Trim", 190, 100, 255, .4f, 0, 1.5f}, {"SeatA", 60, 130, 80, .8f, 0, 0}, {"SeatB", 120, 70, 160, .8f, 0, 0}, {"Carpet", 40, 60, 50, .9f, 0, 0}, {"Inner", 210, 226, 210, .6f, 0, 0}}};
	if (Skin <= 0 || Skin >= static_cast<int>(Skins.size())) { return false; }
	for (const Paint& P : Skins[static_cast<size_t>(Skin)]) { if (std::strcmp(P.Slot, Slot) == 0) { Out = P; return true; } }
	return false;
}
}
