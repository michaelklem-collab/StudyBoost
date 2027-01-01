#pragma once
#include "LostProperty.h"
#include "GameFramework/GameStateBase.h"
#include "LPCatalog.h"
#include "LPShift.h"
#include "LPGameState.generated.h"

class ALPItem;

UENUM()
enum class ELPPhase : uint8 { Waiting, Open, Report };

/** One thing a customer has said, with enough attached to tick it off against an object. */
USTRUCT()
struct FLPClue
{
	GENERATED_BODY()

	UPROPERTY() FString Text;
	UPROPERTY() bool bColour = false;
	UPROPERTY() uint8 A = 0; // trait, or first colour
	UPROPERTY() uint8 B = 0; // second colour, when they aren't sure
};

USTRUCT()
struct FLPRequest
{
	GENERATED_BODY()

	UPROPERTY() bool bBusy = false;
	UPROPERTY() FString Name;
	UPROPERTY() TArray<FLPClue> Clues;
	UPROPERTY() float GivesUpAt = 0; // server time
	UPROPERTY() float Patience = 1;  // how long they started with
	UPROPERTY() bool bMore = false;
};

USTRUCT()
struct FLPReport
{
	GENERATED_BODY()

	UPROPERTY() int32 Served = 0;
	UPROPERTY() int32 Wrong = 0;
	UPROPERTY() int32 LeftUnhappy = 0;
	UPROPERTY() int32 Broken = 0;
	UPROPERTY() int32 OnFloor = 0;
	UPROPERTY() int32 Fees = 0;
	UPROPERTY() int32 Tips = 0;
	UPROPERTY() int32 Bonus = 0;
	UPROPERTY() int32 Fines = 0;
	UPROPERTY() int32 Pay = 0;
	UPROPERTY() int32 BestRun = 0;
	UPROPERTY() int32 Reputation = 0;
	UPROPERTY() int32 Score = 0;
	UPROPERTY() uint8 Grade = 'D';
	UPROPERTY() FString Headline;
};

/** What a clue makes of an object, as far as staff know. */
enum class ELPMatch : uint8 { No, Yes, Untested };

UCLASS()
class ALPGameState : public AGameStateBase
{
	GENERATED_BODY()

public:
	ALPGameState();
	virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;

	float SecondsLeft() const;
	float ShiftFraction() const;
	float BeltSpeedNow() const { return bPower ? BeltSpeed : 0; }
	/** How far the floor is leaning just now. Always 0 in places that keep still. */
	float LeanNow() const;
	bool Owns(lp::UpgradeId Id) const { return (Owned & (1 << static_cast<int32>(Id))) != 0; }
	static ELPMatch Compare(const FLPClue& Clue, const ALPItem* Item);

	/** Reads out over the speakers and shows across the top of the screen. */
	UFUNCTION(NetMulticast, Reliable) void MulticastTannoy(const FString& Words);
	UFUNCTION(NetMulticast, Reliable) void MulticastTrain();
	/** Yes or no at a window, for everyone to hear. */
	UFUNCTION(NetMulticast, Reliable) void MulticastServed(uint8 Window, bool bRight, int32 Earned, int32 InARow, bool bAirMail);

	UPROPERTY(Replicated) ELPPhase Phase = ELPPhase::Waiting;
	UPROPERTY(Replicated) float ClosesAt = 0;
	UPROPERTY(Replicated) float ShiftLength = 300;
	UPROPERTY(Replicated) TArray<FLPRequest> Requests;
	UPROPERTY(Replicated) FLPReport Report;
	UPROPERTY(Replicated) int32 Day = 1;
	UPROPERTY(Replicated) int32 Money = 0;
	UPROPERTY(Replicated) int32 Reputation = 0;
	UPROPERTY(Replicated) int32 Owned = 0;
	UPROPERTY(Replicated) int32 Takings = 0;
	/** An lp::PlaceId. */
	UPROPERTY(Replicated) uint8 Place = 0;
	UPROPERTY(Replicated) bool bPower = true;
	UPROPERTY(Replicated) bool bFlicker = false;
	UPROPERTY(Replicated) float BeltSpeed = 0;
	/** The lp::EventId under way, or 255. */
	UPROPERTY(Replicated) uint8 Event = 255;

	// For the screen. Filled in on each machine.
	FString Tannoy;
	float TannoyUntil = 0;
	struct FPayout { int32 Window = 0; bool bRight = false; int32 Earned = 0; int32 InARow = 0; bool bAirMail = false; float At = -10; };
	FPayout LastPayout;
};
