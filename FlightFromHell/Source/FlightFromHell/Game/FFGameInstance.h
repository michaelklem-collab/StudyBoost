#pragma once
#include "FlightFromHell.h"
#include "Engine/EngineBaseTypes.h"
#include "Engine/GameInstance.h"
#include "GameFramework/SaveGame.h"
#include "InputCoreTypes.h"
#include "FFProfile.h"
#include "FFGameInstance.generated.h"

class UNetDriver;
class UWorld;

/** What is kept on disk. */
UCLASS()
class UFFSave : public USaveGame
{
	GENERATED_BODY()

public:
	UPROPERTY() int32 Day = 1;
	UPROPERTY() int32 Money = 0;
	UPROPERTY() int32 Reputation = 0;
	UPROPERTY() int32 Owned = 0;
	UPROPERTY() int32 Hat = -1;
	UPROPERTY() int32 BestScore = 0;
	UPROPERTY() int32 Place = 0;
	UPROPERTY() float Effects = 1;
	UPROPERTY() float Music = .7f;
	UPROPERTY() float LookSpeed = 1;
	UPROPERTY() float FieldOfView = 95;
	UPROPERTY() bool bInvertLook = false;
	UPROPERTY() bool bSeenHelp = false;
	UPROPERTY() FString LastAddress;
	/** Only the keys the player has changed. */
	UPROPERTY() TMap<FName, FKey> Keys;
};

UCLASS()
class UFFGameInstance : public UGameInstance
{
	GENERATED_BODY()

public:
	virtual void Init() override;

	/** Bank account, reputation and unlocks. The host's copy is the one a session uses. */
	ff::Profile Profile;
	UFFSave* Settings() const { return Save; }
	void Store();
	void ResetProgress();
	void ApplySound() const;

	void PlaySolo();
	void Host();
	bool Join(const FString& Address);
	void BackToMenu();

	/** Shown once on the menu, for example after losing the host. */
	FString Notice;

private:
	void OnNetworkFailure(UWorld* World, UNetDriver* Driver, ENetworkFailure::Type Type, const FString& Message);
	void OnTravelFailure(UWorld* World, ETravelFailure::Type Type, const FString& Message);

	UPROPERTY() TObjectPtr<UFFSave> Save;
};
