#pragma once
#include "FlightFromHell.h"
#include "UObject/Interface.h"
#include "FFUsable.generated.h"

class AFFCharacter;

UINTERFACE()
class UFFUsable : public UInterface
{
	GENERATED_BODY()
};

/** Something you walk up to and press the use key on. */
class IFFUsable
{
	GENERATED_BODY()

public:
	/** Empty when there's nothing to do. Asked on the client. */
	virtual FText Prompt(const AFFCharacter* By) const { return FText::GetEmpty(); }
	/** Server. One press. */
	virtual void Use(AFFCharacter* By) {}
	/** Server. Every tick while the key is held. Several people make it go faster. */
	virtual void KeepUsing(AFFCharacter* By, float DeltaSeconds) {}
	/** 0 to 1 while something is being mended, negative otherwise. */
	virtual float Progress() const { return -1; }
};
