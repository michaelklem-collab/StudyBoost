#pragma once
#include "LostProperty.h"
#include "Items/LPGrabbable.h"
#include "LPCatalog.h"
#include "LPItem.generated.h"

class ULPItemBehaviour;
class UStaticMeshComponent;

/** One lost object. What it is comes from lp::Items(); how it misbehaves comes from its ULPItemBehaviour. */
UCLASS(Abstract, Config = Game)
class ALPItem : public ALPGrabbable
{
	GENERATED_BODY()

public:
	ALPItem();

	/** Server only. Picks the class whose collision shape suits the object. */
	static ALPItem* Spawn(UWorld* World, const lp::ItemKey& Key, const FTransform& At, bool bAsParcel = false, bool bAsSmallBag = false);

	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
	virtual FText Title() const override;
	virtual bool CanTake(const ALPCharacter* By) const override;

	const lp::ItemDef& Def() const { return lp::Items()[FMath::Clamp<int32>(DefIndex, 0, static_cast<int32>(lp::Items().size()) - 1)]; }
	lp::ItemKey Key() const;
	lp::TraitSet KnownTraits() const { return static_cast<lp::TraitSet>(Known); }
	bool IsWrapped() const { return bWrapped; }
	bool IsBroken() const { return bBroken; }
	bool IsSmallBag() const { return bSmallBag; }
	bool IsActive() const { return bActive; }
	bool IsMetal() const { return Def().Feel == lp::Material::Metal && !bBroken && !bWrapped; }
	/** Lying about where it could trip somebody. */
	bool IsClutter() const;
	/** Tucked away where it can't hear or be heard. */
	bool IsMuffled() const;

	// Server only from here on.
	void Shake(ALPCharacter* By);
	void Poke(ALPCharacter* By);
	void Hear(float Loudness, ALPItem* From);
	void Reveal(lp::TraitSet Traits);
	/** Reveals one thing nobody has found out yet. */
	void RevealSecret();
	void Break();
	void SetActive(bool bNow);
	void SetLiveMass(float Kg);
	void Shove(const FVector& ChangeOfSpeed);
	bool SomeoneNear(float Distance) const;
	/** Tells everything in earshot. */
	void Noise(float Loudness);

	/** Close enough to a party ball that has been set off. Works on every machine. */
	static bool IsPartyNear(const UWorld* World, const FVector& At);

	ULPItemBehaviour* GetBehaviour() const { return Behaviour; }
	/** A customer has just turned it down, so it shouldn't be offered again until it moves away. */
	float RefusedUntil = 0;
	float RestingOnTray = 0;
	/** Came with the ducks and will leave with the ducks, so nobody asks for it. */
	bool bVisitor = false;

protected:
	virtual void SizeBody(float Scale) {}
	virtual void Knocked(float Change, AActor* By) override;
	virtual FName KnockSound() const override;
	virtual void ShowSound(FName Sound, float Volume) override;
	virtual void HoldersChanged() override;

	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Visual;

private:
	UFUNCTION() void OnRep_Look();
	UFUNCTION() void OnRep_Mass();
	void RideBelt(float DeltaSeconds);

	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Extra; // lid, or anything else that comes and goes
	UPROPERTY(Transient) TObjectPtr<ULPItemBehaviour> Behaviour;

	UPROPERTY(ReplicatedUsing = OnRep_Look) uint8 DefIndex = 0;
	UPROPERTY(ReplicatedUsing = OnRep_Look) uint8 Hue = 0;
	UPROPERTY(ReplicatedUsing = OnRep_Look) bool bWrapped = false;
	UPROPERTY(ReplicatedUsing = OnRep_Look) bool bBroken = false;
	UPROPERTY(ReplicatedUsing = OnRep_Look) bool bSmallBag = false;
	UPROPERTY(ReplicatedUsing = OnRep_Look) bool bActive = false;
	UPROPERTY(ReplicatedUsing = OnRep_Mass) float LiveMass = 0;
	UPROPERTY(Replicated) int32 Known = 0;

	float Wobble = 0;
	float SprayClock = 0;
	float LastX = 0;
};

UCLASS()
class ALPItemBox : public ALPItem
{
	GENERATED_BODY()

public:
	ALPItemBox();

protected:
	virtual void SizeBody(float Scale) override;
};

UCLASS()
class ALPItemBall : public ALPItem
{
	GENERATED_BODY()

public:
	ALPItemBall();

protected:
	virtual void SizeBody(float Scale) override;
};

UCLASS()
class ALPItemPill : public ALPItem
{
	GENERATED_BODY()

public:
	ALPItemPill();

protected:
	virtual void SizeBody(float Scale) override;
};
