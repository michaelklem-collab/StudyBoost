// Models, materials and sounds. Everything is read from Content/LostProperty as plain files, so the project needs no
// import step. An artist can replace any model by adding a static mesh called /Game/LostProperty/Meshes/SM_<name>.
#pragma once
#include "LostProperty.h"
#include "LPMesh.h"
#include "LPPlace.h"
#include "LPTypes.h"
#include "Art/LPBits.h"
#include "Sound/SoundWaveProcedural.h"
#include "Subsystems/GameInstanceSubsystem.h"
#include "LPArt.generated.h"

class UAudioComponent;
class UMaterialInstanceDynamic;
class UMaterialInterface;
class USoundAttenuation;
class UStaticMesh;
class UStaticMeshComponent;

using FLPSoundData = TSharedPtr<const lp::Sound, ESPMode::ThreadSafe>;

/** Plays samples that are already in memory. One of these is made for each play, because each keeps its own place. */
UCLASS()
class ULPSound : public USoundWaveProcedural
{
	GENERATED_BODY()

public:
	void Load(const FLPSoundData& InData, bool bInRepeat);
	virtual int32 GeneratePCMData(uint8* PCMData, const int32 SamplesNeeded) override;

private:
	FLPSoundData Data;
	int64 Cursor = 0;
	bool bRepeat = false;
};

UCLASS()
class ULPArt : public UGameInstanceSubsystem
{
	GENERATED_BODY()

public:
	/** Null on a dedicated server or while the world is closing, so check it. */
	static ULPArt* Get(const UObject* Context);

	UStaticMesh* Mesh(FName Name);
	/** Gives a component its model and paint. */
	void Dress(UStaticMeshComponent* Component, FName Name, FLinearColor Tint = FLinearColor::White, FLinearColor Skin = FLinearColor::White);

	void Play(const UObject* Context, FName Name, const FVector& At, float Volume = 1, float Pitch = 1);
	void Play2D(const UObject* Context, FName Name, float Volume = 1, float Pitch = 1);
	/** Loops until stopped. Follows Where if given, otherwise plays everywhere. */
	UAudioComponent* Loop(const UObject* Context, FName Name, USceneComponent* Where, float Volume);

	/** Puffs, stars and the rest. Seen only on this machine. */
	void Burst(const UObject* Context, ELPBurst Kind, const FVector& At, int32 Amount, const FLinearColor& Tint = FLinearColor::White);
	ALPBits* Bits(const UObject* Context);

	static FLinearColor Hue(lp::Colour Colour);
	static FLinearColor SkinTone(int32 Index);

	/** Set while dressing a place's own walls and floor, so they come out in its colours. */
	lp::PlaceId Theme = lp::PlaceId::Central;

	float EffectsVolume = 1;
	float MusicVolume = .7f;

private:
	UMaterialInterface* Paint(const FString& Slot, const FLinearColor& Tint, const FLinearColor& Skin);
	ULPSound* MakeSound(FName Name, bool bRepeat);
	USoundAttenuation* Distance();

	UPROPERTY() TMap<FName, TObjectPtr<UStaticMesh>> Meshes;
	UPROPERTY() TMap<FString, TObjectPtr<UMaterialInstanceDynamic>> Paints;
	UPROPERTY() TObjectPtr<UMaterialInterface> BaseMaterial;
	UPROPERTY() TObjectPtr<USoundAttenuation> Falloff;
	TWeakObjectPtr<ALPBits> BitsHere;
	TMap<FName, TArray<FString>> Slots;
	TMap<FName, FLPSoundData> Sounds;
};
