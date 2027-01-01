#include "Items/LPItem.h"
#include "Art/LPArt.h"
#include "Game/LPGameMode.h"
#include "Game/LPGameState.h"
#include "Items/LPItemBehaviour.h"
#include "LPPlace.h"
#include "People/LPCharacter.h"
#include "Components/BoxComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/SphereComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "Kismet/GameplayStatics.h"
#include "Net/UnrealNetwork.h"
#include "PhysicalMaterials/PhysicalMaterial.h"

namespace S = lp::Station;

ALPItem::ALPItem()
{
	Visual = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Visual"));
	Visual->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Extra = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Extra"));
	Extra->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Extra->SetupAttachment(Visual);
}

ALPItemBox::ALPItemBox()
{
	SetUpBody(CreateDefaultSubobject<UBoxComponent>(TEXT("Body")));
	Visual->SetupAttachment(Body);
}
ALPItemBall::ALPItemBall()
{
	SetUpBody(CreateDefaultSubobject<USphereComponent>(TEXT("Body")));
	Visual->SetupAttachment(Body);
}
ALPItemPill::ALPItemPill()
{
	SetUpBody(CreateDefaultSubobject<UCapsuleComponent>(TEXT("Body")));
	Visual->SetupAttachment(Body);
}
void ALPItemBox::SizeBody(float Scale) { CastChecked<UBoxComponent>(Body)->SetBoxExtent(FVector(Def().HalfX, Def().HalfY, Def().HalfZ) * Scale); }
void ALPItemBall::SizeBody(float Scale) { CastChecked<USphereComponent>(Body)->SetSphereRadius(Def().HalfX * Scale); }
void ALPItemPill::SizeBody(float Scale) { CastChecked<UCapsuleComponent>(Body)->SetCapsuleSize(Def().HalfX * Scale, Def().HalfZ * Scale); }

ALPItem* ALPItem::Spawn(UWorld* World, const lp::ItemKey& Key, const FTransform& At, bool bAsParcel, bool bAsSmallBag)
{
	const lp::ItemDef& Kind = lp::Items()[static_cast<size_t>(Key.Def)];
	UClass* Class = Kind.Body == lp::Shape::Sphere ? ALPItemBall::StaticClass() : Kind.Body == lp::Shape::Capsule ? ALPItemPill::StaticClass() : ALPItemBox::StaticClass();
	ALPItem* Item = World->SpawnActorDeferred<ALPItem>(Class, At, nullptr, nullptr, ESpawnActorCollisionHandlingMethod::AlwaysSpawn);
	if (!Item)
	{
		return nullptr;
	}
	Item->DefIndex = static_cast<uint8>(Key.Def);
	Item->Hue = static_cast<uint8>(Key.Hue);
	Item->bWrapped = bAsParcel;
	Item->bSmallBag = bAsSmallBag;
	Item->LiveMass = bAsSmallBag ? .8f : Kind.MassKg;
	Item->Known = static_cast<int32>(bAsParcel ? 0 : lp::TraitsOf(Key.Def) & lp::TraitsFoundBy(lp::Method::Look));
	Item->FinishSpawning(At);
	return Item;
}

void ALPItem::BeginPlay()
{
	Super::BeginPlay();
	Surface = NewObject<UPhysicalMaterial>(this);
	Surface->Friction = Def().Friction;
	Surface->Restitution = Def().Bounce;
	Body->SetPhysMaterialOverride(Surface);
	Body->SetLinearDamping(.05f);
	Body->SetAngularDamping(Def().Body == lp::Shape::Box ? .4f : 1.1f); // round things should stop rolling eventually
	SizeBody(bSmallBag ? .5f : 1);
	if (HasAuthority() && !bSmallBag)
	{
		Behaviour = ULPItemBehaviour::Make(this, Def().Acts);
	}
	OnRep_Look();
	OnRep_Mass();
	LastX = static_cast<float>(GetActorLocation().X);
}

void ALPItem::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
	Super::GetLifetimeReplicatedProps(OutLifetimeProps);
	DOREPLIFETIME(ALPItem, DefIndex);
	DOREPLIFETIME(ALPItem, Hue);
	DOREPLIFETIME(ALPItem, bWrapped);
	DOREPLIFETIME(ALPItem, bBroken);
	DOREPLIFETIME(ALPItem, bSmallBag);
	DOREPLIFETIME(ALPItem, bActive);
	DOREPLIFETIME(ALPItem, LiveMass);
	DOREPLIFETIME(ALPItem, Known);
}

lp::ItemKey ALPItem::Key() const
{
	lp::ItemKey Out;
	Out.Def = DefIndex;
	Out.Hue = static_cast<lp::Colour>(FMath::Min<uint8>(Hue, static_cast<uint8>(lp::Colour::Count) - 1));
	return Out;
}

FText ALPItem::Title() const
{
	if (bWrapped) { return NSLOCTEXT("LP", "Parcel", "Unmarked parcel"); }
	if (bBroken) { return FText::Format(NSLOCTEXT("LP", "Bits", "{0}, in bits"), FText::FromString(UTF8_TO_TCHAR(Def().Name))); }
	if (bSmallBag) { return NSLOCTEXT("LP", "SmallBag", "Another bag"); }
	// It gets its proper name once staff have found out something they couldn't just see.
	const bool bUnderstood = (Known & static_cast<int32>(~lp::TraitsFoundBy(lp::Method::Look))) != 0;
	const FString Colour = UTF8_TO_TCHAR(lp::ColourName(Key().Hue));
	const FString Name = UTF8_TO_TCHAR(bUnderstood ? Def().Name : Def().VagueName);
	return FText::FromString(FString::Printf(TEXT("%s (%s)"), *Name, *Colour));
}

void ALPItem::OnRep_Look()
{
	ULPArt* Art = ULPArt::Get(this);
	if (!Art || (!HasActorBegunPlay() && !IsActorBeginningPlay()))
	{
		return;
	}
	const FName Id(UTF8_TO_TCHAR(Def().Id));
	const FLinearColor Tint = ULPArt::Hue(Key().Hue);
	FName Shown = Id;
	float Low = Def().Body == lp::Shape::Sphere ? Def().HalfX : Def().HalfZ;
	if (bWrapped) { Shown = TEXT("parcel"); Low -= 17; }
	else if (bBroken) { Shown = TEXT("bits_box"); Low -= 14.5f; }
	else if (bSmallBag) { Shown = TEXT("bag_small"); Low = 0; }
	else if (bActive && Def().Acts == lp::Behaviour::Floaty) { Shown = TEXT("umbrella_open"); Low = 0; }
	else { Low = 0; }
	Art->Dress(Visual, Shown, Tint);
	Visual->SetRelativeLocation(FVector(0, 0, -Low));
	const bool bLid = bActive && !bWrapped && !bBroken && Def().Acts == lp::Behaviour::StubbornLid;
	if (bLid) { Art->Dress(Extra, TEXT("suitcase_open"), Tint); }
	Extra->SetVisibility(bLid);
	Wobble = 1;
}

void ALPItem::OnRep_Mass()
{
	if (Body && LiveMass > 0)
	{
		Body->SetMassOverrideInKg(NAME_None, LiveMass, true);
	}
	Wobble = 1;
}

bool ALPItem::CanTake(const ALPCharacter* By) const { return !IsActorBeingDestroyed(); }

void ALPItem::HoldersChanged() { Wobble = FMath::Max(Wobble, .4f); }

FName ALPItem::KnockSound() const
{
	if (bWrapped || bBroken) { return TEXT("hit_card"); }
	switch (Def().Feel)
	{
	case lp::Material::Rubber: return TEXT("hit_rubber");
	case lp::Material::Leather: return TEXT("hit_leather");
	case lp::Material::Metal: return TEXT("hit_metal");
	case lp::Material::Glass: return TEXT("hit_glass");
	case lp::Material::Card: return TEXT("hit_card");
	default: return TEXT("hit_wood");
	}
}

void ALPItem::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	RideBelt(DeltaSeconds);
	// Everyone works this out for themselves, so things that arrive or spill out halfway through float as well.
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	const bool bFalls = !State || State->Event != static_cast<uint8>(lp::EventId::GravityHiccup);
	if (Body->IsGravityEnabled() != bFalls)
	{
		Body->SetEnableGravity(bFalls);
		Body->WakeAllRigidBodies();
	}
	const float Lean = State ? State->LeanNow() : 0;
	if (HasAuthority() && FMath::Abs(Lean) > .05f && !IsHeld() && !IsMuffled() && RestingOnTray <= 0)
	{
		// The trays have a rubber mat and the shelves have a lip at each end, or nobody would ever finish a shift on the train.
		const FVector At = GetActorLocation();
		const bool bShelved = FMath::Abs(At.X) > 690 && At.Z > S::FloorHeight;
		if (!bShelved) { Shove(FVector(lp::LeanPush * Lean * DeltaSeconds, 0, 0)); }
	}
	if (bActive && !bWrapped && !bBroken && (Def().Acts == lp::Behaviour::Jet || Def().Acts == lp::Behaviour::Party))
	{
		const bool bJet = Def().Acts == lp::Behaviour::Jet;
		SprayClock -= DeltaSeconds;
		if (ULPArt* Art = SprayClock <= 0 ? ULPArt::Get(this) : nullptr)
		{
			SprayClock = bJet ? .05f : .2f;
			if (bJet) { Art->Burst(this, ELPBurst::Puff, GetActorLocation() + GetActorForwardVector() * 32 + GetActorUpVector() * 14, 2); }
			else
			{
				Art->Burst(this, ELPBurst::Confetti, GetActorLocation(), 3);
				Art->Burst(this, ELPBurst::Notes, GetActorLocation() + FVector(0, 0, 24), 1);
			}
		}
	}

	// Squash and stretch, so every knock and change is readable from across the room.
	Wobble = FMath::Max(0.0f, Wobble - DeltaSeconds * 2.2f);
	const float Wave = FMath::Sin(Wobble * 22.0f) * Wobble * .16f;
	const float Weight = Def().Acts == lp::Behaviour::ShiftingWeight && !bBroken ? FMath::Clamp(FMath::Loge(FMath::Max(LiveMass, 1.0f) / 8.0f) * .07f, -.12f, .16f) : 0; // it bulges when heavy
	Visual->SetRelativeScale3D(FVector(1 - Wave * .6f + Weight, 1 - Wave * .6f + Weight, 1 + Wave - Weight));

	if (!HasAuthority())
	{
		return;
	}
	if (ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>())
	{
		const FVector At = GetActorLocation();
		if (At.Z < S::KillZ || FMath::Abs(At.X) > 1500 || FMath::Abs(At.Y) > 1500)
		{
			Mode->SendRoundAgain(this); // nothing is ever lost for good. It's lost property
			return;
		}
		// The arch works things out as they pass under it.
		if (Mode->Owns(lp::UpgradeId::ScannerArch) && !bWrapped && FMath::Abs(At.Y - S::BeltY) < S::BeltHalfWidth && At.Z > S::BeltTop
			&& (LastX - S::Arch.X) * (At.X - S::Arch.X) < 0)
		{
			RevealSecret();
			MulticastSound(TEXT("scan"), .6f, 1);
		}
		LastX = static_cast<float>(At.X);
	}
	if (Behaviour && !bWrapped && !bBroken)
	{
		Behaviour->Think(DeltaSeconds);
	}
}

void ALPItem::RideBelt(float DeltaSeconds)
{
	const FVector At = GetActorLocation();
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	if (!State || IsHeld() || At.X < S::BeltFrom - 60 || At.X > S::BeltTo || FMath::Abs(At.Y - S::BeltY) > S::BeltHalfWidth || At.Z < S::BeltTop || At.Z > S::BeltTop + 75)
	{
		return;
	}
	const float Wanted = State->BeltSpeedNow();
	const FVector Now = Speed();
	if (Wanted > 0 && Body->IsSimulatingPhysics())
	{
		Body->WakeAllRigidBodies();
		Body->AddImpulse(FVector((Wanted - Now.X) * FMath::Min(1.0f, DeltaSeconds * 10), -Now.Y * FMath::Min(1.0f, DeltaSeconds * 4), 0), NAME_None, true);
	}
}

bool ALPItem::IsClutter() const
{
	const FVector At = GetActorLocation();
	return !IsHeld() && At.Y > S::CounterY + 40 && At.Z < S::FloorHeight;
}

bool ALPItem::IsMuffled() const
{
	const ALPGameState* State = GetWorld()->GetGameState<ALPGameState>();
	const FVector At = GetActorLocation() - FVector(S::Cupboard.X, S::Cupboard.Y, 0);
	return State && State->Owns(lp::UpgradeId::QuietCupboard) && FMath::Abs(At.X) < 95 && FMath::Abs(At.Y) < 45 && At.Z < 215;
}

bool ALPItem::SomeoneNear(float Distance) const
{
	for (TActorIterator<ALPCharacter> It(GetWorld()); It; ++It)
	{
		if (FVector::DistSquared(It->GetActorLocation(), GetActorLocation()) < FMath::Square(Distance)) { return true; }
	}
	return false;
}

void ALPItem::Reveal(lp::TraitSet Traits)
{
	const int32 Fresh = static_cast<int32>(Traits & lp::TraitsOf(DefIndex)) & ~Known;
	if (HasAuthority() && Fresh && !bWrapped && !bBroken && !bSmallBag)
	{
		Known |= Fresh;
		MulticastSound(TEXT("pop"), .35f, 1.2f);
	}
}

void ALPItem::RevealSecret()
{
	TArray<int32> Hidden;
	const int32 Missing = static_cast<int32>(lp::TraitsOf(DefIndex)) & ~Known;
	for (int32 Index = 0; Index < static_cast<int32>(lp::Trait::Count); ++Index)
	{
		if (Missing & (1 << Index)) { Hidden.Add(1 << Index); }
	}
	if (Hidden.Num() > 0) { Reveal(static_cast<lp::TraitSet>(Hidden[FMath::RandHelper(Hidden.Num())])); }
}

void ALPItem::Shake(ALPCharacter* By)
{
	if (bWrapped || bBroken || bSmallBag) { MulticastSound(TEXT("hit_card"), .5f, 1); return; }
	const lp::TraitSet Traits = lp::TraitsOf(DefIndex);
	const TCHAR* Sound = lp::Has(Traits, lp::Trait::Rattles) ? TEXT("rattle") : lp::Has(Traits, lp::Trait::Sloshes) ? TEXT("slosh") : lp::Has(Traits, lp::Trait::Ticks) ? TEXT("tick") : TEXT("nothing");
	MulticastSound(Sound, .8f, 1);
	Reveal(lp::TraitsFoundBy(lp::Method::Shake));
	if (Behaviour) { Behaviour->Shaken(By); }
}

void ALPItem::Poke(ALPCharacter* By)
{
	if (bBroken)
	{
		return;
	}
	if (bWrapped)
	{
		bWrapped = false;
		Known = static_cast<int32>(lp::TraitsOf(DefIndex) & lp::TraitsFoundBy(lp::Method::Look));
		OnRep_Look();
		MulticastSound(TEXT("hit_card"), 1, 1.3f);
		MulticastSound(TEXT("pop"), .8f, .9f);
		return;
	}
	if (bSmallBag) // popping is how you tidy these up
	{
		MulticastSound(TEXT("pop"), 1, FMath::FRandRange(.8f, 1.3f));
		LetEveryoneGo();
		SetLifeSpan(.05f);
		return;
	}
	if (lp::Has(lp::TraitsOf(DefIndex), lp::Trait::Smells)) { MulticastSound(TEXT("sniff"), .8f, 1); }
	else if (lp::Has(lp::TraitsOf(DefIndex), lp::Trait::Unmoved)) { MulticastSound(TEXT("nothing"), .5f, 1); }
	Reveal(lp::TraitsFoundBy(lp::Method::Poke));
	Wobble = 1;
	if (Behaviour) { Behaviour->Poked(By); }
}

void ALPItem::ShowSound(FName Sound, float Volume)
{
	ULPArt* Art = ULPArt::Get(this);
	if (!Art) { return; }
	const FVector At = GetActorLocation(), Over = At + FVector(0, 0, 26);
	const FLinearColor Tint = ULPArt::Hue(Key().Hue);
	if (Sound == TEXT("smash")) { Art->Burst(this, ELPBurst::Shards, At, 16, Tint); Art->Burst(this, ELPBurst::Puff, At, 5); }
	else if (Sound == TEXT("duck") || Sound == TEXT("honk") || Sound == TEXT("crack") || Sound == TEXT("giggle")) { Art->Burst(this, ELPBurst::Lines, Over, 7); }
	else if (Sound == TEXT("song")) { Art->Burst(this, ELPBurst::Notes, Over, 4); }
	else if (Sound == TEXT("pop") && Volume < .4f) { Art->Burst(this, ELPBurst::Stars, Over, 5); } // found something out
	else if (Sound == TEXT("scan")) { Art->Burst(this, ELPBurst::Stars, Over, 7); }
	else if (Sound == TEXT("pop") || Sound == TEXT("whoomph") || Sound == TEXT("lid")) { Art->Burst(this, ELPBurst::Puff, At, 4); }
	else if (Sound == TEXT("rattle") || Sound == TEXT("slosh") || Sound == TEXT("sniff")) { Art->Burst(this, ELPBurst::Lines, Over, 5); }
}

bool ALPItem::IsPartyNear(const UWorld* World, const FVector& At)
{
	for (TActorIterator<ALPItem> It(World); It; ++It)
	{
		if (It->bActive && !It->bBroken && It->Def().Acts == lp::Behaviour::Party && FVector::DistSquared(It->GetActorLocation(), At) < FMath::Square(900.0)) { return true; }
	}
	return false;
}

void ALPItem::Hear(float Loudness, ALPItem* From)
{
	if (Behaviour && !bBroken && !bWrapped && !IsMuffled()) { Behaviour->Heard(Loudness, From); }
}

void ALPItem::Noise(float Loudness)
{
	if (!HasAuthority() || IsMuffled()) { return; }
	const float Range = 250 + 750 * Loudness;
	for (TActorIterator<ALPItem> It(GetWorld()); It; ++It)
	{
		if (*It != this && FVector::Dist(It->GetActorLocation(), GetActorLocation()) < Range) { It->Hear(Loudness, this); }
	}
}

void ALPItem::Knocked(float Change, AActor* By)
{
	Wobble = FMath::Max(Wobble, FMath::Clamp(Change / 700.0f, 0.0f, 1.0f));
	if (ULPArt* Art = Change > 240 ? ULPArt::Get(this) : nullptr)
	{
		Art->Burst(this, ELPBurst::Puff, GetActorLocation(), Change > 500 ? 4 : 2);
		if (Change > 650) { Art->Burst(this, ELPBurst::Stars, GetActorLocation(), 4); }
	}
	if (HasAuthority() && Behaviour && !bBroken && !bWrapped) { Behaviour->Struck(Change); }
}

void ALPItem::Break()
{
	if (!HasAuthority() || bBroken) { return; }
	bBroken = true;
	bActive = false;
	OnRep_Look();
	MulticastSound(TEXT("smash"), 1, 1);
	Noise(.7f);
	if (ALPGameMode* Mode = GetWorld()->GetAuthGameMode<ALPGameMode>()) { Mode->NoteBroken(); }
}

void ALPItem::SetActive(bool bNow)
{
	if (HasAuthority() && bActive != bNow)
	{
		bActive = bNow;
		OnRep_Look();
	}
}

void ALPItem::SetLiveMass(float Kg)
{
	if (HasAuthority()) { LiveMass = Kg; OnRep_Mass(); }
}

void ALPItem::Shove(const FVector& ChangeOfSpeed)
{
	Body->WakeAllRigidBodies();
	Body->AddImpulse(ChangeOfSpeed, NAME_None, true);
}
