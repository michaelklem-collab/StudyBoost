#include "FFFlight.h"
#include <algorithm>
#include <cmath>

namespace ff
{
namespace
{
constexpr float Deg = 3.14159265f / 180;
float Clamp(float V, float A, float B) { return std::max(A, std::min(V, B)); }
float Wrap(float A) { while (A > 180) { A -= 360; } while (A < -180) { A += 360; } return A; }
float Ease(float From, float To, float Rate, float Dt) { return From + (To - From) * (1 - std::exp(-Rate * Dt)); }
}

float Flight::Thrust() const
{
	if (Fuel <= 0) { return 0; }
	const float L = Clamp(Health[0] / 60, 0, 1), R = Clamp(Health[1] / 60, 0, 1);
	return std::min(1.0f, (L + R) / 2 * (Help.bEngines ? 1.4f : 1));
}
float Flight::Average() const
{
	float Sum = 0;
	for (const float H : Health) { Sum += H; }
	return Sum / Systems;
}
void Flight::Hurt(SystemId S, float Amount) { float& H = Health[static_cast<int>(S)]; H = Clamp(H - Amount, 0, 100); }
void Flight::Mend(SystemId S, float To) { float& H = Health[static_cast<int>(S)]; H = Clamp(std::max(H, To), 0, 100); }

void Flight::BeginLanding(float InOffset)
{
	bLanding = true;
	bDown = bGear = bFlaps = false;
	Offset = InOffset;
	Altitude = ApproachHeight;
	Left = ApproachTime;
	Pitch = Bank = 0;
}

void Flight::Step(float Dt, bool bHands, float Roll, float PitchInput, float Skill)
{
	if (bDown) { return; }
	Clock += static_cast<double>(Dt);
	const float T = static_cast<float>(Clock);
	const float Controls = Clamp(Health[static_cast<int>(SystemId::Controls)] / 50, .3f, 1);
	if (Health[static_cast<int>(SystemId::Controls)] < 25) { Roll = -Roll; PitchInput = -PitchInput; } // left is right

	// The sky pushes back
	const float Shove = 2.2f + Rough * 20;
	Bank += (std::sin(T * .83f) + std::sin(T * 1.9f + 1)) * Shove * .5f * Dt + Pull * Dt;
	Pitch += (std::sin(T * .61f + 2) + std::sin(T * 1.3f)) * Shove * .22f * Dt;

	if (bHands)
	{
		const float Grip = Controls * Skill * (Help.bCockpit ? 1.35f : 1);
		Bank += Clamp(Roll, -1, 1) * 62 * Grip * Dt;
		Pitch += Clamp(PitchInput, -1, 1) * 30 * Grip * Dt;
		if (std::fabs(Roll) < .1f && std::fabs(Bank) < 100) { Bank = Ease(Bank, 0, .35f, Dt); }
	}
	else if (bAutopilot)
	{
		Bank = Ease(Bank, Clamp(-Course * .5f, -14, 14), .45f * Controls, Dt);
		Pitch = Ease(Pitch, Altitude < 8500 && !bLanding ? 5.0f : 0.0f, .5f * Controls, Dt);
	}
	else
	{
		Bank = Ease(Bank, 0, .05f, Dt);
		Pitch = Ease(Pitch, -11, .12f, Dt); // nobody is flying the aeroplane
	}
	if (std::fabs(Bank) > 170 && bHands && std::fabs(Roll) > .5f && Controls > .6f) { bRolled = true; } // on purpose
	Bank = Wrap(Bank);
	Pitch = Clamp(Pitch, -28, 28);
	if (std::fabs(PitchInput) < .1f || !bHands) { Pitch = Ease(Pitch, 0, .18f, Dt); }

	const float Wings = Clamp(Health[static_cast<int>(SystemId::Wings)] / 60, 0, 1), Push = Thrust();
	if (bLanding)
	{
		Left -= Dt;
		const float Sink = std::max(9.0f, ApproachHeight / ApproachTime - Pitch * 2.2f + (1 - Wings) * 5 + (bFlaps ? -3.0f : 2.0f) + Water * 8);
		Climb = -Sink;
		Altitude -= Sink * Dt;
		Offset += std::sin(Bank * Deg) * 75 * Dt;
		if (Altitude <= 0)
		{
			Altitude = 0;
			bDown = true;
			float S = 100 - std::max(0.0f, std::fabs(Offset) - 12) * .9f - std::max(0.0f, std::fabs(Bank) - 4) * 1.5f - std::max(0.0f, Sink - 25) * 1.5f - std::max(0.0f, -Left - 3) * 3;
			if (!bGear || IsBroken(SystemId::Gear)) { S -= 34; }
			if (!bFlaps) { S -= 12; }
			Score = static_cast<int>(Clamp(S, 0, 100));
		}
		return;
	}

	float Turn = std::sin(Bank * Deg) * 9 * Dt;
	if (!bHands && bAutopilot && Health[static_cast<int>(SystemId::Navigation)] >= 30) { Course = Ease(Course, 0, Help.bNav ? .16f : .09f, Dt); }
	if (Health[static_cast<int>(SystemId::Navigation)] < 30) { Turn += 1.1f * Dt; } // drifts right, and doesn't say so
	Turned = Turn * Turned < 0 && std::fabs(Turn) > .02f * Dt ? Turned * .98f : Turned;
	Turned += Turn;
	Course = Wrap(Course + Turn);

	Climb = (Push - .75f) * 170 + Pitch * 3.2f * (.35f + .65f * Push) - (1 - Wings) * 30 - std::max(0.0f, std::fabs(Bank) - 32) * .9f - Water * 30;
	if (Help.bWings && Climb < 0) { Climb *= .7f; }
	if (Altitude > 9000 && Climb > 0) { Climb *= Clamp((11000 - Altitude) / 2000, 0, 1); }
	Altitude = std::max(0.0f, Altitude + Climb * Dt);
	Progress += Dt * (.35f + .65f * Push) * std::max(0.0f, std::cos(Course * Deg)) * (Altitude > 0 ? 1.0f : 0.0f);
	Fuel = std::max(0.0f, Fuel - Dt * (Help.bTank ? .1f : .15f) * (.3f + .7f * Push));
	for (float& H : Health) { H = std::max(0.0f, H - .012f * Dt * (1 + Rough * 3)); }
}
}
