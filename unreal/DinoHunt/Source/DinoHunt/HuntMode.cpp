#include "HuntMode.h"
#include "InputCoreTypes.h"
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
 TArray<int32> All,Top,Lower;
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
  auto& Group=(Tag==1||Tag==6||Tag==8)?Lower:Top;
  Group.Append(All.GetData()+I,3);
 }
 Body->CreateMeshSection(0,P,Top,Normals,UV,Colors,Tangents,false);
 Jaw->CreateMeshSection(0,Local,Lower,Normals,UV,Colors,Tangents,false);
 Jaw->SetRelativeLocation(Pivot);
 Target->CreateMeshSection(0,P,All,Normals,UV,Colors,Tangents,false);
 if(auto* Mat=LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Generated/Hide.Hide"))){
  Body->SetMaterial(0,Mat); Jaw->SetMaterial(0,Mat); Target->SetMaterial(0,Mat);
 }
}
void AHuntPawn::PlayCue(const TCHAR* Id){
 FString Path=FString::Printf(TEXT("/Game/Generated/%s.%s"),Id,Id);
 if(auto* Clip=LoadObject<USoundWave>(nullptr,*Path))UGameplayStatics::PlaySound2D(this,Clip,.6f);
}
void AHuntPawn::BeginPlay(){
 Super::BeginPlay();
 SetActorLocation(FVector::ZeroVector);
 BuildRex();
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
 SetActorLocation((GetActorLocation()+Move*Dt*620).GetClampedToMaxSize(5400));
 Body->SetRelativeRotation(Facing);
 if(Hit&&Rules.Bite())PlayCue(TEXT("bite"));
 const FVector Gap=Prey-GetActorLocation();
 Range=Gap.Size();
 if(Rules.Tick(Dt,Range,FVector::DotProduct(Facing.Vector(),Gap.GetSafeNormal())))PlayCue(TEXT("snap"));
 const double Age=Rules.Time-Rules.Ready+.84;
 const double Open=Age<.31?FMath::Sin(PI*Age/.31):0.;
 Jaw->SetRelativeRotation(FRotator(-38*Open,0,0));
 Body->SetRelativeLocation(Facing.Vector()*(Age<.55?51*FMath::Square(FMath::Sin(PI*Age/.55)):0.));
 Body->SetVisibility(Rules.Zoom==1,true);
 Lens->SetRelativeRotation(FRotator(Pitch,Heading,0));
 Lens->SetRelativeLocation(Rules.Zoom==1?Facing.RotateVector(FVector(-770,115,365)):FVector(0,0,205));
 Lens->SetFieldOfView(FMath::FInterpTo(Lens->FieldOfView,Rules.Fov(),Dt,15));
}
void AHuntHUD::DrawHUD(){
 Super::DrawHUD();
 auto* P=Cast<AHuntPawn>(GetOwningPawn());
 if(!P||!Canvas)return;
 const auto& R=P->Rules;
 float W=Canvas->SizeX,H=Canvas->SizeY,S=H/540.f;
 DrawText(FString::Printf(TEXT("MIMIC  %d HP    %dx    %ds"),R.Hp,R.Zoom,600-int32(R.Time)),FLinearColor::White,.05f*W,30,nullptr,S);
 DrawText(TEXT("+"),FLinearColor::White,W*.5f,H*.5f,nullptr,S);
 DrawText(TEXT("MOVE"),FLinearColor::White,W*.14f,H*.74f,nullptr,S);
 DrawText(TEXT("ZOOM"),FLinearColor::White,W*.85f,H*.32f,nullptr,S);
 DrawText(TEXT("SCENT"),FLinearColor::White,W*.85f,H*.56f,nullptr,S);
 DrawText(TEXT("BITE"),FLinearColor::Yellow,W*.85f,H*.8f,nullptr,S);
 if(R.Time<R.Reveal)DrawText(FString::Printf(TEXT("%.1f m"),P->Range/100),FLinearColor::Yellow,W*.47f,H*.57f,nullptr,S);
 if(R.End())DrawText(R.Won()?TEXT("WINNER WINNER DINO DINNER!"):TEXT("TIME UP"),FLinearColor::Yellow,.3f*W,.3f*H,nullptr,1.4f*S);
}
