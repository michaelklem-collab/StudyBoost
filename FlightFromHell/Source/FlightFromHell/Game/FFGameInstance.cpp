#include "Game/FFGameInstance.h"
#include "Art/FFArt.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"

static const TCHAR* SaveName = TEXT("FlightFromHell");
static const TCHAR* Map = TEXT("/Engine/Maps/Entry");

void UFFGameInstance::Init()
{
	Super::Init();
	Save = Cast<UFFSave>(UGameplayStatics::LoadGameFromSlot(SaveName, 0));
	if (!Save)
	{
		Save = Cast<UFFSave>(UGameplayStatics::CreateSaveGameObject(UFFSave::StaticClass()));
	}
	Profile.Day = Save->Day;
	Profile.Money = Save->Money;
	Profile.Reputation = Save->Reputation;
	Profile.Owned = static_cast<uint32>(Save->Owned);
	Profile.Hat = Save->Hat;
	Profile.BestScore = Save->BestScore;
	Profile.Place = Save->Place;
	ff::Repair(Profile);
	ApplySound();
	if (GEngine)
	{
		GEngine->OnNetworkFailure().AddUObject(this, &UFFGameInstance::OnNetworkFailure);
		GEngine->OnTravelFailure().AddUObject(this, &UFFGameInstance::OnTravelFailure);
	}
}

void UFFGameInstance::Store()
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

void UFFGameInstance::ResetProgress()
{
	Profile = ff::Profile();
	Store();
}

void UFFGameInstance::ApplySound() const
{
	if (UFFArt* Art = GetSubsystem<UFFArt>())
	{
		Art->EffectsVolume = Save->Effects;
		Art->MusicVolume = Save->Music;
	}
}

void UFFGameInstance::PlaySolo()
{
	UGameplayStatics::OpenLevel(this, Map, true, TEXT("game=/Script/FlightFromHell.FFGameMode"));
}

void UFFGameInstance::Host()
{
	UGameplayStatics::OpenLevel(this, Map, true, TEXT("game=/Script/FlightFromHell.FFGameMode?listen"));
}

bool UFFGameInstance::Join(const FString& Address)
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

void UFFGameInstance::BackToMenu()
{
	UGameplayStatics::OpenLevel(this, Map, true, TEXT("game=/Script/FlightFromHell.FFMenuGameMode"));
}

void UFFGameInstance::OnNetworkFailure(UWorld* World, UNetDriver* Driver, ENetworkFailure::Type Type, const FString& Message)
{
	// The engine returns to the default map by itself, which is the menu.
	Notice = TEXT("The connection was lost. The station denies everything.");
}

void UFFGameInstance::OnTravelFailure(UWorld* World, ETravelFailure::Type Type, const FString& Message)
{
	Notice = TEXT("Couldn't get there. Check the address and that the host is still open.");
}
