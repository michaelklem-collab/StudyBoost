#pragma once
#include "LPTypes.h"

namespace lp
{
/** Objects. To add one: add a row in LPCatalog.cpp, a mesh called SM_<Id>, and (only if it misbehaves) a Behaviour. */
const std::vector<ItemDef>& Items();
int FindItem(const std::string& Id); // -1 when missing
/** Declared traits plus the ones that follow from the numbers (weight class) or from the lack of anything better. */
TraitSet TraitsOf(int Def);
TraitSet TraitsFoundBy(Method How);
Method MethodFor(Trait T);
const char* TraitLabel(Trait T);
const char* ColourName(Colour C);
const char* MethodHint(Method M);
/** What a customer says when this is what they remember. */
const std::vector<const char*>& TraitPhrases(Trait T);

struct Persona
{
	const char* Id;
	std::vector<const char*> Names;
	std::vector<const char*> Openers;
	std::vector<const char*> Happy;
	std::vector<const char*> Wrong;
	std::vector<const char*> GaveUp;
	float Patience;   // multiplier
	float Tip;        // multiplier
	int CluesUpFront;
	bool bUnsureOfColour;
	int Look;         // which body the customer is built from
	float Pitch;      // voice
	int MinDay;
};
const std::vector<Persona>& Personas();

enum class EventId : uint8_t { PowerCut, BeltOverdrive, BumperTrain, ShelfCollapse, GravityHiccup, Inspection, MysteryShipment, WetFloor, Ducks, Raccoon, Count };
struct EventDef
{
	EventId Id;
	const char* Name;
	const char* Tannoy;  // read out as a warning before it starts
	const char* HowToFix;
	float Warning;       // seconds between the warning and the trouble
	float Duration;
	int Weight;
	int MinDay;
};
const std::vector<EventDef>& Events();
const EventDef& GetEvent(EventId Id);

enum class UpgradeId : uint8_t { Trolley, ScannerArch, QuietCupboard, SpareFuse, HatBowler, HatTraffic, HatPlant, HatPropeller, Count };
struct UpgradeDef
{
	UpgradeId Id;
	const char* Name;
	const char* Blurb;
	int Cost;
	int Reputation; // needed before it can be ordered
	bool bIsHat;
};
const std::vector<UpgradeDef>& Upgrades();
}
