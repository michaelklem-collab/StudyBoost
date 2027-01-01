#include "Game/LPPlayerController.h"
#include "Game/LPGameInstance.h"
#include "Game/LPGameMode.h"
#include "Game/LPGameState.h"
#include "Game/LPInput.h"
#include "People/LPCharacter.h"
#include "UI/LPHud.h"
#include "UI/LPScreens.h"
#include "World/LPFixtures.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Engine/GameViewportClient.h"
#include "Engine/LocalPlayer.h"
#include "Engine/World.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "InputAction.h"
#include "InputMappingContext.h"

void ALPScreenController::BeginPlay()
{
	Super::BeginPlay();
	UGameViewportClient* Viewport = GetWorld()->GetGameViewport();
	if (IsLocalController() && Viewport)
	{
		SAssignNew(Screens, SLPScreens).Player(this);
		Viewport->AddViewportWidgetContent(Screens.ToSharedRef(), 10);
		SetInputMode(FInputModeGameOnly());
	}
}

void ALPScreenController::EndPlay(const EEndPlayReason::Type Reason)
{
	UGameViewportClient* Viewport = GetWorld() ? GetWorld()->GetGameViewport() : nullptr;
	if (Screens && Viewport) { Viewport->RemoveViewportWidgetContent(Screens.ToSharedRef()); }
	Screens.Reset();
	Super::EndPlay(Reason);
}

ELPScreen ALPScreenController::Current() const { return Screens ? Screens->Current() : ELPScreen::None; }

void ALPScreenController::Open(ELPScreen Screen)
{
	if (!Screens) { return; }
	Screens->Show(Screen);
	FlushPressedKeys(); // or whatever was held would stay held
	FInputModeUIOnly Mode;
	Mode.SetWidgetToFocus(Screens);
	SetInputMode(Mode);
	SetShowMouseCursor(true);
	// Only stops time when nobody else is relying on it.
	if (GetNetMode() == NM_Standalone && Screen == ELPScreen::Pause) { SetPause(true); }
}

void ALPScreenController::CloseScreens()
{
	if (!Screens) { return; }
	Screens->Show(ELPScreen::None);
	SetInputMode(FInputModeGameOnly());
	SetShowMouseCursor(false);
	if (GetNetMode() == NM_Standalone) { SetPause(false); }
}

void ALPScreenController::ApplySettings()
{
	if (ULPGameInstance* Game = GetGameInstance<ULPGameInstance>())
	{
		Game->ApplySound();
		Game->Store();
	}
}

void ALPPlayerController::PostInitializeComponents()
{
	Super::PostInitializeComponents();
	Actions = NewObject<ULPInput>(this);
	const ULPGameInstance* Game = GetGameInstance<ULPGameInstance>();
	Actions->Build(Game && Game->Settings() ? Game->Settings()->Keys : TMap<FName, FKey>());
}

void ALPPlayerController::BeginPlay()
{
	Super::BeginPlay();
	UGameViewportClient* Viewport = GetWorld()->GetGameViewport();
	if (IsLocalController() && Viewport)
	{
		SAssignNew(Hud, SLPHud).Player(this);
		Viewport->AddViewportWidgetContent(Hud.ToSharedRef(), 5);
	}
}

void ALPPlayerController::EndPlay(const EEndPlayReason::Type Reason)
{
	UGameViewportClient* Viewport = GetWorld() ? GetWorld()->GetGameViewport() : nullptr;
	if (Hud && Viewport) { Viewport->RemoveViewportWidgetContent(Hud.ToSharedRef()); }
	Hud.Reset();
	Super::EndPlay(Reason);
}

void ALPPlayerController::SetupInputComponent()
{
	Super::SetupInputComponent();
	const ULocalPlayer* Local = GetLocalPlayer();
	UEnhancedInputLocalPlayerSubsystem* Keys = Local ? Local->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>() : nullptr;
	if (Keys && Actions) { Keys->AddMappingContext(Actions->Context, 0); }
	UEnhancedInputComponent* Bindings = Cast<UEnhancedInputComponent>(InputComponent);
	if (Bindings && Actions) { Bindings->BindAction(Actions->Pause, ETriggerEvent::Started, this, &ALPPlayerController::OnPause); }
}

void ALPPlayerController::ApplySettings()
{
	Super::ApplySettings();
	const ULPGameInstance* Game = GetGameInstance<ULPGameInstance>();
	if (Actions && Game && Game->Settings()) { Actions->Build(Game->Settings()->Keys); }
	const ULocalPlayer* Local = GetLocalPlayer();
	if (UEnhancedInputLocalPlayerSubsystem* Keys = Local ? Local->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>() : nullptr) { Keys->RequestRebuildControlMappings(); }
	if (ALPCharacter* Me = Cast<ALPCharacter>(GetPawn())) { Me->ApplyView(); }
}

void ALPPlayerController::OnPause() { Open(ELPScreen::Pause); }

bool ALPPlayerController::OpensScreen(const AActor* What)
{
	if (!What || !What->IsA<ALPBoard>()) { return false; }
	Open(ELPScreen::Catalogue);
	return true;
}

void ALPPlayerController::PlayerTick(float DeltaTime)
{
	Super::PlayerTick(DeltaTime);
	// The report opens itself when a shift ends.
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	const uint8 Phase = State ? static_cast<uint8>(State->Phase) : 0;
	if (State && Phase != LastPhase)
	{
		LastPhase = Phase;
		if (State->Phase == ELPPhase::Report)
		{
			Open(ELPScreen::Report);
			ULPGameInstance* Instance = GetGameInstance<ULPGameInstance>();
			if (Instance && Instance->Settings()) // they've done a shift, so they know the keys
			{
				Instance->Settings()->bSeenHelp = true;
				Instance->Store();
			}
		}
		else if (Current() == ELPScreen::Report || Current() == ELPScreen::Catalogue) { CloseScreens(); }
	}
	// Put on the hat they last chose. Done here because the body can arrive after the controller.
	ALPCharacter* Me = Cast<ALPCharacter>(GetPawn());
	const ULPGameInstance* Game = GetGameInstance<ULPGameInstance>();
	if (Me && Dressed.Get() != Me && Me->IsLocallyControlled() && State && Game)
	{
		Dressed = Me;
		Me->ApplyView();
		Me->ServerWear(static_cast<int8>(Game->Profile.Hat));
	}
}

void ALPPlayerController::ServerBuy_Implementation(uint8 Upgrade)
{
	ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>();
	if (Mode && Upgrade < static_cast<uint8>(lp::UpgradeId::Count)) { Mode->Buy(static_cast<lp::UpgradeId>(Upgrade)); }
}

void ALPPlayerController::ServerGo_Implementation(uint8 Place)
{
	if (ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>()) { Mode->MoveTo(Place); }
}

void ALPPlayerController::Wear(int32 Upgrade)
{
	if (ULPGameInstance* Game = GetGameInstance<ULPGameInstance>())
	{
		Game->Profile.Hat = Upgrade;
		Game->Store();
	}
	if (ALPCharacter* Me = Cast<ALPCharacter>(GetPawn())) { Me->ServerWear(static_cast<int8>(Upgrade)); }
}

void ALPMenuController::BeginPlay()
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
	Open(ELPScreen::Main);
}

void ALPMenuController::PlayerTick(float DeltaTime)
{
	Super::PlayerTick(DeltaTime);
	Drift += DeltaTime;
	if (View) { View->SetActorRotation(FRotator(-9 + 1.2f * FMath::Sin(Drift * .21f), 142 + 7 * FMath::Sin(Drift * .13f), 0)); }
}
