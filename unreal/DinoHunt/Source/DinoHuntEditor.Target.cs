using UnrealBuildTool;
public class DinoHuntEditorTarget : TargetRules {
 public DinoHuntEditorTarget(TargetInfo Target) : base(Target) {
  Type=TargetType.Editor;
  DefaultBuildSettings=BuildSettingsVersion.V5;
  ExtraModuleNames.Add("DinoHunt");
 }
}
