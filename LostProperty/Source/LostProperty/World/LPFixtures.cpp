#include "World/LPFixtures.h"
#include "Art/LPArt.h"
#include "Game/LPGameMode.h"
#include "Game/LPGameState.h"
#include "Items/LPItem.h"
#include "LPLayout.h"
#include "People/LPCharacter.h"
#include "Components/BoxComponent.h"
#include "Components/SphereComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/TextRenderComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "Net/UnrealNetwork.h"
#include "PhysicalMaterials/PhysicalMaterial.h"

namespace S = lp::Station;

static const ALPGameState* StateOf(const AActor* Actor) { return Actor->GetWorld()->GetGameState<ALPGameState>(); }

ALPFixture::ALPFixture()
{
	bReplicates = true;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);
}

UBoxComponent* ALPFixture::AddBox(FName Name, const FVector& Centre, const FVector& Half, USceneComponent* Parent)
{
	UBoxComponent* Box = CreateDefaultSubobject<UBoxComponent>(Name);
	Box->SetupAttachment(Parent ? Parent : Root.Get());
	Box->SetRelativeLocation(Centre);
	Box->SetBoxExtent(Half);
	Box->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
	Box->SetCollisionObjectType(ECC_WorldDynamic);
	Box->SetCollisionResponseToAllChannels(ECR_Block);
	return Box;
}

UStaticMeshComponent* ALPFixture::AddModel(FName Name, USceneComponent* Parent)
{
	UStaticMeshComponent* Out = CreateDefaultSubobject<UStaticMeshComponent>(Name);
	Out->SetupAttachment(Parent ? Parent : Root.Get());
	Out->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	return Out;
}

void ALPFixture::Dress(UStaticMeshComponent* Out, FName Mesh) const
{
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Dress(Out, Mesh); }
}

// Bell
ALPBell::ALPBell()
{
	Model = AddModel(TEXT("Model"));
	AddBox(TEXT("Box"), FVector(0, 0, 16), FVector(24, 32, 20));
}
void ALPBell::BeginPlay() { Super::BeginPlay(); Dress(Model, TEXT("bell")); }
FText ALPBell::Prompt(const ALPCharacter* By) const
{
	const ALPGameState* State = StateOf(this);
	return !State || State->Phase == ELPPhase::Open ? FText::GetEmpty() : FText::Format(NSLOCTEXT("LP", "Ring", "Ring to open for day {0}"), State->Day);
}
void ALPBell::Use(ALPCharacter* By)
{
	MulticastRing();
	if (ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>()) { Mode->OpenUp(); }
}
void ALPBell::MulticastRing_Implementation()
{
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Play(this, TEXT("bell"), GetActorLocation(), 1, 1); }
}

// Board
ALPBoard::ALPBoard()
{
	Model = AddModel(TEXT("Model"));
	AddBox(TEXT("Box"), FVector::ZeroVector, FVector(8, 60, 66));
}
void ALPBoard::BeginPlay() { Super::BeginPlay(); Dress(Model, TEXT("board")); }
FText ALPBoard::Prompt(const ALPCharacter* By) const { return NSLOCTEXT("LP", "Board", "Choose a place, or spend your pay"); }

// Breaker
ALPBreaker::ALPBreaker()
{
	PrimaryActorTick.bCanEverTick = true;
	Model = AddModel(TEXT("Model"));
	Lever = AddModel(TEXT("Lever"));
	Lever->SetRelativeLocation(FVector(16, 0, -5));
	AddBox(TEXT("Box"), FVector(12, 0, 0), FVector(20, 34, 42));
}
void ALPBreaker::BeginPlay() { Super::BeginPlay(); Dress(Model, TEXT("breaker")); Dress(Lever, TEXT("breaker_lever")); }
void ALPBreaker::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPBreaker, Done);
}
void ALPBreaker::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	Lever->SetRelativeRotation(FMath::RInterpTo(Lever->GetRelativeRotation(), FRotator(-55 + 100 * Done, 0, 0), DeltaSeconds, 9));
}
void ALPBreaker::Trip()
{
	Done = 0;
	MulticastPower(false);
}
void ALPBreaker::MulticastPower_Implementation(bool bOn)
{
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Play2D(this, bOn ? TEXT("power_up") : TEXT("power_down"), 1, 1); }
}
FText ALPBreaker::Prompt(const ALPCharacter* By) const
{
	const ALPGameState* State = StateOf(this);
	return State && !State->bPower ? NSLOCTEXT("LP", "Breaker", "Hold to bring the lights back") : FText::GetEmpty();
}
void ALPBreaker::KeepUsing(ALPCharacter* By, float DeltaSeconds)
{
	ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>();
	if (!Mode || Mode->HasPower()) { return; }
	Done = FMath::Min(1.0f, Done + DeltaSeconds / 2.6f);
	if (Done >= 1) { Mode->RestorePower(); }
}
float ALPBreaker::Progress() const
{
	const ALPGameState* State = StateOf(this);
	return State && !State->bPower ? Done : -1;
}

// Scale
ALPScale::ALPScale()
{
	PrimaryActorTick.bCanEverTick = true;
	Model = AddModel(TEXT("Model"));
	AddBox(TEXT("Plate"), FVector(0, 0, 7.5f), FVector(46, 46, 7.5f));
	AddBox(TEXT("Post"), FVector(-52, 0, 78), FVector(8, 33, 78));
	Display = CreateDefaultSubobject<UTextRenderComponent>(TEXT("Display"));
	Display->SetupAttachment(Root);
	Display->SetRelativeLocation(FVector(-41, 0, 134));
	Display->SetHorizontalAlignment(EHTA_Center);
	Display->SetVerticalAlignment(EVRTA_TextCenter);
	Display->SetWorldSize(17);
	Display->SetTextRenderColor(FColor(120, 240, 190));
}
void ALPScale::BeginPlay() { Super::BeginPlay(); Dress(Model, TEXT("scale")); }
void ALPScale::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPScale, Reading);
}
void ALPScale::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (HasAuthority())
	{
		float Total = 0;
		TMap<TWeakObjectPtr<ALPItem>, float> Now;
		for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
		{
			const FVector At = GetActorTransform().InverseTransformPosition(It->GetActorLocation());
			if (It->IsHeld() || FMath::Abs(At.X) > 46 || FMath::Abs(At.Y) > 46 || At.Z < 10 || At.Z > 95 || It->Speed().Size() > 60) { continue; }
			Total += It->Mass();
			const float Before = Resting.FindRef(*It);
			Now.Add(*It, Before + DeltaSeconds);
			if (Before < .6f && Before + DeltaSeconds >= .6f)
			{
				It->Reveal(lp::TraitsFoundBy(lp::Method::Weigh));
				It->MulticastSound(TEXT("scan"), .4f, 1.4f);
			}
		}
		Resting = MoveTemp(Now);
		Reading = Total;
	}
	Shown = FMath::FInterpTo(Shown, Reading, DeltaSeconds, 8);
	const ALPGameState* State = StateOf(this);
	Display->SetText(State && !State->bPower ? FText::GetEmpty() : FText::FromString(FString::Printf(TEXT("%.1f kg"), Shown)));
}

// Shelf
ALPShelf::ALPShelf()
{
	PrimaryActorTick.bCanEverTick = true;
	Frame = AddModel(TEXT("Frame"));
	AddBox(TEXT("Back"), FVector(-35, 0, 125), FVector(3, 108, 125));
	AddBox(TEXT("Left"), FVector(0, -108, 125), FVector(34, 3, 125));
	AddBox(TEXT("Right"), FVector(0, 108, 125), FVector(34, 3, 125));
	AddBox(TEXT("Top"), FVector(0, 0, 248), FVector(34, 111, 5));
	for (int32 Index = 0; Index < 3; ++Index)
	{
		// Each plank turns about its back edge.
		UBoxComponent* Plank = AddBox(FName(*FString::Printf(TEXT("Plank%d"), Index)), FVector(0, 0, S::ShelfPlankZ[Index] - 3), FVector(S::ShelfHalfDepth, S::ShelfHalfWidth, 3));
		Planks.Add(Plank);
		UStaticMeshComponent* PlankModel = AddModel(FName(*FString::Printf(TEXT("PlankModel%d"), Index)), Plank);
		PlankModel->SetRelativeLocation(FVector(0, 0, 3));
		PlankModels.Add(PlankModel);
	}
}
void ALPShelf::BeginPlay()
{
	Super::BeginPlay();
	Dress(Frame, TEXT("shelf"));
	for (UStaticMeshComponent* PlankModel : PlankModels) { Dress(PlankModel, TEXT("shelf_plank")); }
}
void ALPShelf::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPShelf, bFallen);
	DOREPLIFETIME(ALPShelf, bCreaking);
	DOREPLIFETIME(ALPShelf, Mended);
}
float ALPShelf::LoadKg() const
{
	float Total = 0;
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		const FVector At = GetActorTransform().InverseTransformPosition(It->GetActorLocation());
		if (!It->IsHeld() && FMath::Abs(At.X) < 45 && FMath::Abs(At.Y) < 108 && At.Z > 40 && At.Z < 245) { Total += It->Mass(); }
	}
	return Total;
}
void ALPShelf::Threaten(float Warning)
{
	if (IsSound())
	{
		FallAt = GetWorld()->GetTimeSeconds() + Warning;
		bCreaking = true;
	}
}
void ALPShelf::Fall()
{
	FallAt = -1;
	bCreaking = false;
	bFallen = true;
	Mended = 0;
	OnRep_Fallen();
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		const FVector At = GetActorTransform().InverseTransformPosition(It->GetActorLocation());
		if (!It->IsHeld() && FMath::Abs(At.X) < 45 && FMath::Abs(At.Y) < 108 && At.Z > 40)
		{
			It->Shove(GetActorForwardVector() * FMath::FRandRange(60.0f, 170.0f) + FVector(0, 0, 60));
			It->Hear(.5f, nullptr);
		}
	}
}
void ALPShelf::OnRep_Fallen()
{
	if (bFallen != bWasFallen)
	{
		bWasFallen = bFallen;
		if (ULPArt* Art = ULPArt::Get(this)) { Art->Play(this, bFallen ? TEXT("crash") : TEXT("yes"), GetActorLocation() + FVector(0, 0, 100), bFallen ? 1 : .6f, 1); }
	}
}
void ALPShelf::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	const float Now = GetWorld()->GetTimeSeconds();
	if (HasAuthority())
	{
		if (FallAt >= 0 && Now > FallAt) { Fall(); }
		CheckClock += DeltaSeconds;
		if (CheckClock > 1 && IsSound())
		{
			CheckClock = 0;
			if (LoadKg() > 62) { Threaten(5); } // a shelf has limits, and says so first
		}
	}
	if (bCreaking)
	{
		CreakClock -= DeltaSeconds;
		if (CreakClock <= 0)
		{
			CreakClock = 1.3f;
			if (ULPArt* Art = ULPArt::Get(this)) { Art->Play(this, TEXT("creak"), GetActorLocation() + FVector(0, 0, 120), 1, FMath::FRandRange(.85f, 1.1f)); }
		}
	}
	const float Goal = bFallen ? 34 * (1 - Mended * .9f) : bCreaking ? 2.5f * FMath::Sin(Now * 31) : 0;
	Tilt = FMath::FInterpTo(Tilt, Goal, DeltaSeconds, bFallen ? 14 : 20);
	for (int32 Index = 0; Index < Planks.Num(); ++Index)
	{
		const float Angle = FMath::DegreesToRadians(Tilt);
		const FVector Centre(-S::ShelfHalfDepth + S::ShelfHalfDepth * FMath::Cos(Angle), 0, S::ShelfPlankZ[Index] - 3 - S::ShelfHalfDepth * FMath::Sin(Angle));
		if (!Planks[Index]->GetRelativeLocation().Equals(Centre, .01)) { Planks[Index]->SetRelativeLocationAndRotation(Centre, FRotator(-Tilt, 0, 0)); }
	}
}
FText ALPShelf::Prompt(const ALPCharacter* By) const { return bFallen ? NSLOCTEXT("LP", "Shelf", "Hold it up until it sticks") : FText::GetEmpty(); }
void ALPShelf::KeepUsing(ALPCharacter* By, float DeltaSeconds)
{
	if (!bFallen) { return; }
	Mended += DeltaSeconds / 3.2f;
	if (Mended >= 1)
	{
		bFallen = false;
		Mended = 0;
		CheckClock = -8; // some time to unload it
		OnRep_Fallen();
	}
}
float ALPShelf::Progress() const { return bFallen ? Mended : -1; }

// Cupboard
ALPCupboard::ALPCupboard()
{
	Model = AddModel(TEXT("Model"));
	AddBox(TEXT("Back"), FVector(-34, 0, 105), FVector(4, 95, 105));
	AddBox(TEXT("Left"), FVector(0, -94, 105), FVector(36, 5, 105));
	AddBox(TEXT("Right"), FVector(0, 94, 105), FVector(36, 5, 105));
	AddBox(TEXT("Bottom"), FVector(0, 0, 6), FVector(36, 92, 5));
	AddBox(TEXT("Middle"), FVector(0, 0, 100), FVector(36, 92, 5));
	AddBox(TEXT("Top"), FVector(0, 0, 204), FVector(36, 92, 5));
}
void ALPCupboard::BeginPlay() { Super::BeginPlay(); Dress(Model, TEXT("cupboard")); }

// Arch
ALPArch::ALPArch()
{
	Model = AddModel(TEXT("Model"));
	AddBox(TEXT("Left"), FVector(0, -70, 95), FVector(35, 8, 95));
	AddBox(TEXT("Right"), FVector(0, 70, 95), FVector(35, 8, 95));
	AddBox(TEXT("Top"), FVector(0, 0, 200), FVector(38, 80, 17));
}
void ALPArch::BeginPlay() { Super::BeginPlay(); Dress(Model, TEXT("scanner_arch")); }

// Puddle
ALPPuddle::ALPPuddle()
{
	PrimaryActorTick.bCanEverTick = true;
	bReplicates = true;
	Area = CreateDefaultSubobject<USphereComponent>(TEXT("Area"));
	Area->InitSphereRadius(46);
	Area->SetCollisionEnabled(ECollisionEnabled::QueryOnly);
	Area->SetCollisionResponseToAllChannels(ECR_Ignore);
	Area->SetCollisionResponseToChannel(ECC_Pawn, ECR_Overlap);
	SetRootComponent(Area);
	Model = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Model"));
	Model->SetupAttachment(Area);
	Model->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Area->OnComponentBeginOverlap.AddDynamic(this, &ALPPuddle::OnEnter);
	Area->OnComponentEndOverlap.AddDynamic(this, &ALPPuddle::OnLeave);
	InitialLifeSpan = 45;
}
void ALPPuddle::BeginPlay()
{
	Super::BeginPlay();
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Dress(Model, TEXT("slime_puddle")); }
	Model->SetRelativeScale3D(FVector(.1f));
}
void ALPPuddle::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	Age += DeltaSeconds;
	const float Size = FMath::InterpEaseOut(.1f, 1.0f, FMath::Min(1.0f, Age / .5f), 3.0f) * FMath::Clamp((45 - Age) / 6, .1f, 1.0f);
	Model->SetRelativeScale3D(FVector(Size, Size, 1));
}
void ALPPuddle::OnEnter(UPrimitiveComponent* OverlappedComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, int32 OtherBodyIndex, bool bFromSweep, const FHitResult& SweepResult)
{
	ALPCharacter* Who = Cast<ALPCharacter>(OtherActor);
	if (Who && !Inside.Contains(Who)) { Inside.Add(Who); ++Who->PuddlesUnderfoot; }
}
void ALPPuddle::OnLeave(UPrimitiveComponent* OverlappedComponent, AActor* OtherActor, UPrimitiveComponent* OtherComp, int32 OtherBodyIndex)
{
	ALPCharacter* Who = Cast<ALPCharacter>(OtherActor);
	if (Who && Inside.Remove(Who) > 0) { --Who->PuddlesUnderfoot; }
}
void ALPPuddle::EndPlay(const EEndPlayReason::Type Reason)
{
	for (ALPCharacter* Who : Inside) { if (IsValid(Who)) { --Who->PuddlesUnderfoot; } }
	Inside.Reset();
	Super::EndPlay(Reason);
}
void ALPPuddle::Spill(UWorld* World, const FVector& From, const AActor* Ignore)
{
	FHitResult Hit;
	FCollisionQueryParams Params(SCENE_QUERY_STAT(LPSpill), false, Ignore);
	if (!World->LineTraceSingleByObjectType(Hit, From, From - FVector(0, 0, 400), FCollisionObjectQueryParams(ECC_WorldStatic), Params) || Hit.ImpactPoint.Z > 20) { return; }
	int32 Count = 0;
	ALPPuddle* Oldest = nullptr;
	for (TActorIterator<ALPPuddle> It(World); It; ++It)
	{
		if (FVector::Dist(It->GetActorLocation(), Hit.ImpactPoint) < 45) { return; } // one is plenty
		if (!Oldest || It->Age > Oldest->Age) { Oldest = *It; }
		++Count;
	}
	if (Count >= 12 && Oldest) { Oldest->Destroy(); }
	World->SpawnActor<ALPPuddle>(ALPPuddle::StaticClass(), Hit.ImpactPoint + FVector(0, 0, .5), FRotator(0, FMath::FRandRange(0.0f, 360.0f), 0));
}

// Trolley
ALPTrolley::ALPTrolley()
{
	UBoxComponent* Deck = CreateDefaultSubobject<UBoxComponent>(TEXT("Body"));
	Deck->SetBoxExtent(FVector(60, 42, 9));
	SetUpBody(Deck);
	Deck->SetEnableGravity(false);
	Deck->SetLinearDamping(2.6f);
	Deck->SetAngularDamping(3.5f);
	Deck->BodyInstance.bLockZTranslation = true;
	Deck->BodyInstance.bLockXRotation = true;
	Deck->BodyInstance.bLockYRotation = true;
	Model = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Model"));
	Model->SetupAttachment(Deck);
	Model->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	const FVector Centres[4] = {FVector(-58, 0, 18), FVector(58, 0, 16), FVector(0, -40, 16), FVector(0, 40, 16)};
	const FVector Halves[4] = {FVector(3, 42, 10), FVector(3, 42, 7), FVector(58, 3, 7), FVector(58, 3, 7)};
	for (int32 Index = 0; Index < 4; ++Index)
	{
		UBoxComponent* Rail = CreateDefaultSubobject<UBoxComponent>(FName(*FString::Printf(TEXT("Rail%d"), Index)));
		Rail->SetupAttachment(Deck);
		Rail->SetRelativeLocation(Centres[Index]);
		Rail->SetBoxExtent(Halves[Index]);
		Rail->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
		Rail->SetCollisionObjectType(ECC_PhysicsBody);
		Rail->SetCollisionResponseToAllChannels(ECR_Block);
		Rail->SetCollisionResponseToChannel(ECC_Pawn, ECR_Overlap);
		Rails.Add(Rail);
	}
}
void ALPTrolley::BeginPlay()
{
	Super::BeginPlay();
	if (ULPArt* Art = ULPArt::Get(this)) { Art->Dress(Model, TEXT("trolley")); }
	Surface = NewObject<UPhysicalMaterial>(this);
	Surface->Friction = 1;
	Surface->Restitution = 0;
	Body->SetPhysMaterialOverride(Surface);
	Body->SetMassOverrideInKg(NAME_None, 24, true);
}
FText ALPTrolley::Title() const { return NSLOCTEXT("LP", "Trolley", "Trolley"); }
