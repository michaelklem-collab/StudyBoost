#include "Game/FFPlayerController.h"
#include "Game/FFGameInstance.h"
#include "Game/FFGameMode.h"
#include "Game/FFGameState.h"
#include "Game/FFInput.h"
#include "People/FFCharacter.h"
#include "UI/FFHud.h"
#include "UI/FFScreens.h"
#include "World/FFFixtures.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Engine/GameViewportClient.h"
#include "Engine/LocalPlayer.h"
#include "Engine/World.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "InputAction.h"
#include "InputMappingContext.h"

void AFFScreenController::BeginPlay()
{
	Super::BeginPlay();
	UGameViewportClient* Viewport = GetWorld()->GetGameViewport();
	if (IsLocalController() && Viewport)
	{
		SAssignNew(Screens, SFFScreens).Player(this);
		Viewport->AddViewportWidgetContent(Screens.ToSharedRef(), 10);
		SetInputMode(FInputModeGameOnly());
	}
}

void AFFScreenController::EndPlay(const EEndPlayReason::Type Reason)
{
	UGameViewportClient* Viewport = GetWorld() ? GetWorld()->GetGameViewport() : nullptr;
	if (Screens && Viewport) { Viewport->RemoveViewportWidgetContent(Screens.ToSharedRef()); }
	Screens.Reset();
	Super::EndPlay(Reason);
}

EFFScreen AFFScreenController::Current() const { return Screens ? Screens->Current() : EFFScreen::None; }

void AFFScreenController::Open(EFFScreen Screen)
{
	if (!Screens) { return; }
	Screens->Show(Screen);
	FlushPressedKeys(); // or whatever was held would stay held
	FInputModeUIOnly Mode;
	Mode.SetWidgetToFocus(Screens);
	SetInputMode(Mode);
	SetShowMouseCursor(true);
	// Only stops time when nobody else is relying on it.
	if (GetNetMode() == NM_Standalone && Screen == EFFScreen::Pause) { SetPause(true); }
}

void AFFScreenController::CloseScreens()
{
	if (!Screens) { return; }
	Screens->Show(EFFScreen::None);
	SetInputMode(FInputModeGameOnly());
	SetShowMouseCursor(false);
	if (GetNetMode() == NM_Standalone) { SetPause(false); }
}

void AFFScreenController::ApplySettings()
{
	if (UFFGameInstance* Game = GetGameInstance<UFFGameInstance>())
	{
		Game->ApplySound();
		Game->Store();
	}
}

void AFFPlayerController::PostInitializeComponents()
{
	Super::PostInitializeComponents();
	Actions = NewObject<UFFInput>(this);
	const UFFGameInstance* Game = GetGameInstance<UFFGameInstance>();
	Actions->Build(Game && Game->Settings() ? Game->Settings()->Keys : TMap<FName, FKey>());
}

void AFFPlayerController::BeginPlay()
{
	Super::BeginPlay();
	UGameViewportClient* Viewport = GetWorld()->GetGameViewport();
	if (IsLocalController() && Viewport)
	{
		SAssignNew(Hud, SFFHud).Player(this);
		Viewport->AddViewportWidgetContent(Hud.ToSharedRef(), 5);
	}
}

void AFFPlayerController::EndPlay(const EEndPlayReason::Type Reason)
{
	UGameViewportClient* Viewport = GetWorld() ? GetWorld()->GetGameViewport() : nullptr;
	if (Hud && Viewport) { Viewport->RemoveViewportWidgetContent(Hud.ToSharedRef()); }
	Hud.Reset();
	Super::EndPlay(Reason);
}

void AFFPlayerController::SetupInputComponent()
{
	Super::SetupInputComponent();
	const ULocalPlayer* Local = GetLocalPlayer();
	UEnhancedInputLocalPlayerSubsystem* Keys = Local ? Local->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>() : nullptr;
	if (Keys && Actions) { Keys->AddMappingContext(Actions->Context, 0); }
	UEnhancedInputComponent* Bindings = Cast<UEnhancedInputComponent>(InputComponent);
	if (Bindings && Actions) { Bindings->BindAction(Actions->Pause, ETriggerEvent::Started, this, &AFFPlayerController::OnPause); }
}

void AFFPlayerController::ApplySettings()
{
	Super::ApplySettings();
	const UFFGameInstance* Game = GetGameInstance<UFFGameInstance>();
	if (Actions && Game && Game->Settings()) { Actions->Build(Game->Settings()->Keys); }
	const ULocalPlayer* Local = GetLocalPlayer();
	if (UEnhancedInputLocalPlayerSubsystem* Keys = Local ? Local->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>() : nullptr) { Keys->RequestRebuildControlMappings(); }
	if (AFFCharacter* Me = Cast<AFFCharacter>(GetPawn())) { Me->ApplyView(); }
}

void AFFPlayerController::OnPause() { Open(EFFScreen::Pause); }

bool AFFPlayerController::OpensScreen(const AActor* What)
{
	if (!What || !What->IsA<AFFBoard>()) { return false; }
	Open(EFFScreen::Catalogue);
	return true;
}

void AFFPlayerController::PlayerTick(float DeltaTime)
{
	Super::PlayerTick(DeltaTime);
	// The report opens itself when a shift ends.
	const AFFGameState* State = GetWorld()->GetGameState<AFFGameState>();
	const uint8 Phase = State ? static_cast<uint8>(State->Phase) : 0;
	if (State && Phase != LastPhase)
	{
		LastPhase = Phase;
		if (State->Phase == EFFPhase::Report)
		{
			Open(EFFScreen::Report);
			UFFGameInstance* Instance = GetGameInstance<UFFGameInstance>();
			if (Instance && Instance->Settings()) // they've done a shift, so they know the keys
			{
				Instance->Settings()->bSeenHelp = true;
				Instance->Store();
			}
		}
		else if (Current() == EFFScreen::Report || Current() == EFFScreen::Catalogue) { CloseScreens(); }
	}
	// Put on the hat they last chose. Done here because the body can arrive after the controller.
	AFFCharacter* Me = Cast<AFFCharacter>(GetPawn());
	const UFFGameInstance* Game = GetGameInstance<UFFGameInstance>();
	if (Me && Dressed.Get() != Me && Me->IsLocallyControlled() && State && Game)
	{
		Dressed = Me;
		Me->ApplyView();
		Me->ServerWear(static_cast<int8>(Game->Profile.Hat));
	}
}

void AFFPlayerController::ServerBuy_Implementation(uint8 Upgrade)
{
	AFFGameMode* Mode = GetWorld()->GetAuthGameMode<AFFGameMode>();
	if (Mode && Upgrade < static_cast<uint8>(ff::UpgradeId::Count)) { Mode->Buy(static_cast<ff::UpgradeId>(Upgrade)); }
}

void AFFPlayerController::ServerGo_Implementation(uint8 Place)
{
	if (AFFGameMode* Mode = GetWorld()->GetAuthGameMode<AFFGameMode>()) { Mode->MoveTo(Place); }
}

void AFFPlayerController::Wear(int32 Upgrade)
{
	if (UFFGameInstance* Game = GetGameInstance<UFFGameInstance>())
	{
		Game->Profile.Hat = Upgrade;
		Game->Store();
	}
	if (AFFCharacter* Me = Cast<AFFCharacter>(GetPawn())) { Me->ServerWear(static_cast<int8>(Upgrade)); }
}

void AFFMenuController::BeginPlay()
{
	Super::BeginPlay();
	if (!IsLocalController()) { return; }
	ACameraActor* Camera = GetWorld()->SpawnActor<ACameraActor>(ACameraActor::StaticClass(), FTransform(FRotator(-9, 142, 0), FVector(560, -170, 235)));
	if (Camera)
	{
		Camera->GetCameraComponent()->SetFieldOfView(80);
		Camera->GetCameraComponent()->SetConstraintAspectRatio(false);
		View = Camera;
		SetViewTarget(Camera);
	}
	Open(EFFScreen::Main);
}

void AFFMenuController::PlayerTick(float DeltaTime)
{
	Super::PlayerTick(DeltaTime);
	Drift += DeltaTime;
	if (View) { View->SetActorRotation(FRotator(-9 + 1.2f * FMath::Sin(Drift * .21f), 142 + 7 * FMath::Sin(Drift * .13f), 0)); }
}
