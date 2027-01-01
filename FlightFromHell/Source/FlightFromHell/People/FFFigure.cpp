#include "People/FFFigure.h"
#include "Art/FFArt.h"
#include "Components/StaticMeshComponent.h"
#include "GameFramework/Actor.h"

static constexpr float Lift = 14; // legs, such as they are

UFFFigure::UFFFigure() { PrimaryComponentTick.bCanEverTick = true; }

static float HeadHeight(FName Who)
{
	static const TMap<FName, float> Heights = {
		{TEXT("staff"), 54}, {TEXT("pensioner"), 55}, {TEXT("commuter"), 69}, {TEXT("child"), 33},
		{TEXT("executive"), 68}, {TEXT("magician"), 60}, {TEXT("ghost"), 62}, {TEXT("inspector"), 66}};
	return Heights.FindRef(Who);
}

static float FaceDepth(FName Who)
{
	static const TMap<FName, float> Depths = {{TEXT("staff"), 19}, {TEXT("pensioner"), 16.6f}, {TEXT("child"), 18}, {TEXT("executive"), 12.5f}};
	const float* Found = Depths.Find(Who);
	return Found ? *Found : 15;
}

static float HatHeight(FName Hat)
{
	static const TMap<FName, float> Heights = {{TEXT("hat_cap"), 26}, {TEXT("hat_bowler"), 33}, {TEXT("hat_traffic"), 33}, {TEXT("hat_plant"), 36}, {TEXT("hat_propeller"), 24}};
	return Heights.FindRef(Hat);
}

UStaticMeshComponent* UFFFigure::Part(FName Mesh, const FVector& At)
{
	UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(GetOwner());
	C->SetupAttachment(this);
	C->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	C->SetCanEverAffectNavigation(false);
	C->SetRelativeLocation(At);
	C->RegisterComponent();
	if (UFFArt* Art = UFFArt::Get(this)) { Art->Dress(C, Mesh, TintColour, SkinColour); }
	return C;
}

void UFFFigure::Build(FName Who, const FLinearColor& Tint, const FLinearColor& Skin, FName Hat)
{
	if (Body || !UFFArt::Get(this))
	{
		return;
	}
	TintColour = Tint;
	SkinColour = Skin;
	Tall = HeadHeight(Who);
	const bool bStaff = Who == TEXT("staff");
	Body = Part(FName(*(bStaff ? FString(TEXT("staff_body")) : FString(TEXT("body_")) + Who.ToString())), FVector(0, 0, Lift));
	Head = Part(FName(*(bStaff ? FString(TEXT("staff_head")) : FString(TEXT("head_")) + Who.ToString())), FVector(0, 0, Lift + Tall));
	Eyes = Part(TEXT("eyes"), FVector::ZeroVector);
	Mouth = Part(TEXT("mouth"), FVector::ZeroVector);
	Eyes->AttachToComponent(Head, FAttachmentTransformRules::KeepRelativeTransform);
	Mouth->AttachToComponent(Head, FAttachmentTransformRules::KeepRelativeTransform);
	Eyes->SetRelativeLocation(FVector(FaceDepth(Who), 0, 21));
	Mouth->SetRelativeLocation(FVector(FaceDepth(Who) + 1, 0, 7));
	for (int32 Side = 0; Side < 2; ++Side)
	{
		Hands.Add(Part(TEXT("hand"), FVector(6, Side ? 30 : -30, Lift + 22)));
		if (Who != TEXT("ghost")) { Feet.Add(Part(TEXT("foot"), FVector(2, Side ? 11 : -11, 6))); }
	}
	Stars = Part(TEXT("stars"), FVector(0, 0, Lift + Tall + 52));
	Stars->SetVisibility(false);
	SetHat(Hat);
	Clock = FMath::FRandRange(0.0f, 10.0f);
}

void UFFFigure::SetHat(FName Hat)
{
	if (!Head) { return; }
	if (HatPart) { HatPart->DestroyComponent(); HatPart = nullptr; }
	if (Spinner) { Spinner->DestroyComponent(); Spinner = nullptr; }
	if (Hat.IsNone()) { return; }
	HatPart = Part(Hat, FVector::ZeroVector);
	HatPart->AttachToComponent(Head, FAttachmentTransformRules::KeepRelativeTransform);
	HatPart->SetRelativeLocation(FVector(0, 0, HatHeight(Hat)));
	if (Hat == TEXT("hat_propeller"))
	{
		Spinner = Part(TEXT("propeller"), FVector::ZeroVector);
		Spinner->AttachToComponent(HatPart, FAttachmentTransformRules::KeepRelativeTransform);
		Spinner->SetRelativeLocation(FVector(0, 0, 25));
	}
}

void UFFFigure::SetSeen(bool bSeen)
{
	SetVisibility(bSeen, true);
	if (Stars) { Stars->SetVisibility(bSeen && bDizzy); }
}

FVector UFFFigure::Crown() const { return GetComponentTransform().TransformPosition(FVector(0, 0, Lift + Tall + 42)); }

void UFFFigure::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);
	if (!Body || !Body->IsVisible())
	{
		return;
	}
	Clock += DeltaTime;
	Talking = FMath::Max(0.0f, Talking - DeltaTime);
	const float Pace = static_cast<float>(Velocity.Size2D());
	const float Effort = FMath::Clamp(Pace / 420.0f, 0.0f, 1.3f);
	Stride += DeltaTime * (3 + Pace * .032f);
	const float Swing = FMath::Sin(Stride) * Effort;

	if (bWasAirborne && !bAirborne) { Squash = 1; } // landing
	bWasAirborne = bAirborne;
	Squash = FMath::Max(0.0f, Squash - DeltaTime * 4);
	Dizziness = FMath::FInterpTo(Dizziness, bDizzy ? 1.0f : 0.0f, DeltaTime, 9);

	const float Breath = FMath::Sin(Clock * 2.1f) * .012f;
	const float Hop = bJoyful ? FMath::Abs(FMath::Sin(Clock * 9)) * 16 : 0;
	const float Bob = FMath::Abs(FMath::Sin(Stride)) * 5 * Effort + Hop;
	const float Flat = Squash * .22f * FMath::Sin(Squash * UE_PI) + (bAirborne ? -.08f : 0) + Breath;
	Lean = FMath::FInterpTo(Lean, -9 * Effort, DeltaTime, 7);
	const float Stomp = bCross ? FMath::Sin(Clock * 24) * 2.2f : 0;
	const FRotator Tilt(Lean + Dizziness * 74, Stomp, Swing * 4);
	Body->SetRelativeLocation(FVector(0, 0, Lift + Bob - Dizziness * 6));
	Body->SetRelativeRotation(Tilt);
	Body->SetRelativeScale3D(FVector(1 + Flat * .5f, 1 + Flat * .5f, 1 - Flat));

	// The head follows a little late and exaggerates.
	const FVector Neck = FVector(0, 0, Lift + Bob - Dizziness * 6) + Tilt.RotateVector(FVector(0, 0, Tall * (1 - Flat)));
	const float Nod = Talking > 0 ? FMath::Sin(Clock * 13) * 5 : 0;
	Head->SetRelativeLocation(Neck);
	Head->SetRelativeRotation(FRotator(FMath::Clamp(LookPitch, -40.0f, 40.0f) * .8f + Nod + Dizziness * 60, Stomp * 2, FMath::Sin(Stride + .6f) * 5 * Effort + Dizziness * 20 * FMath::Sin(Clock * 6)));

	Blink -= DeltaTime;
	if (Blink < -.12f) { Blink = FMath::FRandRange(1.5f, 5.0f); }
	Eyes->SetRelativeScale3D(FVector(1, 1, Blink < 0 ? .08f : bCross ? .55f : bAirborne || bDizzy ? 1.25f : 1));
	Mouth->SetRelativeScale3D(FVector(1, bCross ? 1.3f : bJoyful ? 1.5f : 1, Talking > 0 ? .5f + .6f * FMath::Abs(FMath::Sin(Clock * 17)) : bAirborne || bDizzy ? 1.3f : bJoyful ? .9f : .35f));

	const FTransform Here = GetComponentTransform();
	for (int32 Side = 0; Side < Hands.Num(); ++Side)
	{
		const float Sign = Side ? 1.0f : -1.0f;
		const TOptional<FVector>& Busy = Side ? RightHandAt : LeftHandAt;
		FVector Goal(6 + Sign * Swing * 20, Sign * 30, Lift + 22 + Bob + FMath::Abs(Swing) * 6);
		FRotator Turn(0, 0, 0);
		if (Busy.IsSet())
		{
			Goal = Here.InverseTransformPosition(Busy.GetValue()).GetClampedToMaxSize(75);
			Turn = FRotator(0, -Sign * 35, 0);
		}
		else if (bAirborne || Dizziness > .3f)
		{
			Goal = FVector(4, Sign * 40, Lift + Tall + 12 + FMath::Sin(Clock * 26 + Side * UE_PI) * 9); // panic
			Turn = FRotator(80, 0, 0);
		}
		else if ((bWaving && Side) || bJoyful)
		{
			Goal = FVector(12, Sign * 36, Lift + Tall + 24);
			Turn = FRotator(80, 0, FMath::Sin(Clock * 14) * 28);
		}
		else if (bCross)
		{
			Goal = FVector(16, Sign * 24, Lift + 30 + FMath::Sin(Clock * 18 + Side * UE_PI) * 8);
		}
		else if (Talking > 0)
		{
			Goal += FVector(12, 0, 8 + FMath::Sin(Clock * 8 + Side) * 7);
		}
		const float Speed = Busy.IsSet() ? 30 : 14;
		Hands[Side]->SetRelativeLocation(FMath::VInterpTo(Hands[Side]->GetRelativeLocation(), Goal, DeltaTime, Speed));
		Hands[Side]->SetRelativeRotation(FMath::RInterpTo(Hands[Side]->GetRelativeRotation(), Turn, DeltaTime, 12));
	}
	for (int32 Side = 0; Side < Feet.Num(); ++Side)
	{
		const float Phase = Stride + Side * UE_PI;
		const float Kick = bAirborne ? .5f : Effort;
		Feet[Side]->SetRelativeLocation(FVector(2 + FMath::Sin(Phase) * 17 * Kick, Side ? 11 : -11, 6 + FMath::Max(0.0f, FMath::Cos(Phase)) * 11 * Kick + Hop + Dizziness * 14));
		Feet[Side]->SetRelativeRotation(FRotator(FMath::Cos(Phase) * 24 * Kick + Dizziness * 50, 0, 0));
	}
	if (Stars)
	{
		Stars->SetVisibility(bDizzy);
		Stars->SetRelativeLocation(Neck + FVector(-Dizziness * 30, 0, 46));
		Stars->SetRelativeRotation(FRotator(0, Clock * 200, 0));
	}
	if (Spinner) { Spinner->SetRelativeRotation(FRotator(0, Clock * (120 + Pace * 3 + (bAirborne ? 900 : 0)), 0)); }
}
