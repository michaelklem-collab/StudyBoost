#include "Game/LPGameInstance.h"
#include "Art/LPArt.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"

static const TCHAR* SaveName = TEXT("LostProperty");
static const TCHAR* Map = TEXT("/Engine/Maps/Entry");

void ULPGameInstance::Init()
{
	Super::Init();
	Save = Cast<ULPSave>(UGameplayStatics::LoadGameFromSlot(SaveName, 0));
	if (!Save)
	{
		Save = Cast<ULPSave>(UGameplayStatics::CreateSaveGameObject(ULPSave::StaticClass()));
	}
	Profile.Day = Save->Day;
	Profile.Money = Save->Money;
	Profile.Reputation = Save->Reputation;
	Profile.Owned = static_cast<uint32>(Save->Owned);
	Profile.Hat = Save->Hat;
	Profile.BestScore = Save->BestScore;
	Profile.Place = Save->Place;
	lp::Repair(Profile);
	ApplySound();
	if (GEngine)
	{
		GEngine->OnNetworkFailure().AddUObject(this, &ULPGameInstance::OnNetworkFailure);
		GEngine->OnTravelFailure().AddUObject(this, &ULPGameInstance::OnTravelFailure);
	}
}

void ULPGameInstance::Store()
{
	Save->Day = Profile.Day;
	Save->Money = Profile.Money;
	Save->Reputation = Profile.Reputation;
	Save->Owned = static_cast<int32>(Profile.Owned);
	Save->Hat = Profile.Hat;
	Save->BestScore = Profile.BestScore;
	Save->Place = Profile.Place;
	UGameplayStatics::SaveGameToSlot(Save, SaveName, 0);
}

void ULPGameInstance::ResetProgress()
{
	Profile = lp::Profile();
	Store();
}

void ULPGameInstance::ApplySound() const
{
	if (ULPArt* Art = GetSubsystem<ULPArt>())
	{
		Art->EffectsVolume = Save->Effects;
		Art->MusicVolume = Save->Music;
	}
}

void ULPGameInstance::PlaySolo()
{
	UGameplayStatics::OpenLevel(this, Map, true, TEXT("game=/Script/LostProperty.LPGameMode"));
}

void ULPGameInstance::Host()
{
	UGameplayStatics::OpenLevel(this, Map, true, TEXT("game=/Script/LostProperty.LPGameMode?listen"));
}

bool ULPGameInstance::Join(const FString& Address)
{
	// Only what a host name or address can contain, so nobody can paste in extra travel options.
	FString Clean = Address.TrimStartAndEnd();
	for (const TCHAR Letter : Clean)
	{
		if (!FChar::IsAlnum(Letter) && !FString(TEXT(".:-[]")).Contains(FString::Chr(Letter)))
		{
			return false;
		}
	}
	APlayerController* Player = GetFirstLocalPlayerController();
	if (Clean.IsEmpty() || !Player)
	{
		return false;
	}
	Save->LastAddress = Clean;
	Store();
	Player->ClientTravel(Clean, TRAVEL_Absolute);
	return true;
}

void ULPGameInstance::BackToMenu()
{
	UGameplayStatics::OpenLevel(this, Map, true, TEXT("game=/Script/LostProperty.LPMenuGameMode"));
}

void ULPGameInstance::OnNetworkFailure(UWorld* World, UNetDriver* Driver, ENetworkFailure::Type Type, const FString& Message)
{
	// The engine returns to the default map by itself, which is the menu.
	Notice = TEXT("The connection was lost. The station denies everything.");
}

void ULPGameInstance::OnTravelFailure(UWorld* World, ETravelFailure::Type Type, const FString& Message)
{
	Notice = TEXT("Couldn't get there. Check the address and that the host is still open.");
}
