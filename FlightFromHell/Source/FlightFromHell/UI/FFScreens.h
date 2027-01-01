#pragma once
#include "FlightFromHell.h"
#include "Game/FFPlayerController.h"
#include "Widgets/SCompoundWidget.h"

class SBox;
class SEditableTextBox;
class UFFGameInstance;
class UFFSave;

/** Every full-screen page: the main menu, joining friends, settings, controls, pause, the catalogue and the report. */
class SFFScreens : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SFFScreens) : _Player(nullptr) {}
		SLATE_ARGUMENT(AFFScreenController*, Player)
	SLATE_END_ARGS()

	void Construct(const FArguments& InArgs);
	void Show(EFFScreen Screen);
	EFFScreen Current() const { return Page; }

	virtual bool SupportsKeyboardFocus() const override { return true; }
	virtual FReply OnKeyDown(const FGeometry& MyGeometry, const FKeyEvent& InKeyEvent) override;
	virtual void Tick(const FGeometry& AllottedGeometry, const double InCurrentTime, const float InDeltaTime) override;

private:
	UFFGameInstance* Game() const;
	UFFSave* Saved() const;
	class AFFGameState* Shift() const;
	bool InGame() const;
	void Go(EFFScreen Screen);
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

	TWeakObjectPtr<AFFScreenController> Player;
	TSharedPtr<SBox> Holder;
	TSharedPtr<SEditableTextBox> Address;
	EFFScreen Page = EFFScreen::None;
	FString LastCatalogue;
	bool bSureAboutReset = false;
};
