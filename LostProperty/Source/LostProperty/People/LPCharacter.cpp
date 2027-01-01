#include "People/LPCharacter.h"
#include "Art/LPArt.h"
#include "Game/LPGameInstance.h"
#include "Game/LPGameState.h"
#include "Game/LPInput.h"
#include "Game/LPPlayerController.h"
#include "Items/LPItem.h"
#include "LPGrab.h"
#include "LPPlace.h"
#include "LPLayout.h"
#include "People/LPFigure.h"
#include "People/LPUsable.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/ShapeComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/HitResult.h"
#include "Engine/World.h"
#include "EnhancedInputComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "InputAction.h"
#include "Net/UnrealNetwork.h"

static constexpr float Walk = 470;
static constexpr float LongestReach = 330;

ALPCharacter::ALPCharacter()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(36, 78);
	GetCapsuleComponent()->SetGenerateOverlapEvents(true);
	GetCapsuleComponent()->SetCollisionResponseToChannel(ECC_PhysicsBody, ECR_Overlap);
	GetCapsuleComponent()->OnComponentBeginOverlap.AddDynamic(this, &ALPCharacter::OnBumped);
	BaseEyeHeight = 58;

	UCharacterMovementComponent* Move = GetCharacterMovement();
	Move->MaxWalkSpeed = Walk;
	Move->MaxAcceleration = 3200;
	Move->BrakingDecelerationWalking = 2600;
	Move->GroundFriction = 8;
	Move->JumpZVelocity = 590; // enough to get onto the counter, because somebody will want to
	Move->AirControl = .45f;
	Move->GravityScale = 1.25f;
	Move->bUseControllerDesiredRotation = false;

	Eyes = CreateDefaultSubobject<UCameraComponent>(TEXT("Eyes"));
	Eyes->SetupAttachment(GetCapsuleComponent());
	Eyes->SetRelativeLocation(FVector(0, 0, BaseEyeHeight));
	Eyes->bUsePawnControlRotation = true;
	Arm = CreateDefaultSubobject<USpringArmComponent>(TEXT("Arm"));
	Arm->SetupAttachment(GetCapsuleComponent());
	Arm->SetRelativeLocation(FVector(0, 0, 80));
	Arm->TargetArmLength = 330;
	Arm->SocketOffset = FVector(0, 55, 20);
	Arm->bUsePawnControlRotation = true;
	Behind = CreateDefaultSubobject<UCameraComponent>(TEXT("Behind"));
	Behind->SetupAttachment(Arm);
	Behind->SetAutoActivate(false);
	Figure = CreateDefaultSubobject<ULPFigure>(TEXT("Figure"));
	Figure->SetupAttachment(GetCapsuleComponent());
	Figure->SetRelativeLocation(FVector(0, 0, -78));
	Figure->SetRelativeScale3D(FVector(lp::Station::StaffScale));
}

void ALPCharacter::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPCharacter, Slot);
	DOREPLIFETIME(ALPCharacter, Hat);
	DOREPLIFETIME(ALPCharacter, Held);
	DOREPLIFETIME(ALPCharacter, bBonked);
	DOREPLIFETIME(ALPCharacter, bWaving);
	DOREPLIFETIME_CONDITION(ALPCharacter, Turn, COND_SkipOwner);
	DOREPLIFETIME_CONDITION(ALPCharacter, Reach, COND_SkipOwner);
	DOREPLIFETIME(ALPCharacter, ShakeUntil);
}

void ALPCharacter::BeginPlay()
{
	Super::BeginPlay();
	OnRep_Outfit();
}

void ALPCharacter::EndPlay(const EEndPlayReason::Type Reason)
{
	if (HasAuthority() && Held) { Held->LetGo(this); }
	Super::EndPlay(Reason);
}

static FName HatName(int32 Hat)
{
	switch (static_cast<lp::UpgradeId>(Hat))
	{
	case lp::UpgradeId::HatBowler: return TEXT("hat_bowler");
	case lp::UpgradeId::HatTraffic: return TEXT("hat_traffic");
	case lp::UpgradeId::HatPlant: return TEXT("hat_plant");
	case lp::UpgradeId::HatPropeller: return TEXT("hat_propeller");
	default: return TEXT("hat_cap");
	}
}

static FLinearColor OverallsFor(uint8 Slot)
{
	static const lp::Colour List[4] = {lp::Colour::Yellow, lp::Colour::Red, lp::Colour::Blue, lp::Colour::Green};
	return ULPArt::Hue(List[Slot % 4]);
}
static FLinearColor SkinFor(uint8 Slot)
{
	static const int32 List[4] = {2, 0, 4, 1};
	return ULPArt::SkinTone(List[Slot % 4]);
}

void ALPCharacter::OnRep_Outfit()
{
	Figure->Build(TEXT("staff"), OverallsFor(Slot), SkinFor(Slot), HatName(Hat));
	Figure->SetHat(HatName(Hat));
	ApplyView();
}

void ALPCharacter::ApplyView()
{
	const bool bMine = IsLocallyControlled();
	ULPArt* Art = ULPArt::Get(this);
	if (bMine && Art && OwnHands.Num() == 0)
	{
		for (int32 Side = 0; Side < 2; ++Side)
		{
			UStaticMeshComponent* Hand = NewObject<UStaticMeshComponent>(this);
			Hand->SetupAttachment(Eyes);
			Hand->SetCollisionEnabled(ECollisionEnabled::NoCollision);
			Hand->SetCastShadow(false);
			Hand->SetOnlyOwnerSee(true);
			Hand->RegisterComponent();
			Art->Dress(Hand, TEXT("hand"), OverallsFor(Slot), SkinFor(Slot));
			OwnHands.Add(Hand);
		}
	}
	const ULPGameInstance* Game = GetGameInstance<ULPGameInstance>();
	if (Game && Game->Settings()) { Eyes->SetFieldOfView(Game->Settings()->FieldOfView); }
	Eyes->SetActive(!bBehind);
	Behind->SetActive(bBehind);
	Figure->SetSeen(!bMine || bBehind);
	for (UStaticMeshComponent* Hand : OwnHands) { Hand->SetVisibility(!bBehind); }
}

FVector ALPCharacter::HoldGoal() const
{
	const bool bMine = IsLocallyControlled();
	const FVector Aim = GetBaseAimRotation().Vector();
	FVector Goal = GetPawnViewLocation() + Aim * (bMine ? OwnReach : Reach);
	const AGameStateBase* State = GetWorld()->GetGameState();
	const double Now = State ? State->GetServerWorldTimeSeconds() : 0;
	if (Now < ShakeUntil)
	{
		Goal += FVector::CrossProduct(Aim, FVector::UpVector).GetSafeNormal() * FMath::Sin(Now * 44) * 26;
	}
	return Goal;
}

FQuat ALPCharacter::HoldTurn() const
{
	const FQuat Facing = FRotator(0, GetBaseAimRotation().Yaw, 0).Quaternion();
	return Facing * (IsLocallyControlled() ? OwnTurn : Turn.Quaternion());
}

float ALPCharacter::ThrowPower() const
{
	return ThrowSince < 0 ? 0 : FMath::Clamp(static_cast<float>(GetWorld()->GetTimeSeconds() - ThrowSince) / .8f, .15f, 1.0f);
}

void ALPCharacter::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	const float Now = GetWorld()->GetTimeSeconds();
	if (HasAuthority())
	{
		if (bBonked && Now > BonkedUntil) { bBonked = false; OnRep_Bonked(); }
		if (bWaving && Now > WaveUntil) { bWaving = false; }
		if (Held && !IsValid(Held)) { Held = nullptr; }
		if (Using)
		{
			ILPUsable* Thing = Cast<ILPUsable>(Using.Get());
			if (Thing && InReach(Using) && !bBonked) { Thing->KeepUsing(this, DeltaSeconds); }
			else { Using = nullptr; }
		}
		// Feet scatter whatever is lying about.
		const FVector Going = GetVelocity();
		if (Going.Size2D() > 120)
		{
			TArray<AActor*> Underfoot;
			GetCapsuleComponent()->GetOverlappingActors(Underfoot, ALPItem::StaticClass());
			for (AActor* Actor : Underfoot)
			{
				ALPItem* Item = CastChecked<ALPItem>(Actor);
				const FVector Out = (Item->GetActorLocation() - GetActorLocation()).GetSafeNormal2D();
				if (!Item->IsHeld() && Item->GetActorLocation().Z < GetActorLocation().Z - 10 && FVector::DotProduct(Item->Speed(), Out) < Going.Size2D() * .7)
				{
					Item->Shove(Out * FMath::Min(1.0, 5.0 / Item->Mass()) * Going.Size2D() * 5 * DeltaSeconds);
				}
			}
		}
	}

	// Both the server and the person moving have to agree on these, or movement would be corrected back.
	UCharacterMovementComponent* Move = GetCharacterMovement();
	const ALPItem* Item = Cast<ALPItem>(Held);
	const float Load = Held ? lp::Grab::WalkScale(Held->Mass(), Held->HolderCount()) : 1;
	Move->MaxWalkSpeed = bBonked ? 0 : Walk * Load;
	Move->GravityScale = Item && Item->IsActive() && Item->Def().Acts == lp::Behaviour::Floaty ? .22f : 1.25f;
	const ALPGameState* Station = GetWorld()->GetGameState<ALPGameState>();
	// Low gravity jumps are longer, but shouldn't be all ceiling.
	Move->JumpZVelocity = 590 * FMath::Pow(Station ? lp::GetPlace(Station->Place).Gravity : 1.0f, .28f);
	const bool bPolished = Station && Station->Event == static_cast<uint8>(lp::EventId::WetFloor);
	Move->GroundFriction = PuddlesUnderfoot > 0 ? .35f : bPolished ? .9f : 8;
	Move->BrakingDecelerationWalking = PuddlesUnderfoot > 0 ? 90 : bPolished ? 220 : 2600;

	if (IsLocallyControlled())
	{
		// Everybody leans on a bend. Sent as walking, so the server never disagrees about it.
		const float Lean = Station ? Station->LeanNow() : 0;
		if (FMath::Abs(Lean) > .05f && !bBonked) { AddMovementInput(FVector(1, 0, 0), Lean * .38f); }
		Look();
		PoseClock += DeltaSeconds;
		if (bPoseChanged && PoseClock > .05f)
		{
			PoseClock = 0;
			bPoseChanged = false;
			ServerPose(OwnTurn.Rotator(), OwnReach);
		}
	}
	Act(DeltaSeconds);
}

void ALPCharacter::Act(float DeltaSeconds)
{
	if (GetNetMode() == NM_DedicatedServer) { return; }
	const FRotator Aim = GetBaseAimRotation();
	Figure->Velocity = GetVelocity();
	Figure->LookPitch = FRotator::NormalizeAxis(Aim.Pitch);
	Figure->bAirborne = GetCharacterMovement()->IsFalling();
	Figure->bDizzy = bBonked;
	Figure->bJoyful = !bBonked && !Held && ALPItem::IsPartyNear(GetWorld(), GetActorLocation());
	Figure->bWaving = bWaving;
	Figure->LeftHandAt.Reset();
	Figure->RightHandAt.Reset();
	const FVector Side = FRotator(0, Aim.Yaw, 0).RotateVector(FVector::RightVector);
	const float Wide = Held ? FMath::Clamp(static_cast<float>(Held->GetBody()->Bounds.BoxExtent.GetMin()) + 4, 8.0f, 34.0f) : 0;
	if (Held)
	{
		Figure->LeftHandAt = Held->GetActorLocation() - Side * Wide;
		Figure->RightHandAt = Held->GetActorLocation() + Side * Wide;
	}
	for (int32 Index = 0; Index < OwnHands.Num(); ++Index)
	{
		const float Sign = Index ? 1.0f : -1.0f;
		const float Sway = FMath::Sin(GetWorld()->GetTimeSeconds() * 9 + Index * 2) * static_cast<float>(FMath::Min(1.0, GetVelocity().Size2D() / 300));
		FVector Goal(34, Sign * 24, -26 + Sway * 2.5f);
		if (Held) { Goal = Eyes->GetComponentTransform().InverseTransformPosition(Held->GetActorLocation() + Side * Sign * Wide).GetClampedToMaxSize(95); }
		if (ThrowSince >= 0) { Goal.X -= 14 * ThrowPower(); }
		OwnHands[Index]->SetRelativeLocation(FMath::VInterpTo(OwnHands[Index]->GetRelativeLocation(), Goal, DeltaSeconds, 22));
		OwnHands[Index]->SetRelativeRotation(FRotator(0, Held ? -Sign * 30 : 0, 0));
		OwnHands[Index]->SetRelativeScale3D(FVector(.8f));
	}
	// Footsteps
	if (GetCharacterMovement()->IsMovingOnGround()) { StepDistance += static_cast<float>(GetVelocity().Size2D()) * DeltaSeconds; }
	if (StepDistance > 165)
	{
		StepDistance = 0;
		if (ULPArt* Art = ULPArt::Get(this)) { Art->Play(this, PuddlesUnderfoot > 0 ? TEXT("plop") : TEXT("step"), GetActorLocation() - FVector(0, 0, 70), .5f, FMath::FRandRange(.9f, 1.15f)); }
	}
}

void ALPCharacter::Look()
{
	const FVector From = Eyes->GetComponentLocation();
	const FVector To = From + GetControlRotation().Vector() * LongestReach;
	FCollisionQueryParams Params(SCENE_QUERY_STAT(LPLook), false, this);
	if (Held) { Params.AddIgnoredActor(Held.Get()); }
	TArray<FHitResult> Hits;
	LookedAt = nullptr;
	// A thin sweep first for precision, then a fatter one so small things aren't fiddly.
	for (const float Radius : {4.0f, 16.0f})
	{
		FHitResult Hit;
		if (GetWorld()->SweepSingleByChannel(Hit, From, To, FQuat::Identity, ECC_Visibility, FCollisionShape::MakeSphere(Radius), Params))
		{
			AActor* Actor = Hit.GetActor();
			if (Actor && (Actor->IsA<ALPGrabbable>() || Actor->Implements<ULPUsable>()))
			{
				LookedAt = Actor;
				LookedAtPoint = Hit.ImpactPoint;
				return;
			}
		}
	}
}

bool ALPCharacter::InReach(const AActor* What) const
{
	if (!IsValid(What)) { return false; }
	// Generous, to allow for lag, but nobody can work from the other end of the room.
	return What->GetComponentsBoundingBox().ExpandBy(LongestReach + 120).IsInside(GetPawnViewLocation());
}

void ALPCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);
	const ALPPlayerController* Player = Cast<ALPPlayerController>(GetController());
	UEnhancedInputComponent* Input = Cast<UEnhancedInputComponent>(PlayerInputComponent);
	const ULPInput* Actions = Player ? Player->GetActions() : nullptr;
	if (!Input || !Actions) { return; }
	Input->BindAction(Actions->Move, ETriggerEvent::Triggered, this, &ALPCharacter::OnMove);
	Input->BindAction(Actions->Look, ETriggerEvent::Triggered, this, &ALPCharacter::OnLook);
	Input->BindAction(Actions->Jump, ETriggerEvent::Started, this, &ACharacter::Jump);
	Input->BindAction(Actions->Jump, ETriggerEvent::Completed, this, &ACharacter::StopJumping);
	Input->BindAction(Actions->Grab, ETriggerEvent::Started, this, &ALPCharacter::OnGrab);
	Input->BindAction(Actions->Throw, ETriggerEvent::Started, this, &ALPCharacter::OnThrowStart);
	Input->BindAction(Actions->Throw, ETriggerEvent::Completed, this, &ALPCharacter::OnThrowEnd);
	Input->BindAction(Actions->Poke, ETriggerEvent::Started, this, &ALPCharacter::OnPoke);
	Input->BindAction(Actions->Poke, ETriggerEvent::Completed, this, &ALPCharacter::OnPokeEnd);
	Input->BindAction(Actions->Shake, ETriggerEvent::Started, this, &ALPCharacter::OnShake);
	Input->BindAction(Actions->Turn, ETriggerEvent::Started, this, &ALPCharacter::OnTurnStart);
	Input->BindAction(Actions->Turn, ETriggerEvent::Completed, this, &ALPCharacter::OnTurnEnd);
	Input->BindAction(Actions->Reach, ETriggerEvent::Triggered, this, &ALPCharacter::OnReach);
	Input->BindAction(Actions->View, ETriggerEvent::Started, this, &ALPCharacter::OnView);
	Input->BindAction(Actions->Wave, ETriggerEvent::Started, this, &ALPCharacter::OnWave);
}

void ALPCharacter::OnMove(const FInputActionValue& Value)
{
	const FVector2D Stick = Value.Get<FVector2D>();
	const FRotator Facing(0, GetControlRotation().Yaw, 0);
	AddMovementInput(Facing.Vector(), Stick.Y);
	AddMovementInput(FRotationMatrix(Facing).GetUnitAxis(EAxis::Y), Stick.X);
}

void ALPCharacter::OnLook(const FInputActionValue& Value)
{
	const ULPGameInstance* Game = GetGameInstance<ULPGameInstance>();
	const ULPSave* Settings = Game ? Game->Settings() : nullptr;
	const FVector2D Raw = Value.Get<FVector2D>();
	if (bTurning && Held)
	{
		// Turn it under the hand, as seen by whoever is turning it.
		const FQuat Facing = FRotator(0, GetControlRotation().Yaw, 0).Quaternion();
		const FQuat Spin = FQuat(FVector::UpVector, FMath::DegreesToRadians(-Raw.X * 2)) * FQuat(Facing.GetRightVector(), FMath::DegreesToRadians(-Raw.Y * 2));
		OwnTurn = Facing.Inverse() * Spin * Facing * OwnTurn;
		OwnTurn.Normalize();
		bPoseChanged = true;
		return;
	}
	const float Speed = Settings ? Settings->LookSpeed : 1;
	AddControllerYawInput(Raw.X * Speed);
	AddControllerPitchInput((Settings && Settings->bInvertLook ? Raw.Y : -Raw.Y) * Speed);
}

void ALPCharacter::OnReach(const FInputActionValue& Value)
{
	OwnReach = FMath::Clamp(OwnReach + Value.Get<float>() * 14, 80.0f, 210.0f);
	bPoseChanged = true;
}

void ALPCharacter::OnView()
{
	bBehind = !bBehind;
	ApplyView();
}

void ALPCharacter::OnGrab()
{
	if (bBonked) { return; }
	if (Held) { ServerRelease(0, GetControlRotation().Vector()); return; }
	if (ALPGrabbable* Thing = Cast<ALPGrabbable>(LookedAt))
	{
		// Keep the way it's facing, so picking something up doesn't make it spin.
		OwnTurn = FRotator(0, GetControlRotation().Yaw, 0).Quaternion().Inverse() * Thing->GetActorQuat();
		if (Thing->GetActorUpVector().Z > .4) { OwnTurn = FRotator(0, OwnTurn.Rotator().Yaw, 0).Quaternion(); }
		ServerPose(OwnTurn.Rotator(), OwnReach);
		ServerGrab(Thing, LookedAtPoint);
	}
}

void ALPCharacter::OnThrowStart()
{
	if (Held && !bBonked) { ThrowSince = GetWorld()->GetTimeSeconds(); }
}

void ALPCharacter::OnThrowEnd()
{
	if (Held && ThrowSince >= 0) { ServerRelease(ThrowPower(), GetControlRotation().Vector()); }
	ThrowSince = -1;
}

void ALPCharacter::OnPoke()
{
	AActor* What = LookedAt && LookedAt->Implements<ULPUsable>() ? LookedAt.Get() : Held ? Held.Get() : LookedAt.Get();
	if (!What || bBonked) { return; }
	// The notice board is a screen, so it never needs the server.
	if (ALPPlayerController* Player = Cast<ALPPlayerController>(GetController()))
	{
		if (Player->OpensScreen(What)) { return; }
	}
	ServerPoke(What);
	if (What->Implements<ULPUsable>()) { ServerKeepUsing(What); }
}

void ALPCharacter::OnPokeEnd() { ServerKeepUsing(nullptr); }

void ALPCharacter::OnShake()
{
	AActor* What = Held ? Held.Get() : LookedAt.Get();
	if (What && !bBonked) { ServerShake(What); }
}

void ALPCharacter::OnWave() { ServerWave(); }

void ALPCharacter::ServerPose_Implementation(FRotator NewTurn, float NewReach)
{
	Turn = NewTurn;
	Reach = FMath::Clamp(NewReach, 80.0f, 210.0f);
}

void ALPCharacter::ServerGrab_Implementation(ALPGrabbable* What, FVector_NetQuantize Where)
{
	if (!Held && !bBonked && InReach(What) && What->Take(this, Where))
	{
		Held = What;
		What->MulticastSound(TEXT("pick"), .7f, FMath::GetMappedRangeValueClamped(FVector2f(1, 30), FVector2f(1.25f, .65f), What->Mass()));
	}
}

void ALPCharacter::ServerRelease_Implementation(float Power, FVector_NetQuantizeNormal Aim)
{
	ALPGrabbable* Thing = Held;
	if (!Thing) { return; }
	Drop();
	const FVector Now = Thing->Speed();
	if (Power > 0 && Thing->HolderCount() == 0)
	{
		const float Speed = 1500 * FMath::Clamp(Power, 0.0f, 1.0f) / (1 + Thing->Mass() / 13);
		Thing->GetBody()->SetPhysicsLinearVelocity(FVector(Aim).GetSafeNormal() * Speed + GetVelocity() * .6);
		Thing->GetBody()->SetPhysicsAngularVelocityInDegrees(FMath::VRand() * 260 * Power);
		Thing->MulticastSound(TEXT("throw"), .5f + .5f * Power, 1.3f - .4f * Power);
	}
	else
	{
		// Put down, not dropped. Whoever is careful should be able to be careful.
		Thing->GetBody()->SetPhysicsLinearVelocity(Now * .35);
		Thing->MulticastSound(TEXT("place"), .5f, 1);
	}
}

void ALPCharacter::Drop()
{
	ALPGrabbable* Thing = Held;
	Held = nullptr;
	if (Thing) { Thing->LetGo(this); }
}

void ALPCharacter::ServerPoke_Implementation(AActor* What)
{
	if (bBonked || !InReach(What)) { return; }
	if (ILPUsable* Thing = Cast<ILPUsable>(What)) { Thing->Use(this); }
	else if (ALPItem* Item = Cast<ALPItem>(What)) { Item->Poke(this); }
}

void ALPCharacter::ServerKeepUsing_Implementation(AActor* What) { Using = What && What->Implements<ULPUsable>() && InReach(What) ? What : nullptr; }

void ALPCharacter::ServerShake_Implementation(AActor* What)
{
	ALPItem* Item = Cast<ALPItem>(What);
	const AGameStateBase* State = GetWorld()->GetGameState();
	const float Now = State ? static_cast<float>(State->GetServerWorldTimeSeconds()) : 0;
	if (!Item || bBonked || !InReach(Item) || Now < ShakeUntil) { return; }
	ShakeUntil = Now + .7f;
	if (!Item->IsHeld()) { Item->Shove(FVector(FMath::FRandRange(-60.0f, 60.0f), FMath::FRandRange(-60.0f, 60.0f), 120)); }
	Item->Shake(this);
}

void ALPCharacter::ServerWave_Implementation()
{
	bWaving = true;
	WaveUntil = GetWorld()->GetTimeSeconds() + 2;
}

void ALPCharacter::ServerWear_Implementation(int8 NewHat)
{
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	const bool bOwned = NewHat >= static_cast<int8>(lp::UpgradeId::HatBowler) && NewHat < static_cast<int8>(lp::UpgradeId::Count) && State && State->Owns(static_cast<lp::UpgradeId>(NewHat));
	Hat = bOwned ? NewHat : -1;
	OnRep_Outfit();
}

void ALPCharacter::OnBumped(UPrimitiveComponent* OverlappedComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, int32 OtherBodyIndex, bool bFromSweep, const FHitResult& SweepResult)
{
	const ALPGrabbable* Thing = Cast<ALPGrabbable>(OtherActor);
	if (!HasAuthority() || !Thing || Thing->IsHeld() || Thing->SinceHeld() < .15f) { return; }
	const FVector Relative = Thing->Speed() - GetVelocity();
	if (Thing->Speed().Size() > 420 && Relative.Size() * FMath::Min(Thing->Mass(), 8.0f) > 1100) { Bonk(Thing->Speed() * .35); }
}

void ALPCharacter::Bonk(const FVector& Push)
{
	const float Now = GetWorld()->GetTimeSeconds();
	if (bBonked || Now < SafeUntil) { return; } // nobody gets juggled
	Drop();
	bBonked = true;
	BonkedUntil = Now + 1.3f;
	SafeUntil = Now + 3.5f;
	LaunchCharacter(FVector(Push.X, Push.Y, 260).GetClampedToMaxSize(520), true, true);
	OnRep_Bonked();
}

void ALPCharacter::OnRep_Bonked()
{
	ThrowSince = -1;
	if (ULPArt* Art = bBonked ? ULPArt::Get(this) : nullptr) { Art->Play(this, TEXT("bonk"), GetActorLocation(), 1, FMath::FRandRange(.9f, 1.1f)); }
}

void ALPCharacter::SayOuch() { MulticastOuch(); }
void ALPCharacter::MulticastOuch_Implementation()
{
	Figure->Talking = .5f;
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Play(this, TEXT("ouch"), GetActorLocation(), 1, 1.15f - .12f * (Slot % 4)); }
}
