using UnrealBuildTool;
public class DinoHuntTarget : TargetRules {
 public DinoHuntTarget(TargetInfo Target) : base(Target) {
  Type=TargetType.Game;
  DefaultBuildSettings=BuildSettingsVersion.V5;
  ExtraModuleNames.Add("DinoHunt");
 }
}
