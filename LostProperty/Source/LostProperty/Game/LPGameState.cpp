#include "Game/LPGameState.h"
#include "Art/LPArt.h"
#include "Items/LPItem.h"
#include "LPClues.h"
#include "LPLayout.h"
#include "World/LPStation.h"
#include "Engine/World.h"
#include "LPPlace.h"
#include "EngineUtils.h"
#include "Net/UnrealNetwork.h"

ALPGameState::ALPGameState() { Requests.SetNum(lp::Ledger::Windows); }

void ALPGameState::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPGameState, Phase);
	DOREPLIFETIME(ALPGameState, ClosesAt);
	DOREPLIFETIME(ALPGameState, ShiftLength);
	DOREPLIFETIME(ALPGameState, Requests);
	DOREPLIFETIME(ALPGameState, Report);
	DOREPLIFETIME(ALPGameState, Day);
	DOREPLIFETIME(ALPGameState, Money);
	DOREPLIFETIME(ALPGameState, Reputation);
	DOREPLIFETIME(ALPGameState, Owned);
	DOREPLIFETIME(ALPGameState, Takings);
	DOREPLIFETIME(ALPGameState, Place);
	DOREPLIFETIME(ALPGameState, bPower);
	DOREPLIFETIME(ALPGameState, bFlicker);
	DOREPLIFETIME(ALPGameState, BeltSpeed);
	DOREPLIFETIME(ALPGameState, Event);
}

float ALPGameState::SecondsLeft() const { return Phase == ELPPhase::Open ? FMath::Max(0.0f, ClosesAt - static_cast<float>(GetServerWorldTimeSeconds())) : 0; }
float ALPGameState::LeanNow() const { return lp::GetPlace(Place).bSways ? lp::Lean(GetServerWorldTimeSeconds()) : 0; }
float ALPGameState::ShiftFraction() const { return Phase == ELPPhase::Open ? 1 - SecondsLeft() / FMath::Max(1.0f, ShiftLength) : 0; }

ELPMatch ALPGameState::Compare(const FLPClue& Clue, const ALPItem* Item)
{
	if (!Item || Item->IsWrapped()) { return ELPMatch::Untested; }
	const lp::ItemKey Key = Item->Key();
	if (Clue.bColour) { return static_cast<uint8>(Key.Hue) == Clue.A || static_cast<uint8>(Key.Hue) == Clue.B ? ELPMatch::Yes : ELPMatch::No; }
	const lp::Trait Trait = static_cast<lp::Trait>(Clue.A);
	if (lp::Has(Item->KnownTraits(), Trait)) { return ELPMatch::Yes; }
	// A test that has been done and didn't show it rules it out. Watching never proves anything, so it stays open.
	const lp::Method How = lp::MethodFor(Trait);
	return How != lp::Method::Watch && (Item->KnownTraits() & lp::TraitsFoundBy(How)) ? ELPMatch::No : ELPMatch::Untested;
}

void ALPGameState::MulticastTannoy_Implementation(const FString& Words)
{
	Tannoy = Words;
	TannoyUntil = GetWorld()->GetTimeSeconds() + 4.5f + Words.Len() * .03f;
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Play2D(this, TEXT("chime"), .8f, 1); }
}

void ALPGameState::MulticastTrain_Implementation()
{
	for (TActorIterator<ALPStation> It(GetWorld()); It; ++It) { It->TrainArrives(); }
}

void ALPGameState::MulticastServed_Implementation(uint8 Window, bool bRight, int32 Earned, int32 InARow, bool bAirMail)
{
	LastPayout.Window = Window;
	LastPayout.bRight = bRight;
	LastPayout.Earned = Earned;
	LastPayout.InARow = InARow;
	LastPayout.bAirMail = bAirMail;
	LastPayout.At = GetWorld()->GetTimeSeconds();
	if (ULPArt* Art = ULPArt::Get(this))
	{
		const FVector At(lp::Station::WindowX[FMath::Min<int32>(Window, 2)], lp::Station::CounterY, 130);
		Art->Play(this, bRight ? TEXT("yes") : TEXT("no"), At, 1, 1);
		if (bRight)
		{
			Art->Play(this, TEXT("till"), At, .8f, 1);
			Art->Burst(this, ELPBurst::Confetti, At, 14 + 6 * FMath::Min(InARow, 5));
			Art->Burst(this, ELPBurst::Coins, At, FMath::Clamp(Earned / 5, 2, 10));
			if (InARow >= 3) { Art->Play(this, TEXT("run"), At, .8f, 1 + .06f * FMath::Min(InARow - 3, 5)); }
		}
		else { Art->Burst(this, ELPBurst::Puff, At, 6); }
	}
}
