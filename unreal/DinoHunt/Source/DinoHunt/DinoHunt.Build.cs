using UnrealBuildTool;
public class DinoHunt : ModuleRules {
 public DinoHunt(ReadOnlyTargetRules Target) : base(Target) {
  PCHUsage=PCHUsageMode.UseExplicitOrSharedPCHs;
  PublicDependencyModuleNames.AddRange(new[]{"Core","CoreUObject","Engine","InputCore","ProceduralMeshComponent"});
 }
}
