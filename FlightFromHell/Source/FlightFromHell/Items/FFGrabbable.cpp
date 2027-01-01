#include "Items/FFGrabbable.h"
#include "Art/FFArt.h"
#include "FFGrab.h"
#include "People/FFCharacter.h"
#include "Components/ShapeComponent.h"
#include "Engine/World.h"
#include "Net/UnrealNetwork.h"
#include "PhysicalMaterials/PhysicalMaterial.h"

static ff::Vec3 ToCore(const FVector& V) { return {static_cast<float>(V.X), static_cast<float>(V.Y), static_cast<float>(V.Z)}; }
static FVector FromCore(const ff::Vec3& V) { return FVector(V.X, V.Y, V.Z); }

AFFGrabbable::AFFGrabbable()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.TickGroup = TG_PrePhysics;
	bReplicates = true;
	SetReplicateMovement(true);
	SetNetUpdateFrequency(30);
	SetMinNetUpdateFrequency(5);
	// Keeps the holder's own pull instead of overwriting it with the server's last known speed.
	SetPhysicsReplicationMode(EPhysicsReplicationMode::PredictiveInterpolation);
}

void AFFGrabbable::SetUpBody(UShapeComponent* InBody)
{
	Body = InBody;
	SetRootComponent(Body);
	Body->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
	Body->SetCollisionObjectType(ECC_PhysicsBody);
	Body->SetCollisionResponseToAllChannels(ECR_Block);
	// People and objects pass through each other. Being shoved about by your own suitcase isn't funny twice. Being hit
	// by one that was thrown is, so that case is picked up from the overlap (see AFFCharacter).
	Body->SetCollisionResponseToChannel(ECC_Pawn, ECR_Overlap);
	Body->SetCollisionResponseToChannel(ECC_Camera, ECR_Ignore);
	Body->SetGenerateOverlapEvents(true);
	Body->SetSimulatePhysics(true);
	Body->SetNotifyRigidBodyCollision(true);
	Body->BodyInstance.bUseCCD = true;
	Body->CanCharacterStepUpOn = ECB_No;
	Body->SetHiddenInGame(true, false);
	Body->OnComponentHit.AddDynamic(this, &AFFGrabbable::OnHit);
}

void AFFGrabbable::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(AFFGrabbable, Holds);
}

bool AFFGrabbable::IsHeldBy(const AFFCharacter* Who) const
{
	return Holds.ContainsByPredicate([Who](const FFFHold& H) { return H.Who.Get() == Who; });
}

AFFCharacter* AFFGrabbable::FirstHolder() const { return Holds.Num() > 0 ? Holds[0].Who.Get() : nullptr; }
float AFFGrabbable::Mass() const { return Body ? FMath::Max(.1f, Body->GetMass()) : 1.0f; }
FVector AFFGrabbable::Speed() const { return Body ? Body->GetPhysicsLinearVelocity() : FVector::ZeroVector; }
float AFFGrabbable::SinceHeld() const { return IsHeld() ? 0 : GetWorld()->GetTimeSeconds() - LastHeldAt; }

bool AFFGrabbable::Take(AFFCharacter* By, const FVector& WorldPoint)
{
	if (!HasAuthority() || !By || IsHeldBy(By) || !CanTake(By))
	{
		return false;
	}
	FFFHold Hold;
	Hold.Who = By;
	Hold.Grip = GetActorTransform().InverseTransformPositionNoScale(WorldPoint).GetClampedToMaxSize(70);
	Holds.Add(Hold);
	Body->WakeAllRigidBodies();
	OnRep_Holds();
	ForceNetUpdate();
	return true;
}

void AFFGrabbable::LetGo(AFFCharacter* By)
{
	if (HasAuthority() && Holds.RemoveAll([By](const FFFHold& H) { return H.Who.Get() == By; }) > 0)
	{
		OnRep_Holds();
		ForceNetUpdate();
	}
}

void AFFGrabbable::LetEveryoneGo()
{
	const TArray<FFFHold> Copy = Holds;
	for (const FFFHold& Hold : Copy)
	{
		if (Hold.Who) { Hold.Who->Drop(); }
	}
	Holds.Reset();
	OnRep_Holds();
}

void AFFGrabbable::OnRep_Holds()
{
	LastHeldAt = GetWorld() ? GetWorld()->GetTimeSeconds() : 0;
	HoldersChanged();
}

void AFFGrabbable::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	PullToHolders(DeltaSeconds);
}

void AFFGrabbable::PullToHolders(float DeltaSeconds)
{
	if (HasAuthority())
	{
		// Someone left the game, or the thing is stuck behind something.
		for (int32 Index = Holds.Num() - 1; Index >= 0; --Index)
		{
			AFFCharacter* Who = Holds[Index].Who;
			if (!IsValid(Who))
			{
				Holds.RemoveAt(Index);
				OnRep_Holds();
			}
			else if (FVector::Dist(Who->HoldGoal(), GetActorLocation()) > ff::Grab::SnapDistance)
			{
				Who->Drop();
			}
		}
	}
	const int32 Count = Holds.Num();
	if (Count == 0 || !Body || !Body->IsSimulatingPhysics())
	{
		return;
	}
	const float Kg = Mass();
	const float Weight = Body->IsGravityEnabled() ? static_cast<float>(-GetWorld()->GetGravityZ()) : 0; // not the same everywhere
	for (const FFFHold& Hold : Holds)
	{
		if (!IsValid(Hold.Who) || (!HasAuthority() && !(bPredictCarry && Hold.Who->IsLocallyControlled())))
		{
			continue;
		}
		const FVector Goal = Hold.Who->HoldGoal();
		// One person carries it by the middle. Several each pull on the part they took.
		const FVector At = Count == 1 ? GetActorLocation() : GetActorTransform().TransformPositionNoScale(FVector(Hold.Grip));
		const FVector Going = Count == 1 ? Speed() : Body->GetPhysicsLinearVelocityAtPoint(At);
		FVector Change = FromCore(ff::Grab::Pull(ToCore(At), ToCore(Goal), ToCore(Going), Kg, Count, DeltaSeconds, Weight));
		if (StaysOnFloor())
		{
			Change.Z = 0;
		}
		if (Count == 1)
		{
			Body->AddImpulse(Change, NAME_None, true);
		}
		else
		{
			Body->AddImpulseAtLocation(Change * Kg, At);
		}
	}
	// Turning. Light things face the way you turn them. Heavy ones swing.
	AFFCharacter* Lead = Holds[0].Who;
	if (Count == 1 && IsValid(Lead) && (HasAuthority() || (bPredictCarry && Lead->IsLocallyControlled())))
	{
		const float Grip = FMath::Clamp(1.4f - Kg / ff::Grab::LiftKg, .0f, 1.0f);
		const FQuat Wanted = Lead->HoldTurn();
		FQuat Error = Wanted * GetActorQuat().Inverse();
		Error.EnforceShortestArcWith(FQuat::Identity);
		FVector Axis = FVector::UpVector;
		double Angle = 0;
		Error.ToAxisAndAngle(Axis, Angle);
		FVector Spin = Axis * FMath::Min(Angle * 10.0, 14.0);
		if (StaysOnFloor())
		{
			Spin = FVector(0, 0, Spin.Z * .3);
		}
		const FVector Now = Body->GetPhysicsAngularVelocityInRadians();
		Body->SetPhysicsAngularVelocityInRadians(FMath::Lerp(Now, Spin, FMath::Min(1.0f, DeltaSeconds * 16.0f) * Grip));
	}
}

void AFFGrabbable::OnHit(UPrimitiveComponent* HitComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, FVector NormalImpulse, const FHitResult& Hit)
{
	const float Now = GetWorld()->GetTimeSeconds();
	const float Change = static_cast<float>(NormalImpulse.Size()) / Mass();
	if (Change < 90 || Now - LastKnockAt < .12f)
	{
		return;
	}
	LastKnockAt = Now;
	if (UFFArt* Art = UFFArt::Get(this))
	{
		Art->Play(this, KnockSound(), GetActorLocation(), FMath::GetMappedRangeValueClamped(FVector2f(90, 900), FVector2f(.12f, 1), Change), FMath::FRandRange(.9f, 1.12f));
	}
	Knocked(Change, OtherActor);
}

void AFFGrabbable::MulticastSound_Implementation(FName Sound, float Volume, float Pitch)
{
	if (UFFArt* Art = UFFArt::Get(this))
	{
		Art->Play(this, Sound, GetActorLocation(), Volume, Pitch);
		ShowSound(Sound, Volume);
	}
}
