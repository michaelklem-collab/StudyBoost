#include "Game/LPInput.h"
#include "InputAction.h"
#include "InputMappingContext.h"
#include "InputModifiers.h"

TArray<ULPInput::FControl> ULPInput::Controls(const TMap<FName, FKey>& Overrides)
{
	TArray<FControl> List = {
		{TEXT("Forward"), NSLOCTEXT("LP", "Forward", "Walk forward"), EKeys::W},
		{TEXT("Back"), NSLOCTEXT("LP", "Back", "Walk back"), EKeys::S},
		{TEXT("Left"), NSLOCTEXT("LP", "Left", "Walk left"), EKeys::A},
		{TEXT("Right"), NSLOCTEXT("LP", "Right", "Walk right"), EKeys::D},
		{TEXT("Jump"), NSLOCTEXT("LP", "Jump", "Jump"), EKeys::SpaceBar},
		{TEXT("Grab"), NSLOCTEXT("LP", "Grab", "Pick up, put down"), EKeys::LeftMouseButton},
		{TEXT("Throw"), NSLOCTEXT("LP", "Throw", "Throw (hold for further)"), EKeys::RightMouseButton},
		{TEXT("Poke"), NSLOCTEXT("LP", "Poke", "Poke, use, mend"), EKeys::E},
		{TEXT("Shake"), NSLOCTEXT("LP", "Shake", "Shake"), EKeys::F},
		{TEXT("Turn"), NSLOCTEXT("LP", "Turn", "Turn object (hold)"), EKeys::R},
		{TEXT("Wave"), NSLOCTEXT("LP", "Wave", "Wave"), EKeys::G},
		{TEXT("View"), NSLOCTEXT("LP", "View", "See yourself"), EKeys::V},
	};
	for (FControl& Control : List)
	{
		if (const FKey* Changed = Overrides.Find(Control.Id)) { Control.Key = *Changed; }
	}
	return List;
}

void ULPInput::Build(const TMap<FName, FKey>& Overrides)
{
	const auto Make = [this](const TCHAR* Name, EInputActionValueType Type) {
		UInputAction* Action = NewObject<UInputAction>(this, Name);
		Action->ValueType = Type;
		return Action;
	};
	if (!Move)
	{
		Move = Make(TEXT("IA_Move"), EInputActionValueType::Axis2D);
		Look = Make(TEXT("IA_Look"), EInputActionValueType::Axis2D);
		Jump = Make(TEXT("IA_Jump"), EInputActionValueType::Boolean);
		Grab = Make(TEXT("IA_Grab"), EInputActionValueType::Boolean);
		Throw = Make(TEXT("IA_Throw"), EInputActionValueType::Boolean);
		Poke = Make(TEXT("IA_Poke"), EInputActionValueType::Boolean);
		Shake = Make(TEXT("IA_Shake"), EInputActionValueType::Boolean);
		Turn = Make(TEXT("IA_Turn"), EInputActionValueType::Boolean);
		Reach = Make(TEXT("IA_Reach"), EInputActionValueType::Axis1D);
		View = Make(TEXT("IA_View"), EInputActionValueType::Boolean);
		Wave = Make(TEXT("IA_Wave"), EInputActionValueType::Boolean);
		Pause = Make(TEXT("IA_Pause"), EInputActionValueType::Boolean);
		Context = NewObject<UInputMappingContext>(this, TEXT("IMC_Staff"));
	}
	Context->UnmapAll();

	TMap<FName, FKey> Keys;
	for (const FControl& Control : Controls(Overrides)) { Keys.Add(Control.Id, Control.Key); }
	const auto Walk = [&](FName Id, bool bForward, bool bNegative) {
		FEnhancedActionKeyMapping& Mapping = Context->MapKey(Move, Keys[Id]);
		if (bForward) { Mapping.Modifiers.Add(NewObject<UInputModifierSwizzleAxis>(Context)); }
		if (bNegative) { Mapping.Modifiers.Add(NewObject<UInputModifierNegate>(Context)); }
	};
	Walk(TEXT("Forward"), true, false);
	Walk(TEXT("Back"), true, true);
	Walk(TEXT("Left"), false, true);
	Walk(TEXT("Right"), false, false);
	Context->MapKey(Look, EKeys::Mouse2D);
	Context->MapKey(Reach, EKeys::MouseWheelAxis);
	struct FButton { FName Id; UInputAction* Action; };
	const FButton Buttons[] = {{TEXT("Jump"), Jump}, {TEXT("Grab"), Grab}, {TEXT("Throw"), Throw}, {TEXT("Poke"), Poke}, {TEXT("Shake"), Shake}, {TEXT("Turn"), Turn}, {TEXT("Wave"), Wave}, {TEXT("View"), View}};
	for (const FButton& Button : Buttons) { Context->MapKey(Button.Action, Keys[Button.Id]); }
	Context->MapKey(Pause, EKeys::Escape);
	Context->MapKey(Pause, EKeys::P); // the editor keeps Escape for itself

	// Gamepad. Fixed for now.
	{
		FEnhancedActionKeyMapping& Mapping = Context->MapKey(Move, EKeys::Gamepad_Left2D);
		Mapping.Modifiers.Add(NewObject<UInputModifierDeadZone>(Context));
	}
	{
		FEnhancedActionKeyMapping& Mapping = Context->MapKey(Look, EKeys::Gamepad_Right2D);
		Mapping.Modifiers.Add(NewObject<UInputModifierDeadZone>(Context));
		UInputModifierScalar* Scale = NewObject<UInputModifierScalar>(Context);
		Scale->Scalar = FVector(140, 100, 1); // a second, since a stick is held rather than moved
		Mapping.Modifiers.Add(Scale);
		Mapping.Modifiers.Add(NewObject<UInputModifierScaleByDeltaTime>(Context));
	}
	Context->MapKey(Jump, EKeys::Gamepad_FaceButton_Bottom);
	Context->MapKey(Grab, EKeys::Gamepad_RightTrigger);
	Context->MapKey(Throw, EKeys::Gamepad_LeftTrigger);
	Context->MapKey(Poke, EKeys::Gamepad_FaceButton_Left);
	Context->MapKey(Shake, EKeys::Gamepad_FaceButton_Top);
	Context->MapKey(Turn, EKeys::Gamepad_LeftShoulder);
	Context->MapKey(Wave, EKeys::Gamepad_DPad_Up);
	Context->MapKey(View, EKeys::Gamepad_RightThumbstick);
	Context->MapKey(Pause, EKeys::Gamepad_Special_Right);
}
