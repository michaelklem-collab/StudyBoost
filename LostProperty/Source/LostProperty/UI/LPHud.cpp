#include "UI/LPHud.h"
#include "Art/LPArt.h"
#include "Game/LPGameInstance.h"
#include "Game/LPGameState.h"
#include "Game/LPInput.h"
#include "Game/LPPlayerController.h"
#include "Items/LPItem.h"
#include "LPLayout.h"
#include "People/LPCharacter.h"
#include "People/LPUsable.h"
#include "UI/LPGuide.h"
#include "UI/LPStyle.h"
#include "Engine/World.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/SBoxPanel.h"
#include "Widgets/SNullWidget.h"
#include "Widgets/SOverlay.h"
#include "Widgets/Text/STextBlock.h"

#define LOCTEXT_NAMESPACE "LP"
using namespace LPStyle;

static FText Say(const char* Words) { return FText::FromString(UTF8_TO_TCHAR(Words)); }

const ALPGameState* SLPHud::Game() const
{
	const ALPPlayerController* Who = Player.Get();
	return Who && Who->GetWorld() ? Who->GetWorld()->GetGameState<ALPGameState>() : nullptr;
}
const ALPCharacter* SLPHud::Me() const
{
	const ALPPlayerController* Who = Player.Get();
	return Who ? Cast<ALPCharacter>(Who->GetPawn()) : nullptr;
}

void SLPHud::Construct(const FArguments& InArgs)
{
	Player = InArgs._Player;
	SetVisibility(EVisibility::HitTestInvisible);
	const auto IsOpen = [this]() { return Game() && Game()->Phase == ELPPhase::Open; };
	ChildSlot
	[
		SNew(SOverlay)
		// Clock and takings
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Top).Padding(26, 22)
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Left)
			[
				SNew(SBorder).BorderImage(Dark()).Padding(FMargin(18, 8))
				.Visibility_Lambda([IsOpen]() { return IsOpen() ? EVisibility::HitTestInvisible : EVisibility::Collapsed; })
				[
					SNew(SVerticalBox)
					+ SVerticalBox::Slot().AutoHeight()
					[
						SNew(STextBlock).Font(Big(34)).Text(this, &SLPHud::Clock)
						.ColorAndOpacity_Lambda([this]() { return FSlateColor(Game() && Game()->SecondsLeft() < 30 ? FLinearColor(1, .35f, .3f) : Paper); })
					]
					+ SVerticalBox::Slot().AutoHeight()
					[
						SNew(STextBlock).Font(Body(15)).ColorAndOpacity(FSlateColor(Brass))
						.Text_Lambda([this]() { return Game() ? FText::Format(LOCTEXT("Takings", "Day {0}   \u00A3{1} so far"), Game()->Day, Game()->Takings) : FText::GetEmpty(); })
					]
				]
			]
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Left).Padding(0, 10, 0, 0) [ SAssignNew(TroublePanel, SBox) ]
		]
		// Customers
		+ SOverlay::Slot().HAlign(HAlign_Right).VAlign(VAlign_Top).Padding(26, 22) [ SAssignNew(CardPanel, SBox) ]
		// Announcements
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Top).Padding(0, 26)
		[
			SNew(SBorder).BorderImage(Card()).Padding(FMargin(22, 10))
			.Visibility_Lambda([this]() { return Notice().IsEmpty() ? EVisibility::Collapsed : EVisibility::HitTestInvisible; })
			[ SNew(STextBlock).Font(Big(20)).ColorAndOpacity(FSlateColor(Ink)).Text(this, &SLPHud::Notice).WrapTextAt(620).Justification(ETextJustify::Center) ]
		]
		// Crosshair, prompt and effort
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
		[ SNew(SBox).WidthOverride(8).HeightOverride(8) [ SNew(SImage).Image(Pill()).ColorAndOpacity(this, &SLPHud::Aim) ] ]
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center).Padding(0, 96, 0, 0)
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center)
			[
				SNew(SBorder).BorderImage(Dark()).Padding(FMargin(14, 5))
				.Visibility_Lambda([this]() { return Prompt().IsEmpty() ? EVisibility::Collapsed : EVisibility::HitTestInvisible; })
				[ SNew(STextBlock).Font(Body(16)).ColorAndOpacity(FSlateColor(Paper)).Text(this, &SLPHud::Prompt) ]
			]
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 8)
			[
				SNew(SBox).Visibility_Lambda([this]() { return Effort() < 0 ? EVisibility::Collapsed : EVisibility::HitTestInvisible; })
				[ Bar(TAttribute<float>::CreateLambda([this]() { return Effort(); }), FSlateColor(Brass), 170, 12) ]
			]
		]
		// The first shift's advice, and what is known about the thing in hand
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Bottom).Padding(0, 26)
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 0, 0, 10)
			[
				SNew(SBorder).BorderImage(Pill()).BorderBackgroundColor(FSlateColor(Teal)).Padding(FMargin(20, 9))
				.Visibility_Lambda([this]() { return GuideWords.IsEmpty() ? EVisibility::Collapsed : EVisibility::HitTestInvisible; })
				[ SNew(STextBlock).Font(Big(18)).ColorAndOpacity(FSlateColor(Paper)).Text_Lambda([this]() { return GuideWords; }).WrapTextAt(560).Justification(ETextJustify::Center) ]
			]
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ SAssignNew(FindingPanel, SBox) ]
		]
		+ SOverlay::Slot().HAlign(HAlign_Left).VAlign(VAlign_Bottom).Padding(26, 22) [ SAssignNew(HelpPanel, SBox) ]
	];
}

FText SLPHud::Clock() const
{
	const int32 Left = Game() ? FMath::CeilToInt32(Game()->SecondsLeft()) : 0;
	return FText::FromString(FString::Printf(TEXT("%d:%02d"), Left / 60, Left % 60));
}

FText SLPHud::Notice() const
{
	const ALPGameState* State = Game();
	if (!State) { return FText::GetEmpty(); }
	const double Now = State->GetWorld()->GetTimeSeconds();
	if (Now < State->TannoyUntil) { return FText::FromString(State->Tannoy); }
	if (Now < State->LastPayout.At + 2.2 && State->LastPayout.bRight) 
	{
		const int32 Run = State->LastPayout.InARow;
		if (State->LastPayout.bAirMail) { return FText::Format(LOCTEXT("PaidAir", "Air mail!  +\u00A3{0}"), State->LastPayout.Earned); }
		return Run >= 3 ? FText::Format(LOCTEXT("PaidRun", "{1} in a row!  +\u00A3{0}"), State->LastPayout.Earned, Run) : FText::Format(LOCTEXT("Paid", "Returned!  +\u00A3{0}"), State->LastPayout.Earned);
	}
	if (State->Phase == ELPPhase::Waiting) { return LOCTEXT("Start", "Ring the bell on the counter when everybody's ready"); }
	return FText::GetEmpty();
}

FSlateColor SLPHud::Aim() const { return FSlateColor(Me() && Me()->GetLookedAt() ? Brass : FLinearColor(1, 1, 1, .75f)); }

FText SLPHud::Prompt() const
{
	const ALPCharacter* Who = Me();
	if (!Who || Who->IsBonked()) { return FText::GetEmpty(); }
	AActor* What = Who->GetLookedAt();
	if (const ILPUsable* Thing = Cast<ILPUsable>(What)) { return Thing->Prompt(Who); }
	const ALPGrabbable* Object = Cast<ALPGrabbable>(What);
	if (!Object || Who->GetHeld()) { return FText::GetEmpty(); }
	return Object->IsHeld() ? FText::Format(LOCTEXT("Help", "{0}: grab it to help"), Object->Title()) : Object->Title();
}

float SLPHud::Effort() const
{
	const ALPCharacter* Who = Me();
	if (!Who) { return -1; }
	if (Who->ThrowPower() > 0) { return Who->ThrowPower(); }
	const ILPUsable* Thing = Cast<ILPUsable>(Who->GetLookedAt());
	return Thing && Thing->Progress() > 0 ? Thing->Progress() : -1;
}

void SLPHud::Refresh(const TSharedPtr<SBox>& Panel, FString& Last, const FString& Now, TFunctionRef<TSharedRef<SWidget>()> Make)
{
	if (Panel && Last != Now)
	{
		Last = Now;
		Panel->SetContent(Now.IsEmpty() ? SNullWidget::NullWidget : Make());
	}
}

void SLPHud::Tick(const FGeometry& AllottedGeometry, const double InCurrentTime, const float InDeltaTime)
{
	SCompoundWidget::Tick(AllottedGeometry, InCurrentTime, InDeltaTime);
	const ALPGameState* State = Game();
	const ALPCharacter* Who = Me();
	const ALPItem* Item = Who ? Cast<ALPItem>(Who->GetHeld()) : nullptr;

	FString Hand;
	if (Item) { Hand = FString::Printf(TEXT("%s|%d|%d%d"), *Item->Title().ToString(), static_cast<int32>(Item->KnownTraits()), Item->IsWrapped() ? 1 : 0, Item->IsBroken() ? 1 : 0); }
	FString Queue;
	if (State && State->Phase == ELPPhase::Open)
	{
		for (const FLPRequest& Request : State->Requests) { Queue += FString::Printf(TEXT("%d%s%d%d/"), Request.bBusy ? 1 : 0, *Request.Name, Request.Clues.Num(), Request.bMore ? 1 : 0); }
		Queue += Hand;
	}
	FString Mess;
	if (State && State->Phase == ELPPhase::Open && State->Event != 255) { Mess = FString::FromInt(State->Event); }
	const ULPGameInstance* Instance = Player.IsValid() ? Player->GetGameInstance<ULPGameInstance>() : nullptr;
	const bool bTeach = Instance && Instance->Settings() && !Instance->Settings()->bSeenHelp;

	Teach(bTeach);
	Refresh(FindingPanel, LastFindings, Hand, [this]() { return Findings(); });
	Refresh(CardPanel, LastCards, Queue, [this]() { return Cards(); });
	Refresh(TroublePanel, LastTrouble, Mess, [this]() { return Trouble(); });
	Refresh(HelpPanel, LastHelp, bTeach ? FString(TEXT("help")) : FString(), [this]() { return Help(); });
}

void SLPHud::Teach(bool bTeach)
{
	GuideWords = FText::GetEmpty();
	if (!bTeach && !bWasTeaching) { return; }
	bWasTeaching = bTeach;
	const FLPGuide Guide = bTeach ? FLPGuide::For(Game(), Me()) : FLPGuide();
	GuideWords = Guide.Words;
	ULPArt* Art = ULPArt::Get(Player.Get());
	if (ALPBits* Bits = Art ? Art->Bits(Player.Get()) : nullptr)
	{
		if (Guide.Where.IsSet()) { Bits->Point(Guide.Where.GetValue()); }
		else { Bits->StopPointing(); }
	}
}

TSharedRef<SWidget> SLPHud::Cards() const
{
	const ALPGameState* State = Game();
	const ALPCharacter* Who = Me();
	const ALPItem* Item = Who ? Cast<ALPItem>(Who->GetHeld()) : nullptr;
	TSharedRef<SVerticalBox> List = SNew(SVerticalBox);
	for (int32 Window = 0; State && Window < State->Requests.Num(); ++Window)
	{
		const FLPRequest& Request = State->Requests[Window];
		if (!Request.bBusy) { continue; }
		TSharedRef<SVerticalBox> Lines = SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight() [ Text(FText::Format(LOCTEXT("Who", "Window {0}: {1}"), Window + 1, FText::FromString(Request.Name)), Big(18)) ];
		for (const FLPClue& Clue : Request.Clues)
		{
			// Marked in words as well as colour, against whatever is in hand.
			const ELPMatch Match = ALPGameState::Compare(Clue, Item);
			const FText Mark = !Item ? FText::GetEmpty() : Match == ELPMatch::Yes ? LOCTEXT("Fits", "fits") : Match == ELPMatch::No ? LOCTEXT("Wrong", "no") : LOCTEXT("Untested", "?");
			Lines->AddSlot().AutoHeight().Padding(0, 3, 0, 0)
			[
				SNew(SHorizontalBox)
				+ SHorizontalBox::Slot().AutoWidth() [ SNew(SBox).WidthOverride(236) [ Text(FText::FromString(Clue.Text), Body(14), Match == ELPMatch::No && Item ? Faint : Ink, 232) ] ]
				+ SHorizontalBox::Slot().AutoWidth().Padding(6, 0, 0, 0) [ SNew(SBox).WidthOverride(34) [ Text(Mark, Big(15), Match == ELPMatch::Yes ? Good : Match == ELPMatch::No ? Bad : Faint) ] ]
			];
		}
		if (Request.bMore) { Lines->AddSlot().AutoHeight().Padding(0, 3, 0, 0) [ Text(LOCTEXT("More", "They might remember more if asked"), Body(12), Faint) ]; }
		const auto Left = [this, Window]() {
			const ALPGameState* Now = Game();
			if (!Now || !Now->Requests.IsValidIndex(Window)) { return 0.0f; }
			const FLPRequest& Card = Now->Requests[Window];
			return (Card.GivesUpAt - static_cast<float>(Now->GetServerWorldTimeSeconds())) / FMath::Max(1.0f, Card.Patience);
		};
		Lines->AddSlot().AutoHeight().Padding(0, 8, 0, 0)
		[ Bar(TAttribute<float>::CreateLambda(Left), TAttribute<FSlateColor>::CreateLambda([Left]() { const float F = Left(); return FSlateColor(F > .5f ? Good : F > .22f ? Brass : Bad); }), 276, 9) ];
		List->AddSlot().AutoHeight().Padding(0, 0, 0, 10) [ SNew(SBorder).BorderImage(Card()).Padding(FMargin(14, 10)) [ Lines ] ];
	}
	return List;
}

TSharedRef<SWidget> SLPHud::Findings() const
{
	const ALPItem* Item = Me() ? Cast<ALPItem>(Me()->GetHeld()) : nullptr;
	if (!Item) { return SNullWidget::NullWidget; }
	TSharedRef<SVerticalBox> Lines = SNew(SVerticalBox) + SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Text(Item->Title(), Big(22)) ];
	if (Item->IsWrapped() || Item->IsBroken() || Item->IsSmallBag())
	{
		const FText Note = Item->IsWrapped() ? LOCTEXT("Unwrap", "Poke it to unwrap it") : Item->IsBroken() ? LOCTEXT("Bits", "Somebody may still want it. Less") : LOCTEXT("PopIt", "Poke it to be rid of it");
		Lines->AddSlot().AutoHeight().HAlign(HAlign_Center) [ Text(Note, Body(15), Faint) ];
	}
	else
	{
		TSharedRef<SHorizontalBox> Known = SNew(SHorizontalBox), Left = SNew(SHorizontalBox);
		for (int32 Index = 0; Index < static_cast<int32>(lp::Trait::Count); ++Index)
		{
			const lp::Trait Trait = static_cast<lp::Trait>(Index);
			if (!lp::Has(Item->KnownTraits(), Trait)) { continue; }
			const bool bSecret = lp::MethodFor(Trait) != lp::Method::Look;
			Known->AddSlot().AutoWidth().Padding(3, 0)
			[ SNew(SBorder).BorderImage(Pill()).BorderBackgroundColor(FSlateColor(bSecret ? Teal : PaperDark)).Padding(FMargin(10, 4)) [ Text(Say(lp::TraitLabel(Trait)), Body(14), bSecret ? Paper : Ink) ] ];
		}
		for (const lp::Method How : {lp::Method::Shake, lp::Method::Poke, lp::Method::Weigh})
		{
			if (Item->KnownTraits() & lp::TraitsFoundBy(How)) { continue; }
			Left->AddSlot().AutoWidth().Padding(6, 0) [ Text(Say(lp::MethodHint(How)), Body(14), Faint) ];
		}
		Lines->AddSlot().AutoHeight().HAlign(HAlign_Center).Padding(0, 6) [ Known ];
		Lines->AddSlot().AutoHeight().HAlign(HAlign_Center) [ Left ];
	}
	return SNew(SBorder).BorderImage(Card()).Padding(FMargin(20, 10)) [ Lines ];
}

TSharedRef<SWidget> SLPHud::Trouble() const
{
	const ALPGameState* State = Game();
	if (!State || State->Event >= static_cast<uint8>(lp::EventId::Count)) { return SNullWidget::NullWidget; }
	const lp::EventDef& Def = lp::GetEvent(static_cast<lp::EventId>(State->Event));
	return SNew(SBorder).BorderImage(Pill()).BorderBackgroundColor(FSlateColor(Bad)).Padding(FMargin(16, 8))
	[
		SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight() [ Text(Say(Def.Name), Big(20), Paper) ]
		+ SVerticalBox::Slot().AutoHeight() [ Text(Say(Def.HowToFix), Body(15), Paper) ]
	];
}

TSharedRef<SWidget> SLPHud::Help() const
{
	const ULPGameInstance* Instance = Player.IsValid() ? Player->GetGameInstance<ULPGameInstance>() : nullptr;
	if (!Instance || !Instance->Settings()) { return SNullWidget::NullWidget; }
	TSharedRef<SVerticalBox> Lines = SNew(SVerticalBox);
	for (const ULPInput::FControl& Control : ULPInput::Controls(Instance->Settings()->Keys))
	{
		static const FName Shown[] = {TEXT("Grab"), TEXT("Throw"), TEXT("Poke"), TEXT("Shake"), TEXT("Turn")};
		if (!MakeArrayView(Shown).Contains(Control.Id)) { continue; }
		Lines->AddSlot().AutoHeight().Padding(0, 2)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth() [ SNew(SBox).WidthOverride(170) [ Text(Control.Key.GetDisplayName(), Big(15), Brass) ] ]
			+ SHorizontalBox::Slot().AutoWidth() [ Text(Control.Label, Body(15), Paper) ]
		];
	}
	Lines->AddSlot().AutoHeight().Padding(0, 6, 0, 0) [ Text(LOCTEXT("Goal", "Find out what things are, then put the right one in front of the right customer."), Body(14), Paper, 380) ];
	return SNew(SBorder).BorderImage(Dark()).Padding(FMargin(16, 10)) [ Lines ];
}
#undef LOCTEXT_NAMESPACE
