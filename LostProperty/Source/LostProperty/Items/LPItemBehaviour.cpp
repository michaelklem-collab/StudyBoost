#include "Items/LPItemBehaviour.h"
#include "Items/LPItem.h"
#include "LPLayout.h"
#include "LPShift.h"
#include "People/LPCharacter.h"
#include "World/LPFixtures.h"
#include "Components/ShapeComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/CharacterMovementComponent.h"

using lp::Bit;
using lp::Trait;

ULPItemBehaviour* ULPItemBehaviour::Make(ALPItem* For, lp::Behaviour Kind)
{
	UClass* Class = nullptr;
	switch (Kind)
	{
	case lp::Behaviour::LoudDuck: Class = ULPLoudDuck::StaticClass(); break;
	case lp::Behaviour::StubbornLid: Class = ULPStubbornLid::StaticClass(); break;
	case lp::Behaviour::ShiftingWeight: Class = ULPShiftingWeight::StaticClass(); break;
	case lp::Behaviour::Floaty: Class = ULPFloaty::StaticClass(); break;
	case lp::Behaviour::Copycat: Class = ULPCopycat::StaticClass(); break;
	case lp::Behaviour::OrbitClock: Class = ULPOrbitClock::StaticClass(); break;
	case lp::Behaviour::BagOfBags: Class = ULPBagOfBags::StaticClass(); break;
	case lp::Behaviour::Nervous: Class = ULPNervous::StaticClass(); break;
	case lp::Behaviour::Magnetic: Class = ULPMagnetic::StaticClass(); break;
	case lp::Behaviour::Leaky: Class = ULPLeaky::StaticClass(); break;
	case lp::Behaviour::Horn: Class = ULPHorn::StaticClass(); break;
	case lp::Behaviour::Songbird: Class = ULPSongbird::StaticClass(); break;
	case lp::Behaviour::Spiky: Class = ULPSpiky::StaticClass(); break;
	case lp::Behaviour::None:
	case lp::Behaviour::Count: break;
	}
	return Class ? NewObject<ULPItemBehaviour>(For, Class) : nullptr;
}

ALPItem* ULPItemBehaviour::Item() const { return CastChecked<ALPItem>(GetOuter()); }

bool ULPItemBehaviour::Every(float& Clock, float DeltaSeconds, float Low, float High)
{
	Clock -= DeltaSeconds;
	if (Clock > 0) { return false; }
	Clock = FMath::FRandRange(Low, High);
	return true;
}

// Duck
void ULPLoudDuck::Think(float DeltaSeconds)
{
	Rest += DeltaSeconds;
	if (Rest > 14) { Step = 0; } // leave it alone and it forgets
}
void ULPLoudDuck::Poked(ALPCharacter* By) { Squeak(); }
void ULPLoudDuck::Struck(float Change)
{
	if (Change > 260 && Rest > .25f) { Squeak(); }
}
void ULPLoudDuck::Squeak()
{
	ALPItem* Me = Item();
	Rest = 0;
	Step = FMath::Min(Step + 1, 8);
	Me->MulticastSound(TEXT("duck"), .35f + .1f * Step, 1.35f - .07f * Step);
	Me->Noise(.1f + .11f * Step);
	if (Me->SomeoneNear(700)) { Me->Reveal(Bit(Trait::Honks)); }
	if (Step == 8)
	{
		Me->LetEveryoneGo();
		Me->Shove(FVector(FMath::FRandRange(-260.0f, 260.0f), FMath::FRandRange(-260.0f, 260.0f), 820));
		Me->MulticastSound(TEXT("honk"), 1, 1.5f);
		Step = 0;
	}
}

// Suitcase
void ULPStubbornLid::Think(float DeltaSeconds)
{
	ALPItem* Me = Item();
	Clock -= DeltaSeconds;
	if (Clock > 0) { return; }
	if (!Me->IsActive())
	{
		Me->SetActive(true);
		Me->MulticastSound(TEXT("lid"), .9f, 1);
		if (Me->SomeoneNear(500)) { Me->Reveal(Bit(Trait::WontStayShut)); }
	}
	else if (Me->Speed().Size() < 60 || Me->IsHeld())
	{
		Me->Shove(FVector(FMath::FRandRange(-150.0f, 150.0f), FMath::FRandRange(-150.0f, 150.0f), FMath::FRandRange(170.0f, 300.0f)));
		Me->MulticastSound(TEXT("lid"), .5f, FMath::FRandRange(.8f, 1.2f));
	}
	Clock = FMath::FRandRange(1.5f, 3.2f);
}
void ULPStubbornLid::Poked(ALPCharacter* By)
{
	if (Item()->IsActive())
	{
		Item()->SetActive(false);
		Item()->MulticastSound(TEXT("place"), 1, .8f);
		Clock = FMath::FRandRange(9.0f, 16.0f);
	}
}

// Indecisive box
void ULPShiftingWeight::Think(float DeltaSeconds)
{
	if (Every(Clock, DeltaSeconds, 5, 10)) { Change(); }
}
void ULPShiftingWeight::Poked(ALPCharacter* By) { Clock = FMath::FRandRange(5.0f, 10.0f); Change(); }
void ULPShiftingWeight::Change()
{
	static const float Weights[] = {1.5f, 6, 16, 32, 46};
	Item()->SetLiveMass(Weights[FMath::RandHelper(UE_ARRAY_COUNT(Weights))]);
	Item()->MulticastSound(TEXT("wobble"), .4f, FMath::GetMappedRangeValueClamped(FVector2f(1, 46), FVector2f(1.6f, .6f), Item()->Mass()));
	if (Item()->IsHeld()) { Item()->Reveal(Bit(Trait::ChangesWeight)); }
}

// Umbrella
void ULPFloaty::Think(float DeltaSeconds)
{
	ALPItem* Me = Item();
	if (!Me->IsActive()) { return; }
	OpenFor += DeltaSeconds;
	const FVector Speed = Me->Speed();
	const bool bHeld = Me->IsHeld();
	const double Lift = (980.0 + (bHeld ? 0 : 190)) * DeltaSeconds;
	Me->Shove(FVector(-Speed.X * .8 * DeltaSeconds, -Speed.Y * .8 * DeltaSeconds, Lift - Speed.Z * 1.2 * DeltaSeconds));
	// Swings upright, like something hanging from its own canopy.
	const FVector Tip = Me->GetActorUpVector();
	if (!bHeld) { Me->GetBody()->AddAngularImpulseInRadians(FVector::CrossProduct(Tip, FVector::UpVector) * 7 * DeltaSeconds, NAME_None, true); }
	if (OpenFor > (bHeld ? 16 : 11))
	{
		Me->SetActive(false);
		Me->MulticastSound(TEXT("whoomph"), .6f, .8f);
	}
}
void ULPFloaty::Poked(ALPCharacter* By)
{
	OpenFor = 0;
	Item()->SetActive(!Item()->IsActive());
	Item()->MulticastSound(TEXT("whoomph"), 1, Item()->IsActive() ? 1 : .8f);
}

// Robot
void ULPCopycat::Think(float DeltaSeconds)
{
	ALPItem* Me = Item();
	if (Me->IsHeld()) { return; }
	ALPCharacter* Nearest = nullptr;
	double Best = FMath::Square(800.0);
	for (TActorIterator<ALPCharacter> It(Me->GetWorld()); It; ++It)
	{
		const double Distance = FVector::DistSquared(It->GetActorLocation(), Me->GetActorLocation());
		if (Distance < Best) { Best = Distance; Nearest = *It; }
	}
	if (!Nearest) { return; }
	const FVector Theirs = Nearest->GetVelocity(), Mine = Me->Speed();
	const bool bAirborne = Nearest->GetCharacterMovement()->IsFalling();
	if (Theirs.Size2D() > 60)
	{
		const FVector Wanted = Theirs.GetClampedToMaxSize2D(430);
		Me->Shove((FVector(Wanted.X, Wanted.Y, 0) - FVector(Mine.X, Mine.Y, 0)) * FMath::Min(1.0f, 7 * DeltaSeconds) + FVector(0, 0, FMath::Abs(Mine.Z) < 25 ? 95 : 0));
		Copied += DeltaSeconds;
		if (Copied > 1.1f && Best < FMath::Square(550.0)) { Me->Reveal(Bit(Trait::Mimics)); }
	}
	if (bAirborne && !bWasAirborne && Theirs.Z > 100) { Me->Shove(FVector(0, 0, 430)); Me->MulticastSound(TEXT("pop"), .5f, .7f); }
	bWasAirborne = bAirborne;
}

// Clock
void ULPOrbitClock::Think(float DeltaSeconds)
{
	ALPItem* Me = Item();
	Stopped -= DeltaSeconds;
	if (Stopped > 0 || !Every(Second, DeltaSeconds, 1, 1)) { return; }
	Me->MulticastSound(TEXT("tick"), .7f, Ticks % 2 ? 1 : .85f);
	if (++Ticks % 3 || Me->IsMuffled()) { return; }
	int32 Moved = 0;
	for (TActorIterator<ALPItem> It(Me->GetWorld()); It; ++It)
	{
		const FVector Out = It->GetActorLocation() - Me->GetActorLocation();
		if (*It == Me || It->IsHeld() || It->IsMuffled() || Out.Size() > 340) { continue; }
		It->Shove(FVector(-Out.Y, Out.X, 0).GetSafeNormal() * 190 + FVector(0, 0, 90));
		++Moved;
	}
	if (Moved && Me->SomeoneNear(800)) { Me->Reveal(Bit(Trait::MovesThings)); }
}
void ULPOrbitClock::Poked(ALPCharacter* By) { Stopped = 15; }

// Bags
void ULPBagOfBags::Poked(ALPCharacter* By)
{
	ALPItem* Me = Item();
	int32 Live = 0;
	for (TActorIterator<ALPItem> It(Me->GetWorld()); It; ++It) { ++Live; }
	if (Given >= 9 || Live >= lp::MaxLiveItems)
	{
		Me->MulticastSound(TEXT("nothing"), .8f, .7f);
		Given = FMath::Max(0, Given - 3); // ask again later. There are always more bags
		return;
	}
	const int32 Batch = 1 + Given / 3; // the more you look, the worse it gets
	for (int32 Index = 0; Index < Batch; ++Index, ++Given)
	{
		const FVector Fling(FMath::FRandRange(-170.0f, 170.0f), FMath::FRandRange(-170.0f, 170.0f), FMath::FRandRange(260.0f, 420.0f));
		if (ALPItem* Bag = ALPItem::Spawn(Me->GetWorld(), Me->Key(), FTransform(Me->GetActorLocation() + FVector(0, 0, 40 + 14 * Index)), false, true)) { Bag->Shove(Fling); }
	}
	Me->MulticastSound(TEXT("pop"), 1, 1.1f - .04f * Given);
}

// Vase
void ULPNervous::Think(float DeltaSeconds)
{
	Stress = FMath::Max(0.0f, Stress - DeltaSeconds * .07f);
	Held = Item()->IsHeld() ? Held + DeltaSeconds : 0;
	if (Held > 2.5f) { Item()->Reveal(Bit(Trait::Fragile)); } // you can feel it trembling
}
void ULPNervous::Upset(float Amount)
{
	Stress += Amount;
	Item()->Reveal(Bit(Trait::Fragile));
	if (Stress >= 3) { Item()->Break(); }
	else { Item()->MulticastSound(TEXT("crack"), .4f + .2f * Stress, 1.2f - .12f * Stress); Item()->Shove(FVector(0, 0, 40)); }
}
void ULPNervous::Poked(ALPCharacter* By) { Upset(.8f); }
void ULPNervous::Shaken(ALPCharacter* By) { Upset(.6f); }
void ULPNervous::Struck(float Change)
{
	if (Change > 620) { Item()->Break(); }
	else if (Change > 300) { Upset(1); }
}
void ULPNervous::Heard(float Loudness, ALPItem* From)
{
	if (From && From->Def().Acts == lp::Behaviour::Songbird) { Stress = 0; return; }
	if (Loudness > .4f) { Upset(Loudness); }
}

// Magnet
void ULPMagnetic::Think(float DeltaSeconds)
{
	ALPItem* Me = Item();
	if (Me->IsMuffled()) { return; }
	int32 Caught = 0;
	for (TActorIterator<ALPItem> It(Me->GetWorld()); It; ++It)
	{
		const FVector In = Me->GetActorLocation() - It->GetActorLocation();
		const double Distance = In.Size();
		if (*It == Me || !It->IsMetal() || It->IsHeld() || Distance > 400 || Distance < 1) { continue; }
		const double Pull = Distance < 45 ? 500 : 2400 * (1 - Distance / 430);
		It->Shove(In / Distance * Pull * DeltaSeconds - It->Speed() * FMath::Min(1.0, 1.5 * DeltaSeconds));
		++Caught;
	}
	if (Caught && Every(Hum, DeltaSeconds, 1.5f, 2.2f))
	{
		Me->MulticastSound(TEXT("hum"), .5f, 1);
		if (Me->SomeoneNear(700)) { Me->Reveal(Bit(Trait::PullsMetal)); }
	}
}

// Jar
void ULPLeaky::Think(float DeltaSeconds)
{
	const bool bUnsettled = Item()->IsHeld() || Item()->Speed().Size() > 50 || Item()->GetActorUpVector().Z < .7;
	if (Every(Clock, bUnsettled ? DeltaSeconds : DeltaSeconds * .25f, 2.5f, 4.5f)) { Drip(); }
}
void ULPLeaky::Shaken(ALPCharacter* By) { Drip(); }
void ULPLeaky::Drip()
{
	ALPPuddle::Spill(Item()->GetWorld(), Item()->GetActorLocation(), Item());
	Item()->MulticastSound(TEXT("plop"), .7f, FMath::FRandRange(.8f, 1.2f));
	if (Item()->SomeoneNear(600)) { Item()->Reveal(Bit(Trait::Leaks)); }
}

// Trumpet
void ULPHorn::Poked(ALPCharacter* By)
{
	ALPItem* Me = Item();
	Me->MulticastSound(TEXT("honk"), 1, FMath::FRandRange(.9f, 1.1f));
	Me->Noise(.75f);
	const FVector Bell = Me->GetActorForwardVector();
	for (TActorIterator<ALPItem> It(Me->GetWorld()); It; ++It)
	{
		const FVector Out = It->GetActorLocation() - Me->GetActorLocation();
		if (*It != Me && Out.Size() < 420 && FVector::DotProduct(Out.GetSafeNormal(), Bell) > .5) { It->Shove((Bell + FVector(0, 0, .35)) * 900 / FMath::Max(1.5f, It->Mass())); }
	}
}

// Birdcage
void ULPSongbird::Poked(ALPCharacter* By)
{
	Item()->MulticastSound(TEXT("song"), .9f, FMath::FRandRange(.92f, 1.08f));
	Item()->Noise(.35f);
}

// Cactus
void ULPSpiky::Think(float DeltaSeconds)
{
	Held = Item()->IsHeld() ? Held + DeltaSeconds : 0;
	if (Held > 5) // a trolley doesn't mind. Hands do
	{
		Held = 0;
		Item()->Reveal(Bit(Trait::Prickly));
		if (ALPCharacter* Who = Item()->FirstHolder()) { Who->SayOuch(); }
		Item()->LetEveryoneGo();
		Item()->Shove(FVector(0, 0, 200));
	}
}
void ULPSpiky::Poked(ALPCharacter* By)
{
	if (By) { By->SayOuch(); }
	Item()->LetEveryoneGo();
}
