#include "Art/FFBits.h"
#include "Art/FFArt.h"
#include "FFTypes.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/World.h"

static constexpr int32 MostBits = 160;

AFFBits::AFFBits()
{
	PrimaryActorTick.bCanEverTick = true;
	SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
}

UStaticMeshComponent* AFFBits::Make()
{
	UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(this);
	C->SetupAttachment(GetRootComponent());
	C->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	C->SetCastShadow(false);
	C->RegisterComponent();
	return C;
}

void AFFBits::Burst(EFFBurst Kind, const FVector& At, int32 Amount, const FLinearColor& Tint)
{
	UFFArt* Art = UFFArt::Get(this);
	if (!Art) { return; }
	for (int32 Index = 0; Index < Amount; ++Index)
	{
		int32 Slot = Next;
		Next = (Next + 1) % MostBits;
		if (Slot >= Pool.Num())
		{
			Slot = Pool.Num();
			Pool.Add(Make());
			Bits.Add(FBit());
		}
		FBit& One = Bits[Slot];
		One = FBit();
		One.At = At;
		One.Turn = FRotator(0, FMath::FRandRange(0.0f, 360.0f), 0);
		const FVector Out = FMath::VRand();
		FName Mesh = TEXT("bit_puff");
		FLinearColor Paint = Tint;
		switch (Kind)
		{
		case EFFBurst::Puff:
			One.Going = Out * FMath::FRandRange(50.0f, 130.0f) + FVector(0, 0, 45);
			One.Life = FMath::FRandRange(.35f, .7f);
			One.Size = FMath::FRandRange(.5f, 1.2f);
			One.Drag = 4;
			break;
		case EFFBurst::Stars:
			Mesh = TEXT("bit_star");
			One.Going = Out * FMath::FRandRange(120.0f, 240.0f) + FVector(0, 0, 160);
			One.Spin = FRotator(0, 420, 0);
			One.Life = FMath::FRandRange(.5f, .9f);
			One.Size = FMath::FRandRange(.6f, 1.1f);
			One.Fall = 420;
			break;
		case EFFBurst::Shards:
			Mesh = TEXT("bit_shard");
			One.Going = Out * FMath::FRandRange(140.0f, 380.0f) + FVector(0, 0, 220);
			One.Spin = FRotator(FMath::FRandRange(-600.0f, 600.0f), FMath::FRandRange(-600.0f, 600.0f), 0);
			One.Life = FMath::FRandRange(1.2f, 2.2f);
			One.Size = FMath::FRandRange(.6f, 1.5f);
			One.Fall = static_cast<float>(-GetWorld()->GetGravityZ());
			break;
		case EFFBurst::Confetti:
			Mesh = TEXT("bit_confetti");
			Paint = UFFArt::Hue(static_cast<ff::Colour>(FMath::RandHelper(static_cast<int32>(ff::Colour::Count))));
			One.Going = FVector(Out.X * 230, Out.Y * 230, FMath::FRandRange(260.0f, 560.0f));
			One.Spin = FRotator(FMath::FRandRange(-500.0f, 500.0f), FMath::FRandRange(-500.0f, 500.0f), 200);
			One.Life = FMath::FRandRange(1.6f, 2.8f);
			One.Size = FMath::FRandRange(.9f, 1.5f);
			One.Fall = 420;
			One.Drag = 1.6f;
			break;
		case EFFBurst::Coins:
			Mesh = TEXT("bit_coin");
			One.Going = FVector(Out.X * 130, Out.Y * 130, FMath::FRandRange(330.0f, 520.0f));
			One.Spin = FRotator(0, 700, 0);
			One.Life = FMath::FRandRange(.8f, 1.2f);
			One.Size = 1.3f;
			One.Fall = 900;
			break;
		case EFFBurst::Lines: // spread evenly in a fan, like a noise in a comic
		{
			Mesh = TEXT("bit_line");
			const float Angle = 2 * UE_PI * (static_cast<float>(Index) + FMath::FRand() * .4f) / static_cast<float>(Amount);
			const FVector Away = FVector(FMath::Cos(Angle), FMath::Sin(Angle), .75).GetSafeNormal();
			One.At = At + Away * 24;
			One.Going = Away * 260;
			One.Turn = FRotationMatrix::MakeFromZ(Away).Rotator();
			One.Life = .32f;
			One.Drag = 5;
			break;
		}
		case EFFBurst::Notes:
			Mesh = TEXT("bit_note");
			One.Going = FVector(Out.X * 60, Out.Y * 60, FMath::FRandRange(70.0f, 130.0f));
			One.Spin = FRotator(0, 90, 0);
			One.Life = FMath::FRandRange(1.1f, 1.7f);
			One.Size = FMath::FRandRange(.8f, 1.3f);
			break;
		}
		Art->Dress(Pool[Slot], Mesh, Paint);
		Pool[Slot]->SetWorldLocationAndRotation(One.At, One.Turn);
		Pool[Slot]->SetWorldScale3D(FVector(.01));
		Pool[Slot]->SetVisibility(true);
	}
}

void AFFBits::Point(const FVector& At)
{
	UFFArt* Art = UFFArt::Get(this);
	if (!Art) { return; }
	if (!Arrow)
	{
		Arrow = Make();
		Art->Dress(Arrow, TEXT("pointer"));
	}
	PointAt = At;
	bPointing = true;
	Arrow->SetVisibility(true);
}

void AFFBits::StopPointing()
{
	if (bPointing && Arrow) { Arrow->SetVisibility(false); }
	bPointing = false;
}

void AFFBits::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	Clock += DeltaSeconds;
	if (bPointing && Arrow)
	{
		Arrow->SetWorldLocationAndRotation(PointAt + FVector(0, 0, 10 * FMath::Sin(Clock * 5)), FRotator(0, Clock * 90, 0));
	}
	for (int32 Index = 0; Index < Bits.Num(); ++Index)
	{
		FBit& One = Bits[Index];
		if (One.Life <= 0) { continue; }
		One.Age += DeltaSeconds;
		if (One.Age >= One.Life)
		{
			One.Life = 0;
			Pool[Index]->SetVisibility(false);
			continue;
		}
		One.Going = One.Going * FMath::Max(0.0f, 1 - One.Drag * DeltaSeconds) - FVector(0, 0, One.Fall * DeltaSeconds);
		One.At += One.Going * DeltaSeconds;
		if (One.At.Z < 2 && One.Going.Z < 0) // lies where it lands
		{
			One.At.Z = 2;
			One.Going = FVector::ZeroVector;
			One.Spin = FRotator(0, 0, 0);
		}
		One.Turn = FRotator(One.Turn.Pitch + One.Spin.Pitch * DeltaSeconds, One.Turn.Yaw + One.Spin.Yaw * DeltaSeconds, One.Turn.Roll + One.Spin.Roll * DeltaSeconds);
		const float Grown = FMath::Min(1.0f, One.Age / .07f) * FMath::Min(1.0f, (One.Life - One.Age) / (One.Life * .35f));
		Pool[Index]->SetWorldLocationAndRotation(One.At, One.Turn);
		Pool[Index]->SetWorldScale3D(FVector(FMath::Max(.01f, One.Size * Grown)));
	}
}
