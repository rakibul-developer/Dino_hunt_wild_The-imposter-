#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/Pawn.h"
#include "GameFramework/HUD.h"
#include "HuntRules.h"
#include "HuntMode.generated.h"

class UCameraComponent;
class UProceduralMeshComponent;
UCLASS()
class DINOHUNT_API AHuntMode : public AGameModeBase {
 GENERATED_BODY()
public:
 AHuntMode();
};
UCLASS()
class DINOHUNT_API AHuntHUD : public AHUD {
 GENERATED_BODY()
public:
 FHuntFrameRate FrameRate;
 virtual void DrawHUD() override;
};
UCLASS()
class DINOHUNT_API AHuntPawn : public APawn {
 GENERATED_BODY()
public:
 AHuntPawn();
 virtual void BeginPlay() override;
 virtual void Tick(float Dt) override;
 FHuntRules Rules;
 double Range=0;
private:
 UPROPERTY() TObjectPtr<UCameraComponent> Lens;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> Body;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> Jaw;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> Target;
 FVector LastFinger=FVector::ZeroVector;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> LeftLeg;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> RightLeg;
 UPROPERTY() TObjectPtr<UProceduralMeshComponent> Forest;
 FVector VelocitySmoothed=FVector::ZeroVector;
 double Phase=0, Motion=0, Impact=0;
 void BuildForest();
 float Heading=0, Pitch=-12;
 bool Holding=false;
 void BuildRex();
 void PlayCue(const TCHAR* Id);
};
