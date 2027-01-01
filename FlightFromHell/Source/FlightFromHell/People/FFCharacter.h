#pragma once
#include "FlightFromHell.h"
#include "Engine/NetSerialization.h"
#include "GameFramework/Character.h"
#include "FFCharacter.generated.h"

class AFFGrabbable;
class UCameraComponent;
class UFFFigure;
class UFFInput;
class USpringArmComponent;
class UStaticMeshComponent;
struct FInputActionValue;

UCLASS()
class AFFCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	AFFCharacter();

	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;
	virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;

	/** Where a held object should be, and which way round. The same sum on every machine. */
	FVector HoldGoal() const;
	FQuat HoldTurn() const;

	AFFGrabbable* GetHeld() const { return Held; }
	AActor* GetLookedAt() const { return LookedAt; }
	bool IsBonked() const { return bBonked; }
	float ThrowPower() const;
	bool IsTurningObject() const { return bTurning; }

	// Server only.
	void Drop();
	void Bonk(const FVector& Push);
	void SayOuch();
	/** Whichever camera is in use, at the player's chosen field of view. */
	void ApplyView();
	int32 PuddlesUnderfoot = 0;

	/** Which overalls. Set by the server when they join. */
	UPROPERTY(ReplicatedUsing = OnRep_Outfit) uint8 Slot = 0;
	UPROPERTY(ReplicatedUsing = OnRep_Outfit) int8 Hat = -1;

	UFUNCTION(Server, Reliable) void ServerWear(int8 NewHat);

private:
	void OnMove(const FInputActionValue& Value);
	void OnLook(const FInputActionValue& Value);
	void OnGrab();
	void OnThrowStart();
	void OnThrowEnd();
	void OnPoke();
	void OnPokeEnd();
	void OnShake();
	void OnTurnStart() { bTurning = true; }
	void OnTurnEnd() { bTurning = false; }
	void OnReach(const FInputActionValue& Value);
	void OnView();
	void OnWave();

	UFUNCTION(Server, Reliable) void ServerGrab(AFFGrabbable* What, FVector_NetQuantize Where);
	UFUNCTION(Server, Reliable) void ServerRelease(float Power, FVector_NetQuantizeNormal Aim);
	UFUNCTION(Server, Reliable) void ServerPoke(AActor* What);
	UFUNCTION(Server, Reliable) void ServerKeepUsing(AActor* What);
	UFUNCTION(Server, Reliable) void ServerShake(AActor* What);
	UFUNCTION(Server, Reliable) void ServerWave();
	UFUNCTION(Server, Unreliable) void ServerPose(FRotator NewTurn, float NewReach);
	UFUNCTION(NetMulticast, Unreliable) void MulticastOuch();

	UFUNCTION() void OnRep_Outfit();
	UFUNCTION() void OnRep_Bonked();
	UFUNCTION() void OnBumped(UPrimitiveComponent* OverlappedComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, int32 OtherBodyIndex, bool bFromSweep, const FHitResult& SweepResult);

	void Look();
	void Act(float DeltaSeconds);
	/** Server. Is it close enough to have been meant? */
	bool InReach(const AActor* What) const;

	UPROPERTY(VisibleAnywhere) TObjectPtr<UCameraComponent> Eyes;
	UPROPERTY(VisibleAnywhere) TObjectPtr<USpringArmComponent> Arm;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UCameraComponent> Behind;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UFFFigure> Figure;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> OwnHands; // what you see of yourself

	UPROPERTY(Replicated) TObjectPtr<AFFGrabbable> Held;
	UPROPERTY(ReplicatedUsing = OnRep_Bonked) bool bBonked = false;
	UPROPERTY(Replicated) bool bWaving = false;
	UPROPERTY(Replicated) FRotator Turn = FRotator::ZeroRotator;
	UPROPERTY(Replicated) float Reach = 135;
	UPROPERTY(Replicated) float ShakeUntil = 0; // server time
	UPROPERTY(Transient) TObjectPtr<AActor> LookedAt;
	UPROPERTY(Transient) TObjectPtr<AActor> Using; // server

	FVector LookedAtPoint = FVector::ZeroVector;
	float BonkedUntil = 0, WaveUntil = 0, SafeUntil = 0;
	float ThrowSince = -1;
	float PoseClock = 0, StepDistance = 0;
	bool bTurning = false, bPoseChanged = false, bBehind = false;
	FQuat OwnTurn = FQuat::Identity;
	float OwnReach = 135;
};
