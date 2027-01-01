#pragma once
#include "FlightFromHell.h"
#include "Components/SceneComponent.h"
#include "FFFigure.generated.h"

class UStaticMeshComponent;

/**
 * A person made of floating parts, animated entirely in code from what they're doing. Nothing here is replicated: each
 * machine works it out from movement and state it already has.
 */
UCLASS()
class UFFFigure : public USceneComponent
{
	GENERATED_BODY()

public:
	UFFFigure();
	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	/** Who is "staff" or a customer look, such as "pensioner". Hat may be NAME_None. */
	void Build(FName Who, const FLinearColor& Tint, const FLinearColor& Skin, FName Hat);
	void SetHat(FName Hat);
	void SetSeen(bool bSeen);
	/** Top of the head, in world space. */
	FVector Crown() const;

	// What to act out. Set these every frame, or whenever they change.
	FVector Velocity = FVector::ZeroVector;
	float LookPitch = 0;
	bool bAirborne = false;
	bool bDizzy = false;
	bool bWaving = false;
	bool bCross = false;
	bool bJoyful = false;
	float Talking = 0; // seconds left
	/** World positions for the hands, when they have something to hold. */
	TOptional<FVector> LeftHandAt, RightHandAt;

private:
	UStaticMeshComponent* Part(FName Mesh, const FVector& At);

	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Body;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Head;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Eyes;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Mouth;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> HatPart;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Spinner;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Stars;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> Hands;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> Feet;

	FLinearColor TintColour = FLinearColor::White, SkinColour = FLinearColor::White;
	float Tall = 54;
	float Stride = 0, Clock = 0, Blink = 2, Lean = 0, Squash = 0, Dizziness = 0;
	bool bWasAirborne = false;
};
