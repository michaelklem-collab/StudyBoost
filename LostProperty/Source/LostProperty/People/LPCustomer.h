#pragma once
#include "LostProperty.h"
#include "Engine/NetSerialization.h"
#include "GameFramework/Actor.h"
#include "People/LPUsable.h"
#include "LPCustomer.generated.h"

class UCapsuleComponent;
class ULPFigure;
class UStaticMeshComponent;
class UTextRenderComponent;

UENUM()
enum class ELPMood : uint8 { Walking, Waiting, Happy, Cross };

/** A walk is sent once, as a route and a start time. Every machine works out the position from the clock. */
USTRUCT()
struct FLPWalk
{
	GENERATED_BODY()

	UPROPERTY() TArray<FVector_NetQuantize> Route;
	UPROPERTY() float Start = 0; // server time
	UPROPERTY() float Speed = 190;
	UPROPERTY() float EndYaw = 0;
};

UCLASS()
class ALPCustomer : public AActor, public ILPUsable
{
	GENERATED_BODY()

public:
	ALPCustomer();

	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;

	virtual FText Prompt(const ALPCharacter* By) const override;
	virtual void Use(ALPCharacter* By) override;

	// Server only.
	void SendTo(int32 InWindow, float Hurry);
	void SendInspector();
	void Say(const FString& Words, FName Voice);
	void SetMood(ELPMood NewMood);
	/** Heads for the exit after a pause, then vanishes. */
	void Leave(float Delay);
	bool HasArrived() const;
	bool IsLeaving() const { return bLeaving; }

	/** Set these before FinishSpawning. Look is a persona, or -1 for the inspector. */
	UPROPERTY(Replicated) int8 Persona = 0;
	UPROPERTY(Replicated) uint8 Tint = 0;
	UPROPERTY(Replicated) uint8 Skin = 0;
	UPROPERTY(Replicated) int8 Window = -1;

private:
	UFUNCTION() void OnRep_Words();
	void StartWalk(const TArray<FVector>& Route, float Speed, float EndYaw);
	void PlaceOnRoute();
	float WalkTime() const;
	float ServerNow() const;

	UPROPERTY(VisibleAnywhere) TObjectPtr<UCapsuleComponent> Capsule;
	UPROPERTY(VisibleAnywhere) TObjectPtr<ULPFigure> Figure;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Bubble;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UTextRenderComponent> Words;

	UPROPERTY(Replicated) FLPWalk Path;
	UPROPERTY(Replicated) ELPMood Mood = ELPMood::Walking;
	UPROPERTY(ReplicatedUsing = OnRep_Words) FString Speech;
	/** Goes up with each line, so the same words said twice still count as news. */
	UPROPERTY(ReplicatedUsing = OnRep_Words) uint8 SpeechCount = 0;
	UPROPERTY(Replicated) FName SpeechVoice;

	float SpeechLeft = 0;
	float LeaveAt = -1;
	bool bLeaving = false;
	uint8 LastSpoken = 0;
};
