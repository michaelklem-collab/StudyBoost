// Anything that can be carried. The server simulates it; the person holding it also applies their own pull locally so it
// feels immediate, and replication settles the difference.
#pragma once
#include "LostProperty.h"
#include "Engine/NetSerialization.h"
#include "GameFramework/Actor.h"
#include "LPGrabbable.generated.h"

class ALPCharacter;
class UPhysicalMaterial;
class UShapeComponent;

USTRUCT()
struct FLPHold
{
	GENERATED_BODY()

	UPROPERTY() TObjectPtr<ALPCharacter> Who;
	/** Where they took hold, relative to the object. */
	UPROPERTY() FVector_NetQuantize10 Grip = FVector::ZeroVector;
};

UCLASS(Abstract, Config = Game)
class ALPGrabbable : public AActor
{
	GENERATED_BODY()

public:
	ALPGrabbable();

	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;

	/** Server only. */
	bool Take(ALPCharacter* By, const FVector& WorldPoint);
	void LetGo(ALPCharacter* By);
	void LetEveryoneGo();

	bool IsHeld() const { return Holds.Num() > 0; }
	bool IsHeldBy(const ALPCharacter* Who) const;
	int32 HolderCount() const { return Holds.Num(); }
	ALPCharacter* FirstHolder() const;
	float Mass() const;
	UShapeComponent* GetBody() const { return Body; }
	FVector Speed() const;
	/** Seconds since anyone last held it. */
	float SinceHeld() const;

	virtual bool CanTake(const ALPCharacter* By) const { return true; }
	virtual FText Title() const { return FText::GetEmpty(); }

	/** Everyone near enough hears it. Server only. */
	UFUNCTION(NetMulticast, Unreliable)
	void MulticastSound(FName Sound, float Volume, float Pitch);

	/** Client force on held objects. Turn off to compare against pure server movement when testing on a slow connection. */
	UPROPERTY(GlobalConfig) bool bPredictCarry = true;

protected:
	void SetUpBody(UShapeComponent* InBody);
	virtual void HoldersChanged() {}
	/** Something knocked into it. Change is roughly how much its speed changed, in cm/s. Runs everywhere. */
	virtual void Knocked(float Change, AActor* By) {}
	virtual FName KnockSound() const { return TEXT("hit_wood"); }
	/** Something to see with each sound, for anyone playing with the volume down. Runs everywhere. */
	virtual void ShowSound(FName Sound, float Volume) {}
	virtual bool StaysOnFloor() const { return false; }
	virtual bool KeepsUpright() const { return true; }

	UPROPERTY(VisibleAnywhere) TObjectPtr<UShapeComponent> Body;
	UPROPERTY(Transient) TObjectPtr<UPhysicalMaterial> Surface;
	UPROPERTY(ReplicatedUsing = OnRep_Holds) TArray<FLPHold> Holds;

private:
	UFUNCTION() void OnRep_Holds();
	UFUNCTION() void OnHit(UPrimitiveComponent* HitComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, FVector NormalImpulse, const FHitResult& Hit);
	void PullToHolders(float DeltaSeconds);

	float LastHeldAt = -100;
	float LastKnockAt = -100;
};
