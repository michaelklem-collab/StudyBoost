#include "People/LPThief.h"
#include "Art/LPArt.h"
#include "Game/LPGameMode.h"
#include "Items/LPItem.h"
#include "LPLayout.h"
#include "People/LPCharacter.h"
#include "Components/BoxComponent.h"
#include "Components/ShapeComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/HitResult.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "Net/UnrealNetwork.h"

namespace S = lp::Station;
static const FVector Hatch(S::BeltFrom - 50, S::BeltY, S::BeltTop);

ALPThief::ALPThief()
{
	PrimaryActorTick.bCanEverTick = true;
	SetReplicateMovement(true);
	SetNetUpdateFrequency(30);
	Model = AddModel(TEXT("Model"));
	Stars = AddModel(TEXT("Stars"), Model);
	Stars->SetRelativeLocation(FVector(18, 0, 74));
	// Can be looked at and poked, but never blocks anyone.
	UBoxComponent* Box = AddBox(TEXT("Box"), FVector(0, 0, 38), FVector(52, 34, 38));
	Box->SetCollisionEnabled(ECollisionEnabled::QueryOnly);
	Box->SetCollisionResponseToChannel(ECC_Pawn, ECR_Ignore);
	Box->SetCollisionResponseToChannel(ECC_PhysicsBody, ECR_Ignore);
}

void ALPThief::BeginPlay()
{
	Super::BeginPlay();
	Dress(Model, TEXT("raccoon"));
	Dress(Stars, TEXT("stars"));
	Stars->SetVisibility(false);
	Shown = GetActorLocation();
	if (HasAuthority()) { MulticastNoise(TEXT("chitter")); }
}

void ALPThief::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPThief, bDizzy);
}

FText ALPThief::Prompt(const ALPCharacter* By) const { return bDizzy ? FText::GetEmpty() : NSLOCTEXT("LP", "Shoo", "Shoo!"); }
void ALPThief::Use(ALPCharacter* By) { Clout(); }

void ALPThief::MulticastNoise_Implementation(FName Sound)
{
	ULPArt* Art = ULPArt::Get(this);
	if (!Art) { return; }
	const FVector Over = GetActorLocation() + FVector(0, 0, 60);
	Art->Play(this, Sound, Over, .9f, FMath::FRandRange(.95f, 1.1f));
	if (Sound == TEXT("bonk")) { Art->Burst(this, ELPBurst::Stars, Over, 9); Art->Burst(this, ELPBurst::Coins, Over, 3); }
	else { Art->Burst(this, ELPBurst::Lines, Over, 6); }
}

void ALPThief::Clout()
{
	if (!HasAuthority() || bDizzy) { return; }
	bDizzy = true;
	DizzyFor = 1.5f;
	bLeaving = true;
	MulticastNoise(TEXT("bonk"));
	if (bHasIt && IsValid(Prize))
	{
		Prize->Shove(FVector(0, 0, 260) - Prize->Speed());
		if (ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>()) { Mode->NoteRescue(); }
	}
	bHasIt = false;
	Prize = nullptr;
}

ALPItem* ALPThief::Choose() const
{
	// Something nearby, within reach and not too heavy. It has standards.
	ALPItem* Best = nullptr;
	double Nearest = 1e12;
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		const FVector At = It->GetActorLocation();
		if (It->IsHeld() || It->IsMuffled() || It->IsSmallBag() || It->IsActorBeingDestroyed() || It->Mass() > 12 || FMath::Abs(At.X) > 690 || At.Y < S::CounterY - 40 || At.Z > 220) { continue; }
		const double Distance = FVector::DistSquared(At, GetActorLocation()) * FMath::FRandRange(.5f, 2.0f);
		if (Distance < Nearest) { Nearest = Distance; Best = *It; }
	}
	return Best;
}

bool ALPThief::Run(const FVector& To, float Speed, float DeltaSeconds)
{
	FVector At = GetActorLocation();
	const FVector Flat = FVector(To.X - At.X, To.Y - At.Y, 0);
	const double Left = Flat.Size();
	const FVector Way = Flat.GetSafeNormal();
	At += Way * FMath::Min(static_cast<double>(Speed * DeltaSeconds), Left);
	// Whatever is underfoot is the floor.
	FHitResult Hit;
	FCollisionQueryParams Params(SCENE_QUERY_STAT(LPThief), false, this);
	FCollisionObjectQueryParams Solid(ECC_WorldStatic);
	Solid.AddObjectTypesToQuery(ECC_WorldDynamic);
	// From just above its head. Inside something taller, that is where the hit is, so it scrambles up.
	const bool bFloor = GetWorld()->LineTraceSingleByObjectType(Hit, FVector(At.X, At.Y, At.Z + 95), FVector(At.X, At.Y, -60), Solid, Params);
	const float Floor = bFloor ? static_cast<float>(Hit.ImpactPoint.Z) : 0;
	At.Z = FMath::FInterpTo(static_cast<float>(At.Z), Floor, DeltaSeconds, 11);
	SetActorLocationAndRotation(At, Left > 4 ? FRotator(0, Way.Rotation().Yaw, 0) : GetActorRotation());
	return Left < 30;
}

void ALPThief::Plan(float DeltaSeconds)
{
	Age += DeltaSeconds;
	if (bDizzy)
	{
		DizzyFor -= DeltaSeconds;
		if (DizzyFor <= 0) { bDizzy = false; }
		return;
	}
	// A good throw, or anything swung at it.
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		if (*It != Prize && It->Speed().Size() > 330 && FVector::Dist(It->GetActorLocation(), GetActorLocation() + FVector(0, 0, 35)) < 75) { Clout(); return; }
	}
	if (Age > 24) { bLeaving = true; }
	if (bLeaving)
	{
		const bool bHome = Run(Hatch, bHasIt ? 300 : 460, DeltaSeconds);
		if (bHasIt && (!IsValid(Prize) || Prize->IsHeld())) { Clout(); return; } // somebody has the other end
		if (bHasIt)
		{
			// Carried in front, by pulling it along, so it swings about and can be snatched.
			const FVector Hands = GetActorLocation() + GetActorForwardVector() * 46 + FVector(0, 0, 44);
			Prize->Shove(((Hands - Prize->GetActorLocation()) * 12).GetClampedToMaxSize(900) - Prize->Speed());
		}
		if (bHome)
		{
			ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>();
			if (bHasIt && Mode) { Mode->NoteStolen(Prize); }
			Destroy();
		}
		return;
	}
	if (!IsValid(Prize) || Prize->IsHeld())
	{
		Snoop -= DeltaSeconds;
		Prize = nullptr;
		if (Snoop <= 0) { Snoop = .6f; Prize = Choose(); }
		if (!Prize) { Run(FVector(-250, 20, 0), 220, DeltaSeconds); return; }
	}
	if (Run(Prize->GetActorLocation(), 340, DeltaSeconds))
	{
		bHasIt = bLeaving = true;
		MulticastNoise(TEXT("chitter"));
	}
}

void ALPThief::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (HasAuthority())
	{
		Plan(DeltaSeconds);
		if (IsActorBeingDestroyed()) { return; }
	}
	// Smoothed for anyone watching over a network, with a gallop that follows how fast it's going.
	const FVector Before = Shown;
	Shown = FMath::VInterpTo(Shown, GetActorLocation(), DeltaSeconds, HasAuthority() ? 30.0f : 14.0f);
	const float Pace = static_cast<float>((Shown - Before).Size2D()) / FMath::Max(DeltaSeconds, .001f);
	const float Going = FMath::Clamp(Pace / 300, 0.0f, 1.4f);
	Stride += DeltaSeconds * (4 + 16 * Going);
	const float Bound = FMath::Abs(FMath::Sin(Stride)) * 14 * Going;
	Model->SetWorldLocationAndRotation(Shown + FVector(0, 0, Bound), FRotator(FMath::Cos(Stride) * 11 * Going, GetActorRotation().Yaw, bDizzy ? FMath::Sin(Stride * 2) * 16 : 0));
	Stars->SetVisibility(bDizzy);
	Stars->SetRelativeRotation(FRotator(0, Stride * 60, 0));
}
