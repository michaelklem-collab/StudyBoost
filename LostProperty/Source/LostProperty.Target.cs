using UnrealBuildTool;

public class LostPropertyTarget : TargetRules
{
	public LostPropertyTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("LostProperty");
	}
}
