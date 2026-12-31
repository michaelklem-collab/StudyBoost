// The equipment. Positions come from LPLayout.h.
#pragma once
#include "LostProperty.h"
#include "GameFramework/Actor.h"
#include "Items/LPGrabbable.h"
#include "People/LPUsable.h"
#include "LPFixtures.generated.h"

class ALPItem;
class UBoxComponent;
class USphereComponent;
class UStaticMeshComponent;
class UTextRenderComponent;

UCLASS(Abstract)
class ALPFixture : public AActor, public ILPUsable
{
	GENERATED_BODY()

public:
	ALPFixture();

protected:
	UBoxComponent* AddBox(FName Name, const FVector& Centre, const FVector& Half, USceneComponent* Parent = nullptr);
	UStaticMeshComponent* AddModel(FName Name, USceneComponent* Parent = nullptr);
	void Dress(UStaticMeshComponent* Model, FName Mesh) const;

	UPROPERTY(VisibleAnywhere) TObjectPtr<USceneComponent> Root;
};

/** Ring to open, or to start the next day. */
UCLASS()
class ALPBell : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPBell();
	virtual void BeginPlay() override;
	virtual FText Prompt(const ALPCharacter* By) const override;
	virtual void Use(ALPCharacter* By) override;
private:
	UFUNCTION(NetMulticast, Reliable) void MulticastRing();
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
};

/** Opens the catalogue on the screen of whoever looks at it. */
UCLASS()
class ALPBoard : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPBoard();
	virtual void BeginPlay() override;
	virtual FText Prompt(const ALPCharacter* By) const override;
private:
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
};

UCLASS()
class ALPBreaker : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPBreaker();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
	virtual FText Prompt(const ALPCharacter* By) const override;
	virtual void KeepUsing(ALPCharacter* By, float DeltaSeconds) override;
	virtual float Progress() const override;
	void Trip();
	UFUNCTION(NetMulticast, Reliable) void MulticastPower(bool bOn);
private:
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Lever;
	UPROPERTY(Replicated) float Done = 1;
};

/** Weighs whatever is resting on it, and says so. */
UCLASS()
class ALPScale : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPScale();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
private:
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UTextRenderComponent> Display;
	UPROPERTY(Replicated) float Reading = 0;
	TMap<TWeakObjectPtr<ALPItem>, float> Resting;
	float Shown = 0;
};

/** Three planks. They give way when overloaded or when the day calls for it, and go back up if you hold them. */
UCLASS()
class ALPShelf : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPShelf();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
	virtual FText Prompt(const ALPCharacter* By) const override;
	virtual void KeepUsing(ALPCharacter* By, float DeltaSeconds) override;
	virtual float Progress() const override;
	/** Creaks for a while first. */
	void Threaten(float Warning);
	bool IsSound() const { return !bFallen && FallAt < 0; }
	float LoadKg() const;
private:
	void Fall();
	UFUNCTION() void OnRep_Fallen();
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Frame;
	UPROPERTY(VisibleAnywhere) TArray<TObjectPtr<UBoxComponent>> Planks;
	UPROPERTY(VisibleAnywhere) TArray<TObjectPtr<UStaticMeshComponent>> PlankModels;
	UPROPERTY(ReplicatedUsing = OnRep_Fallen) bool bFallen = false;
	UPROPERTY(Replicated) bool bCreaking = false;
	UPROPERTY(Replicated) float Mended = 0;
	float FallAt = -1, Tilt = 0, CreakClock = 0, CheckClock = 0;
	bool bWasFallen = false;
};

UCLASS()
class ALPCupboard : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPCupboard();
	virtual void BeginPlay() override;
private:
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
};

UCLASS()
class ALPArch : public ALPFixture
{
	GENERATED_BODY()
public:
	ALPArch();
	virtual void BeginPlay() override;
private:
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
};

/** Slippery until it dries. */
UCLASS()
class ALPPuddle : public AActor
{
	GENERATED_BODY()
public:
	ALPPuddle();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;
	static void Spill(UWorld* World, const FVector& From, const AActor* Ignore);
private:
	UFUNCTION() void OnEnter(UPrimitiveComponent* OverlappedComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, int32 OtherBodyIndex, bool bFromSweep, const FHitResult& SweepResult);
	UFUNCTION() void OnLeave(UPrimitiveComponent* OverlappedComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, int32 OtherBodyIndex);
	UPROPERTY(VisibleAnywhere) TObjectPtr<USphereComponent> Area;
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
	UPROPERTY(Transient) TArray<TObjectPtr<ALPCharacter>> Inside;
	float Age = 0;
};

/** Slides on a cushion of nothing, so it needs no wheels to simulate and can't tip over. */
UCLASS()
class ALPTrolley : public ALPGrabbable
{
	GENERATED_BODY()
public:
	ALPTrolley();
	virtual void BeginPlay() override;
	virtual FText Title() const override;
protected:
	virtual bool StaysOnFloor() const override { return true; }
	virtual FName KnockSound() const override { return TEXT("hit_wood"); }
private:
	UPROPERTY(VisibleAnywhere) TObjectPtr<UStaticMeshComponent> Model;
	UPROPERTY(VisibleAnywhere) TArray<TObjectPtr<UBoxComponent>> Rails;
};
