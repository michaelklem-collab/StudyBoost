using UnrealBuildTool;

public class LostPropertyEditorTarget : TargetRules
{
	public LostPropertyEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("LostProperty");
	}
}
