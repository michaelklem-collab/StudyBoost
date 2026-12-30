// The station, as data. The game builds the room from this and Tools/blender/preview.py renders it, so what you see in
// Docs/images is where things really are. Centimetres, Unreal axes (X east, Y north, Z up, yaw clockwise from above).
#pragma once
#include <string>
#include <vector>

namespace lp
{
struct Piece { const char* Mesh; float X, Y, Z, Yaw; };             // scenery with no logic
struct Solid { float X, Y, Z, HalfX, HalfY, HalfZ; };               // invisible collision
struct Spot { float X, Y, Z, Yaw; };

namespace Station
{
constexpr float HalfLength = 800, North = 550, South = -800, CounterY = -300, Ceiling = 420;
constexpr float CounterTop = 100;
constexpr float StaffScale = 1.4f, CustomerScale = 1.55f; // models are built small and chunky, then sized to the furniture
constexpr float WindowX[3] = {-300, 0, 300};
constexpr float BeltY = 300, BeltTop = 85, BeltFrom = -790, BeltTo = 250, BeltHalfWidth = 52;
constexpr Spot Shelves[4] = {{745, 410, 0, 180}, {745, 170, 0, 180}, {745, -70, 0, 180}, {-745, -60, 0, 0}};
constexpr float ShelfHalfWidth = 105, ShelfHalfDepth = 36, ShelfPlankZ[3] = {42, 117, 192};
constexpr Spot Scale = {-430, 70, 0, 0};
constexpr Spot Breaker = {-790, 130, 130, 0};
constexpr Spot Cupboard = {590, 500, 0, -90};
constexpr Spot Bell = {560, -300, 100, 90};
constexpr Spot Board = {400, 538, 150, -90};
constexpr Spot Trolley = {430, 80, 40, 0};
constexpr Spot Arch = {-150, 300, 0, 0};
constexpr Spot DoorIn = {-720, -575, 0, 0}, DoorOut = {720, -575, 0, 0};
constexpr float QueueY = -420;
constexpr Spot Starts[4] = {{-120, 120, 0, -90}, {120, 120, 0, -90}, {-240, 40, 0, -90}, {240, 40, 0, -90}};
constexpr float TrackY = 800;
constexpr float KillZ = -300;
/** Anything resting lower than this inside the office counts as clutter. */
constexpr float FloorHeight = 38;

const std::vector<Piece>& Pieces();
const std::vector<Solid>& Solids();
}
}
