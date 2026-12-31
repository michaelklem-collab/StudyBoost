// How objects misbehave. All of this runs on the server; what clients see is movement, sound and the item's own state.
// To add one: write a class here, then list it in ULPItemBehaviour::Make.
#pragma once
#include "LostProperty.h"
#include "LPTypes.h"
#include "UObject/Object.h"
#include "LPItemBehaviour.generated.h"

class ALPCharacter;
class ALPItem;

UCLASS(Abstract)
class ULPItemBehaviour : public UObject
{
	GENERATED_BODY()

public:
	/** Null for ordinary objects. */
	static ULPItemBehaviour* Make(ALPItem* For, lp::Behaviour Kind);

	virtual void Think(float DeltaSeconds) {}
	virtual void Poked(ALPCharacter* By) {}
	virtual void Shaken(ALPCharacter* By) {}
	virtual void Struck(float Change) {}
	virtual void Heard(float Loudness, ALPItem* From) {}

protected:
	ALPItem* Item() const;
	/** Counts down and restarts. True on the tick it runs out. */
	static bool Every(float& Clock, float DeltaSeconds, float Low, float High);
};

/** Each squeak is louder than the last. The eighth one leaves the ground. */
UCLASS()
class ULPLoudDuck : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
	virtual void Struck(float Change) override;
private:
	void Squeak();
	int32 Step = 0;
	float Rest = 0;
};

/** Opens, hops about, and shuts only when told, and not for long. */
UCLASS()
class ULPStubbornLid : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
private:
	float Clock = 5;
};

UCLASS()
class ULPShiftingWeight : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
private:
	void Change();
	float Clock = 4;
};

/** Opens when poked and goes up, taking light-footed staff most of the way with it. */
UCLASS()
class ULPFloaty : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
private:
	float OpenFor = 0;
};

/** Does what the nearest person does. */
UCLASS()
class ULPCopycat : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
private:
	float Copied = 0;
	bool bWasAirborne = false;
};

/** Everything near it slowly goes round it. A poke stops it for a while. */
UCLASS()
class ULPOrbitClock : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
private:
	float Second = 1;
	int32 Ticks = 0;
	float Stopped = 0;
};

UCLASS()
class ULPBagOfBags : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Poked(ALPCharacter* By) override;
private:
	int32 Given = 0;
};

/** Knocks, pokes and noise all add up. So does kindness, slowly. */
UCLASS()
class ULPNervous : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
	virtual void Shaken(ALPCharacter* By) override;
	virtual void Struck(float Change) override;
	virtual void Heard(float Loudness, ALPItem* From) override;
private:
	void Upset(float Amount);
	float Stress = 0;
	float Held = 0;
};

UCLASS()
class ULPMagnetic : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
private:
	float Hum = 0;
};

UCLASS()
class ULPLeaky : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Shaken(ALPCharacter* By) override;
private:
	void Drip();
	float Clock = 5;
};

/** Pushes light things away from the loud end. */
UCLASS()
class ULPHorn : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Poked(ALPCharacter* By) override;
};

/** The only thing here that calms a nervous vase. */
UCLASS()
class ULPSongbird : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Poked(ALPCharacter* By) override;
};

UCLASS()
class ULPSpiky : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
private:
	float Held = 0;
};

/** Only moves when nobody is looking, and only ever closer. */
UCLASS()
class ULPShy : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
private:
	float Unseen = 0;
	float Hop = 0;
	int32 Moved = 0;
};

/** Thrown away, it turns round and comes back to whoever threw it. */
UCLASS()
class ULPLoyal : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
private:
	UPROPERTY() TObjectPtr<ALPCharacter> Thrower;
	float Away = -1; // seconds since it was thrown, or -1
	float Whirl = 0;
};

/** One press and it's off. Takes the hand it was in some of the way, and mops up slime. */
UCLASS()
class ULPJet : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
private:
	float Left = 0;
};

/** Four bars. Everything nearby jumps on the beat, whether it wants to or not. */
UCLASS()
class ULPParty : public ULPItemBehaviour
{
	GENERATED_BODY()
public:
	virtual void Think(float DeltaSeconds) override;
	virtual void Poked(ALPCharacter* By) override;
private:
	float Left = 0;
	float Beat = 0;
};
