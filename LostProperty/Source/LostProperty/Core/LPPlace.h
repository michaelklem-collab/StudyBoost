// Where the department is working today. Every place shares one floor plan, so the counter, belt and shelves are always
// where staff expect them. What changes is the walls, the view, and what the place does to loose objects.
#pragma once
#include "LPGrab.h"
#include "LPLayout.h"
#include "LPPalette.h"

namespace lp
{
enum class PlaceId : uint8_t { Central, NightExpress, Moon, Count };
struct PlaceDef
{
	PlaceId Id;
	const char* Name;
	const char* Blurb;
	const char* Welcome; // over the tannoy
	int Shifts;          // finished shifts before it opens
	float Gravity;       // 1 is ordinary
	bool bSways;
	int Danger;          // extra pay for a shift there
};
const std::vector<PlaceDef>& Places();
/** Anything that isn't a place is Central. */
const PlaceDef& GetPlace(int Id);
bool PlaceIsOpen(int Id, int Day);

/** Walls, floor and furniture. What is outside is separate, because some of it moves. */
const std::vector<Piece>& PiecesAt(PlaceId Id);
struct Outside { const char* Mesh; float X, Y, Z, Yaw, Size; bool bPasses; };
const std::vector<Outside>& ViewFrom(PlaceId Id);
/** Scenery that passes comes round again after this far. */
constexpr float ViewLength = 9600;

/** The same shapes, in different colours. False when a place leaves a colour alone. */
bool PlacePaint(PlaceId Id, const std::string& Slot, Paint& Out);

/** How hard the train is leaning at a moment: -1 west, 0 straight, 1 east. Worked out from the clock, so everybody agrees. */
float Lean(double Seconds);
constexpr float LeanPush = 760; // cm/s2 on loose objects at the sharpest point

namespace Cannon
{
constexpr Spot At = {0, 165, 0, -90};
constexpr float TrayTop = 55, PivotAhead = 30, PivotUp = 84, Barrel = 86, Pitch = 24, MaxYaw = 40;
constexpr float Fuse = .9f;
/** The barrel looks from side to side by itself. Firing at the right moment is the skill. Degrees, positive is west. */
float YawAt(double Seconds);
Vec3 Muzzle(float Yaw);
/** Lands in front of the counter windows, whatever gravity is doing. */
Vec3 Shot(float Yaw, float Gravity);
}
}
