// Carrying physics. Each holder pulls the object towards a point in front of them with limited strength, so a heavy
// object drags along the floor for one person and lifts for two. Nothing special-cases "two-person" objects.
#pragma once
#include <algorithm>
#include <cmath>

namespace ff
{
struct Vec3
{
	float X = 0, Y = 0, Z = 0;
	Vec3 operator+(const Vec3& O) const { return {X + O.X, Y + O.Y, Z + O.Z}; }
	Vec3 operator-(const Vec3& O) const { return {X - O.X, Y - O.Y, Z - O.Z}; }
	Vec3 operator*(float S) const { return {X * S, Y * S, Z * S}; }
	float Size() const { return std::sqrt(X * X + Y * Y + Z * Z); }
};

namespace Grab
{
constexpr float Gravity = 980.0f;
/** One person can just hold this much in the air. */
constexpr float LiftKg = 26.0f;
constexpr float Strength = LiftKg * Gravity * 1.25f; // kg cm/s2, with some spare to move it about
constexpr float MaxCarrySpeed = 750.0f;
constexpr float SnapDistance = 260.0f; // let go when it's stuck this far away

/**
 * Velocity change for one holder this step. Works on velocity, not on a stiff spring, so it can't blow up at low frame
 * rates. Weight is shared: with N holders each asks for 1/N of the change.
 */
inline Vec3 Pull(const Vec3& At, const Vec3& Goal, const Vec3& Velocity, float MassKg, int Holders, float Dt, float Weight = Gravity)
{
	if (Dt <= 0 || MassKg <= 0) { return {}; }
	const float Share = 1.0f / static_cast<float>(std::max(1, Holders));
	Vec3 Wanted = (Goal - At) * 12.0f;
	const float Speed = Wanted.Size();
	if (Speed > MaxCarrySpeed) { Wanted = Wanted * (MaxCarrySpeed / Speed); }
	Vec3 Change = (Wanted - Velocity) * (std::min(1.0f, 18.0f * Dt) * Share);
	Change.Z += Weight * Dt * Share; // hold its weight
	const float Limit = Strength / MassKg * Dt;
	const float Asked = Change.Size();
	return Asked > Limit ? Change * (Limit / Asked) : Change;
}

/** Walking speed while holding part of a load. */
inline float WalkScale(float MassKg, int Holders)
{
	const float Load = MassKg / static_cast<float>(std::max(1, Holders)) / LiftKg;
	return std::max(.4f, 1.0f - .5f * std::min(1.2f, Load));
}
}
}
