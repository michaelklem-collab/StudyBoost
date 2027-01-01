// Everything that can go wrong, in the air and on the ground.
#pragma once
#include "FFTypes.h"

namespace ff
{
enum class EventId : uint8_t
{
	ZeroGravity, Chickens, Alien, Turbulence, MissingPilot, Flood, Attendant, EngineFailure, LightsOut, Weather, Baggage, Gremlin, Panic, Cockpit, Noise, EmergencyLanding,
	Count, None = 255
};
struct EventDef { EventId Id; const char* Name; const char* Tannoy; const char* Todo; float Seconds; };
const EventDef& GetEvent(EventId Id);

enum class TroubleId : uint8_t { Crab, Temple, Volcano, Laboratory, Trader, Animals, Treasure, Nightmare, Count, None = 255 };
struct TroubleDef { TroubleId Id; const char* Name; const char* Shout; const char* Todo; float Seconds; /* 0 lasts until it's dealt with */ };
const TroubleDef& GetTrouble(TroubleId Id);

/** Things people say. Each call gives one at random. */
enum class Chat : uint8_t { Passenger, Panic, Attendant, Alien, AlienWants, Captain, CaptainHat, Trader, Hermit, Scientist, Guest, Creature, Gremlin, Hurt, Flung, Tannoy, Mishap, Journal, Map, Found, Cactus, Count };
const std::vector<const char*>& Lines(Chat Kind);
inline const char* Say(Chat Kind, int Pick) { const auto& L = Lines(Kind); return L[static_cast<size_t>(Pick < 0 ? -Pick : Pick) % L.size()]; }
}
