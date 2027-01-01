#include "UI/LPGuide.h"
#include "Game/LPGameState.h"
#include "Items/LPItem.h"
#include "LPCatalog.h"
#include "LPLayout.h"
#include "People/LPCharacter.h"

namespace S = lp::Station;

FLPGuide FLPGuide::For(const ALPGameState* State, const ALPCharacter* Who)
{
	FLPGuide Out;
	if (!State || !Who || State->Phase == ELPPhase::Report) { return Out; }
	if (State->Phase == ELPPhase::Waiting && (State->Day > 1 || Who->GetActorLocation().X > 250) && Who->GetActorLocation().Y > 60)
	{
		Out.Words = NSLOCTEXT("LP", "GuideBoard", "The notice board can send you to work somewhere else: a night train, or the Moon.");
		Out.Where = FVector(S::Board.X, S::Board.Y - 20, S::Board.Z + 110);
		return Out;
	}
	if (State->Phase == ELPPhase::Waiting)
	{
		Out.Words = NSLOCTEXT("LP", "GuideBell", "Welcome! Ring the brass bell on the counter to open up.");
		Out.Where = FVector(S::Bell.X, S::Bell.Y, S::Bell.Z + 75);
		return Out;
	}
	if (State->Event == static_cast<uint8>(lp::EventId::Raccoon))
	{
		Out.Words = NSLOCTEXT("LP", "GuideRaccoon", "There's a raccoon about! Throw something at it, or get close and shoo it, and it drops what it took.");
		return Out;
	}
	bool bAnybody = false;
	for (const FLPRequest& Request : State->Requests) { bAnybody |= Request.bBusy; }
	const ALPItem* Item = Cast<ALPItem>(Who->GetHeld());
	if (!bAnybody)
	{
		Out.Words = Item ? NSLOCTEXT("LP", "GuidePlay", "Somebody will be along soon. Shake this and poke it while you wait, to see what it does.")
			: NSLOCTEXT("LP", "GuideBelt", "Lost things come in on the belt. Go and pick one up.");
		if (!Item) { Out.Where = FVector(-150, S::BeltY, S::BeltTop + 110); }
		return Out;
	}
	if (!Item)
	{
		Out.Words = NSLOCTEXT("LP", "GuidePick", "Somebody has lost something. Read their card, top right, then pick up whatever it might be.");
		return Out;
	}
	if (Item->IsWrapped())
	{
		Out.Words = NSLOCTEXT("LP", "GuideWrap", "A parcel. Poke it to see what's inside.");
		return Out;
	}
	// The customer this could still belong to who has the most ticks against it.
	int32 Window = INDEX_NONE, MostTicks = -1;
	lp::Method Test = lp::Method::Look;
	for (int32 Index = 0; Index < FMath::Min(State->Requests.Num(), lp::Ledger::Windows); ++Index)
	{
		const FLPRequest& Request = State->Requests[Index];
		if (!Request.bBusy) { continue; }
		int32 Ticks = 0;
		bool bRuledOut = false;
		lp::Method Untried = lp::Method::Look;
		for (const FLPClue& Clue : Request.Clues)
		{
			const ELPMatch Match = ALPGameState::Compare(Clue, Item);
			if (Match == ELPMatch::No) { bRuledOut = true; }
			else if (Match == ELPMatch::Yes) { ++Ticks; }
			else { Untried = lp::MethodFor(static_cast<lp::Trait>(Clue.A)); }
		}
		if (!bRuledOut && Ticks > MostTicks)
		{
			MostTicks = Ticks;
			Window = Index;
			Test = Untried;
		}
	}
	if (Window == INDEX_NONE)
	{
		Out.Words = NSLOCTEXT("LP", "GuideNo", "Nobody at the counter wants this one. Put it on a shelf and try something else.");
		return Out;
	}
	switch (Test)
	{
	case lp::Method::Shake: Out.Words = NSLOCTEXT("LP", "GuideShake", "This could be it. Shake it and listen."); break;
	case lp::Method::Poke: Out.Words = NSLOCTEXT("LP", "GuidePoke", "This could be it. Give it a poke."); break;
	case lp::Method::Weigh:
		Out.Words = NSLOCTEXT("LP", "GuideWeigh", "This could be it. Put it on the scale to find out what it weighs.");
		Out.Where = FVector(S::Scale.X, S::Scale.Y, 190);
		break;
	case lp::Method::Watch: Out.Words = NSLOCTEXT("LP", "GuideWatch", "This could be it. Put it down, keep an eye on it, and see what it gets up to."); break;
	default:
		Out.Words = FText::Format(NSLOCTEXT("LP", "GuideGive", "Everything fits! Put it on the counter at window {0}, or fire it there with the cannon for a bigger tip."), Window + 1);
		Out.Where = FVector(S::WindowX[Window], S::CounterY, S::CounterTop + 95);
		break;
	}
	return Out;
}
