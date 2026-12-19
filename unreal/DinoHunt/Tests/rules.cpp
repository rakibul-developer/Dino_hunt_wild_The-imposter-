#include "../Source/DinoHunt/HuntRules.h"
#include <cassert>
int main(){
 FHuntRules R;
 assert(R.Scan()&&!R.Scan());
 assert(R.Bite()&&!R.Bite());
 assert(!R.Tick(.2,300,1)&&!R.Tick(.12,420,1)&&!R.Tick(.6,300,1));
 assert(R.Bite()&&!R.Tick(1,320,-1));
 for(int i=0;i<6;i++)assert(R.Bite()&&R.Tick(1,310,1));
 assert(R.Won()&&!R.Bite());
 R={};
 for(int i=1;i<=8;i++){R.Zoom=i;assert(std::abs(std::tan(.593412)/std::tan(R.Fov()/114.591559)-i)<.001);}
 R.Tick(600,0,0);assert(R.End()&&!R.Won());
}
