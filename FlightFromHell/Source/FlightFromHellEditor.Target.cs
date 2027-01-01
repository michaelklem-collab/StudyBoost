using UnrealBuildTool;

public class FlightFromHellEditorTarget : TargetRules
{
	public FlightFromHellEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("FlightFromHell");
	}
}
