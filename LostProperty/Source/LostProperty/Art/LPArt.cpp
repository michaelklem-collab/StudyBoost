#include "Art/LPArt.h"
#include "LPPalette.h"
#include "Components/AudioComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/Engine.h"
#include "Engine/GameInstance.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "MeshDescription.h"
#include "Misc/FileHelper.h"
#include "Misc/PackageName.h"
#include "Misc/Paths.h"
#include "Sound/SoundAttenuation.h"
#include "StaticMeshAttributes.h"

void ULPSound::Load(const FLPSoundData& InData, bool bInRepeat)
{
	Data = InData;
	bRepeat = bInRepeat;
	SetSampleRate(Data->Rate);
	NumChannels = Data->Channels;
	Duration = bRepeat ? 10000.0f : static_cast<float>(Data->Samples.size()) / static_cast<float>(Data->Rate * Data->Channels);
	bLooping = bRepeat;
	SoundGroup = SOUNDGROUP_Default;
}

int32 ULPSound::GeneratePCMData(uint8* PCMData, const int32 SamplesNeeded)
{
	// Runs on the audio thread. The samples never change after loading, so no lock is needed.
	if (!Data.IsValid() || SamplesNeeded <= 0)
	{
		return 0;
	}
	int16* Out = reinterpret_cast<int16*>(PCMData);
	const int64 Total = static_cast<int64>(Data->Samples.size());
	for (int32 Index = 0; Index < SamplesNeeded; ++Index)
	{
		if (Cursor >= Total && bRepeat)
		{
			Cursor = 0;
		}
		Out[Index] = Cursor < Total ? Data->Samples[static_cast<size_t>(Cursor++)] : 0;
	}
	return SamplesNeeded * static_cast<int32>(sizeof(int16));
}

ULPArt* ULPArt::Get(const UObject* Context)
{
	const UWorld* World = GEngine && Context ? GEngine->GetWorldFromContextObject(Context, EGetWorldErrorMode::ReturnNull) : nullptr;
	if (!World || World->GetNetMode() == NM_DedicatedServer || !World->GetGameInstance())
	{
		return nullptr;
	}
	return World->GetGameInstance()->GetSubsystem<ULPArt>();
}

static FString ContentFile(const TCHAR* Folder, FName Name, const TCHAR* Extension)
{
	return FPaths::ProjectContentDir() / TEXT("LostProperty") / Folder / Name.ToString() + Extension;
}

static UStaticMesh* BuildMesh(UObject* Owner, const lp::MeshData& From)
{
	FMeshDescription Description;
	FStaticMeshAttributes Attributes(Description);
	Attributes.Register();
	TVertexAttributesRef<FVector3f> Positions = Attributes.GetVertexPositions();
	TVertexInstanceAttributesRef<FVector3f> Normals = Attributes.GetVertexInstanceNormals();
	TVertexInstanceAttributesRef<FVector3f> Tangents = Attributes.GetVertexInstanceTangents();
	TVertexInstanceAttributesRef<float> Signs = Attributes.GetVertexInstanceBinormalSigns();
	TVertexInstanceAttributesRef<FVector2f> UVs = Attributes.GetVertexInstanceUVs();
	TPolygonGroupAttributesRef<FName> SlotNames = Attributes.GetPolygonGroupMaterialSlotNames();
	UVs.SetNumChannels(1);

	const int32 VertexCount = static_cast<int32>(From.Vertices.size());
	const int32 TriangleCount = static_cast<int32>(From.TriangleSlot.size());
	Description.ReserveNewVertices(VertexCount);
	Description.ReserveNewVertexInstances(VertexCount);
	Description.ReserveNewTriangles(TriangleCount);
	Description.ReserveNewPolygonGroups(static_cast<int32>(From.Slots.size()));

	TArray<FPolygonGroupID> Groups;
	TArray<FStaticMaterial> Materials;
	for (const std::string& Slot : From.Slots)
	{
		const FName SlotName(UTF8_TO_TCHAR(Slot.c_str()));
		const FPolygonGroupID Group = Description.CreatePolygonGroup();
		SlotNames[Group] = SlotName;
		Groups.Add(Group);
		Materials.Add(FStaticMaterial(nullptr, SlotName, SlotName));
	}
	TArray<FVertexInstanceID> Corners;
	Corners.Reserve(VertexCount);
	for (const lp::MeshData::Vertex& V : From.Vertices)
	{
		const FVertexID Vertex = Description.CreateVertex();
		Positions[Vertex] = FVector3f(V.Px, V.Py, V.Pz);
		const FVertexInstanceID Corner = Description.CreateVertexInstance(Vertex);
		const FVector3f Normal(V.Nx, V.Ny, V.Nz);
		const FVector3f Side = FMath::Abs(Normal.Z) < .9f ? FVector3f(0, 0, 1) : FVector3f(1, 0, 0);
		Normals[Corner] = Normal;
		Tangents[Corner] = FVector3f::CrossProduct(Side, Normal).GetSafeNormal();
		Signs[Corner] = 1.0f;
		UVs.Set(Corner, 0, FVector2f(V.Px * .01f, V.Pz * .01f));
		Corners.Add(Corner);
	}
	for (int32 Index = 0; Index < TriangleCount; ++Index)
	{
		const FVertexInstanceID Triangle[3] = {
			Corners[static_cast<int32>(From.Indices[static_cast<size_t>(Index) * 3])],
			Corners[static_cast<int32>(From.Indices[static_cast<size_t>(Index) * 3 + 1])],
			Corners[static_cast<int32>(From.Indices[static_cast<size_t>(Index) * 3 + 2])]};
		Description.CreateTriangle(Groups[From.TriangleSlot[static_cast<size_t>(Index)]], MakeArrayView(Triangle, 3));
	}

	UStaticMesh* Mesh = NewObject<UStaticMesh>(Owner, NAME_None, RF_Transient);
	Mesh->SetStaticMaterials(Materials);
	Mesh->NeverStream = true;
	UStaticMesh::FBuildMeshDescriptionsParams Params;
	Params.bFastBuild = true;
	Params.bBuildSimpleCollision = false;
	Params.bMarkPackageDirty = false;
	Params.bCommitMeshDescription = false;
	TArray<const FMeshDescription*> Descriptions;
	Descriptions.Add(&Description);
	return Mesh->BuildFromMeshDescriptions(Descriptions, Params) ? Mesh : nullptr;
}

UStaticMesh* ULPArt::Mesh(FName Name)
{
	if (const TObjectPtr<UStaticMesh>* Found = Meshes.Find(Name))
	{
		return *Found;
	}
	UStaticMesh* Result = nullptr;
	const FString Asset = FString::Printf(TEXT("/Game/LostProperty/Meshes/SM_%s"), *Name.ToString());
	if (FPackageName::DoesPackageExist(Asset))
	{
		Result = LoadObject<UStaticMesh>(nullptr, *Asset);
	}
	TArray<uint8> Bytes;
	lp::MeshData Data;
	if (!Result && FFileHelper::LoadFileToArray(Bytes, *ContentFile(TEXT("Meshes"), Name, TEXT(".lpm"))) && lp::ReadMesh(Bytes.GetData(), static_cast<size_t>(Bytes.Num()), Data))
	{
		Result = BuildMesh(this, Data);
	}
	if (!Result)
	{
		UE_LOG(LogLostProperty, Error, TEXT("No usable model called %s. Using a cube."), *Name.ToString());
		Result = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube"));
	}
	TArray<FString>& Names = Slots.Add(Name);
	if (Result)
	{
		for (const FStaticMaterial& Material : Result->GetStaticMaterials())
		{
			Names.Add(Material.MaterialSlotName.ToString());
		}
	}
	Meshes.Add(Name, Result);
	return Result;
}

FLinearColor ULPArt::Hue(lp::Colour Colour)
{
	const lp::Paint& P = lp::HuePaint(Colour < lp::Colour::Count ? Colour : lp::Colour::Red);
	return FLinearColor::FromSRGBColor(FColor(P.R, P.G, P.B));
}

FLinearColor ULPArt::SkinTone(int32 Index)
{
	const uint8* Tone = lp::SkinTones[FMath::Clamp(Index, 0, 5)];
	return FLinearColor::FromSRGBColor(FColor(Tone[0], Tone[1], Tone[2]));
}

UMaterialInterface* ULPArt::Paint(const FString& Slot, const FLinearColor& Tint, const FLinearColor& Skin)
{
	FLinearColor Colour(.5f, .5f, .5f);
	float Rough = .55f, Metal = 0, Glow = 0;
	if (Slot == TEXT("Tint")) { Colour = Tint; }
	else if (Slot == TEXT("TintDark")) { Colour = Tint * .45f; }
	else if (Slot == TEXT("Skin")) { Colour = Skin; }
	else
	{
		for (const lp::Paint& Plain : lp::Paints())
		{
			if (Slot == UTF8_TO_TCHAR(Plain.Slot))
			{
				lp::Paint P = Plain;
				lp::PlacePaint(Theme, Plain.Slot, P);
				Colour = FLinearColor::FromSRGBColor(FColor(P.R, P.G, P.B));
				Rough = P.Rough;
				Metal = P.Metal;
				Glow = P.Glow;
			}
		}
	}
	Colour.A = 1;
	const FString Key = FString::Printf(TEXT("%s_%s"), *Slot, *Colour.ToFColor(true).ToHex());
	if (const TObjectPtr<UMaterialInstanceDynamic>* Found = Paints.Find(Key))
	{
		return *Found;
	}
	if (!BaseMaterial)
	{
		const TCHAR* Ours = TEXT("/Game/LostProperty/Materials/M_LP");
		if (FPackageName::DoesPackageExist(Ours)) { BaseMaterial = LoadObject<UMaterialInterface>(nullptr, Ours); }
		if (!BaseMaterial) { BaseMaterial = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")); }
	}
	UMaterialInstanceDynamic* Material = UMaterialInstanceDynamic::Create(BaseMaterial, this);
	Material->SetVectorParameterValue(TEXT("Color"), Colour);
	Material->SetScalarParameterValue(TEXT("Roughness"), Rough);
	Material->SetScalarParameterValue(TEXT("Metallic"), Metal);
	Material->SetScalarParameterValue(TEXT("Glow"), Glow);
	Paints.Add(Key, Material);
	return Material;
}

void ULPArt::Dress(UStaticMeshComponent* Component, FName Name, FLinearColor Tint, FLinearColor Skin)
{
	if (!Component)
	{
		return;
	}
	Component->SetStaticMesh(Mesh(Name));
	const TArray<FString>& Names = Slots.FindChecked(Name);
	for (int32 Index = 0; Index < Names.Num(); ++Index)
	{
		Component->SetMaterial(Index, Paint(Names[Index], Tint, Skin));
	}
}

ULPSound* ULPArt::MakeSound(FName Name, bool bRepeat)
{
	FLPSoundData* Found = Sounds.Find(Name);
	if (!Found)
	{
		TArray<uint8> Bytes;
		lp::Sound Loaded;
		FLPSoundData Data;
		if (FFileHelper::LoadFileToArray(Bytes, *ContentFile(TEXT("Audio"), Name, TEXT(".wav"))) && lp::ReadWav(Bytes.GetData(), static_cast<size_t>(Bytes.Num()), Loaded))
		{
			Data = MakeShared<lp::Sound, ESPMode::ThreadSafe>(MoveTemp(Loaded));
		}
		else
		{
			UE_LOG(LogLostProperty, Error, TEXT("No usable sound called %s."), *Name.ToString());
		}
		Found = &Sounds.Add(Name, Data);
	}
	if (!Found->IsValid())
	{
		return nullptr;
	}
	ULPSound* Sound = NewObject<ULPSound>(this);
	Sound->Load(*Found, bRepeat);
	return Sound;
}

USoundAttenuation* ULPArt::Distance()
{
	if (!Falloff)
	{
		Falloff = NewObject<USoundAttenuation>(this);
		Falloff->Attenuation.bAttenuate = true;
		Falloff->Attenuation.bSpatialize = true;
		Falloff->Attenuation.AttenuationShapeExtents = FVector(250, 0, 0);
		Falloff->Attenuation.FalloffDistance = 2200;
	}
	return Falloff;
}

void ULPArt::Play(const UObject* Context, FName Name, const FVector& At, float Volume, float Pitch)
{
	ULPSound* Sound = Volume * EffectsVolume > .01f ? MakeSound(Name, false) : nullptr;
	if (!Sound)
	{
		return;
	}
	if (UAudioComponent* Audio = UGameplayStatics::SpawnSoundAtLocation(Context, Sound, At, FRotator::ZeroRotator, Volume * EffectsVolume, Pitch, 0, Distance()))
	{
		// Generated sounds don't end by themselves.
		Audio->StopDelayed(Sound->Duration / FMath::Max(Pitch, .1f) + .05f);
	}
}

void ULPArt::Play2D(const UObject* Context, FName Name, float Volume, float Pitch)
{
	ULPSound* Sound = Volume * EffectsVolume > .01f ? MakeSound(Name, false) : nullptr;
	if (UAudioComponent* Audio = Sound ? UGameplayStatics::SpawnSound2D(Context, Sound, Volume * EffectsVolume, Pitch) : nullptr)
	{
		Audio->StopDelayed(Sound->Duration / FMath::Max(Pitch, .1f) + .05f);
	}
}

UAudioComponent* ULPArt::Loop(const UObject* Context, FName Name, USceneComponent* Where, float Volume)
{
	ULPSound* Sound = MakeSound(Name, true);
	if (!Sound)
	{
		return nullptr;
	}
	if (Where)
	{
		return UGameplayStatics::SpawnSoundAttached(Sound, Where, NAME_None, FVector::ZeroVector, EAttachLocation::KeepRelativeOffset, true, Volume, 1, 0, Distance());
	}
	return UGameplayStatics::SpawnSound2D(Context, Sound, Volume);
}

ALPBits* ULPArt::Bits(const UObject* Context)
{
	UWorld* World = Context ? Context->GetWorld() : nullptr;
	if (!World || World->bIsTearingDown) { return nullptr; }
	ALPBits* Here = BitsHere.Get();
	if (!Here || Here->GetWorld() != World)
	{
		Here = World->SpawnActor<ALPBits>(ALPBits::StaticClass(), FTransform::Identity);
		BitsHere = Here;
	}
	return Here;
}

void ULPArt::Burst(const UObject* Context, ELPBurst Kind, const FVector& At, int32 Amount, const FLinearColor& Tint)
{
	if (ALPBits* Here = Bits(Context)) { Here->Burst(Kind, At, Amount, Tint); }
}
