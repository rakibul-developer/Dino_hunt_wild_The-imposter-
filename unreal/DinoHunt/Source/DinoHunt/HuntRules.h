#pragma once
#include <cmath>
struct FHuntFrameRate {
 double Elapsed=0, Fps=0;
 int Frames=0;
 void Add(double Dt){
  if(Dt<=0)return;
  Elapsed+=Dt;
  ++Frames;
  if(Elapsed>=.5){
   Fps=Frames/Elapsed;
   Frames=0;
   Elapsed=0;
  }
 }
};
struct FHuntPose {
 double Jaw, Lunge, Swing, Bounce;
 static double Ramp(double X) {
  if(X<=0)return 0;
  if(X>=1)return 1;
  return X*X*(3-2*X);
 }
 static FHuntPose Sample(double Age,double Phase,double Speed) {
  return {Ramp(Age/.19)*(1-Ramp((Age-.226)/.084)),
          Ramp((Age-.09)/.21)*(1-Ramp((Age-.39)/.34)),
          23*std::sin(Phase)*Speed,4*std::abs(std::sin(Phase))*Speed};
 }
};
struct FHuntRules {
 int Hp=174, Zoom=1;
 double Time=0, Ready=0, Contact=-1, Reveal=0, NextScan=0;
 bool Won() const { return Hp<=0; }
 bool End() const { return Won() || Time>=600; }
 bool Scan(){
  if(End() || Time<NextScan)return false;
  Reveal=Time+5; NextScan=Time+12; return true;
 }
 bool Bite(){
  if(End() || Time<Ready)return false;
  Ready=Time+.84; Contact=Time+.31; return true;
 }
 bool Tick(double Dt,double Distance,double Dot){
  if(End())return false;
  Time+=Dt;
  if(End() || Contact<0 || Time<Contact)return false;
  Contact=-1;
  if(Distance>410 || Distance<35 || Dot<.78)return false;
  Hp=Hp>34?Hp-34:0; return true;
 }
 float Fov() const {return float(114.591559*std::atan(std::tan(.593412)/Zoom));}
};
