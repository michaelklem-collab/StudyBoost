#include "World/LPCannon.h"
#include "Art/LPArt.h"
#include "Game/LPGameState.h"
#include "Items/LPItem.h"
#include "LPPlace.h"
#include "People/LPCharacter.h"
#include "Components/BoxComponent.h"
#include "Components/ShapeComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"

namespace C = lp::Cannon;

static FVector Muzzle(float Yaw)
{
	const lp::Vec3 At = C::Muzzle(Yaw);
	return FVector(At.X, At.Y, At.Z);
}

ALPCannon::ALPCannon()
{
	PrimaryActorTick.bCanEverTick = true;
	Base = AddModel(TEXT("Base"));
	Barrel = AddModel(TEXT("Barrel"));
	Barrel->SetRelativeLocation(FVector(C::PivotAhead, 0, C::PivotUp));
	AddBox(TEXT("Tray"), FVector(-35, 0, C::TrayTop / 2), FVector(39, 43, C::TrayTop / 2));
	// A rim, because half of what people lose is round.
	AddBox(TEXT("RimBack"), FVector(-71, 0, C::TrayTop + 4), FVector(3, 43, 5));
	AddBox(TEXT("RimLeft"), FVector(-35, -40, C::TrayTop + 4), FVector(39, 3, 5));
	AddBox(TEXT("RimRight"), FVector(-35, 40, C::TrayTop + 4), FVector(39, 3, 5));
	AddBox(TEXT("RimFront"), FVector(1, 0, C::TrayTop + 4), FVector(3, 43, 5));
	AddBox(TEXT("Carriage"), FVector(32, 0, 25), FVector(28, 50, 25));
}

void ALPCannon::BeginPlay()
{
	Super::BeginPlay();
	Dress(Base, TEXT("cannon_base"));
	Dress(Barrel, TEXT("cannon_barrel"));
}

float ALPCannon::YawNow() const
{
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	return State ? C::YawAt(State->GetServerWorldTimeSeconds()) : 0;
}

bool ALPCannon::IsLoaded(const AActor* What) const
{
	const FVector At = GetActorTransform().InverseTransformPosition(What->GetActorLocation());
	return At.X > -85 && At.X < 8 && FMath::Abs(At.Y) < 50 && At.Z > 45 && At.Z < 190;
}

FText ALPCannon::Prompt(const ALPCharacter* By) const { return NSLOCTEXT("LP", "Cannon", "Light the fuse (it fires whatever is in the tray)"); }

void ALPCannon::Use(ALPCharacter* By)
{
	if (FuseLeft >= 0) { return; }
	FuseLeft = C::Fuse;
	MulticastLit();
}

void ALPCannon::MulticastLit_Implementation()
{
	SparkLeft = C::Fuse;
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Play(this, TEXT("hiss"), GetActorLocation(), .5f, 1.5f); }
}

void ALPCannon::Fire()
{
	const float Yaw = YawNow();
	const lp::Vec3 Shot = C::Shot(Yaw, static_cast<float>(-GetWorld()->GetGravityZ()));
	const FVector Going(Shot.X, Shot.Y, Shot.Z), From = Muzzle(Yaw);
	const FVector Ahead = Going.GetSafeNormal();
	const double Lightness = FMath::Sqrt(-GetWorld()->GetGravityZ() / 980);
	int32 Count = 0;
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		if (Count >= 3) { break; } // the rest can have the next turn
		if (It->IsHeld() || !IsLoaded(*It)) { continue; }
		// One behind another, so they don't start inside each other.
		It->SetActorLocation(From - Ahead * 40 * Count, false, nullptr, ETeleportType::TeleportPhysics);
		It->GetBody()->SetPhysicsLinearVelocity(Going);
		It->GetBody()->SetPhysicsAngularVelocityInDegrees(FMath::VRand() * 240);
		It->RestingOnTray = 0;
		It->Noise(.5f);
		++Count;
	}
	for (TActorIterator<ALPCharacter> It(GetWorld()); It; ++It)
	{
		// People are too tall for the window. They go higher, and learn something.
		if (IsLoaded(*It)) { It->LaunchCharacter(Going * .8 + FVector(0, 0, 420 * Lightness), true, true); }
	}
	MulticastFired(Yaw);
}

void ALPCannon::MulticastFired_Implementation(float Yaw)
{
	Kick = 1;
	SparkLeft = 0;
	if (ULPArt* Art = ULPArt::Get(this))
	{
		Art->Play(this, TEXT("boom"), GetActorLocation(), 1, FMath::FRandRange(.92f, 1.08f));
		Art->Burst(this, ELPBurst::Puff, Muzzle(Yaw), 16);
		Art->Burst(this, ELPBurst::Stars, Muzzle(Yaw), 8);
	}
}

void ALPCannon::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (HasAuthority() && FuseLeft >= 0)
	{
		FuseLeft -= DeltaSeconds;
		if (FuseLeft < 0) { Fire(); }
	}
	Kick = FMath::Max(0.0f, Kick - DeltaSeconds * 2.5f);
	const float Yaw = YawNow();
	const FRotator Turn(C::Pitch + Kick * 14, Yaw, 0);
	Barrel->SetRelativeRotation(Turn);
	Barrel->SetRelativeLocation(FVector(C::PivotAhead, 0, C::PivotUp) - Turn.Vector() * 26 * Kick * Kick);
	if (SparkLeft <= 0) { return; }
	SparkLeft -= DeltaSeconds;
	SparkClock -= DeltaSeconds;
	if (SparkClock > 0) { return; }
	SparkClock = .07f;
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Burst(this, ELPBurst::Stars, Barrel->GetComponentTransform().TransformPosition(FVector(-29, 0, 50)), 1); }
}
