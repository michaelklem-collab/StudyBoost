#include "Game/LPGameMode.h"
#include "Game/LPGameInstance.h"
#include "Game/LPGameState.h"
#include "Game/LPPlayerController.h"
#include "Items/LPItem.h"
#include "LPLayout.h"
#include "People/LPCharacter.h"
#include "People/LPCustomer.h"
#include "People/LPThief.h"
#include "World/LPCannon.h"
#include "World/LPFixtures.h"
#include "World/LPStation.h"
#include "Components/ShapeComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/GameSession.h"

namespace S = lp::Station;
static constexpr float NormalBelt = 85, FastBelt = 330;

static FTransform AtSpot(const lp::Spot& Spot) { return FTransform(FRotator(0, Spot.Yaw, 0), FVector(Spot.X, Spot.Y, Spot.Z)); }
template <typename T> static T* SpawnAt(UWorld* World, const lp::Spot& Spot)
{
	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
	return World->SpawnActor<T>(T::StaticClass(), AtSpot(Spot), Params);
}
static FString Pick(const std::vector<const char*>& Lines) { return UTF8_TO_TCHAR(Lines[static_cast<size_t>(FMath::RandHelper(static_cast<int32>(Lines.size())))]); }
static FName Mumble() { static const FName Voices[] = {TEXT("mumble_a"), TEXT("mumble_b"), TEXT("mumble_c")}; return Voices[FMath::RandHelper(3)]; }

ALPGameMode::ALPGameMode()
{
	PrimaryActorTick.bCanEverTick = true;
	DefaultPawnClass = ALPCharacter::StaticClass();
	PlayerControllerClass = ALPPlayerController::StaticClass();
	GameStateClass = ALPGameState::StaticClass();
	bStartPlayersAsSpectators = false;
	AtWindow.SetNum(lp::Ledger::Windows);
	Ordered.Init(false, lp::Ledger::Windows);
}

ALPGameState* ALPGameMode::State() const { return GetGameState<ALPGameState>(); }
float ALPGameMode::Now() const { return static_cast<float>(State()->GetServerWorldTimeSeconds()); }
bool ALPGameMode::HasPower() const { return State()->bPower; }
void ALPGameMode::Tannoy(const FString& Words) { State()->MulticastTannoy(Words); }

void ALPGameMode::InitGame(const FString& MapName, const FString& Options, FString& ErrorMessage)
{
	Super::InitGame(MapName, Options, ErrorMessage);
	// Before anybody arrives, so there's always a floor to stand on.
	GetWorld()->SpawnActor<ALPStation>(ALPStation::StaticClass(), FTransform::Identity);
}

void ALPGameMode::PreLogin(const FString& Options, const FString& Address, const FUniqueNetIdRepl& UniqueId, FString& ErrorMessage)
{
	Super::PreLogin(Options, Address, UniqueId, ErrorMessage);
	if (ErrorMessage.IsEmpty() && GetNumPlayers() >= 4) { ErrorMessage = TEXT("This department is fully staffed."); }
}

void ALPGameMode::BeginPlay()
{
	Super::BeginPlay();
	if (const ULPGameInstance* Game = GetGameInstance<ULPGameInstance>()) { Bank = Game->Profile; }
	Dice = lp::Rng(static_cast<uint64_t>(FDateTime::UtcNow().GetTicks()));
	SpawnAt<ALPBell>(GetWorld(), S::Bell);
	SpawnAt<ALPBoard>(GetWorld(), S::Board);
	SpawnAt<ALPScale>(GetWorld(), S::Scale);
	Breaker = SpawnAt<ALPBreaker>(GetWorld(), S::Breaker);
	for (const lp::Spot& Spot : S::Shelves) { Shelves.Add(SpawnAt<ALPShelf>(GetWorld(), Spot)); }
	SpawnAt<ALPCannon>(GetWorld(), lp::Cannon::At);
	PlaceEquipment();
	ShowBank();
	State()->BeltSpeed = NormalBelt;
	PutOutToys();
}

void ALPGameMode::PutOutToys()
{
	// Something to play with while waiting for friends.
	for (int32 Index = 0; Index < 4; ++Index)
	{
		static const char* const Toys[] = {"rubber_duck", "bowling_ball", "umbrella", "teapot"};
		ALPItem::Spawn(GetWorld(), {lp::FindItem(Toys[Index]), static_cast<lp::Colour>(Index)}, FTransform(FVector(300 + 70 * Index, 200, 40)));
	}
}

void ALPGameMode::MoveTo(int32 Place)
{
	ALPGameState* Out = State();
	if (Out->Phase == ELPPhase::Open || Place == Bank.Place || !lp::PlaceIsOpen(Place, Bank.Day)) { return; }
	Bank.Place = Place;
	ShowBank();
	ClearRoom();
	PutOutToys();
	Tannoy(UTF8_TO_TCHAR(lp::GetPlace(Place).Welcome));
}

void ALPGameMode::NoteStolen(ALPItem* Item)
{
	if (!IsValid(Item)) { return; }
	if (!Item->bVisitor) { Stolen.Add(Item->Key()); }
	Item->LetEveryoneGo();
	Item->Destroy();
	Tannoy(TEXT("The raccoon would like it known that it found that fairly."));
}

void ALPGameMode::RestartPlayer(AController* NewPlayer)
{
	if (!NewPlayer || NewPlayer->IsPendingKillPending()) { return; }
	int32 Taken = 0;
	for (TActorIterator<ALPCharacter> It(GetWorld()); It; ++It) { Taken |= 1 << (It->Slot % 4); }
	int32 Slot = 0;
	while (Slot < 3 && (Taken & (1 << Slot))) { ++Slot; }
	NextSlot = Slot;
	const lp::Spot& Start = S::Starts[Slot];
	RestartPlayerAtTransform(NewPlayer, FTransform(FRotator(0, Start.Yaw, 0), FVector(Start.X, Start.Y, 82)));
	NewPlayer->SetControlRotation(FRotator(0, Start.Yaw, 0));
}

APawn* ALPGameMode::SpawnDefaultPawnAtTransform_Implementation(AController* NewPlayer, const FTransform& SpawnTransform)
{
	// Deferred, so they're already in the right overalls the first time anyone sees them.
	ALPCharacter* Who = GetWorld()->SpawnActorDeferred<ALPCharacter>(ALPCharacter::StaticClass(), SpawnTransform, nullptr, nullptr, ESpawnActorCollisionHandlingMethod::AlwaysSpawn);
	if (Who)
	{
		Who->Slot = static_cast<uint8>(NextSlot);
		Who->FinishSpawning(SpawnTransform);
	}
	return Who;
}

void ALPGameMode::PlaceEquipment()
{
	for (AActor* Extra : Extras) { if (IsValid(Extra)) { Extra->Destroy(); } }
	Extras.Reset();
	if (Owns(lp::UpgradeId::Trolley)) { Extras.Add(SpawnAt<ALPTrolley>(GetWorld(), S::Trolley)); }
	if (Owns(lp::UpgradeId::QuietCupboard)) { Extras.Add(SpawnAt<ALPCupboard>(GetWorld(), S::Cupboard)); }
	if (Owns(lp::UpgradeId::ScannerArch)) { Extras.Add(SpawnAt<ALPArch>(GetWorld(), S::Arch)); }
}

void ALPGameMode::ShowBank()
{
	ALPGameState* Out = State();
	Out->Day = Bank.Day;
	Out->Money = Bank.Money;
	Out->Reputation = Bank.Reputation;
	Out->Owned = static_cast<int32>(Bank.Owned);
	Out->Place = static_cast<uint8>(Bank.Place);
	if (ULPGameInstance* Game = GetGameInstance<ULPGameInstance>())
	{
		Bank.Hat = Game->Profile.Hat;
		Game->Profile = Bank;
		Game->Store();
	}
}

bool ALPGameMode::Buy(lp::UpgradeId Id)
{
	if (State()->Phase == ELPPhase::Open || lp::Buy(Bank, Id) != lp::BuyResult::Bought) { return false; }
	PlaceEquipment();
	ShowBank();
	Tannoy(TEXT("A delivery has been made. Please pretend you ordered it on purpose."));
	return true;
}

void ALPGameMode::ClearRoom()
{
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		It->LetEveryoneGo();
		It->Destroy();
	}
	for (TActorIterator<ALPPuddle> It(GetWorld()); It; ++It) { It->Destroy(); }
	for (TActorIterator<ALPThief> It(GetWorld()); It; ++It) { It->Destroy(); }
}

void ALPGameMode::OpenUp()
{
	ALPGameState* Out = State();
	if (Out->Phase == ELPPhase::Open) { return; }
	ClearRoom();
	Ledger = lp::Ledger();
	const uint64 Seed = static_cast<uint64>(FMath::Rand()) << 16 ^ static_cast<uint64>(FDateTime::UtcNow().GetTicks());
	Dice = lp::Rng(Seed);
	Plan = lp::PlanShift(Seed, Bank.Day, FMath::Max(1, GetNumPlayers()));
	NextBeat = 0;
	OpenedAt = Now();
	OnTrain.Reset();
	Stolen.Reset();
	TrainDueAt = -1;
	bNextTrainWrapped = false;
	PeopleOutside = 0;
	Coming = Running = lp::EventId::Count;
	EventAt = EventEnds = -1;
	Out->Phase = ELPPhase::Open;
	Out->ShiftLength = Plan.Duration;
	Out->ClosesAt = OpenedAt + Plan.Duration;
	Out->Takings = 0;
	Out->Event = 255;
	Out->bPower = true;
	Out->bFlicker = false;
	Out->BeltSpeed = NormalBelt;
	UE_LOG(LogLostProperty, Log, TEXT("Day %d opens for %d staff: %d customers, seed %llu"), Bank.Day, Plan.Players, Plan.Customers, Seed);
	Tannoy(Bank.Day == 1 ? TEXT("Welcome to Lost Property. Shake it, poke it, weigh it. Then give it back to somebody.") : TEXT("The department is now open. Please form an orderly rumour."));
}

void ALPGameMode::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	ALPGameState* Out = State();
	if (Out->Phase != ELPPhase::Open) { return; }
	const float ShiftTime = Now() - OpenedAt;
	RunBeats(ShiftTime);
	UnloadBelt(DeltaSeconds);
	RunEvent(DeltaSeconds);
	BringCustomer();
	for (const lp::Request& Gone : Ledger.Tick(DeltaSeconds))
	{
		for (int32 Window = 0; Window < AtWindow.Num(); ++Window)
		{
			ALPCustomer* Who = AtWindow[Window];
			if (!Who || !Ordered[Window] || Ledger.At(Window)) { continue; }
			Who->SetMood(ELPMood::Cross);
			Who->Say(Pick(lp::Personas()[static_cast<size_t>(Gone.Who)].GaveUp), TEXT("huff"));
			Who->Leave(2.2f);
			AtWindow[Window] = nullptr;
			Ordered[Window] = false;
			break;
		}
	}
	CheckTrays(DeltaSeconds);
	ShowRequests();
	Out->Takings = Ledger.SoFar().Fees + Ledger.SoFar().Tips;
	if (ShiftTime >= Plan.Duration) { CloseDown(); }
}

void ALPGameMode::RunBeats(float ShiftTime)
{
	for (; NextBeat < Plan.Beats.size() && Plan.Beats[NextBeat].Time <= ShiftTime; ++NextBeat)
	{
		const lp::Beat& Beat = Plan.Beats[NextBeat];
		switch (Beat.Kind)
		{
		case lp::BeatKind::Train:
			TrainLoad += Beat.Amount;
			TrainDueAt = Now() + 2.4f;
			State()->MulticastTrain();
			break;
		case lp::BeatKind::Customer: ++PeopleOutside; break;
		case lp::BeatKind::Event: Warn(Beat.Which); break;
		}
	}
	if (TrainDueAt >= 0 && Now() >= TrainDueAt)
	{
		TrainDueAt = -1;
		for (const lp::ItemKey& Key : lp::PackTrain(Dice, TrainLoad, Bank.Day)) { OnTrain.Add({Key, bNextTrainWrapped}); }
		TrainLoad = 0;
		bNextTrainWrapped = false;
	}
}

int32 ALPGameMode::CountItems() const
{
	int32 Count = 0;
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It) { ++Count; }
	return Count;
}

void ALPGameMode::UnloadBelt(float DeltaSeconds)
{
	const float Belt = State()->BeltSpeedNow();
	if (OnTrain.Num() == 0 || Belt <= 0) { return; }
	UnloadClock -= DeltaSeconds * Belt / NormalBelt;
	if (UnloadClock > 0 || CountItems() >= lp::MaxLiveItems) { return; }
	UnloadClock = 1.15f;
	const FWaiting Next = OnTrain[0];
	OnTrain.RemoveAt(0);
	const FRotator Any(0, FMath::FRandRange(0.0f, 360.0f), 0);
	ALPItem::Spawn(GetWorld(), Next.Key, FTransform(Any, FVector(S::BeltFrom - 20, S::BeltY + FMath::FRandRange(-16.0f, 16.0f), S::BeltTop + 58)), Next.bWrapped);
}

void ALPGameMode::BringCustomer()
{
	for (int32 Window = 0; Window < AtWindow.Num(); ++Window)
	{
		ALPCustomer* Who = AtWindow[Window];
		if (Who && !Ordered[Window] && Who->HasArrived()) { TakeOrder(Window); }
		if (Who || PeopleOutside <= 0) { continue; }
		--PeopleOutside;
		// Who they are is settled when they order. For now they just need to look like somebody.
		ALPCustomer* Fresh = GetWorld()->SpawnActorDeferred<ALPCustomer>(ALPCustomer::StaticClass(), AtSpot(S::DoorIn), nullptr, nullptr, ESpawnActorCollisionHandlingMethod::AlwaysSpawn);
		std::vector<int32> Allowed;
		for (size_t Index = 0; Index < lp::Personas().size(); ++Index) { if (lp::Personas()[Index].MinDay <= Bank.Day) { Allowed.push_back(static_cast<int32>(Index)); } }
		Fresh->Persona = static_cast<int8>(Allowed[static_cast<size_t>(Dice.Below(static_cast<int>(Allowed.size())))]);
		Fresh->Tint = static_cast<uint8>(Dice.Below(6));
		Fresh->Skin = static_cast<uint8>(Dice.Below(5));
		Fresh->FinishSpawning(AtSpot(S::DoorIn));
		Fresh->SendTo(Window, lp::Personas()[static_cast<size_t>(Fresh->Persona)].Patience < 1 ? 1.35f : 1);
		AtWindow[Window] = Fresh;
		Ordered[Window] = false;
		return;
	}
}

void ALPGameMode::TakeOrder(int32 Window)
{
	std::vector<lp::ItemKey> Around, Free;
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		if (It->IsSmallBag() || It->IsBroken() || It->IsActorBeingDestroyed()) { continue; }
		const lp::ItemKey Key = It->Key();
		Around.push_back(Key);
		bool bWanted = false;
		for (int32 Other = 0; Other < lp::Ledger::Windows; ++Other) { bWanted |= Ledger.At(Other) && Ledger.At(Other)->Wanted == Key; }
		if (!bWanted && !It->bVisitor) { Free.push_back(Key); }
	}
	for (const FWaiting& Waiting : OnTrain) { Around.push_back(Waiting.Key); }
	for (const lp::ItemKey& Key : Stolen) { Around.push_back(Key); }
	if (Free.empty()) { return; } // nothing for them yet. They'll wait and nobody is charged for it
	ALPCustomer* Who = AtWindow[Window];
	const lp::Request Request = lp::MakeRequest(Dice, ++Tickets, Free[static_cast<size_t>(Dice.Below(static_cast<int>(Free.size())))], Around, Bank.Day, Plan.Players, Who->Persona);
	if (Ledger.Open(Window, Request))
	{
		Ordered[Window] = true;
		Who->SetMood(ELPMood::Waiting);
		Who->Say(UTF8_TO_TCHAR((Request.Opener + " " + Request.Clues[0].Text).c_str()), Mumble());
	}
}

void ALPGameMode::AskMore(int32 Window)
{
	if (State()->Phase != ELPPhase::Open || !AtWindow.IsValidIndex(Window) || !AtWindow[Window] || !Ledger.AskMore(Window)) { return; }
	const lp::Request* Request = Ledger.At(Window);
	AtWindow[Window]->Say(UTF8_TO_TCHAR(Request->Clues[static_cast<size_t>(Request->Told - 1)].Text.c_str()), Mumble());
}

void ALPGameMode::CheckTrays(float DeltaSeconds)
{
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		ALPItem* Item = *It;
		if (Item->IsActorBeingDestroyed()) { continue; }
		const FVector At = Item->GetActorLocation();
		int32 Window = INDEX_NONE;
		for (int32 Index = 0; Index < lp::Ledger::Windows; ++Index)
		{
			// The tray, plus the space in front of the customer, so a good throw counts.
			if (FMath::Abs(At.X - S::WindowX[Index]) < 105 && At.Y < S::CounterY + 45 && At.Y > S::QueueY - 55 && At.Z > 60 && At.Z < 215) { Window = Index; }
		}
		const bool bThrownAtThem = At.Y < S::CounterY - 45;
		if (Window == INDEX_NONE || Item->IsHeld() || Now() < Item->RefusedUntil || (!bThrownAtThem && Item->Speed().Size() > 90))
		{
			Item->RestingOnTray = 0;
			continue;
		}
		Item->RestingOnTray += DeltaSeconds;
		if (!Ordered[Window] || !Ledger.At(Window) || Item->RestingOnTray < (bThrownAtThem ? .02f : .4f)) { continue; }

		ALPCustomer* Who = AtWindow[Window];
		const lp::Persona& Person = lp::Personas()[static_cast<size_t>(Ledger.At(Window)->Who)];
		const int32 Before = Ledger.SoFar().Fees + Ledger.SoFar().Tips;
		if (Item->IsSmallBag() || Item->IsWrapped()) // not an answer, so not a mistake either
		{
			Who->Say(Item->IsWrapped() ? TEXT("What is it? No, YOU open it.") : TEXT("That's a bag. I said nothing about a bag."), TEXT("huff"));
			Refuse(Item, Window);
			return;
		}
		const lp::Verdict Verdict = Ledger.Deliver(Window, Item->Key(), Item->IsBroken());
		if (Verdict == lp::Verdict::Wrong)
		{
			Who->SetMood(ELPMood::Waiting);
			Who->Say(Pick(Person.Wrong), TEXT("huff"));
			State()->MulticastServed(static_cast<uint8>(Window), false, 0, 0, false);
			Refuse(Item, Window);
			return;
		}
		const bool bBroken = Verdict == lp::Verdict::RightButBroken;
		Who->SetMood(bBroken ? ELPMood::Cross : ELPMood::Happy);
		Who->Say(bBroken ? FString(TEXT("It was... in one piece when I lost it.")) : Pick(Person.Happy), bBroken ? TEXT("huff") : TEXT("hooray"));
		Who->Leave(2.4f);
		const bool bAirMail = bThrownAtThem && Item->Speed().Size() > 200;
		if (bAirMail && !bBroken) { Ledger.NoteTip(lp::Ledger::AirMailTip); }
		State()->MulticastServed(static_cast<uint8>(Window), true, Ledger.SoFar().Fees + Ledger.SoFar().Tips - Before, Ledger.InARow(), bAirMail);
		AtWindow[Window] = nullptr;
		Ordered[Window] = false;
		Item->LetEveryoneGo();
		Item->Destroy();
		return; // one at a time. The list may have changed
	}
}

void ALPGameMode::Refuse(ALPItem* Item, int32 Window)
{
	Item->RefusedUntil = Now() + 1.6f;
	Item->RestingOnTray = 0;
	Item->SetActorLocation(FVector(S::WindowX[Window], S::CounterY + 20, S::CounterTop + 62), false, nullptr, ETeleportType::TeleportPhysics);
	Item->GetBody()->SetPhysicsLinearVelocity(FVector(FMath::FRandRange(-90.0f, 90.0f), FMath::FRandRange(330.0f, 520.0f), FMath::FRandRange(260.0f, 380.0f)));
	Item->GetBody()->SetPhysicsAngularVelocityInDegrees(FMath::VRand() * 300);
}

void ALPGameMode::SendRoundAgain(ALPItem* Item)
{
	Item->LetEveryoneGo();
	Item->SetActorLocation(FVector(S::BeltFrom + 10, S::BeltY, S::BeltTop + 70), false, nullptr, ETeleportType::TeleportPhysics);
	Item->GetBody()->SetPhysicsLinearVelocity(FVector::ZeroVector);
}

int32 ALPGameMode::Clutter() const
{
	int32 Count = 0;
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It) { Count += It->IsClutter(); }
	return Count;
}

// Events ---------------------------------------------------------------------------------------------------------------

void ALPGameMode::Warn(lp::EventId Id)
{
	if (Running != lp::EventId::Count) { End(); }
	const lp::EventDef& Def = lp::GetEvent(Id);
	Coming = Id;
	EventAt = Now() + Def.Warning;
	Tannoy(UTF8_TO_TCHAR(Def.Tannoy));
	if (Id == lp::EventId::PowerCut) { State()->bFlicker = true; }
	if (Id == lp::EventId::ShelfCollapse)
	{
		// The fullest one, naturally.
		ALPShelf* Fullest = nullptr;
		for (ALPShelf* Shelf : Shelves) { if (Shelf->IsSound() && (!Fullest || Shelf->LoadKg() > Fullest->LoadKg())) { Fullest = Shelf; } }
		if (Fullest) { Fullest->Threaten(Def.Warning); }
	}
}

void ALPGameMode::Begin(lp::EventId Id)
{
	const lp::EventDef& Def = lp::GetEvent(Id);
	Coming = lp::EventId::Count;
	EventAt = -1;
	Running = Id;
	EventEnds = Now() + Def.Duration;
	ALPGameState* Out = State();
	Out->Event = static_cast<uint8>(Id);
	Out->bFlicker = false;
	switch (Id)
	{
	case lp::EventId::PowerCut:
		Out->bPower = false;
		Breaker->Trip();
		if (Owns(lp::UpgradeId::SpareFuse)) { EventEnds = Now() + 5; }
		break;
	case lp::EventId::BeltOverdrive:
		Out->BeltSpeed = FastBelt;
		for (const lp::ItemKey& Key : lp::PackTrain(Dice, 5, Bank.Day)) { OnTrain.Add({Key, false}); } // something to catch
		break;
	case lp::EventId::BumperTrain:
		TrainLoad += FMath::Clamp(lp::MaxLiveItems - CountItems() - OnTrain.Num() - 4, 4, 18);
		TrainDueAt = Now() + 2.4f;
		Out->MulticastTrain();
		Out->BeltSpeed = NormalBelt * 1.8f;
		EventEnds = Now() + 22;
		break;
	case lp::EventId::ShelfCollapse: EventEnds = Now() + 8; break; // the shelf does the rest
	case lp::EventId::GravityHiccup:
		for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
		{
			It->Shove(FVector(FMath::FRandRange(-35.0f, 35.0f), FMath::FRandRange(-35.0f, 35.0f), FMath::FRandRange(40.0f, 95.0f)));
			It->MulticastSound(TEXT("wobble"), .25f, FMath::FRandRange(.8f, 1.5f));
		}
		break;
	case lp::EventId::Inspection:
		Inspector = GetWorld()->SpawnActorDeferred<ALPCustomer>(ALPCustomer::StaticClass(), AtSpot(S::DoorIn), nullptr, nullptr, ESpawnActorCollisionHandlingMethod::AlwaysSpawn);
		Inspector->Persona = -1;
		Inspector->FinishSpawning(AtSpot(S::DoorIn));
		Inspector->SendInspector();
		Inspector->Say(TEXT("Don't mind me. I'm counting the floor."), TEXT("mumble_c"));
		break;
	case lp::EventId::Raccoon: RaccoonClock = 0; break;
	case lp::EventId::WetFloor: break; // everybody's feet read the event for themselves
	case lp::EventId::Ducks:
		DucksToCome = FMath::Clamp(lp::MaxLiveItems - CountItems() - OnTrain.Num() - 4, 3, 10);
		DuckClock = 0;
		break;
	case lp::EventId::MysteryShipment: bNextTrainWrapped = true; EventEnds = Now() + 6; break;
	case lp::EventId::Count: break;
	}
}

void ALPGameMode::RunEvent(float DeltaSeconds)
{
	if (Coming != lp::EventId::Count && Now() >= EventAt) { Begin(Coming); }
	if (Running == lp::EventId::Raccoon && EventEnds - Now() > 6)
	{
		// One at a time, but it does keep coming back.
		if (TActorIterator<ALPThief>(GetWorld())) { RaccoonClock = 2.5f; }
		else if ((RaccoonClock -= DeltaSeconds) <= 0) { SpawnAt<ALPThief>(GetWorld(), {S::BeltFrom - 40, S::BeltY, S::BeltTop, 0}); }
	}
	// What it took comes back once it has lost interest. It always does.
	if (Running != lp::EventId::Raccoon && Stolen.Num() > 0)
	{
		for (const lp::ItemKey& Key : Stolen) { OnTrain.Add({Key, false}); }
		Stolen.Reset();
	}
	if (Running == lp::EventId::Ducks && DucksToCome > 0)
	{
		DuckClock -= DeltaSeconds;
		if (DuckClock <= 0) { DuckClock = .45f; --DucksToCome; SendDuck(); }
	}
	if (Running != lp::EventId::Count && Now() >= EventEnds) { End(); }
}

void ALPGameMode::SendDuck()
{
	const std::vector<lp::ItemKey> One = lp::PackDucks(Dice, 1);
	ALPItem* Duck = ALPItem::Spawn(GetWorld(), One[0], FTransform(FVector(S::BeltFrom + 20, S::BeltY, S::BeltTop + 60)));
	if (!Duck) { return; }
	Duck->bVisitor = true;
	Duck->Shove(FVector(FMath::FRandRange(260.0f, 720.0f), FMath::FRandRange(-420.0f, 60.0f), FMath::FRandRange(220.0f, 420.0f)));
	Duck->MulticastSound(TEXT("duck"), .6f, FMath::FRandRange(.8f, 1.4f));
}

void ALPGameMode::RestorePower()
{
	if (Running == lp::EventId::PowerCut) { End(); }
}

void ALPGameMode::End()
{
	ALPGameState* Out = State();
	const lp::EventId Was = Running;
	Running = lp::EventId::Count;
	Out->Event = 255;
	Out->BeltSpeed = NormalBelt;
	if (Was == lp::EventId::PowerCut)
	{
		Out->bPower = true;
		Breaker->MulticastPower(true);
	}
	else if (Was == lp::EventId::Ducks)
	{
		// They have somewhere else to be. Any that somebody has hold of stay.
		DucksToCome = 0;
		for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
		{
			if (!It->bVisitor) { continue; }
			if (It->IsHeld()) { It->bVisitor = false; continue; }
			It->MulticastSound(TEXT("pop"), .8f, FMath::FRandRange(1.0f, 1.4f));
			It->SetLifeSpan(.1f);
		}
	}
	else if (Was == lp::EventId::Inspection && Inspector)
	{
		const int32 Mess = Clutter();
		const bool bPass = Mess <= 5;
		if (bPass) { Ledger.NoteBonus(30); }
		else { Ledger.NoteFine(FMath::Min(3 * (Mess - 5), 30)); }
		Inspector->SetMood(bPass ? ELPMood::Happy : ELPMood::Cross);
		Inspector->Say(bPass ? FString::Printf(TEXT("%d on the floor. Tidy. I don't trust it."), Mess) : FString::Printf(TEXT("%d on the floor. Disgraceful. I had a lovely time."), Mess), bPass ? TEXT("mumble_a") : TEXT("huff"));
		Inspector->Leave(3);
		Inspector = nullptr;
	}
}

// Showing it -------------------------------------------------------------------------------------------------------------

void ALPGameMode::ShowRequests()
{
	ALPGameState* Out = State();
	for (int32 Window = 0; Window < lp::Ledger::Windows; ++Window)
	{
		FLPRequest& Card = Out->Requests[Window];
		const lp::Request* Request = Ledger.At(Window);
		if (!Request)
		{
			if (Card.bBusy) { Card = FLPRequest(); }
			continue;
		}
		const float GivesUpAt = Now() + Request->Patience;
		const int32 Told = FMath::Min(Request->Told, static_cast<int32>(Request->Clues.size()));
		// Only touch what changed. Patience runs down by itself from the time they give up.
		if (!Card.bBusy || Card.Clues.Num() != Told)
		{
			Card.bBusy = true;
			Card.Name = UTF8_TO_TCHAR(Request->Name.c_str());
			Card.Patience = Request->PatienceMax;
			Card.Clues.Reset();
			for (int32 Index = 0; Index < Told; ++Index)
			{
				const lp::Clue& From = Request->Clues[static_cast<size_t>(Index)];
				FLPClue& To = Card.Clues.AddDefaulted_GetRef();
				To.Text = UTF8_TO_TCHAR(From.Text.c_str());
				To.bColour = From.bIsColour;
				To.A = From.bIsColour ? static_cast<uint8>(From.Hue) : static_cast<uint8>(From.What);
				To.B = static_cast<uint8>(From.OrHue);
			}
			Card.bMore = Told < static_cast<int32>(Request->Clues.size());
		}
		if (FMath::Abs(Card.GivesUpAt - GivesUpAt) > .25f) { Card.GivesUpAt = GivesUpAt; }
	}
}

void ALPGameMode::CloseDown()
{
	if (Running != lp::EventId::Count) { End(); }
	Coming = lp::EventId::Count;
	if (Ledger.SoFar().Served >= 3) { Ledger.NoteBonus(lp::GetPlace(Bank.Place).Danger); }
	const lp::Report Final = Ledger.Close(Clutter());
	lp::BankShift(Bank, Final);
	ALPGameState* Out = State();
	for (int32 Window = 0; Window < AtWindow.Num(); ++Window)
	{
		if (AtWindow[Window])
		{
			AtWindow[Window]->SetMood(ELPMood::Cross);
			AtWindow[Window]->Leave(1);
		}
		AtWindow[Window] = nullptr;
		Ordered[Window] = false;
		Out->Requests[Window] = FLPRequest();
	}
	FLPReport& Sheet = Out->Report;
	Sheet.Served = Final.Served;
	Sheet.Wrong = Final.Wrong;
	Sheet.LeftUnhappy = Final.LeftUnhappy;
	Sheet.Broken = Final.Broken;
	Sheet.OnFloor = Final.OnFloor;
	Sheet.Fees = Final.Fees;
	Sheet.Tips = Final.Tips;
	Sheet.Bonus = Final.Bonus;
	Sheet.Fines = Final.Fines;
	Sheet.Pay = Final.Pay;
	Sheet.BestRun = Final.BestRun;
	Sheet.Reputation = Final.Reputation;
	Sheet.Score = Final.Score;
	Sheet.Grade = static_cast<uint8>(Final.Grade);
	Sheet.Headline = UTF8_TO_TCHAR(Final.Headline.c_str());
	Out->Phase = ELPPhase::Report;
	Out->bFlicker = false;
	ShowBank();
	Tannoy(TEXT("The department is now closed. Anything still here lives here."));
	UE_LOG(LogLostProperty, Log, TEXT("Closed: score %d, served %d, pay %d"), Final.Score, Final.Served, Final.Pay);
}

ALPMenuGameMode::ALPMenuGameMode()
{
	DefaultPawnClass = nullptr;
	PlayerControllerClass = ALPMenuController::StaticClass();
}

void ALPMenuGameMode::BeginPlay()
{
	Super::BeginPlay();
	GetWorld()->SpawnActor<ALPStation>(ALPStation::StaticClass(), FTransform::Identity);
}
