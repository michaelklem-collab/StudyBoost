// How the aeroplane flies, or doesn't. Numbers are metres, degrees and seconds, chosen for comedy.
#pragma once
#include "FFTypes.h"

namespace ff
{
struct FlightHelp { bool bEngines = false, bWings = false, bNav = false, bTank = false, bCockpit = false; };

class Flight
{
public:
	float Altitude = 9000, Bank = 0, Pitch = 0, Course = 0; // Course is degrees away from where you're going
	float Fuel = 100, Progress = 0, Climb = 0;
	float Health[Systems] = {100, 100, 100, 100, 100, 100, 100, 100};
	float Water = 0;      // 0 to 1, in the hold
	float Rough = 0;      // 0 to 1, how bumpy it is
	float Pull = 0;       // degrees a second of unwanted roll
	bool bAutopilot = true;
	FlightHelp Help;
	bool bRolled = false; // somebody did a barrel roll
	float Turned = 0;     // degrees turned one way, for going round in circles
	/** Unpiloted when bHands is false. Skill is 1, or more for the pilot role. */
	void Step(float Dt, bool bHands, float Roll, float PitchInput, float Skill);
	float Thrust() const;
	float Average() const;
	void Hurt(SystemId S, float Amount);
	void Mend(SystemId S, float To);
	bool IsBroken(SystemId S) const { return Health[static_cast<int>(S)] < 30; }

	// The last minute of a landing
	bool bLanding = false, bDown = false, bGear = false, bFlaps = false;
	float Offset = 0, Left = 0; // metres from the middle of the runway, seconds to the end of it
	int Score = 0;
	void BeginLanding(float InOffset);
	static constexpr float ApproachHeight = 1100, ApproachTime = 48;

private:
	double Clock = 0;
};
}
