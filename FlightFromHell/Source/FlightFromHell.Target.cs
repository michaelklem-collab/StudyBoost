using UnrealBuildTool;

public class FlightFromHellTarget : TargetRules
{
	public FlightFromHellTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("FlightFromHell");
	}
}
