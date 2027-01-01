#include "UI/FFScreens.h"
#include "Game/FFGameInstance.h"
#include "Game/FFGameState.h"
#include "Game/FFInput.h"
#include "FFPlace.h"
#include "People/FFCharacter.h"
#include "UI/FFStyle.h"
#include "Engine/World.h"
#include "Framework/Application/SlateApplication.h"
#include "GameFramework/GameUserSettings.h"
#include "IPAddress.h"
#include "Kismet/KismetSystemLibrary.h"
#include "SocketSubsystem.h"
#include "Widgets/Input/SEditableTextBox.h"
#include "Widgets/Input/SInputKeySelector.h"
#include "Widgets/Input/SSlider.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SScrollBox.h"
#include "Widgets/Layout/SSpacer.h"
#include "Widgets/SBoxPanel.h"
#include "Widgets/SNullWidget.h"
#include "Widgets/SOverlay.h"
#include "Widgets/Text/STextBlock.h"

#define LOCTEXT_NAMESPACE "FF"
using namespace FFStyle;

static FText Say(const char* Words) { return FText::FromString(UTF8_TO_TCHAR(Words)); }

void SFFScreens::Construct(const FArguments& InArgs)
{
	Player = InArgs._Player;
	ChildSlot [ SAssignNew(Holder, SBox) ];
	Show(EFFScreen::None);
}

UFFGameInstance* SFFScreens::Game() const { return Player.IsValid() ? Player->GetGameInstance<UFFGameInstance>() : nullptr; }
UFFSave* SFFScreens::Saved() const { return Game() ? Game()->Settings() : nullptr; }
AFFGameState* SFFScreens::Shift() const { return Player.IsValid() ? Player->GetWorld()->GetGameState<AFFGameState>() : nullptr; }
bool SFFScreens::InGame() const { return Player.IsValid() && Player->IsA<AFFPlayerController>(); }
void SFFScreens::Go(EFFScreen Screen) { if (Player.IsValid()) { Player->Open(Screen); } }

void SFFScreens::Show(EFFScreen Screen)
{
	Page = Screen;
	bSureAboutReset = false;
	LastCatalogue = CatalogueState();
	SetVisibility(Screen == EFFScreen::None ? EVisibility::Collapsed : EVisibility::Visible);
	TSharedRef<SWidget> Content = SNullWidget::NullWidget;
	if (Saved())
	{
		switch (Screen)
		{
		case EFFScreen::Main: Content = Main(); break;
		case EFFScreen::Friends: Content = Friends(); break;
		case EFFScreen::Settings: Content = Settings(); break;
		case EFFScreen::Controls: Content = Controls(); break;
		case EFFScreen::Pause: Content = Pause(); break;
		case EFFScreen::Catalogue: Content = Catalogue(); break;
		case EFFScreen::Report: Content = Report(); break;
		case EFFScreen::None: break;
		}
	}
	Holder->SetContent(Content);
}

void SFFScreens::Back()
{
	if (!Player.IsValid() || Page == EFFScreen::Main || Page == EFFScreen::None) { return; }
	if (Page == EFFScreen::Settings || Page == EFFScreen::Controls) { Go(InGame() ? EFFScreen::Pause : EFFScreen::Main); return; }
	if (!InGame()) { Go(EFFScreen::Main); return; }
	Player->CloseScreens();
}

FReply SFFScreens::OnKeyDown(const FGeometry& MyGeometry, const FKeyEvent& InKeyEvent)
{
	const FKey Key = InKeyEvent.GetKey();
	if (Key == EKeys::Escape || Key == EKeys::Gamepad_FaceButton_Right)
	{
		Back();
		return FReply::Handled();
	}
	return SCompoundWidget::OnKeyDown(MyGeometry, InKeyEvent);
}

void SFFScreens::Tick(const FGeometry& AllottedGeometry, const double InCurrentTime, const float InDeltaTime)
{
	SCompoundWidget::Tick(AllottedGeometry, InCurrentTime, InDeltaTime);
	// Somebody else may have bought something.
	if (Page == EFFScreen::Catalogue && LastCatalogue != CatalogueState()) { Show(Page); }
}

FString SFFScreens::CatalogueState() const
{
	const AFFGameState* State = Shift();
	const AFFCharacter* Me = Player.IsValid() ? Cast<AFFCharacter>(Player->GetPawn()) : nullptr;
	return State ? FString::Printf(TEXT("%d %d %d %d %d %d %d"), State->Place, State->Day, State->Money, State->Reputation, State->Owned, static_cast<int32>(State->Phase), Me ? Me->Hat : -1) : FString();
}

TSharedRef<SWidget> SFFScreens::Sheet(const FText& Title, const TSharedRef<SWidget>& Inside, const FText& BackLabel)
{
	return SNew(SOverlay)
		+ SOverlay::Slot() [ SNew(SImage).Image(Shade()) ]
		+ SOverlay::Slot().HAlign(HAlign_Center).VAlign(VAlign_Center)
		[
			SNew(SBorder).BorderImage(Card()).Padding(FMargin(42, 28))
			[
				SNew(SVerticalBox)
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 0, 0, 18) [ Text(Title, Big(38)) ]
				+ SVerticalBox::Slot().AutoHeight() [ Inside ]
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 22, 0, 0)
				[ MakeButton(BackLabel, FSimpleDelegate::CreateSP(this, &SFFScreens::Back), true) ]
			]
		];
}

TSharedRef<SWidget> SFFScreens::Main()
{
	const auto Item = [](const FText& Label, FSimpleDelegate OnPress, bool bMain) {
		return SNew(SBox).WidthOverride(330).Padding(FMargin(0, 6)) [ MakeButton(Label, OnPress, bMain) ];
	};
	const FString Note = Game()->Notice;
	Game()->Notice.Reset();
	const ff::Profile& Bank = Game()->Profile;
	const FText Where = Bank.Day > 1 ? FText::Format(LOCTEXT("Where", "Day {0}   \u00A3{1}   Reputation {2}"), Bank.Day, Bank.Money, Bank.Reputation) : LOCTEXT("New", "It's your first day.");
	return SNew(SBox).HAlign(HAlign_Left).VAlign(VAlign_Center).Padding(FMargin(90, 0))
	[
		SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight()
		[
			SNew(STextBlock).Text(LOCTEXT("Title", "Lost\nProperty")).Font(Big(92)).ColorAndOpacity(FSlateColor(Paper))
			.ShadowOffset(FVector2D(5, 6)).ShadowColorAndOpacity(Ink).LineHeightPercentage(.82f)
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6, 0, 22) [ SNew(SBorder).BorderImage(Dark()).Padding(FMargin(14, 6)) [ Text(Where, Body(17), Paper) ] ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Left) [ Item(LOCTEXT("Solo", "Play solo"), FSimpleDelegate::CreateLambda([this]() { Game()->PlaySolo(); }), true) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Left) [ Item(LOCTEXT("Friends", "Play with friends"), FSimpleDelegate::CreateLambda([this]() { Go(EFFScreen::Friends); }), true) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Left) [ Item(LOCTEXT("Settings", "Settings"), FSimpleDelegate::CreateLambda([this]() { Go(EFFScreen::Settings); }), false) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Left) [ Item(LOCTEXT("Controls", "Controls"), FSimpleDelegate::CreateLambda([this]() { Go(EFFScreen::Controls); }), false) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Left) [ Item(LOCTEXT("Quit", "Quit"), FSimpleDelegate::CreateLambda([this]() { UKismetSystemLibrary::QuitGame(Player.Get(), Player.Get(), EQuitPreference::Quit, false); }), false) ]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 14)
		[
			SNew(SBorder).BorderImage(Card()).Padding(FMargin(16, 8)).Visibility(Note.IsEmpty() ? EVisibility::Collapsed : EVisibility::Visible)
			[ Text(FText::FromString(Note), Body(16), Bad, 420) ]
		]
	];
}

TSharedRef<SWidget> SFFScreens::Friends()
{
	const auto Join = [this]() {
		if (Address && !Game()->Join(Address->GetText().ToString())) { Address->SetError(LOCTEXT("BadAddress", "That doesn't look like an address")); }
	};
	return Sheet(LOCTEXT("Friends", "Play with friends"),
		SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight() [ Text(LOCTEXT("HostHelp", "Up to four of you. One person hosts, and their day, money and equipment are used."), Body(16), Ink, 520) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 14, 0, 24) [ MakeButton(LOCTEXT("Host", "Open the station"), FSimpleDelegate::CreateLambda([this]() { Game()->Host(); })) ]
		+ SVerticalBox::Slot().AutoHeight() [ Text(LOCTEXT("JoinHelp", "Or type the address the host sees on their pause screen. Over the internet, the host's router has to forward UDP port 7777."), Body(16), Ink, 520) ]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 12)
		[
			SAssignNew(Address, SEditableTextBox).Text(FText::FromString(Saved()->LastAddress)).HintText(LOCTEXT("Example", "192.168.1.20")).Font(Body(20)).Padding(FMargin(12, 8))
			.OnTextCommitted_Lambda([Join](const FText&, ETextCommit::Type How) { if (How == ETextCommit::OnEnter) { Join(); } })
		]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ MakeButton(LOCTEXT("Join", "Join"), FSimpleDelegate::CreateLambda(Join)) ],
		LOCTEXT("Back", "Back"));
}

TSharedRef<SWidget> SFFScreens::Slider(const FText& Label, float Least, float Most, TFunction<float()> Read, TFunction<void(float)> Write)
{
	return SNew(SHorizontalBox)
		+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center) [ SNew(SBox).WidthOverride(230) [ Text(Label, Body(18)) ] ]
		+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center)
		[
			SNew(SBox).WidthOverride(260).HeightOverride(26)
			[
				SNew(SSlider).MinValue(Least).MaxValue(Most).StepSize((Most - Least) / 20)
				.SliderBarColor(FSlateColor(Ink)).SliderHandleColor(FSlateColor(Teal))
				.Value_Lambda([Read]() { return Read(); })
				.OnValueChanged_Lambda([Write](float Value) { Write(Value); })
				.OnMouseCaptureEnd_Lambda([this]() { Player->ApplySettings(); })
				.OnControllerCaptureEnd_Lambda([this]() { Player->ApplySettings(); })
			]
		];
}

TSharedRef<SWidget> SFFScreens::Settings()
{
	UFFSave* Save = Saved();
	TWeakObjectPtr<UFFSave> Weak = Save;
	const auto Toggle = [this](const FText& Label, TFunction<FText()> Read, TFunction<void()> Flip) {
		return SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center) [ SNew(SBox).WidthOverride(230) [ Text(Label, Body(18)) ] ]
			+ SHorizontalBox::Slot().AutoWidth() [ SNew(SBox).WidthOverride(260) [ MakeButton(Read(), FSimpleDelegate::CreateLambda([this, Flip]() { Flip(); Player->ApplySettings(); Go(EFFScreen::Settings); }), false) ] ];
	};
	static const FText Qualities[] = {LOCTEXT("Q0", "Low"), LOCTEXT("Q1", "Medium"), LOCTEXT("Q2", "High"), LOCTEXT("Q3", "Epic"), LOCTEXT("Q4", "Cinematic")};
	UGameUserSettings* Video = UGameUserSettings::GetGameUserSettings();
	const FText On = LOCTEXT("On", "On"), Off = LOCTEXT("Off", "Off");
	TSharedRef<SVerticalBox> List = SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6) [ Slider(LOCTEXT("Effects", "Sound effects"), 0, 1, [Weak]() { return Weak.IsValid() ? Weak->Effects : 1; }, [this, Weak](float V) { if (Weak.IsValid()) { Weak->Effects = V; Game()->ApplySound(); } }) ]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6) [ Slider(LOCTEXT("Music", "Music"), 0, 1, [Weak]() { return Weak.IsValid() ? Weak->Music : 1; }, [this, Weak](float V) { if (Weak.IsValid()) { Weak->Music = V; Game()->ApplySound(); } }) ]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6) [ Slider(LOCTEXT("LookSpeed", "Look speed"), .2f, 3, [Weak]() { return Weak.IsValid() ? Weak->LookSpeed : 1; }, [Weak](float V) { if (Weak.IsValid()) { Weak->LookSpeed = V; } }) ]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6) [ Slider(LOCTEXT("Fov", "Field of view"), 75, 115, [Weak]() { return Weak.IsValid() ? Weak->FieldOfView : 95; }, [Weak](float V) { if (Weak.IsValid()) { Weak->FieldOfView = V; } }) ]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6) [ Toggle(LOCTEXT("Invert", "Invert look"), [Save, On, Off]() { return Save->bInvertLook ? On : Off; }, [Weak]() { if (Weak.IsValid()) { Weak->bInvertLook = !Weak->bInvertLook; } }) ];
	if (Video)
	{
		const auto Level = [Video]() { return FMath::Clamp(Video->GetOverallScalabilityLevel(), -1, 4); }; // -1 when somebody has set a mixture
		List->AddSlot().AutoHeight().Padding(0, 6) [ Toggle(LOCTEXT("Quality", "Graphics"), [Level]() { return Level() < 0 ? LOCTEXT("Custom", "Custom") : Qualities[Level()]; }, [Video, Level]() { Video->SetOverallScalabilityLevel((Level() + 1) % 5); Video->ApplySettings(false); }) ];
		List->AddSlot().AutoHeight().Padding(0, 6)
		[
			Toggle(LOCTEXT("Screen", "Full screen"), [Video, On, Off]() { return Video->GetFullscreenMode() == EWindowMode::Windowed ? Off : On; },
				[Video]() { Video->SetFullscreenMode(Video->GetFullscreenMode() == EWindowMode::Windowed ? EWindowMode::WindowedFullscreen : EWindowMode::Windowed); Video->ApplySettings(false); })
		];
		List->AddSlot().AutoHeight().Padding(0, 6) [ Toggle(LOCTEXT("VSync", "Wait for screen (VSync)"), [Video, On, Off]() { return Video->IsVSyncEnabled() ? On : Off; }, [Video]() { Video->SetVSyncEnabled(!Video->IsVSyncEnabled()); Video->ApplySettings(false); }) ];
	}
	if (!InGame())
	{
		List->AddSlot().AutoHeight().HAlign(HAlign_Center).Padding(0, 20, 0, 0)
		[
			SNew(SBox)
			[ MakeButton(bSureAboutReset ? LOCTEXT("Sure", "Really start again from day one?") : LOCTEXT("Reset", "Start again from day one"), FSimpleDelegate::CreateLambda([this]() {
				if (bSureAboutReset) { Game()->ResetProgress(); Go(EFFScreen::Main); return; }
				bSureAboutReset = true;
				Holder->SetContent(Settings());
			}), false) ]
		];
	}
	return Sheet(LOCTEXT("Settings", "Settings"), List, LOCTEXT("Back", "Back"));
}

TSharedRef<SWidget> SFFScreens::Controls()
{
	static const FTextBlockStyle KeyText = FTextBlockStyle().SetFont(Big(16)).SetColorAndOpacity(FSlateColor(Ink));
	TSharedRef<SVerticalBox> List = SNew(SVerticalBox);
	for (const UFFInput::FControl& Control : UFFInput::Controls(Saved()->Keys))
	{
		const FName Id = Control.Id;
		List->AddSlot().AutoHeight().Padding(0, 3)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center) [ SNew(SBox).WidthOverride(270) [ Text(Control.Label, Body(17)) ] ]
			+ SHorizontalBox::Slot().AutoWidth()
			[
				SNew(SBox).WidthOverride(230).HeightOverride(38)
				[
					SNew(SInputKeySelector).ButtonStyle(Plain()).TextStyle(&KeyText)
					.SelectedKey(FInputChord(Control.Key)).AllowModifierKeys(false).AllowGamepadKeys(false).EscapeCancelsSelection(true)
					.KeySelectionText(LOCTEXT("PressKey", "Press a key"))
					.OnKeySelected_Lambda([this, Id](const FInputChord& Chosen) {
						if (!Saved() || !Chosen.Key.IsValid()) { return; }
						// A key can only do one thing, so whoever had it takes this one's old key.
						const TArray<UFFInput::FControl> Now = UFFInput::Controls(Saved()->Keys);
						const UFFInput::FControl* Mine = Now.FindByPredicate([&](const UFFInput::FControl& C) { return C.Id == Id; });
						const UFFInput::FControl* Taken = Now.FindByPredicate([&](const UFFInput::FControl& C) { return C.Id != Id && C.Key == Chosen.Key; });
						if (!Mine || Mine->Key == Chosen.Key) { return; }
						if (Taken) { Saved()->Keys.Add(Taken->Id, Mine->Key); }
						Saved()->Keys.Add(Id, Chosen.Key);
						Player->ApplySettings();
						// Not from inside the button's own event.
						RegisterActiveTimer(0, FWidgetActiveTimerDelegate::CreateLambda([this](double, float) { if (Page == EFFScreen::Controls) { Go(Page); } return EActiveTimerReturnType::Stop; }));
					})
				]
			]
		];
	}
	List->AddSlot().AutoHeight().Padding(0, 10) [ Text(LOCTEXT("Pad", "Wheel: reach nearer or further. Gamepad: RT grab, LT throw, X poke, Y shake, LB turn, A jump."), Body(14), Faint, 500) ];
	List->AddSlot().AutoHeight().HAlign(HAlign_Center) [ MakeButton(LOCTEXT("Defaults", "Put them back"), FSimpleDelegate::CreateLambda([this]() { Saved()->Keys.Reset(); Player->ApplySettings(); Go(EFFScreen::Controls); }), false) ];
	return Sheet(LOCTEXT("Controls", "Controls"), List, LOCTEXT("Back", "Back"));
}

TSharedRef<SWidget> SFFScreens::Pause()
{
	const auto Item = [](const FText& Label, FSimpleDelegate OnPress) { return SNew(SBox).WidthOverride(330).Padding(FMargin(0, 5)) [ MakeButton(Label, OnPress, false) ]; };
	FText Where = LOCTEXT("Solo2", "Time has stopped. The customers are politely frozen.");
	const ENetMode Mode = Player->GetNetMode();
	if (Mode == NM_ListenServer)
	{
		bool bAny = false;
		ISocketSubsystem* Sockets = ISocketSubsystem::Get();
		TSharedPtr<FInternetAddr> Local;
		if (Sockets) { Local = Sockets->GetLocalHostAddr(*GLog, bAny); }
		Where = FText::Format(LOCTEXT("Hosting", "Friends on your network can join at {0}"), Local.IsValid() ? FText::FromString(Local->ToString(false)) : LOCTEXT("Unknown", "your address"));
	}
	else if (Mode == NM_Client) { Where = LOCTEXT("Client", "Everyone else is still working."); }
	return Sheet(LOCTEXT("Paused", "Tea break"),
		SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center).Padding(0, 0, 0, 12) [ Text(Where, Body(16), Ink, 420) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Item(LOCTEXT("Settings", "Settings"), FSimpleDelegate::CreateLambda([this]() { Go(EFFScreen::Settings); })) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Item(LOCTEXT("Controls", "Controls"), FSimpleDelegate::CreateLambda([this]() { Go(EFFScreen::Controls); })) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Item(LOCTEXT("Leave", "Go home"), FSimpleDelegate::CreateLambda([this]() { Game()->BackToMenu(); })) ],
		LOCTEXT("Resume", "Back to work"));
}

TSharedRef<SWidget> SFFScreens::Catalogue()
{
	const AFFGameState* State = Shift();
	const AFFCharacter* Me = Cast<AFFCharacter>(Player->GetPawn());
	if (!State) { return SNullWidget::NullWidget; }
	const bool bOpen = State->Phase == EFFPhase::Open;
	ff::Profile Bank;
	Bank.Money = State->Money;
	Bank.Reputation = State->Reputation;
	Bank.Owned = static_cast<uint32>(State->Owned);
	TSharedRef<SVerticalBox> List = SNew(SVerticalBox);
	const auto Row = [&List](const char* Name, const char* Blurb, const FText& Label, FSimpleDelegate OnPress, bool bCan) {
		List->AddSlot().AutoHeight().Padding(0, 5)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center)
			[
				SNew(SBox).WidthOverride(440)
				[
					SNew(SVerticalBox)
					+ SVerticalBox::Slot().AutoHeight() [ Text(Say(Name), Big(20)) ]
					+ SVerticalBox::Slot().AutoHeight() [ Text(Say(Blurb), Body(14), Faint, 425) ]
				]
			]
			+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center) [ SNew(SBox).WidthOverride(270) [ MakeButton(Label, OnPress, bCan, bCan) ] ]
		];
	};
	List->AddSlot().AutoHeight().Padding(0, 4) [ Text(LOCTEXT("Places", "Where to work"), Big(24), Teal) ];
	for (const ff::PlaceDef& Def : ff::Places())
	{
		const int32 Id = static_cast<int32>(Def.Id);
		const bool bHere = State->Place == Id, bReady = ff::PlaceIsOpen(Id, State->Day);
		const FText Label = bHere ? LOCTEXT("Here", "You're here") : bReady ? LOCTEXT("GoThere", "Go there") : FText::Format(LOCTEXT("NotYet", "Opens on day {0}"), Def.Shifts + 1);
		Row(Def.Name, Def.Blurb, Label, FSimpleDelegate::CreateLambda([this, Id]() {
			if (AFFPlayerController* Staff = Cast<AFFPlayerController>(Player.Get())) { Staff->ServerGo(static_cast<uint8>(Id)); }
		}), bReady && !bHere && !bOpen);
	}
	List->AddSlot().AutoHeight().Padding(0, 14, 0, 4) [ Text(LOCTEXT("Things", "Things to buy"), Big(24), Teal) ];
	for (const ff::UpgradeDef& Def : ff::Upgrades())
	{
		const int32 Id = static_cast<int32>(Def.Id);
		const ff::BuyResult Can = ff::CanBuy(Bank, Def.Id);
		const bool bWorn = Me && Me->Hat == Id;
		const bool bOwned = Can == ff::BuyResult::AlreadyOwned;
		const FText Label = bOwned ? (Def.bIsHat ? (bWorn ? LOCTEXT("TakeOff", "Take off") : LOCTEXT("Wear", "Wear")) : LOCTEXT("Owned", "Installed"))
			: Can == ff::BuyResult::NotTrustedYet ? FText::Format(LOCTEXT("Needs", "Needs {0} reputation"), Def.Reputation) : FText::Format(LOCTEXT("Cost", "Buy  \u00A3{0}"), Def.Cost);
		const bool bCan = bOwned ? Def.bIsHat : Can == ff::BuyResult::Bought && !bOpen;
		Row(Def.Name, Def.Blurb, Label, FSimpleDelegate::CreateLambda([this, Id, bOwned, bWorn]() {
			AFFPlayerController* Staff = Cast<AFFPlayerController>(Player.Get());
			if (!Staff) { return; }
			if (bOwned) { Staff->Wear(bWorn ? -1 : Id); }
			else { Staff->ServerBuy(static_cast<uint8>(Id)); }
		}), bCan);
	}
	const FText Funds = FText::Format(LOCTEXT("Funds", "\u00A3{0}   Reputation {1}"), State->Money, State->Reputation);
	return Sheet(LOCTEXT("Catalogue", "Catalogue"),
		SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Text(Funds, Big(22), Teal) ]
		+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Text(bOpen ? LOCTEXT("Closed", "Travel and orders are for between shifts.") : FText::GetEmpty(), Body(15), Bad) ]
		+ SVerticalBox::Slot().AutoHeight() [ SNew(SBox).MaxDesiredHeight(560) [ SNew(SScrollBox) + SScrollBox::Slot() [ List ] ] ],
		LOCTEXT("Done", "Done"));
}

TSharedRef<SWidget> SFFScreens::Report()
{
	const AFFGameState* State = Shift();
	if (!State) { return SNullWidget::NullWidget; }
	const FFFReport& R = State->Report;
	TSharedRef<SVerticalBox> List = SNew(SVerticalBox);
	const auto Row = [&List](const FText& Label, const FText& Value, const FLinearColor& Colour) {
		List->AddSlot().AutoHeight().Padding(0, 2)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().FillWidth(1) [ Text(Label, Body(18)) ]
			+ SHorizontalBox::Slot().AutoWidth() [ Text(Value, Big(19), Colour) ]
		];
	};
	const auto Pounds = [](int32 Amount) { return FText::FromString(FString::Printf(TEXT("%s\u00A3%d"), Amount < 0 ? TEXT("-") : TEXT(""), FMath::Abs(Amount))); };
	Row(LOCTEXT("Served", "Returned to their owners"), FText::AsNumber(R.Served), Good);
	if (R.BestRun >= 3) { Row(LOCTEXT("BestRun", "Most in a row"), FText::AsNumber(R.BestRun), Good); }
	Row(LOCTEXT("LeftCross", "Customers who gave up"), FText::AsNumber(R.LeftUnhappy), R.LeftUnhappy ? Bad : Ink);
	Row(LOCTEXT("WrongOnes", "Wrong things handed over"), FText::AsNumber(R.Wrong), R.Wrong ? Bad : Ink);
	Row(LOCTEXT("Broken", "Things broken"), FText::AsNumber(R.Broken), R.Broken ? Bad : Ink);
	Row(LOCTEXT("OnFloor", "Left on the floor"), FText::AsNumber(R.OnFloor), Ink);
	List->AddSlot().AutoHeight() [ SNew(SSpacer).Size(FVector2D(1, 12)) ];
	Row(LOCTEXT("Fees", "Fees"), Pounds(R.Fees), Ink);
	Row(LOCTEXT("Tips", "Tips"), Pounds(R.Tips), Ink);
	if (R.Bonus) { Row(LOCTEXT("Bonus", "Bonuses"), Pounds(R.Bonus), Good); }
	if (R.Fines) { Row(LOCTEXT("Fines", "Fines"), Pounds(-R.Fines), Bad); }
	Row(LOCTEXT("Pay", "Pay"), Pounds(R.Pay), Teal);
	Row(LOCTEXT("Rep", "Reputation"), FText::FromString(FString::Printf(TEXT("%+d"), R.Reputation)), Teal);
	return Sheet(LOCTEXT("Report", "Shift report"),
		SNew(SHorizontalBox)
		+ SHorizontalBox::Slot().AutoWidth().VAlign(VAlign_Center).Padding(0, 0, 36, 0)
		[
			SNew(SBox).WidthOverride(230)
			[
				SNew(SVerticalBox)
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Text(FText::FromString(FString::Chr(static_cast<TCHAR>(R.Grade))), Big(120), R.Grade == 'D' ? Bad : Teal) ]
				+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Center) [ Text(FText::Format(LOCTEXT("Score", "{0} out of 100"), R.Score), Big(20)) ]
				+ SVerticalBox::Slot().AutoHeight().Padding(0, 10, 0, 0) [ Text(FText::FromString(R.Headline), Body(16), Faint, 225) ]
			]
		]
		+ SHorizontalBox::Slot().AutoWidth()
		[
			SNew(SVerticalBox)
			+ SVerticalBox::Slot().AutoHeight() [ SNew(SBox).WidthOverride(390) [ List ] ]
			+ SVerticalBox::Slot().AutoHeight().HAlign(HAlign_Right).Padding(0, 14, 0, 0) [ MakeButton(LOCTEXT("OpenCatalogue", "Spend it"), FSimpleDelegate::CreateLambda([this]() { Go(EFFScreen::Catalogue); }), false) ]
		],
		LOCTEXT("CarryOn", "Carry on"));
}
#undef LOCTEXT_NAMESPACE
