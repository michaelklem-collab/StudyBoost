#pragma once
#include "LostProperty.h"
#include "GameFramework/PlayerController.h"
#include "LPPlayerController.generated.h"

class SLPHud;
class SLPScreens;
class ULPInput;

/** Full-screen pages. Everything else is drawn over the game by SLPHud. */
enum class ELPScreen : uint8 { None, Main, Friends, Settings, Controls, Pause, Catalogue, Report };

/** Shared by the menu and the game: opening and closing pages, and who has the mouse while they're open. */
UCLASS(Abstract)
class ALPScreenController : public APlayerController
{
	GENERATED_BODY()

public:
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;

	void Open(ELPScreen Screen);
	void CloseScreens();
	ELPScreen Current() const;
	/** After the player changes a key or a setting. */
	virtual void ApplySettings();

protected:
	TSharedPtr<SLPScreens> Screens;
};

UCLASS()
class ALPPlayerController : public ALPScreenController
{
	GENERATED_BODY()

public:
	virtual void PostInitializeComponents() override;
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;
	virtual void SetupInputComponent() override;
	virtual void PlayerTick(float DeltaTime) override;
	virtual void ApplySettings() override;

	const ULPInput* GetActions() const { return Actions; }
	/** True when pressing the use key on this is handled here, on this machine alone. */
	bool OpensScreen(const AActor* What);

	UFUNCTION(Server, Reliable) void ServerBuy(uint8 Upgrade);
	UFUNCTION(Server, Reliable) void ServerGo(uint8 Place);
	void Wear(int32 Upgrade);

private:
	void OnPause();

	UPROPERTY(Transient) TObjectPtr<ULPInput> Actions;
	TSharedPtr<SLPHud> Hud;
	TWeakObjectPtr<APawn> Dressed;
	uint8 LastPhase = 0;
};

UCLASS()
class ALPMenuController : public ALPScreenController
{
	GENERATED_BODY()

public:
	virtual void BeginPlay() override;
	virtual void PlayerTick(float DeltaTime) override;

private:
	UPROPERTY(Transient) TObjectPtr<AActor> View;
	float Drift = 0;
};
