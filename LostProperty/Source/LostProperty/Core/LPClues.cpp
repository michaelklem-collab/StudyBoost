#include "LPClues.h"
#include <algorithm>

namespace lp
{
bool Fits(const Clue& C, const ItemKey& Item)
{
	if (C.bIsColour) { return Item.Hue == C.Hue || Item.Hue == C.OrHue; }
	return Has(TraitsOf(Item.Def), C.What);
}

bool FitsTold(const Request& R, const ItemKey& Item)
{
	for (int I = 0; I < R.Told && I < static_cast<int>(R.Clues.size()); ++I)
	{
		if (!Fits(R.Clues[static_cast<size_t>(I)], Item)) { return false; }
	}
	return true;
}

static const char* PickLine(Rng& R, const std::vector<const char*>& From) { return From[static_cast<size_t>(R.Below(static_cast<int>(From.size())))]; }

static Clue TraitClue(Rng& R, Trait What)
{
	Clue C;
	C.What = What;
	C.Text = PickLine(R, TraitPhrases(What));
	return C;
}

static Clue ColourClue(Rng& R, Colour Hue, bool bUnsure)
{
	Clue C;
	C.bIsColour = true;
	C.Hue = C.OrHue = Hue;
	const std::string Name = ColourName(Hue);
	if (bUnsure)
	{
		const int Count = static_cast<int>(Colour::Count);
		C.OrHue = static_cast<Colour>((static_cast<int>(Hue) + 1 + R.Below(Count - 1)) % Count);
		std::string A = Name, B = ColourName(C.OrHue);
		if (R.Chance(.5f)) { std::swap(A, B); }
		C.Text = "It was " + A + ". Or " + B + ". I wasn't wearing my glasses.";
		return C;
	}
	static const char* const Before[] = {"It's ", "Definitely ", "The colour is "};
	static const char* const After[] = {". I chose it to match my kettle.", ". I'd stake your job on it.", ", like the walls in my dreams."};
	const size_t Which = static_cast<size_t>(R.Below(3));
	C.Text = Before[Which] + Name + After[Which];
	return C;
}

Request MakeRequest(Rng& R, int Id, const ItemKey& Wanted, const std::vector<ItemKey>& Around, int Day, int Players, int Who)
{
	Request Out;
	Out.Id = Id;
	Out.Wanted = Wanted;

	std::vector<int> Allowed;
	const std::vector<Persona>& All = Personas();
	for (size_t I = 0; I < All.size(); ++I)
	{
		if (All[I].MinDay <= Day) { Allowed.push_back(static_cast<int>(I)); }
	}
	Out.Who = Who >= 0 && Who < static_cast<int>(All.size()) ? Who : Allowed[static_cast<size_t>(R.Below(static_cast<int>(Allowed.size())))];
	const Persona& P = All[static_cast<size_t>(Out.Who)];
	Out.Name = PickLine(R, P.Names);
	Out.Opener = PickLine(R, P.Openers);

	// Everything this customer could truthfully say.
	std::vector<Clue> Pool;
	const TraitSet Traits = TraitsOf(Wanted.Def);
	for (int I = 0; I < static_cast<int>(Trait::Count); ++I)
	{
		if (Traits & (1u << I)) { Pool.push_back(TraitClue(R, static_cast<Trait>(I))); }
	}
	for (size_t I = Pool.size(); I > 1; --I) { std::swap(Pool[I - 1], Pool[static_cast<size_t>(R.Below(static_cast<int>(I)))]); }

	std::vector<ItemKey> Rivals;
	for (const ItemKey& K : Around)
	{
		if (!(K == Wanted)) { Rivals.push_back(K); }
	}
	const auto RuledOut = [&Rivals](const Clue& C) { return std::count_if(Rivals.begin(), Rivals.end(), [&C](const ItemKey& K) { return !Fits(C, K); }); };
	const auto Say = [&](size_t Index) {
		const Clue C = Pool[Index];
		Out.Clues.push_back(C);
		Pool.erase(Pool.begin() + static_cast<std::ptrdiff_t>(Index));
		Rivals.erase(std::remove_if(Rivals.begin(), Rivals.end(), [&C](const ItemKey& K) { return !Fits(C, K); }), Rivals.end());
	};

	// Lead with something you have to test for, never with something you can only see. That's the game.
	for (size_t I = 0; I < Pool.size(); ++I)
	{
		const Trait W = Pool[I].What;
		if (MethodFor(W) != Method::Look && W != Trait::Silent && W != Trait::Unmoved && W != Trait::Middling)
		{
			Say(I);
			break;
		}
	}
	// Then colour, which is quick to act on and keeps the search from being a slog.
	Pool.push_back(ColourClue(R, Wanted.Hue, P.bUnsureOfColour));
	Say(Pool.size() - 1);
	// Then whatever narrows it down most.
	while (!Pool.empty() && (!Rivals.empty() || Out.Clues.size() < 3))
	{
		size_t Best = 0;
		for (size_t I = 1; I < Pool.size(); ++I)
		{
			if (RuledOut(Pool[I]) > RuledOut(Pool[Best])) { Best = I; }
		}
		if (!Rivals.empty() && RuledOut(Pool[Best]) == 0) { break; }
		Say(Best);
	}
	// Same kind of object, different colour, and an unsure customer: they remember in the end.
	if (!Rivals.empty()) { Out.Clues.push_back(ColourClue(R, Wanted.Hue, false)); }

	// The first day is a lesson, so people are clearer than they will ever be again.
	Out.Told = std::min(static_cast<int>(Out.Clues.size()), P.CluesUpFront + (Day <= 1 ? 1 : 0));

	static const float ByPlayers[] = {1.35f, 1.15f, 1.0f, .92f};
	const int Slot = std::max(1, std::min(Players, 4)) - 1;
	Out.PatienceMax = Out.Patience = 95.0f * P.Patience * ByPlayers[Slot] * (Day <= 1 ? 1.25f : 1.0f);
	return Out;
}

bool TellMore(Request& R)
{
	if (R.Told >= static_cast<int>(R.Clues.size())) { return false; }
	++R.Told;
	return true;
}

bool LearnFromMistake(Request& R, const ItemKey& Given)
{
	for (size_t I = static_cast<size_t>(R.Told); I < R.Clues.size(); ++I)
	{
		if (!Fits(R.Clues[I], Given))
		{
			std::rotate(R.Clues.begin() + R.Told, R.Clues.begin() + static_cast<std::ptrdiff_t>(I), R.Clues.begin() + static_cast<std::ptrdiff_t>(I) + 1);
			++R.Told;
			return true;
		}
	}
	return false;
}
}
