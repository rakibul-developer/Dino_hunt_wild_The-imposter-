#include "HuntMode.h"
#include "InputCoreTypes.h"
#include "Engine/Engine.h"
#include "Misc/App.h"
#include "Engine/ExponentialHeightFog.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/LightComponent.h"
#include "Camera/CameraComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/Canvas.h"
#include "Engine/DirectionalLight.h"
#include "Engine/StaticMesh.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInterface.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "ProceduralMeshComponent.h"
#include "Sound/SoundWave.h"

AHuntMode::AHuntMode(){
 DefaultPawnClass=AHuntPawn::StaticClass();
 HUDClass=AHuntHUD::StaticClass();
}
AHuntPawn::AHuntPawn(){
 PrimaryActorTick.bCanEverTick=true;
 SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Origin")));
 Body=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("Rex"));
 Body->SetupAttachment(RootComponent);
 Jaw=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("Mandible"));
 Jaw->SetupAttachment(Body);
 LeftLeg=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("LeftLeg"));
 RightLeg=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("RightLeg"));
 LeftLeg->SetupAttachment(Body);
 RightLeg->SetupAttachment(Body);
 Forest=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("Forest"));
 Forest->SetupAttachment(RootComponent);
 Target=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("Mimic"));
 Target->SetupAttachment(RootComponent);
 Lens=CreateDefaultSubobject<UCameraComponent>(TEXT("Lens"));
 Lens->SetupAttachment(RootComponent);
}
void AHuntPawn::BuildRex(){
 TArray<uint8> Raw;
 if(!FFileHelper::LoadFileToArray(Raw,*(FPaths::ProjectContentDir()/TEXT("Field/rex.bin")))||Raw.Num()<8)return;
 int32 N=0,L=0;
 FMemory::Memcpy(&N,Raw.GetData(),4);
 FMemory::Memcpy(&L,Raw.GetData()+4,4);
 if(N<=0||L<=0||L%3||8LL+32LL*N+4LL*L!=Raw.Num())return;
 TArray<float> Data;
 Data.SetNumUninitialized(8*N);
 FMemory::Memcpy(Data.GetData(),Raw.GetData()+8,32*N);
 TArray<int32> All,Top,Lower,Left,Right;
 All.SetNumUninitialized(L);
 FMemory::Memcpy(All.GetData(),Raw.GetData()+8+32*N,4*L);
 TArray<FVector> P,Normals,Local;
 TArray<FVector2D> UV;
 TArray<FColor> Colors;
 TArray<FProcMeshTangent> Tangents;
 const FVector Pivot(189,0,207);
 auto Read=[&Data](int32 I){return FVector(-Data[I+2],Data[I],Data[I+1]);};
 for(int32 I=0;I<N;++I){
  const FVector V=Read(I*3);
  P.Add(V*100); Local.Add(P.Last()-Pivot);
  Normals.Add(Read(3*N+3*I));
  UV.Add(FVector2D(-V.X*.33,(V.Z+.74*FMath::Abs(V.Y))*.33));
  const int32 Tag=int32(Data[6*N+2*I]);
  Colors.Add(Tag==5||Tag==6?FColor(255,235,180):Tag==3?FColor(255,146,24):Tag==4||Tag==7?FColor(10,9,7):Tag==8?FColor(108,20,19):FColor(192,180,158));
 }
 for(int32 I=0;I<L;I+=3){
  for(int32 J=0;J<3;J++)if(!P.IsValidIndex(All[I+J]))return;
  int32 Tag=int32(Data[6*N+2*All[I]]);
  auto& Group=(Tag==2||Tag==7)?(P[All[I]].Y<0?Left:Right):
              (Tag==1||Tag==6||Tag==8)?Lower:Top;
  Group.Append(All.GetData()+I,3);
 }
 Body->CreateMeshSection(0,P,Top,Normals,UV,Colors,Tangents,false);
 Jaw->CreateMeshSection(0,Local,Lower,Normals,UV,Colors,Tangents,false);
 Jaw->SetRelativeLocation(Pivot);
 const FVector Hip(0,0,155);
 for(int32 I=0;I<N;++I)Local[I]=P[I]-Hip;
 LeftLeg->CreateMeshSection(0,Local,Left,Normals,UV,Colors,Tangents,false);
 RightLeg->CreateMeshSection(0,Local,Right,Normals,UV,Colors,Tangents,false);
 LeftLeg->SetRelativeLocation(Hip);
 RightLeg->SetRelativeLocation(Hip);
 Target->CreateMeshSection(0,P,All,Normals,UV,Colors,Tangents,false);
 if(auto* Mat=LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Generated/Hide.Hide"))){
  LeftLeg->SetMaterial(0,Mat); RightLeg->SetMaterial(0,Mat); Body->SetMaterial(0,Mat); Jaw->SetMaterial(0,Mat); Target->SetMaterial(0,Mat);
 }
}
void AHuntPawn::PlayCue(const TCHAR* Id){
 FString Path=FString::Printf(TEXT("/Game/Generated/%s.%s"),Id,Id);
 if(auto* Clip=LoadObject<USoundWave>(nullptr,*Path))UGameplayStatics::PlaySound2D(this,Clip,.6f);
}
void AHuntPawn::BuildForest(){
 Forest->SetAbsolute(true,true,true);
 Forest->SetWorldTransform(FTransform::Identity);
 Forest->SetCastShadow(false);
 FRandomStream Rng(59381);
 for(int32 Layer=0;Layer<2;++Layer){
  auto* Mat=LoadObject<UMaterialInterface>(nullptr,Layer?
    TEXT("/Game/Generated/Ferns.Ferns"):TEXT("/Game/Generated/Trees.Trees"));
  if(!Mat)continue;
  TArray<FVector> P,Normals;
  TArray<FVector2D> UV;
  TArray<int32> Indices;
  TArray<FColor> Colors;
  TArray<FProcMeshTangent> Tangents;
  for(int32 I=0;I<(Layer?440:125);++I){
   const FVector Base(Rng.FRandRange(-5800,5800),Rng.FRandRange(-5800,5800),-5);
   if(Base.X>-1100 && Base.X<2500 && FMath::Abs(Base.Y)<940)continue;
   const float H=Rng.FRandRange(.65f,1.2f)*(Layer?108:1220);
   const float Angle=Rng.FRandRange(0,180);
   for(int32 K=0;K<2;++K){
    const FVector Side=FRotator(0,Angle+90*K,0).Vector()*H*(Layer?.82:.48);
    const int32 First=P.Num();
    for(int32 J=0;J<4;++J){
     P.Add(Base+(J%2?Side:-Side)+FVector::UpVector*(J<2?H:0));
     UV.Add(FVector2D(J%2,J/2));
     Normals.Add(FVector::UpVector);
    }
    for(int32 J : {0,2,1,1,2,3})Indices.Add(First+J);
   }
  }
  Forest->CreateMeshSection(Layer,P,Indices,Normals,UV,Colors,Tangents,false);
  Forest->SetMaterial(Layer,Mat);
 }
 if(auto* Fog=GetWorld()->SpawnActor<AExponentialHeightFog>()){
  Fog->GetComponent()->SetMobility(EComponentMobility::Movable);
  Fog->GetComponent()->SetFogDensity(.034f);
  Fog->GetComponent()->SetStartDistance(850.f);
 }
}
void AHuntPawn::BeginPlay(){
 Super::BeginPlay();
 SetActorLocation(FVector::ZeroVector);
#if PLATFORM_ANDROID
 if(GEngine)GEngine->SetMaxFPS(30.f);
#endif
 BuildRex();
 BuildForest();
 Target->SetAbsolute(true,true,true);
 Target->SetWorldScale3D(FVector(.76));
 auto* Ground=GetWorld()->SpawnActor<AStaticMeshActor>();
 if(Ground){
  auto* M=Ground->GetStaticMeshComponent();
  M->SetMobility(EComponentMobility::Movable);
  M->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube")));
  M->SetWorldLocation(FVector(0,0,-50));
  M->SetWorldScale3D(FVector(120,120,1));
  if(auto* Mat=LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Generated/Earth.Earth")))M->SetMaterial(0,Mat);
 }
 if(auto* Sun=GetWorld()->SpawnActor<ADirectionalLight>()){
  Sun->GetLightComponent()->SetMobility(EComponentMobility::Movable);
  Sun->GetLightComponent()->SetLightColor(FLinearColor(1.f,.88f,.72f));
  if(auto* Light=Cast<UDirectionalLightComponent>(Sun->GetLightComponent())){
   Light->SetCastShadows(true);
   Light->SetDynamicShadowDistanceMovableLight(1800.f);
   Light->SetDynamicShadowCascades(1);
  }
  Sun->SetActorRotation(FRotator(-47,30,0));
 }
 PlayCue(TEXT("roar"));
}
void AHuntPawn::Tick(float Dt){
 Super::Tick(Dt);
 auto* PC=Cast<APlayerController>(GetController());
 if(!PC)return;
 int32 W,H; PC->GetViewportSize(W,H);
 if(W<1||H<1)return;
 float Side=0,Forward=0,DX=0,DY=0;
 bool Hit=PC->IsInputKeyDown(EKeys::SpaceBar),Scan=PC->WasInputKeyJustPressed(EKeys::E);
 bool Zoom=PC->WasInputKeyJustPressed(EKeys::Z);
 Forward=float(PC->IsInputKeyDown(EKeys::W))-float(PC->IsInputKeyDown(EKeys::S));
 Side=float(PC->IsInputKeyDown(EKeys::D))-float(PC->IsInputKeyDown(EKeys::A));
 PC->GetInputMouseDelta(DX,DY);
 bool Looking=false;
 for(int32 I=0;I<5;I++){
  float X,Y;bool Down=false;
  PC->GetInputTouchState(ETouchIndex::Type(I),X,Y,Down);
  if(!Down)continue;
  X/=W;Y/=H;
  if(Rules.End()){UGameplayStatics::OpenLevel(this,TEXT("/Engine/Maps/Entry"));return;}
  if(X<.35f){Forward=(.75f-Y)*6;Side=(X-.17f)*6;}
  else if(X>.8f&&Y>.68f)Hit=true;
  else if(X>.8f&&Y>.45f)Scan=true;
  else if(X>.8f&&Y>.2f){if(!Holding)Zoom=true;Looking=true;LastFinger=FVector(X,Y,I);}
  else{
   if(Holding&&LastFinger.Z==I){DX=(X-LastFinger.X)*W;DY=(LastFinger.Y-Y)*H;}
   Looking=true;LastFinger=FVector(X,Y,I);
  }
 }
 Holding=Looking;
 if(Rules.End()){
  if(PC->WasInputKeyJustPressed(EKeys::Enter))UGameplayStatics::OpenLevel(this,TEXT("/Engine/Maps/Entry"));
  return;
 }
 if(Zoom){Rules.Zoom=Rules.Zoom%8+1;Pitch=Rules.Zoom==1?-12.f:-3.f;}
 if(PC->WasInputKeyJustPressed(EKeys::R)){Rules.Zoom=1;Pitch=-12;}
 Heading+=DX*.14f/Rules.Zoom;Pitch=FMath::Clamp(Pitch+DY*.12f/Rules.Zoom,-53.f,18.f);
 const double T=Rules.Time;
 const FVector Prey(1600+540*FMath::Sin(T*.38),670*FMath::Sin(T*.51),0);
 Target->SetWorldLocationAndRotation(Prey,FVector(205*FMath::Cos(T*.38),342*FMath::Cos(T*.51),0).Rotation());
 if(Scan&&Rules.Scan()){Heading=(Prey-GetActorLocation()).Rotation().Yaw;PlayCue(TEXT("pulse"));}
 const FRotator Facing(0,Heading,0);
 const FVector Move=Facing.RotateVector(FVector(Forward,Side,0).GetClampedToMaxSize(1));
 const FVector Before=GetActorLocation();
 VelocitySmoothed=FMath::VInterpTo(VelocitySmoothed,Move*620.,Dt,8.f);
 SetActorLocation((Before+VelocitySmoothed*Dt).GetClampedToMaxSize(5400));
 const double Speed=Dt>0?FMath::Min(1.,(GetActorLocation()-Before).Size()/(620.*Dt)):0.;
 if(Hit&&Rules.Bite())PlayCue(TEXT("bite"));
 const FVector Gap=Prey-GetActorLocation();
 Range=Gap.Size();
 Impact=FMath::Max(0.,Impact-Dt);
 if(Rules.Tick(Dt,Range,FVector::DotProduct(Facing.Vector(),Gap.GetSafeNormal()))){
  PlayCue(TEXT("snap"));
  Impact=.28;
 }
 const double Age=Rules.Time-Rules.Ready+.84;
 Motion+=(Speed-Motion)*(1.-FMath::Exp(-11.*Dt));
 Phase+=Speed*Dt*10.;
 const auto Pose=FHuntPose::Sample(Age,Phase,Motion);
 // Lower the snout on contact and shift weight over the supporting foot.
 Body->SetRelativeRotation(FRotator(-6*Pose.Lunge,Heading,2.4*Motion*FMath::Cos(Phase)));
 Jaw->SetRelativeRotation(FRotator(-38*Pose.Jaw,0,0));
 LeftLeg->SetRelativeRotation(FRotator(Pose.Swing,0,0));
 RightLeg->SetRelativeRotation(FRotator(-Pose.Swing,0,0));
 Body->SetRelativeLocation(Facing.Vector()*(48*Pose.Lunge)+FVector(0,0,Pose.Bounce+1.6*FMath::Sin(T*2.7)));
 const double Kick=Impact*Impact*125*FMath::Sin(Impact*34);
 if(Body->IsVisible()!=(Rules.Zoom==1))Body->SetVisibility(Rules.Zoom==1,true);
 Lens->SetRelativeRotation(FRotator(Pitch,Heading,0));
 Lens->SetRelativeLocation(Rules.Zoom==1?Facing.RotateVector(FVector(-770-Kick,115,365+Kick+Pose.Bounce*.5)):FVector(0,0,205));
 Lens->SetFieldOfView(FMath::FInterpTo(Lens->FieldOfView,Rules.Fov(),Dt,15));
}
void AHuntHUD::DrawHUD(){
 Super::DrawHUD();
 FrameRate.Add(FApp::GetDeltaTime());
 auto* P=Cast<AHuntPawn>(GetOwningPawn());
 if(!P||!Canvas)return;
 const auto& R=P->Rules;
 float W=Canvas->SizeX,H=Canvas->SizeY,S=H/540.f;
 DrawText(FString::Printf(TEXT("MIMIC  %d HP    %dx    %ds"),R.Hp,R.Zoom,600-int32(R.Time)),FLinearColor::White,.05f*W,30,nullptr,S);
 DrawText(FString::Printf(TEXT("%.1f FPS"),FrameRate.Fps),FLinearColor::Yellow,.82f*W,30,nullptr,S);
 DrawText(TEXT("+"),FLinearColor::White,W*.5f,H*.5f,nullptr,S);
 DrawText(TEXT("MOVE"),FLinearColor::White,W*.14f,H*.74f,nullptr,S);
 DrawText(TEXT("ZOOM"),FLinearColor::White,W*.85f,H*.32f,nullptr,S);
 DrawText(TEXT("SCENT"),FLinearColor::White,W*.85f,H*.56f,nullptr,S);
 DrawText(TEXT("BITE"),FLinearColor::Yellow,W*.85f,H*.8f,nullptr,S);
 if(R.Time<R.Reveal)DrawText(FString::Printf(TEXT("%.1f m"),P->Range/100),FLinearColor::Yellow,W*.47f,H*.57f,nullptr,S);
 if(R.End())DrawText(R.Won()?TEXT("WINNER WINNER DINO DINNER!"):TEXT("TIME UP"),FLinearColor::Yellow,.3f*W,.3f*H,nullptr,1.4f*S);
}
