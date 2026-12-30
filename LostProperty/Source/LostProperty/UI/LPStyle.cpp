#include "UI/LPStyle.h"
#include "Brushes/SlateColorBrush.h"
#include "Brushes/SlateRoundedBoxBrush.h"
#include "Fonts/CompositeFont.h"
#include "Misc/Paths.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Input/SButton.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/SOverlay.h"
#include "Widgets/Text/STextBlock.h"

namespace LPStyle
{
static FLinearColor Rgb(uint8 R, uint8 G, uint8 B, uint8 A = 255) { return FLinearColor(FColor(R, G, B, A)); }
const FLinearColor Ink = Rgb(43, 45, 66), Paper = Rgb(255, 246, 226), PaperDark = Rgb(240, 222, 190), Brass = Rgb(246, 186, 66), Teal = Rgb(30, 136, 140), Good = Rgb(52, 150, 84), Bad = Rgb(204, 58, 54), Faint = Rgb(128, 122, 122);

static TSharedPtr<const FCompositeFont> LoadFace(const TCHAR* File)
{
	const FString Path = FPaths::ProjectContentDir() / TEXT("LostProperty/Fonts") / File;
	return MakeShared<FStandaloneCompositeFont>(NAME_None, Path, EFontHinting::Default, EFontLoadingPolicy::LazyLoad);
}
FSlateFontInfo Big(float Size)
{
	static const TSharedPtr<const FCompositeFont> Face = LoadFace(TEXT("LilitaOne-Regular.ttf"));
	return FSlateFontInfo(Face, Size);
}
FSlateFontInfo Body(float Size)
{
	static const TSharedPtr<const FCompositeFont> Face = LoadFace(TEXT("Nunito-ExtraBold.ttf"));
	return FSlateFontInfo(Face, Size);
}

const FSlateBrush* Card() { static const FSlateRoundedBoxBrush Brush(Paper, 12.0f, Ink, 3.0f); return &Brush; }
const FSlateBrush* Dark() { static const FSlateRoundedBoxBrush Brush(FLinearColor(Ink.R, Ink.G, Ink.B, .82f), 12.0f); return &Brush; }
const FSlateBrush* Pill() { static const FSlateRoundedBoxBrush Brush(FLinearColor::White, 6.0f); return &Brush; }
const FSlateBrush* Shade() { static const FSlateColorBrush Brush(FLinearColor(Ink.R, Ink.G, Ink.B, .45f)); return &Brush; }

static FButtonStyle MakeStyle(const FLinearColor& Fill, const FLinearColor& Over)
{
	return FButtonStyle()
		.SetNormal(FSlateRoundedBoxBrush(Fill, 12.0f, Ink, 3.0f))
		.SetHovered(FSlateRoundedBoxBrush(Over, 12.0f, Ink, 4.0f))
		.SetPressed(FSlateRoundedBoxBrush(Fill, 12.0f, Teal, 4.0f))
		.SetDisabled(FSlateRoundedBoxBrush(PaperDark, 12.0f, Faint, 2.0f))
		.SetNormalPadding(FMargin(0, 0, 0, 3))
		.SetPressedPadding(FMargin(0, 3, 0, 0));
}
const FButtonStyle* Button() { static const FButtonStyle Style = MakeStyle(Brass, Rgb(255, 208, 104)); return &Style; }
const FButtonStyle* Plain() { static const FButtonStyle Style = MakeStyle(Paper, FLinearColor::White); return &Style; }

TSharedRef<SWidget> Text(const FText& Words, const FSlateFontInfo& Font, const FLinearColor& Colour, float WrapAt)
{
	return SNew(STextBlock).Text(Words).Font(Font).ColorAndOpacity(FSlateColor(Colour)).WrapTextAt(WrapAt);
}

TSharedRef<SWidget> MakeButton(const FText& Label, FSimpleDelegate OnPress, bool bMain, TAttribute<bool> bEnabled)
{
	return SNew(SButton)
		.ButtonStyle(bMain ? Button() : Plain())
		.ContentPadding(FMargin(22, 9))
		.HAlign(HAlign_Center)
		.IsEnabled(bEnabled)
		.OnClicked_Lambda([OnPress]() { OnPress.ExecuteIfBound(); return FReply::Handled(); })
		[ SNew(STextBlock).Text(Label).Font(Big(20)).ColorAndOpacity(FSlateColor(Ink)) ];
}

TSharedRef<SWidget> Bar(TAttribute<float> Fraction, TAttribute<FSlateColor> Colour, float Width, float Height)
{
	return SNew(SOverlay)
		+ SOverlay::Slot() [ SNew(SBox).WidthOverride(Width).HeightOverride(Height) [ SNew(SImage).Image(Pill()).ColorAndOpacity(FSlateColor(FLinearColor(Ink.R, Ink.G, Ink.B, .35f))) ] ]
		+ SOverlay::Slot().HAlign(HAlign_Left)
		[
			SNew(SBox).HeightOverride(Height)
			.WidthOverride_Lambda([Fraction, Width]() { return FOptionalSize(FMath::Max(2.0f, Width * FMath::Clamp(Fraction.Get(), 0.0f, 1.0f))); })
			[ SNew(SImage).Image(Pill()).ColorAndOpacity(Colour) ]
		];
}
}
