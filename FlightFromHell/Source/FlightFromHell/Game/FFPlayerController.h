#pragma once
#include "FlightFromHell.h"
#include "GameFramework/PlayerController.h"
#include "FFPlayerController.generated.h"

class SFFHud;
class SFFScreens;
class UFFInput;

/** Full-screen pages. Everything else is drawn over the game by SFFHud. */
enum class EFFScreen : uint8 { None, Main, Friends, Settings, Controls, Pause, Catalogue, Report };

/** Shared by the menu and the game: opening and closing pages, and who has the mouse while they're open. */
UCLASS(Abstract)
class AFFScreenController : public APlayerController
{
	GENERATED_BODY()

public:
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;

	void Open(EFFScreen Screen);
	void CloseScreens();
	EFFScreen Current() const;
	/** After the player changes a key or a setting. */
	virtual void ApplySettings();

protected:
	TSharedPtr<SFFScreens> Screens;
};

UCLASS()
class AFFPlayerController : public AFFScreenController
{
	GENERATED_BODY()

public:
	virtual void PostInitializeComponents() override;
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;
	virtual void SetupInputComponent() override;
	virtual void PlayerTick(float DeltaTime) override;
	virtual void ApplySettings() override;

	const UFFInput* GetActions() const { return Actions; }
	/** True when pressing the use key on this is handled here, on this machine alone. */
	bool OpensScreen(const AActor* What);

	UFUNCTION(Server, Reliable) void ServerBuy(uint8 Upgrade);
	UFUNCTION(Server, Reliable) void ServerGo(uint8 Place);
	void Wear(int32 Upgrade);

private:
	void OnPause();

	UPROPERTY(Transient) TObjectPtr<UFFInput> Actions;
	TSharedPtr<SFFHud> Hud;
	TWeakObjectPtr<APawn> Dressed;
	uint8 LastPhase = 0;
};

UCLASS()
class AFFMenuController : public AFFScreenController
{
	GENERATED_BODY()

public:
	virtual void BeginPlay() override;
	virtual void PlayerTick(float DeltaTime) override;

private:
	UPROPERTY(Transient) TObjectPtr<AActor> View;
	float Drift = 0;
};
