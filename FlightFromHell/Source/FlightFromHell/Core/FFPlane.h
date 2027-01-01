// The aeroplane: one fixed place that never moves. In the air the sky goes past it. On an island, the island is built
// around it. +X is the nose, +Y is right, the cabin floor is Z 0, and the ground is Ground.
#pragma once
#include "FFItems.h"
#include "FFTypes.h"

namespace ff
{
enum class Room : uint8_t { Cockpit, Galley, Cabin, BathroomL, BathroomR, Store, Maintenance, EngineRoom, TailRoom, Corridor, Cargo, Avionics, Outside, Count };
const char* RoomName(Room R);
Room RoomAt(float X, float Y, float Z);
inline bool IsAboard(float X, float Y, float Z) { return RoomAt(X, Y, Z) != Room::Outside; }

/** Everything that can be used with E. Numbers are replicated, so the order matters only within one version. */
enum class StationId : uint8_t
{
	// Cockpit
	PilotSeat, CopilotSeat, Console, NavDesk, GearLever, FlapLever, Radio, RedButton,
	// Cabin and galley
	Seat, Cupboard, Oven, Board, Mirror, Shop, EndingBook, MysteryButton,
	// Behind the scenes
	ToiletL, ToiletR, FuseBox, Pump, PanelL, PanelR, TailPanel, AvionicsPanel, Leak,
	// Outside, on the ground
	OutEngineL, OutEngineR, OutWing, OutGear, OutHull, FuelPort,
	// Islands
	Tree, Scrap, Vine, Crate, DigSpot, Campfire, VaultDoor, VaultExit, VaultPuzzle, LabMachine, Chest, HangarLever, Totem, Flag, Beacon,
	Count
};
struct StationDef
{
	StationId Id;
	const char* Mesh;
	const char* Name;
	const char* Prompt;
	float HalfX, HalfY, HalfZ; // what can be looked at and leant on
	float Up;                  // middle of that box above the spot
	bool bSolid;
};
const StationDef& GetStation(StationId Id);

enum class When : uint8_t { Always, Air, Ground };
struct Placed { StationId Id; Spot At; When Shown; };

namespace Plane
{
constexpr float Ground = -345, CargoFloor = -330, Ceiling = 310, HalfWide = 285;
constexpr float Tail = -2000, Nose = 2000;
constexpr float SeaLevel = -430;
constexpr int SeatRows = 9;
constexpr Spot PilotSeat = {1790, 0, 0, 0};
constexpr Spot MainDoor = {1400, 295, 0, 90}, CargoDoor = {600, -295, CargoFloor, -90};
Spot SeatAt(int Row, int Side); // Side 0 or 1
constexpr Spot Starts[MostPlayers] = {{1000, 0, 0, 180}, {840, 0, 0, 180}, {680, 0, 0, 180}, {520, 0, 0, 180}, {360, 0, 0, 180}, {200, 0, 0, 180}};

const std::vector<Solid>& Solids();       // always there
const std::vector<Solid>& DoorSolids();   // in the air only
const std::vector<Solid>& GroundSolids(); // stairs, on the ground only
const std::vector<Piece>& Pieces();
const std::vector<Piece>& AirPieces();
const std::vector<Piece>& GroundPieces();
const std::vector<Placed>& Stations();
/** Hidden doors. Solid until somebody finds them. */
constexpr Solid TailPanel = {-1700, 125, 115, 10, 67, 115}, AvionicsPanel = {1200, 130, -215, 10, 72, 115};
/** Places a thing can be put down, for luggage, hiding pilots and mysterious noises. */
const std::vector<Spot>& Corners();
const std::vector<Spot>& Leaks();
}

/** A skin is a set of paints for the same shapes. */
struct Paint;
bool SkinPaint(int Skin, const char* Slot, Paint& Out);
}
