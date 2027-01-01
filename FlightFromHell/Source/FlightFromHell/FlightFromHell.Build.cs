using UnrealBuildTool;

public class FlightFromHell : ModuleRules
{
	public FlightFromHell(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		bUseUnity = false; // the rules core uses file-local helpers, and separate files keep includes honest
		PublicIncludePaths.Add(ModuleDirectory);
		PublicIncludePaths.Add(System.IO.Path.Combine(ModuleDirectory, "Core"));
		PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine", "InputCore", "EnhancedInput", "NetCore" });
		PrivateDependencyModuleNames.AddRange(new[] { "Slate", "SlateCore", "ApplicationCore", "PhysicsCore", "MeshDescription", "StaticMeshDescription", "AudioExtensions", "AudioMixer", "Sockets" });
	}
}
