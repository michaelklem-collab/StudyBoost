// Talks a new player through their first shift, one step at a time, by looking at what they're doing.
#pragma once
#include "LostProperty.h"

class ALPCharacter;
class ALPGameState;

struct FLPGuide
{
	FText Words;
	/** Where the arrow goes, if this step is about a place. */
	TOptional<FVector> Where;

	static FLPGuide For(const ALPGameState* State, const ALPCharacter* Who);
};
