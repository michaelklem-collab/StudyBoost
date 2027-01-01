// Drop something in the tray, light it when the barrel is looking at the right window, stand back. Standing in the tray
// also works, and is how most of the staff get about.
#pragma once
#include "World/LPFixtures.h"
#include "LPCannon.generated.h"

UCLASS()
class ALPCannon : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPCannon();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual FText Prompt(const ALPCharacter* By) const override;
	virtual void Use(ALPCharacter* By) override;
private:
	void Fire();
	/** Sitting in the tray. */
	bool IsLoaded(const AActor* What) const;
	float YawNow() const;
	UFUNCTION(NetMulticast, Reliable) void MulticastLit();
	UFUNCTION(NetMulticast, Reliable) void MulticastFired(float Yaw);

	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Base;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Barrel;
	float FuseLeft = -1;  // server
	float SparkLeft = 0;  // for show
	float SparkClock = 0;
	float Kick = 0;
};
