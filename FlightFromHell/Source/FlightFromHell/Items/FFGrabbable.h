// Anything that can be carried. The server simulates it; the person holding it also applies their own pull locally so it
// feels immediate, and replication settles the difference.
#pragma once
#include "FlightFromHell.h"
#include "Engine/NetSerialization.h"
#include "GameFramework/Actor.h"
#include "FFGrabbable.generated.h"

class AFFCharacter;
class UPhysicalMaterial;
class UShapeComponent;

USTRUCT()
struct FFFHold
{
	GENERATED_BODY()

	UPROPERTY() TObjectPtr<AFFCharacter> Who;
	/** Where they took hold, relative to the object. */
	UPROPERTY() FVector_NetQuantize10 Grip = FVector::ZeroVector;
};

UCLASS(Abstract, Config = Game)
class AFFGrabbable : public AActor
{
	GENERATED_BODY()

public:
	AFFGrabbable();

	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;

	/** Server only. */
	bool Take(AFFCharacter* By, const FVector& WorldPoint);
	void LetGo(AFFCharacter* By);
	void LetEveryoneGo();

	bool IsHeld() const { return Holds.Num() > 0; }
	bool IsHeldBy(const AFFCharacter* Who) const;
	int32 HolderCount() const { return Holds.Num(); }
	AFFCharacter* FirstHolder() const;
	float Mass() const;
	UShapeComponent* GetBody() const { return Body; }
	FVector Speed() const;
	/** Seconds since anyone last held it. */
	float SinceHeld() const;

	virtual bool CanTake(const AFFCharacter* By) const { return true; }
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
	UPROPERTY(ReplicatedUsing = OnRep_Holds) TArray<FFFHold> Holds;

private:
	UFUNCTION() void OnRep_Holds();
	UFUNCTION() void OnHit(UPrimitiveComponent* HitComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, FVector NormalImpulse, const FHitResult& Hit);
	void PullToHolders(float DeltaSeconds);

	float LastHeldAt = -100;
	float LastKnockAt = -100;
};
