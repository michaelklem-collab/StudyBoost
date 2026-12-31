#include "People/LPCustomer.h"
#include "Art/LPArt.h"
#include "Game/LPGameMode.h"
#include "Game/LPGameState.h"
#include "Items/LPItem.h"
#include "LPCatalog.h"
#include "LPLayout.h"
#include "People/LPFigure.h"
#include "Camera/PlayerCameraManager.h"
#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/TextRenderComponent.h"
#include "Engine/World.h"
#include "Kismet/GameplayStatics.h"
#include "Net/UnrealNetwork.h"

namespace S = lp::Station;

ALPCustomer::ALPCustomer()
{
	PrimaryActorTick.bCanEverTick = true;
	bReplicates = true;
	Capsule = CreateDefaultSubobject<UCapsuleComponent>(TEXT("Capsule"));
	Capsule->InitCapsuleSize(38, 80);
	Capsule->SetCollisionEnabled(ECollisionEnabled::QueryOnly);
	Capsule->SetCollisionResponseToAllChannels(ECR_Ignore);
	Capsule->SetCollisionResponseToChannel(ECC_Visibility, ECR_Block);
	SetRootComponent(Capsule);
	Figure = CreateDefaultSubobject<ULPFigure>(TEXT("Figure"));
	Figure->SetupAttachment(Capsule);
	Figure->SetRelativeLocation(FVector(0, 0, -80));
	Figure->SetRelativeScale3D(FVector(S::CustomerScale));
	Bubble = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Bubble"));
	Bubble->SetupAttachment(Capsule);
	Bubble->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Bubble->SetCastShadow(false);
	Bubble->SetVisibility(false);
	Words = CreateDefaultSubobject<UTextRenderComponent>(TEXT("Words"));
	Words->SetupAttachment(Bubble);
	Words->SetRelativeLocation(FVector(3, 0, 0));
	Words->SetHorizontalAlignment(EHTA_Center);
	Words->SetVerticalAlignment(EVRTA_TextCenter);
	Words->SetWorldSize(15);
	Words->SetTextRenderColor(FColor(43, 45, 66));
	Words->SetVisibility(false);
}

void ALPCustomer::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPCustomer, Persona);
	DOREPLIFETIME(ALPCustomer, Tint);
	DOREPLIFETIME(ALPCustomer, Skin);
	DOREPLIFETIME(ALPCustomer, Window);
	DOREPLIFETIME(ALPCustomer, Path);
	DOREPLIFETIME(ALPCustomer, Mood);
	DOREPLIFETIME(ALPCustomer, Speech);
	DOREPLIFETIME(ALPCustomer, SpeechCount);
	DOREPLIFETIME(ALPCustomer, SpeechVoice);
}

void ALPCustomer::BeginPlay()
{
	Super::BeginPlay();
	const std::vector<lp::Persona>& All = lp::Personas();
	const bool bInspector = Persona < 0 || Persona >= static_cast<int32>(All.size());
	const FName Who(bInspector ? "inspector" : All[static_cast<size_t>(Persona)].Id);
	const bool bGhost = Who == TEXT("ghost");
	Figure->Build(Who, ULPArt::Hue(static_cast<lp::Colour>(Tint % 6)), ULPArt::SkinTone(bGhost ? 5 : Skin % 5), NAME_None);
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Dress(Bubble, TEXT("bubble")); }
	PlaceOnRoute();
}

float ALPCustomer::ServerNow() const
{
	const AGameStateBase* State = GetWorld()->GetGameState();
	return State ? static_cast<float>(State->GetServerWorldTimeSeconds()) : 0;
}

void ALPCustomer::StartWalk(const TArray<FVector>& Route, float Speed, float EndYaw)
{
	Path.Route.Reset();
	for (const FVector& Point : Route) { Path.Route.Add(Point); }
	Path.Start = ServerNow();
	Path.Speed = Speed;
	Path.EndYaw = EndYaw;
	ForceNetUpdate();
}

void ALPCustomer::SendTo(int32 InWindow, float Hurry)
{
	Window = static_cast<int8>(InWindow);
	const float X = S::WindowX[InWindow];
	StartWalk({FVector(S::DoorIn.X, S::DoorIn.Y, 80), FVector(X, S::DoorIn.Y, 80), FVector(X, S::QueueY, 80)}, 230 * Hurry, 90);
}

void ALPCustomer::SendInspector()
{
	Window = -1;
	StartWalk({FVector(S::DoorIn.X, S::DoorIn.Y, 80), FVector(-150, S::DoorIn.Y, 80), FVector(-150, S::QueueY, 80)}, 150, 90);
}

float ALPCustomer::WalkTime() const
{
	double Length = 0;
	for (int32 Index = 1; Index < Path.Route.Num(); ++Index) { Length += FVector::Dist(Path.Route[Index - 1], Path.Route[Index]); }
	return static_cast<float>(Length) / FMath::Max(Path.Speed, 1.0f);
}

bool ALPCustomer::HasArrived() const { return Path.Route.Num() > 0 && ServerNow() - Path.Start >= WalkTime(); }

void ALPCustomer::PlaceOnRoute()
{
	if (Path.Route.Num() == 0) { return; }
	double Left = FMath::Max(0.0f, ServerNow() - Path.Start) * Path.Speed;
	for (int32 Index = 1; Index < Path.Route.Num(); ++Index)
	{
		const FVector From = Path.Route[Index - 1], To = Path.Route[Index];
		const double Length = FVector::Dist(From, To);
		if (Left < Length)
		{
			const FVector Way = (To - From) / FMath::Max(Length, 1.0);
			const FRotator Facing = FMath::RInterpTo(GetActorRotation(), Way.Rotation(), GetWorld()->GetDeltaSeconds(), 9);
			SetActorLocationAndRotation(From + Way * Left, Facing);
			Figure->Velocity = Way * Path.Speed;
			return;
		}
		Left -= Length;
	}
	SetActorLocationAndRotation(Path.Route.Last(), FMath::RInterpTo(GetActorRotation(), FRotator(0, Path.EndYaw, 0), GetWorld()->GetDeltaSeconds(), 9));
	Figure->Velocity = FVector::ZeroVector;
}

void ALPCustomer::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	PlaceOnRoute();
	Figure->bCross = Mood == ELPMood::Cross;
	Figure->bJoyful = Mood == ELPMood::Happy || (Mood != ELPMood::Cross && ALPItem::IsPartyNear(GetWorld(), GetActorLocation()));
	SpeechLeft -= DeltaSeconds;
	const bool bShown = SpeechLeft > 0;
	if (Bubble->IsVisible() != bShown)
	{
		Bubble->SetVisibility(bShown);
		Words->SetVisibility(bShown);
	}
	if (bShown)
	{
		if (const APlayerCameraManager* Camera = UGameplayStatics::GetPlayerCameraManager(this, 0))
		{
			const FVector At = Figure->Crown() + FVector(0, 0, 62);
			Bubble->SetWorldLocationAndRotation(At, FRotator(0, (Camera->GetCameraLocation() - At).Rotation().Yaw, 0));
		}
	}
	if (HasAuthority() && LeaveAt >= 0 && GetWorld()->GetTimeSeconds() > LeaveAt)
	{
		if (!bLeaving)
		{
			bLeaving = true;
			LeaveAt = -1;
			const FVector Here = GetActorLocation();
			StartWalk({Here, FVector(Here.X, S::DoorOut.Y, 80), FVector(S::DoorOut.X, S::DoorOut.Y, 80)}, Mood == ELPMood::Cross ? 260 : 210, 0);
			LeaveAt = GetWorld()->GetTimeSeconds() + WalkTime();
		}
		else
		{
			Destroy();
		}
	}
}

void ALPCustomer::Leave(float Delay)
{
	if (LeaveAt < 0) { LeaveAt = GetWorld()->GetTimeSeconds() + Delay; }
}

void ALPCustomer::SetMood(ELPMood NewMood) { Mood = NewMood; }

void ALPCustomer::Say(const FString& NewWords, FName Voice)
{
	Speech = NewWords;
	SpeechVoice = Voice;
	++SpeechCount;
	OnRep_Words();
}

static FString Wrap(const FString& Text, int32 Width)
{
	TArray<FString> Parts;
	Text.ParseIntoArray(Parts, TEXT(" "));
	FString Out;
	int32 Column = 0;
	for (const FString& Part : Parts)
	{
		if (Column > 0 && Column + Part.Len() > Width) { Out += TEXT("\n"); Column = 0; }
		else if (Column > 0) { Out += TEXT(" "); ++Column; }
		Out += Part;
		Column += Part.Len();
	}
	return Out;
}

void ALPCustomer::OnRep_Words()
{
	if (SpeechCount == LastSpoken) { return; }
	LastSpoken = SpeechCount;
	const FString Lines = Wrap(Speech, 24);
	TArray<FString> Rows;
	Lines.ParseIntoArrayLines(Rows);
	Words->SetWorldSize(Rows.Num() > 4 ? 12.5f : 15);
	Words->SetText(FText::FromString(Lines));
	SpeechLeft = 3.0f + Speech.Len() * .05f;
	Figure->Talking = FMath::Min(2.4f, .8f + Speech.Len() * .02f);
	const std::vector<lp::Persona>& All = lp::Personas();
	const float Pitch = Persona >= 0 && Persona < static_cast<int32>(All.size()) ? All[static_cast<size_t>(Persona)].Pitch : .85f;
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Play(this, SpeechVoice, GetActorLocation(), .9f, Pitch * FMath::FRandRange(.95f, 1.05f)); }
}

FText ALPCustomer::Prompt(const ALPCharacter* By) const
{
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	const FLPRequest* Request = State && State->Requests.IsValidIndex(Window) ? &State->Requests[Window] : nullptr;
	return Mood == ELPMood::Waiting && Request && Request->bBusy && Request->bMore ? NSLOCTEXT("LP", "AskMore", "Ask for another clue (costs patience)") : FText::GetEmpty();
}

void ALPCustomer::Use(ALPCharacter* By)
{
	if (ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>()) { Mode->AskMore(Window); }
}
