#pragma once
#include "LPCatalog.h"

namespace lp
{
struct Request
{
	int Id = 0;
	ItemKey Wanted;
	int Who = 0; // index into Personas()
	std::string Name;
	std::string Opener;
	std::vector<Clue> Clues; // all true. Told in order
	int Told = 1;            // how many the staff have heard
	float Patience = 100;    // seconds left
	float PatienceMax = 100;
};

/** True when the clue describes this object. An unsure colour clue fits either colour. */
bool Fits(const Clue& C, const ItemKey& Item);
/** True when every clue told so far fits. */
bool FitsTold(const Request& R, const ItemKey& Item);

/**
 * Builds a request for Wanted. The full clue list always tells it apart from every different object in Around,
 * so there is never an unsolvable customer. Who picks the personality; -1 chooses one.
 */
Request MakeRequest(Rng& R, int Id, const ItemKey& Wanted, const std::vector<ItemKey>& Around, int Day, int Players, int Who = -1);

/** After a wrong delivery: brings forward the next clue that rules the wrong object out. False when none is left. */
bool LearnFromMistake(Request& R, const ItemKey& Given);
/** Staff ask for more. False when the customer has said everything. */
bool TellMore(Request& R);
}
