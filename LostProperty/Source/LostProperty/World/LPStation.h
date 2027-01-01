#pragma once
#include "LostProperty.h"
#include "LPPlace.h"
#include "GameFramework/Actor.h"
#include "LPStation.generated.h"

class UAudioComponent;
class UBoxComponent;
class UDirectionalLightComponent;
class UPointLightComponent;
class USkyAtmosphereComponent;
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
	/** Takes down the walls and the view, and puts up another place's. */
	void Build(lp::PlaceId Id);
	void MoveView(float DeltaSeconds, float Lean);

	UPROPERTY(VisibleAnywhere) TObjectPtr<USceneComponent> Root;
	UPROPERTY(VisibleAnywhere) TArray<TObjectPtr<UBoxComponent>> Solids;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UDirectionalLightComponent> Sun;
	UPROPERTY(VisibleAnywhere) TObjectPtr<USkyLightComponent> Sky;
	UPROPERTY(VisibleAnywhere) TArray<TObjectPtr<UPointLightComponent>> Lamps;
	UPROPERTY(VisibleAnywhere) TObjectPtr<USkyAtmosphereComponent> Air;
	/** Holds the view, so the horizon can tip when the train leans. */
	UPROPERTY(VisibleAnywhere) TObjectPtr<USceneComponent> Outdoors;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> Scenery;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> Hanging;
	/** In the same order as lp::ViewFrom. */
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> View;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> Slats;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Train;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> MinuteHand;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> HourHand;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> BeltSound;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> RoomSound;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> Music;
	UPROPERTY(Transient) TObjectPtr<UAudioComponent> MusicRush;

	float BeltOffset = 0, TrainTime = 99, Brightness = 1, Rush = 0, PartyClock = 0;
	bool bWasParty = false, bBuilt = false, bWasLeaning = false;
	float Travelled = 0, Swing = 0;
	lp::PlaceId Here = lp::PlaceId::Central;
};
