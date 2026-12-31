#include "LPShift.h"
#include <algorithm>
#include <cmath>

namespace lp
{
ShiftPlan PlanShift(uint64_t Seed, int Day, int Players)
{
	Rng R(Seed * 1000003ull + static_cast<uint64_t>(Day));
	ShiftPlan P;
	P.Day = std::max(1, Day);
	P.Players = std::max(1, std::min(Players, 4));
	P.Duration = 300.0f + 15.0f * static_cast<float>(std::min(P.Day - 1, 6));
	const float Pressure = 5.0f + .8f * static_cast<float>(std::min(P.Day - 1, 8));
	P.Customers = static_cast<int>(std::lround(Pressure * (P.Day == 1 ? .65f + .35f * static_cast<float>(P.Players) : .45f + .55f * static_cast<float>(P.Players))));

	// Trains. The first is waiting as the shutter goes up.
	const int Trains = 3 + (P.Day > 3 ? 1 : 0);
	const int Needed = std::min(MaxLiveItems - 8, static_cast<int>(std::ceil(static_cast<float>(P.Customers) * 1.5f)) + 4);
	const float LastTrain = P.Duration * .7f;
	for (int I = 0; I < Trains; ++I)
	{
		Beat B;
		B.Kind = BeatKind::Train;
		B.Time = 2.0f + LastTrain * static_cast<float>(I) / static_cast<float>(Trains);
		B.Amount = std::max(5, Needed / Trains + (I == 0 ? 2 : 0));
		P.Beats.push_back(B);
	}

	// Customers. Spread out, then nudged, so there are lulls and rushes.
	const float First = P.Day == 1 ? 26.0f : 18.0f;
	const float Last = P.Duration - 55.0f;
	const float Gap = (Last - First) / static_cast<float>(std::max(1, P.Customers - 1));
	for (int I = 0; I < P.Customers; ++I)
	{
		Beat B;
		B.Kind = BeatKind::Customer;
		B.Time = First + Gap * static_cast<float>(I) + (I ? R.Range(-.3f, .3f) * Gap : 0);
		P.Beats.push_back(B);
	}

	// Events. Never in the opening or closing seconds, never on top of each other, never the same twice running.
	const int Count = P.Day == 1 ? 1 : std::min(5, 2 + P.Day / 3);
	const float From = 60.0f, To = P.Duration - 50.0f;
	const float Slot = (To - From) / static_cast<float>(Count);
	EventId Previous = EventId::Count;
	for (int I = 0; I < Count; ++I)
	{
		std::vector<EventId> Hat;
		for (const EventDef& E : Events())
		{
			if (E.MinDay > P.Day || E.Id == Previous) { continue; }
			if (E.Id == EventId::MysteryShipment && I == Count - 1 && Count > 1) { continue; } // needs a train after it
			Hat.insert(Hat.end(), static_cast<size_t>(E.Weight), E.Id);
		}
		Beat B;
		B.Kind = BeatKind::Event;
		B.Which = Previous = Hat[static_cast<size_t>(R.Below(static_cast<int>(Hat.size())))];
		B.Time = From + Slot * static_cast<float>(I) + R.Range(0, Slot * .35f);
		P.Beats.push_back(B);
	}

	std::stable_sort(P.Beats.begin(), P.Beats.end(), [](const Beat& A, const Beat& B) { return A.Time < B.Time; });
	return P;
}

std::vector<ItemKey> PackTrain(Rng& R, int Amount, int Day)
{
	const std::vector<ItemDef>& All = Items();
	std::vector<int> Hat;
	int Troubles = 0;
	for (size_t I = 0; I < All.size(); ++I)
	{
		const int Odd = All[I].Oddness;
		if (Odd == 2 && Day < 2) { continue; }
		const int Weight = Odd == 0 ? 3 : Odd == 1 ? 4 : std::min(4, Day);
		Hat.insert(Hat.end(), static_cast<size_t>(Weight), static_cast<int>(I));
	}
	const auto AnyHue = [&R]() { return static_cast<Colour>(R.Below(static_cast<int>(Colour::Count))); };
	std::vector<ItemKey> Out;
	while (static_cast<int>(Out.size()) < Amount)
	{
		ItemKey K;
		K.Def = Hat[static_cast<size_t>(R.Below(static_cast<int>(Hat.size())))];
		K.Hue = AnyHue();
		// Several misbehaving objects at once is funny. A room of nothing else is a mess.
		const bool bTrouble = All[static_cast<size_t>(K.Def)].Oddness == 2;
		if (bTrouble && Troubles >= 1 + Day / 2) { continue; }
		Troubles += bTrouble ? 1 : 0;
		Out.push_back(K);
	}
	if (Out.size() >= 2)
	{
		// The awkward pair: same object, different colour.
		ItemKey Twin = Out[0];
		Twin.Hue = static_cast<Colour>((static_cast<int>(Twin.Hue) + 1 + R.Below(static_cast<int>(Colour::Count) - 1)) % static_cast<int>(Colour::Count));
		Out.back() = Twin;
	}
	return Out;
}

std::vector<ItemKey> PackDucks(Rng& R, int Amount)
{
	std::vector<ItemKey> Out;
	for (int I = 0; I < Amount; ++I) { Out.push_back({FindItem("rubber_duck"), static_cast<Colour>(R.Below(static_cast<int>(Colour::Count)))}); }
	return Out;
}

int Ledger::FreeWindow() const
{
	for (int I = 0; I < Windows; ++I)
	{
		if (!Desks[I].bBusy) { return I; }
	}
	return -1;
}

bool Ledger::Open(int Window, const Request& R)
{
	if (Window < 0 || Window >= Windows || Desks[Window].bBusy) { return false; }
	Desks[Window].bBusy = true;
	Desks[Window].Who = R;
	return true;
}

const Request* Ledger::At(int Window) const
{
	return Window >= 0 && Window < Windows && Desks[Window].bBusy ? &Desks[Window].Who : nullptr;
}

std::vector<Request> Ledger::Tick(float Dt)
{
	std::vector<Request> Left;
	for (Desk& D : Desks)
	{
		if (!D.bBusy) { continue; }
		D.Who.Patience -= Dt;
		if (D.Who.Patience <= 0)
		{
			D.bBusy = false;
			++Books.LeftUnhappy;
			Run = 0;
			Left.push_back(D.Who);
		}
	}
	return Left;
}

Verdict Ledger::Deliver(int Window, const ItemKey& Item, bool bBroken, Request* OutServed)
{
	if (!At(Window)) { return Verdict::NobodyThere; }
	Desk& D = Desks[Window];
	if (!(D.Who.Wanted == Item))
	{
		++Books.Wrong;
		Run = 0;
		// Costs a fifth of their patience but always leaves a few seconds, and always teaches something.
		D.Who.Patience = std::max(std::min(D.Who.Patience, 6.0f), D.Who.Patience - D.Who.PatienceMax * .2f);
		LearnFromMistake(D.Who, Item);
		return Verdict::Wrong;
	}
	const Persona& P = Personas()[static_cast<size_t>(D.Who.Who)];
	const float Left = std::max(0.0f, D.Who.Patience / D.Who.PatienceMax);
	const int Value = Items()[static_cast<size_t>(Item.Def)].Value;
	++Books.Served;
	PatienceLeftSum += Left;
	Books.Fees += bBroken ? Value / 3 : Value;
	Books.Tips += bBroken ? 0 : static_cast<int>(std::lround(static_cast<float>(Value) * .8f * Left * P.Tip)) + RunBonus(Run);
	Run = bBroken ? 0 : Run + 1;
	Books.BestRun = std::max(Books.BestRun, Run);
	if (OutServed) { *OutServed = D.Who; }
	D.bBusy = false;
	return bBroken ? Verdict::RightButBroken : Verdict::Right;
}

bool Ledger::AskMore(int Window)
{
	if (!At(Window)) { return false; }
	Request& R = Desks[Window].Who;
	if (!TellMore(R)) { return false; }
	R.Patience = std::max(std::min(R.Patience, 6.0f), R.Patience - R.PatienceMax * .08f);
	return true;
}

Report Ledger::Close(int ItemsOnFloor)
{
	for (Desk& D : Desks)
	{
		if (D.bBusy) { D.bBusy = false; ++Books.LeftUnhappy; }
	}
	Report& B = Books;
	B.OnFloor = ItemsOnFloor;
	const float Seen = static_cast<float>(std::max(1, B.Served + B.LeftUnhappy));
	const float Tries = static_cast<float>(std::max(1, B.Served + B.Wrong));
	const float Happy = static_cast<float>(B.Served) / Seen;
	const float Accurate = static_cast<float>(B.Served) / Tries;
	const float Quick = B.Served ? std::min(1.0f, PatienceLeftSum / static_cast<float>(B.Served) / .65f) : 0;
	const float Tidy = std::max(0.0f, 1.0f - .15f * static_cast<float>(B.Broken) - .04f * static_cast<float>(ItemsOnFloor));
	B.Score = B.Served ? static_cast<int>(std::lround(45 * Happy + 20 * Accurate + 20 * Quick + 15 * Tidy)) : 0;
	B.Grade = B.Score >= 90 ? 'S' : B.Score >= 78 ? 'A' : B.Score >= 62 ? 'B' : B.Score >= 45 ? 'C' : 'D';
	B.Fines += std::min(3 * B.Broken + ItemsOnFloor, 40);
	B.Pay = std::max(10, B.Fees + B.Tips + B.Bonus - B.Fines); // a bad day still pays for lunch
	B.Reputation = B.Grade == 'S' ? 14 : B.Grade == 'A' ? 10 : B.Grade == 'B' ? 7 : B.Grade == 'C' ? 3 : 1;

	// The headline picks out what actually went on.
	if (!B.Served) { B.Headline = "Nothing was returned. The public has been thanked for its patience."; }
	else if (B.Broken >= 4) { B.Headline = "Several items were returned in several pieces."; }
	else if (B.Wrong > B.Served) { B.Headline = "Most people went home with a story instead of their belongings."; }
	else if (ItemsOnFloor >= 14) { B.Headline = "The floor is now considered a shelf."; }
	else if (B.Grade == 'S') { B.Headline = "Suspiciously good. An inquiry has been opened."; }
	else if (B.BestRun >= 6) { B.Headline = "Return after return after return. The clock stopped to watch."; }
	else if (B.Grade == 'A') { B.Headline = "A fine shift. The ghost asked for you by name."; }
	else if (B.LeftUnhappy >= 4) { B.Headline = "The queue has formed a committee."; }
	else { B.Headline = "The department remains open. That is the main thing."; }
	return B;
}
}
