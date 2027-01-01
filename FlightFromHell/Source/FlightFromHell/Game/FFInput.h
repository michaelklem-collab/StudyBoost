#pragma once
#include "FlightFromHell.h"
#include "InputCoreTypes.h"
#include "UObject/Object.h"
#include "FFInput.generated.h"

class UInputAction;
class UInputMappingContext;

/** The controls, built in code. The default keys live in one table in the .cpp. */
UCLASS()
class UFFInput : public UObject
{
	GENERATED_BODY()

public:
	/** Overrides are the keys the player has changed, by control name. */
	void Build(const TMap<FName, FKey>& Overrides);

	struct FControl { FName Id; FText Label; FKey Key; };
	/** Everything that can be rebound, with the key in use. */
	static TArray<FControl> Controls(const TMap<FName, FKey>& Overrides);

	UPROPERTY() TObjectPtr<UInputMappingContext> Context;
	UPROPERTY() TObjectPtr<UInputAction> Move;
	UPROPERTY() TObjectPtr<UInputAction> Look;
	UPROPERTY() TObjectPtr<UInputAction> Jump;
	UPROPERTY() TObjectPtr<UInputAction> Grab;
	UPROPERTY() TObjectPtr<UInputAction> Throw;
	UPROPERTY() TObjectPtr<UInputAction> Poke;
	UPROPERTY() TObjectPtr<UInputAction> Shake;
	UPROPERTY() TObjectPtr<UInputAction> Turn;
	UPROPERTY() TObjectPtr<UInputAction> Reach;
	UPROPERTY() TObjectPtr<UInputAction> View;
	UPROPERTY() TObjectPtr<UInputAction> Wave;
	UPROPERTY() TObjectPtr<UInputAction> Pause;
};
