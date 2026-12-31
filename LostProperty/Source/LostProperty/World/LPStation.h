#pragma once
#include "LostProperty.h"
#include "GameFramework/Actor.h"
#include "LPStation.generated.h"

class UAudioComponent;
class UBoxComponent;
class UDirectionalLightComponent;
class UPointLightComponent;
class USkyLightComponent;
class UStaticMeshComponent;

/** The building: collision, scenery, light, the train outside and the belt's moving parts. Used by the menu too. */
UCLASS()
class ALPStation : public AActor
{
	GENERATED_BODY()

public:
	ALPStation();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;

	/** The train passes behind the windows, stopping for a moment. */
	void TrainArrives();

private:
	UStaticMeshComponent* Place(FName Mesh, const FVector& At, float Yaw);

	UPROPERTY(VisibleAnywhere) TObjectPtr<USceneComponent> Root;
	UPROPERTY(VisibleAnywhere) TArray<TObjectPtr<UBoxComponent>> Solids;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UDirectionalLightComponent> Sun;
	UPROPERTY(VisibleAnywhere) TObjectPtr<USkyLightComponent> Sky;
	UPROPERTY(VisibleAnywhere) TArray<TObjectPtr<UPointLightComponent>> Lamps;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> Slats;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Train;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> MinuteHand;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> HourHand;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> BeltSound;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> RoomSound;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> Music;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> MusicRush;

	float BeltOffset = 0, TrainTime = 99, Brightness = 1, Rush = 0, PartyClock = 0;
	bool bWasParty = false;
};
