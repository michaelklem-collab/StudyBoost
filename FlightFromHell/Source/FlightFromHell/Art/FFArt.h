// Models, materials and sounds. Everything is read from Content/Flight as plain files, so the project needs no
// import step. An artist can replace any model by adding a static mesh called /Game/Flight/Meshes/SM_<name>.
#pragma once
#include "FlightFromHell.h"
#include "FFMesh.h"
#include "FFPlace.h"
#include "FFTypes.h"
#include "Art/FFBits.h"
#include "Sound/SoundWaveProcedural.h"
#include "Subsystems/GameInstanceSubsystem.h"
#include "FFArt.generated.h"

class UAudioComponent;
class UMaterialInstanceDynamic;
class UMaterialInterface;
class USoundAttenuation;
class UStaticMesh;
class UStaticMeshComponent;

using FFFSoundData = TSharedPtr<const ff::Sound, ESPMode::ThreadSafe>;

/** Plays samples that are already in memory. One of these is made for each play, because each keeps its own place. */
UCLASS()
class UFFSound : public USoundWaveProcedural
{
	GENERATED_BODY()

public:
	void Load(const FFFSoundData& InData, bool bInRepeat);
	virtual int32 GeneratePCMData(uint8* PCMData, const int32 SamplesNeeded) override;

private:
	FFFSoundData Data;
	int64 Cursor = 0;
	bool bRepeat = false;
};

UCLASS()
class UFFArt : public UGameInstanceSubsystem
{
	GENERATED_BODY()

public:
	/** Null on a dedicated server or while the world is closing, so check it. */
	static UFFArt* Get(const UObject* Context);

	UStaticMesh* Mesh(FName Name);
	/** Gives a component its model and paint. */
	void Dress(UStaticMeshComponent* Component, FName Name, FLinearColor Tint = FLinearColor::White, FLinearColor Skin = FLinearColor::White);

	void Play(const UObject* Context, FName Name, const FVector& At, float Volume = 1, float Pitch = 1);
	void Play2D(const UObject* Context, FName Name, float Volume = 1, float Pitch = 1);
	/** Loops until stopped. Follows Where if given, otherwise plays everywhere. */
	UAudioComponent* Loop(const UObject* Context, FName Name, USceneComponent* Where, float Volume);

	/** Puffs, stars and the rest. Seen only on this machine. */
	void Burst(const UObject* Context, EFFBurst Kind, const FVector& At, int32 Amount, const FLinearColor& Tint = FLinearColor::White);
	AFFBits* Bits(const UObject* Context);

	static FLinearColor Hue(ff::Colour Colour);
	static FLinearColor SkinTone(int32 Index);

	/** Set while dressing a place's own walls and floor, so they come out in its colours. */
	ff::PlaceId Theme = ff::PlaceId::Central;

	float EffectsVolume = 1;
	float MusicVolume = .7f;

private:
	UMaterialInterface* Paint(const FString& Slot, const FLinearColor& Tint, const FLinearColor& Skin);
	UFFSound* MakeSound(FName Name, bool bRepeat);
	USoundAttenuation* Distance();

	UPROPERTY() TMap<FName, TObjectPtr<UStaticMesh>> Meshes;
	UPROPERTY() TMap<FString, TObjectPtr<UMaterialInstanceDynamic>> Paints;
	UPROPERTY() TObjectPtr<UMaterialInterface> BaseMaterial;
	UPROPERTY() TObjectPtr<USoundAttenuation> Falloff;
	TWeakObjectPtr<AFFBits> BitsHere;
	TMap<FName, TArray<FString>> Slots;
	TMap<FName, FFFSoundData> Sounds;
};
