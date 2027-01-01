#pragma once
#include "LostProperty.h"
#include "GameFramework/GameModeBase.h"
#include "LPProfile.h"
#include "LPGameMode.generated.h"

class ALPBreaker;
class ALPCustomer;
class ALPGameState;
class ALPItem;
class ALPShelf;

/** Runs the shift. The decisions live in the rules core (Core/); this turns them into things in the room. */
UCLASS()
class ALPGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	ALPGameMode();
	virtual void InitGame(const FString& MapName, const FString& Options, FString& ErrorMessage) override;
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void RestartPlayer(AController* NewPlayer) override;
	virtual APawn* SpawnDefaultPawnAtTransform_Implementation(AController* NewPlayer, const FTransform& SpawnTransform) override;
	virtual void PreLogin(const FString& Options, const FString& Address, const FUniqueNetIdRepl& UniqueId, FString& ErrorMessage) override;

	void OpenUp();
	bool Buy(lp::UpgradeId Id);
	/** Packs up and goes somewhere else. Only between shifts. */
	void MoveTo(int32 Place);
	/** The raccoon got away with it. It'll turn up again. */
	void NoteStolen(ALPItem* Item);
	void NoteRescue() { Ledger.NoteTip(5); }
	void AskMore(int32 Window);
	void NoteBroken() { Ledger.NoteBroken(); }
	void SendRoundAgain(ALPItem* Item);
	bool HasPower() const;
	void RestorePower();
	bool Owns(lp::UpgradeId Id) const { return lp::Owns(Bank, Id); }

private:
	void CloseDown();
	void ClearRoom();
	void PlaceEquipment();
	void PutOutToys();
	void RunBeats(float ShiftTime);
	void UnloadBelt(float DeltaSeconds);
	void BringCustomer();
	void TakeOrder(int32 Window);
	void CheckTrays(float DeltaSeconds);
	void Refuse(ALPItem* Item, int32 Window);
	void Warn(lp::EventId Id);
	void Begin(lp::EventId Id);
	void RunEvent(float DeltaSeconds);
	void SendDuck();
	void End();
	void ShowRequests();
	void ShowBank();
	void Tannoy(const FString& Words);
	int32 Clutter() const;
	int32 CountItems() const;
	ALPGameState* State() const;
	float Now() const;

	lp::Profile Bank;
	lp::ShiftPlan Plan;
	lp::Ledger Ledger;
	lp::Rng Dice;
	size_t NextBeat = 0;
	float OpenedAt = 0;
	int32 Tickets = 0;

	struct FWaiting { lp::ItemKey Key; bool bWrapped = false; };
	TArray<FWaiting> OnTrain;
	float UnloadClock = 0;
	int32 DucksToCome = 0;
	float DuckClock = 0;
	float RaccoonClock = 0;
	TArray<lp::ItemKey> Stolen;
	float TrainDueAt = -1;
	int32 TrainLoad = 0;
	bool bNextTrainWrapped = false;

	int32 PeopleOutside = 0;
	UPROPERTY() TArray<TObjectPtr<ALPCustomer>> AtWindow;
	TArray<bool> Ordered;
	UPROPERTY() TObjectPtr<ALPCustomer> Inspector;

	lp::EventId Coming = lp::EventId::Count, Running = lp::EventId::Count;
	float EventAt = -1, EventEnds = -1;
	UPROPERTY() TObjectPtr<ALPBreaker> Breaker;
	UPROPERTY() TArray<TObjectPtr<ALPShelf>> Shelves;
	UPROPERTY() TArray<TObjectPtr<AActor>> Extras;
	int32 NextSlot = 0; // which overalls the next arrival gets
};

/** Shows the station behind the main menu. */
UCLASS()
class ALPMenuGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	ALPMenuGameMode();
	virtual void BeginPlay() override;
};
