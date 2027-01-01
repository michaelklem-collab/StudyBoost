#include "World/LPStation.h"
#include "Art/LPArt.h"
#include "Game/LPGameInstance.h"
#include "Game/LPGameState.h"
#include "Items/LPItem.h"
#include "LPPlace.h"
#include "Components/AudioComponent.h"
#include "Components/BoxComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/PostProcessComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/World.h"
#include "GameFramework/WorldSettings.h"

namespace S = lp::Station;
static constexpr float SlatGap = 65;

ALPStation::ALPStation()
{
	PrimaryActorTick.bCanEverTick = true;
	bReplicates = true;
	bAlwaysRelevant = true;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);
	// Made here, not in BeginPlay, so they have the same names everywhere and people can stand on them over a network.
	int32 Index = 0;
	for (const lp::Solid& Solid : S::Solids())
	{
		UBoxComponent* Box = CreateDefaultSubobject<UBoxComponent>(FName(*FString::Printf(TEXT("Solid%d"), Index++)));
		Box->SetupAttachment(Root);
		Box->SetRelativeLocation(FVector(Solid.X, Solid.Y, Solid.Z));
		Box->SetBoxExtent(FVector(Solid.HalfX, Solid.HalfY, Solid.HalfZ));
		Box->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
		Box->SetCollisionObjectType(ECC_WorldStatic);
		Box->SetCollisionResponseToAllChannels(ECR_Block);
		Solids.Add(Box);
	}
	Sun = CreateDefaultSubobject<UDirectionalLightComponent>(TEXT("Sun"));
	Sun->SetupAttachment(Root);
	Sun->SetRelativeRotation(FRotator(-42, -112, 0)); // slants in through the platform windows
	Sun->SetMobility(EComponentMobility::Movable);
	Sun->SetIntensity(9);
	Sun->SetLightColor(FLinearColor(1, .88f, .68f));
	Sun->bAtmosphereSunLight = true;
	Sky = CreateDefaultSubobject<USkyLightComponent>(TEXT("Sky"));
	Sky->SetupAttachment(Root);
	Sky->SetMobility(EComponentMobility::Movable);
	Sky->bRealTimeCapture = true;
	Sky->SetIntensity(1.6f);
	Air = CreateDefaultSubobject<USkyAtmosphereComponent>(TEXT("Air"));
	Air->SetupAttachment(Root);
	Outdoors = CreateDefaultSubobject<USceneComponent>(TEXT("Outdoors"));
	Outdoors->SetupAttachment(Root);
	const FVector2D Under[5] = {{-400, 110}, {0, 110}, {400, 110}, {-400, -560}, {400, -560}};
	for (int32 Lamp = 0; Lamp < 5; ++Lamp)
	{
		UPointLightComponent* Light = CreateDefaultSubobject<UPointLightComponent>(FName(*FString::Printf(TEXT("Lamp%d"), Lamp)));
		Light->SetupAttachment(Root);
		Light->SetRelativeLocation(FVector(Under[Lamp].X, Under[Lamp].Y, 300));
		Light->SetMobility(EComponentMobility::Movable);
		Light->IntensityUnits = ELightUnits::Lumens;
		Light->SetIntensity(9000);
		Light->SetAttenuationRadius(1100);
		Light->SetSourceRadius(14);
		Light->SetLightColor(FLinearColor(1, .82f, .58f));
		Light->SetCastShadows(Lamp == 1); // one is enough to ground things, and keeps it cheap
		Lamps.Add(Light);
	}
	UPostProcessComponent* Look = CreateDefaultSubobject<UPostProcessComponent>(TEXT("Look"));
	Look->SetupAttachment(Root);
	Look->bUnbound = true;
	Look->Settings.bOverride_AutoExposureSpeedDown = true;
	Look->Settings.AutoExposureSpeedDown = .25f; // eyes adjust slowly, so a power cut stays dark
	Look->Settings.bOverride_BloomIntensity = true;
	Look->Settings.BloomIntensity = .5f;
	Look->Settings.bOverride_VignetteIntensity = true;
	Look->Settings.VignetteIntensity = .25f;
	Look->Settings.bOverride_ColorSaturation = true;
	Look->Settings.ColorSaturation = FVector4(1.15, 1.15, 1.15, 1);
	Look->Settings.bOverride_ColorContrast = true;
	Look->Settings.ColorContrast = FVector4(1.06, 1.06, 1.06, 1);
	Look->Settings.bOverride_AmbientOcclusionIntensity = true;
	Look->Settings.AmbientOcclusionIntensity = .7f;
}

UStaticMeshComponent* ALPStation::Place(FName Mesh, const FVector& At, float Yaw)
{
	UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(this);
	C->SetupAttachment(Root);
	C->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	C->SetRelativeLocationAndRotation(At, FRotator(0, Yaw, 0));
	C->RegisterComponent();
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Dress(C, Mesh); }
	return C;
}

/** What the daylight is like. */
struct FLPLight { float Sun; FLinearColor SunColour; FRotator From; float Sky; float Lamp; FLinearColor LampColour; bool bAir; };
static const FLPLight& LightAt(lp::PlaceId Id)
{
	static const FLPLight Central = {9, FLinearColor(1, .88f, .68f), FRotator(-42, -112, 0), 1.6f, 9000, FLinearColor(1, .82f, .58f), true};
	static const FLPLight Night = {.7f, FLinearColor(.55f, .68f, 1), FRotator(-35, -105, 0), 1, 13000, FLinearColor(1, .74f, .45f), true};
	static const FLPLight Lunar = {9, FLinearColor(1, .98f, .94f), FRotator(-28, -125, 0), 1, 22000, FLinearColor(.92f, .96f, 1), false}; // no air, so the sky is black
	return Id == lp::PlaceId::NightExpress ? Night : Id == lp::PlaceId::Moon ? Lunar : Central;
}

void ALPStation::Build(lp::PlaceId Id)
{
	ULPArt* Art = ULPArt::Get(this);
	Here = Id;
	bBuilt = true;
	// Every machine sets this for itself. Objects, people and throws all follow from it.
	if (AWorldSettings* Settings = GetWorld()->GetWorldSettings())
	{
		Settings->bGlobalGravitySet = true;
		Settings->GlobalGravityZ = -980 * lp::GetPlace(static_cast<int32>(Id)).Gravity;
		Settings->bWorldGravitySet = true;
		Settings->WorldGravityZ = Settings->GlobalGravityZ;
	}
	if (!Art) { return; }
	for (UStaticMeshComponent* Old : Scenery) { if (Old) { Old->DestroyComponent(); } }
	for (UStaticMeshComponent* Old : View) { if (Old) { Old->DestroyComponent(); } }
	Scenery.Reset();
	View.Reset();
	Hanging.Reset();
	const FLPLight& Light = LightAt(Id);
	Sun->SetLightColor(Light.SunColour);
	Sun->SetRelativeRotation(Light.From);
	Air->SetVisibility(Light.bAir);
	for (UPointLightComponent* Lamp : Lamps) { Lamp->SetLightColor(Light.LampColour); }
	for (const lp::Outside& Thing : lp::ViewFrom(Id))
	{
		UStaticMeshComponent* C = Place(FName(UTF8_TO_TCHAR(Thing.Mesh)), FVector(Thing.X, Thing.Y, Thing.Z), Thing.Yaw);
		C->AttachToComponent(Outdoors, FAttachmentTransformRules::KeepRelativeTransform);
		C->SetRelativeScale3D(FVector(Thing.Size));
		C->SetCastShadow(false); // the sky goes all the way round, and would put the sun out
		View.Add(C);
	}
	Art->Theme = Id;
	for (const lp::Piece& Piece : lp::PiecesAt(Id))
	{
		const FName Mesh(UTF8_TO_TCHAR(Piece.Mesh));
		if (Mesh == TEXT("board")) { continue; } // a fixture of its own
		UStaticMeshComponent* C = Place(Mesh, FVector(Piece.X, Piece.Y, Piece.Z), Piece.Yaw);
		if (Mesh == TEXT("roof") || Mesh == TEXT("lamp")) { C->SetCastShadow(false); } // let the daylight in
		if (Mesh == TEXT("lamp")) { Hanging.Add(C); }
		Scenery.Add(C);
	}
	Art->Theme = lp::PlaceId::Central;
}

void ALPStation::MoveView(float DeltaSeconds, float Lean)
{
	if (!lp::GetPlace(static_cast<int32>(Here)).bSways)
	{
		for (UStaticMeshComponent* Lamp : Hanging) { Lamp->SetRelativeRotation(FRotator(0, 0, 0)); }
		Outdoors->SetRelativeRotation(FRotator(0, 0, 0));
		return;
	}
	Travelled = FMath::Fmod(Travelled + DeltaSeconds * 1500, lp::ViewLength);
	const std::vector<lp::Outside>& Things = lp::ViewFrom(Here);
	for (int32 Index = 0; Index < View.Num(); ++Index)
	{
		const lp::Outside& Thing = Things[static_cast<size_t>(Index)];
		if (!Thing.bPasses) { continue; }
		float X = Thing.X - Travelled;
		if (X < -lp::ViewLength / 2) { X += lp::ViewLength; }
		View[Index]->SetRelativeLocation(FVector(X, Thing.Y, Thing.Z));
	}
	// The floor stays level and the world tips, which is how it feels from inside.
	Outdoors->SetRelativeRotation(FRotator(-4 * Lean, 0, 0));
	Swing = FMath::FInterpTo(Swing, Lean, DeltaSeconds, 3);
	for (int32 Index = 0; Index < Hanging.Num(); ++Index)
	{
		Hanging[Index]->SetRelativeRotation(FRotator(14 * Swing + 1.6f * FMath::Sin(Travelled * .012f + Index), 0, 0));
	}
	const bool bLeaning = FMath::Abs(Lean) > .03f;
	if (ULPArt* Art = bLeaning && !bWasLeaning ? ULPArt::Get(this) : nullptr) { Art->Play2D(this, TEXT("creak"), .55f, .8f); }
	bWasLeaning = bLeaning;
}

void ALPStation::BeginPlay()
{
	Super::BeginPlay();
	const ULPGameInstance* Game = GetGameInstance<ULPGameInstance>();
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	// The menu shows wherever this player last worked. In a shift, the host says.
	Build(static_cast<lp::PlaceId>(State ? State->Place : Game ? FMath::Clamp(Game->Profile.Place, 0, 2) : 0));
	ULPArt* Art = ULPArt::Get(this);
	if (!Art) { return; }
	for (int32 Index = 0; Index < 16; ++Index) { Slats.Add(Place(TEXT("belt_slat"), FVector(S::BeltFrom, S::BeltY, S::BeltTop + .6f), 0)); }
	Train = Place(TEXT("train"), FVector(-6000, S::TrackY, -10), 0);
	MinuteHand = Place(TEXT("clock_hand"), FVector(0, 523, 345), -90);
	HourHand = Place(TEXT("clock_hand"), FVector(0, 524, 345), -90);
	HourHand->SetRelativeScale3D(FVector(1, 1.2f, .7f));
	RoomSound = Art->Loop(this, TEXT("room"), nullptr, 1);
	BeltSound = Art->Loop(this, TEXT("belt"), Slats[8], 1);
	Music = Art->Loop(this, TEXT("music"), nullptr, 1);
	MusicRush = Art->Loop(this, TEXT("music_rush"), nullptr, .01f);
}

void ALPStation::EndPlay(const EEndPlayReason::Type Reason)
{
	for (UAudioComponent* Audio : {RoomSound.Get(), BeltSound.Get(), Music.Get(), MusicRush.Get()})
	{
		if (Audio) { Audio->Stop(); }
	}
	Super::EndPlay(Reason);
}

void ALPStation::TrainArrives()
{
	TrainTime = 0;
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Play2D(this, TEXT("train"), .9f, 1); }
}

void ALPStation::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	ULPArt* Art = ULPArt::Get(this);
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	if (State && (!bBuilt || static_cast<lp::PlaceId>(State->Place) != Here)) { Build(static_cast<lp::PlaceId>(State->Place)); }
	if (!Art || !Train) { return; }
	const FLPLight& Light = LightAt(Here);
	MoveView(DeltaSeconds, State ? State->LeanNow() : lp::GetPlace(static_cast<int32>(Here)).bSways ? lp::Lean(GetWorld()->GetTimeSeconds()) : 0);
	const bool bPower = !State || State->bPower;

	const float Belt = State ? State->BeltSpeedNow() : 60;
	BeltOffset = FMath::Fmod(BeltOffset + Belt * DeltaSeconds, SlatGap);
	for (int32 Index = 0; Index < Slats.Num(); ++Index)
	{
		const float X = S::BeltFrom + BeltOffset + Index * SlatGap;
		Slats[Index]->SetRelativeLocation(FVector(X, S::BeltY, S::BeltTop + .6f));
		Slats[Index]->SetVisibility(X < S::BeltTo - 8);
	}

	// In fast, stop a moment, out fast.
	TrainTime += DeltaSeconds;
	const float In = FMath::Clamp(TrainTime / 2.2f, 0.0f, 1.0f), Out = FMath::Clamp((TrainTime - 3.6f) / 2.4f, 0.0f, 1.0f);
	const float X = FMath::Lerp(-3200.0f, 60.0f, 1 - FMath::Pow(1 - In, 3.0f)) + 3400 * FMath::Pow(Out, 3.0f);
	Train->SetRelativeLocation(FVector(X, S::TrackY, -10 + FMath::Sin(TrainTime * 21) * 1.5f));
	Train->SetVisibility(TrainTime < 6);

	// The wall clock is the shift timer.
	const float Through = State ? State->ShiftFraction() : .3f;
	MinuteHand->SetRelativeRotation(FRotator(0, -90, -Through * 360));
	HourHand->SetRelativeRotation(FRotator(0, -90, -(240 + Through * 30)));

	const float Flicker = !bPower ? 0 : State && State->bFlicker && FMath::FRand() < .25f ? .3f : 1;
	Brightness = FMath::FInterpTo(Brightness, Flicker, DeltaSeconds, bPower ? 22 : 14);
	const bool bParty = bPower && ALPItem::IsPartyNear(GetWorld(), FVector(0, 0, 100));
	PartyClock += DeltaSeconds;
	for (int32 Index = 0; Index < Lamps.Num(); ++Index)
	{
		Lamps[Index]->SetIntensity(Light.Lamp * Brightness);
		// One colour each, changing places on the beat.
		const int32 Turn = (Index + static_cast<int32>(PartyClock * 2.2f)) % 5;
		if (bParty) { Lamps[Index]->SetLightColor(ULPArt::Hue(static_cast<lp::Colour>(Turn))); }
		else if (bWasParty) { Lamps[Index]->SetLightColor(Light.LampColour); }
	}
	bWasParty = bParty;
	Sun->SetIntensity(FMath::Lerp(Light.Sun * .06f, Light.Sun, Brightness));
	Sky->SetIntensity(FMath::Lerp(Light.Sky * .16f, Light.Sky, Brightness));

	const bool bOpen = State && State->Phase == ELPPhase::Open;
	const float Trouble = !State || !bOpen ? 0 : State->Event != 255 ? 1 : State->SecondsLeft() < 45 ? .8f : 0;
	Rush = FMath::FInterpTo(Rush, Trouble, DeltaSeconds, 1.2f);
	if (Music) { Music->SetVolumeMultiplier(FMath::Max(.001f, Art->MusicVolume * (bParty ? .05f : bPower ? 1 : .15f))); }
	if (MusicRush) { MusicRush->SetVolumeMultiplier(FMath::Max(.001f, Art->MusicVolume * Rush * (bParty ? .05f : bPower ? 1 : .4f))); }
	if (RoomSound) { RoomSound->SetVolumeMultiplier(FMath::Max(.001f, Art->EffectsVolume)); }
	if (BeltSound)
	{
		BeltSound->SetVolumeMultiplier(FMath::Max(.001f, Art->EffectsVolume * (Belt > 1 ? 1 : 0)));
		BeltSound->SetPitchMultiplier(FMath::Clamp(Belt / 90, .5f, 2.2f));
	}
}
