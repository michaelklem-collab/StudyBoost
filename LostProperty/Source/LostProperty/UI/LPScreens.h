#pragma once
#include "LostProperty.h"
#include "Game/LPPlayerController.h"
#include "Widgets/SCompoundWidget.h"

class SBox;
class SEditableTextBox;
class ULPGameInstance;
class ULPSave;

/** Every full-screen page: the main menu, joining friends, settings, controls, pause, the catalogue and the report. */
class SLPScreens : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SLPScreens) : _Player(nullptr) {}
		SLATE_ARGUMENT(ALPScreenController*, Player)
	SLATE_END_ARGS()

	void Construct(const FArguments& InArgs);
	void Show(ELPScreen Screen);
	ELPScreen Current() const { return Page; }

	virtual bool SupportsKeyboardFocus() const override { return true; }
	virtual FReply OnKeyDown(const FGeometry& MyGeometry, const FKeyEvent& InKeyEvent) override;
	virtual void Tick(const FGeometry& AllottedGeometry, const double InCurrentTime, const float InDeltaTime) override;

private:
	ULPGameInstance* Game() const;
	ULPSave* Saved() const;
	class ALPGameState* Shift() const;
	bool InGame() const;
	void Go(ELPScreen Screen);
	void Back();
	FString CatalogueState() const;

	TSharedRef<SWidget> Main();
	TSharedRef<SWidget> Friends();
	TSharedRef<SWidget> Settings();
	TSharedRef<SWidget> Controls();
	TSharedRef<SWidget> Pause();
	TSharedRef<SWidget> Catalogue();
	TSharedRef<SWidget> Report();
	TSharedRef<SWidget> Sheet(const FText& Title, const TSharedRef<SWidget>& Inside, const FText& BackLabel);
	TSharedRef<SWidget> Slider(const FText& Label, float Least, float Most, TFunction<float()> Read, TFunction<void(float)> Write);

	TWeakObjectPtr<ALPScreenController> Player;
	TSharedPtr<SBox> Holder;
	TSharedPtr<SEditableTextBox> Address;
	ELPScreen Page = ELPScreen::None;
	FString LastCatalogue;
	bool bSureAboutReset = false;
};
