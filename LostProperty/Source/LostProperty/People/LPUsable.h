#pragma once
#include "LostProperty.h"
#include "UObject/Interface.h"
#include "LPUsable.generated.h"

class ALPCharacter;

UINTERFACE()
class ULPUsable : public UInterface
{
	GENERATED_BODY()
};

/** Something you walk up to and press the use key on. */
class ILPUsable
{
	GENERATED_BODY()

public:
	/** Empty when there's nothing to do. Asked on the client. */
	virtual FText Prompt(const ALPCharacter* By) const { return FText::GetEmpty(); }
	/** Server. One press. */
	virtual void Use(ALPCharacter* By) {}
	/** Server. Every tick while the key is held. Several people make it go faster. */
	virtual void KeepUsing(ALPCharacter* By, float DeltaSeconds) {}
	/** 0 to 1 while something is being mended, negative otherwise. */
	virtual float Progress() const { return -1; }
};
