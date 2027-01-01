// The look of every screen: two fonts, flat paper colours and thick ink edges, to match the models.
#pragma once
#include "FlightFromHell.h"
#include "Fonts/SlateFontInfo.h"
#include "Styling/SlateTypes.h"
#include "Widgets/SWidget.h"

struct FSlateBrush;

namespace FFStyle
{
extern const FLinearColor Ink, Paper, PaperDark, Brass, Teal, Good, Bad, Faint;

FSlateFontInfo Big(float Size);  // Lilita One. Titles and numbers
FSlateFontInfo Body(float Size); // Nunito. Anything to read

const FSlateBrush* Card();    // paper with an ink edge
const FSlateBrush* Dark();    // see-through ink, for text over the game
const FSlateBrush* Pill();    // white, meant to be tinted
const FSlateBrush* Shade();   // dims the game behind a page
const FButtonStyle* Button(); // brass
const FButtonStyle* Plain();  // paper

TSharedRef<SWidget> Text(const FText& Words, const FSlateFontInfo& Font, const FLinearColor& Colour = Ink, float WrapAt = 0);
TSharedRef<SWidget> MakeButton(const FText& Label, FSimpleDelegate OnPress, bool bMain = true, TAttribute<bool> bEnabled = true);
/** 0 to 1, drawn as a rounded bar. */
TSharedRef<SWidget> Bar(TAttribute<float> Fraction, TAttribute<FSlateColor> Colour, float Width, float Height);
}
