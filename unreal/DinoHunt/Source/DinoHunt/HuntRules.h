#pragma once
#include <cmath>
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
