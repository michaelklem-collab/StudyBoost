// Little things that fly about for a second: puffs, stars, shards, confetti. Only for show, so each machine makes its own.
// Plain meshes moved by hand, so there is nothing to set up in the editor and nothing that can block a player.
#pragma once
#include "FlightFromHell.h"
#include "GameFramework/Actor.h"
#include "FFBits.generated.h"

class UStaticMeshComponent;

enum class EFFBurst : uint8 { Puff, Stars, Shards, Confetti, Coins, Lines, Notes };

UCLASS(NotPlaceable)
class AFFBits : public AActor
{
	GENERATED_BODY()

public:
	AFFBits();
	virtual void Tick(float DeltaSeconds) override;

	void Burst(EFFBurst Kind, const FVector& At, int32 Amount, const FLinearColor& Tint);
	/** The big arrow that shows new staff where to go next. */
	void Point(const FVector& At);
	void StopPointing();

private:
	struct FBit
	{
		FVector At = FVector::ZeroVector, Going = FVector::ZeroVector;
		FRotator Turn = FRotator(0, 0, 0), Spin = FRotator(0, 0, 0);
		float Age = 0, Life = 0, Size = 1, Fall = 0, Drag = 0;
	};
	UStaticMeshComponent* Make();

	/** Pool[n] shows Bits[n]. When all are busy, the oldest is reused. */
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> Pool;
	UPROPERTY(Transient) TObjectPtr<UStaticMeshComponent> Arrow;
	TArray<FBit> Bits;
	FVector PointAt = FVector::ZeroVector;
	int32 Next = 0;
	float Clock = 0;
	bool bPointing = false;
};
