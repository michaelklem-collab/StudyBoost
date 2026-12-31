#pragma once
#include "LostProperty.h"
#include "Widgets/SCompoundWidget.h"

class ALPCharacter;
class ALPGameState;
class ALPPlayerController;
class SBox;

/** Drawn over the game. Only shows what is useful right now. */
class SLPHud : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(SLPHud) : _Player(nullptr) {}
		SLATE_ARGUMENT(ALPPlayerController*, Player)
	SLATE_END_ARGS()

	void Construct(const FArguments& InArgs);
	virtual void Tick(const FGeometry& AllottedGeometry, const double InCurrentTime, const float InDeltaTime) override;

private:
	const ALPGameState* Game() const;
	const ALPCharacter* Me() const;

	FText Clock() const;
	FText Prompt() const;
	FText Notice() const;
	FText GuideWords;
	float Effort() const;
	FSlateColor Aim() const;

	TSharedRef<SWidget> Cards() const;
	TSharedRef<SWidget> Findings() const;
	TSharedRef<SWidget> Trouble() const;
	TSharedRef<SWidget> Help() const;
	/** Works out the next thing a new player should do, and moves the arrow there. */
	void Teach(bool bTeach);
	/** Puts new content in a panel, but only when what it says has changed. */
	void Refresh(const TSharedPtr<SBox>& Panel, FString& Last, const FString& Now, TFunctionRef<TSharedRef<SWidget>()> Make);

	TWeakObjectPtr<ALPPlayerController> Player;
	TSharedPtr<SBox> CardPanel, FindingPanel, TroublePanel, HelpPanel;
	FString LastCards, LastFindings, LastTrouble, LastHelp;
	bool bWasTeaching = false;
};
