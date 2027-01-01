// The raccoon. Comes in through the belt hatch, takes something, and leaves with it unless somebody objects.
// It climbs over whatever is in the way, which is both true to life and much less work than finding a path.
#pragma once
#include "World/LPFixtures.h"
#include "LPThief.generated.h"

class ALPItem;

UCLASS()
class ALPThief : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPThief();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
	virtual FText Prompt(const ALPCharacter* By) const override;
	virtual void Use(ALPCharacter* By) override;
	/** Somebody has had enough of it. Server only. */
	void Clout();

private:
	void Plan(float DeltaSeconds);
	ALPItem* Choose() const;
	bool Run(const FVector& To, float Speed, float DeltaSeconds);
	UFUNCTION(NetMulticast, Reliable) void MulticastNoise(FName Sound);

	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Stars;
	UPROPERTY(Transient) TObjectPtr<ALPItem> Prize;
	UPROPERTY(Replicated) bool bDizzy = false;
	bool bHasIt = false, bLeaving = false;
	float DizzyFor = 0, Age = 0, Stride = 0, Snoop = 0;
	FVector Shown = FVector::ZeroVector;
};
