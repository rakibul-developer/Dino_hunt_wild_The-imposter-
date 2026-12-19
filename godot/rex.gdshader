shader_type spatial;
render_mode cull_disabled;
uniform sampler2D hide_tex:source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 tint:source_color=vec3(1.);
uniform vec4 pose;
uniform vec4 reaction;
uniform float morph;
uniform float kick;
uniform bool joint = false;
uniform bool player_palette = false;
varying vec3 rest;
varying float tag;
void vertex(){
 vec3 p=VERTEX;
 rest=p;
 tag=UV.x;
 if(!joint){
 float a=pose.x;
 float run=pose.y;
 float jaw=pose.z;
 float strike=pose.w;
 float leg=float(abs(tag-2.)<.1||abs(tag-7.)<.1);
 float weight=1.-smoothstep(.0,1.56,p.y);
 float gait=a+step(0.,p.x)*3.141593;
 if(leg>.5){
   float swing=max(cos(gait),0.);
   p.z+=run*weight*sin(gait)*.65;
   p.x+=sign(p.x)*run*weight*.044*swing;
   p.y+=run*weight*swing*max(0.,-p.z)*.16;
   p.z-=.18*run*sin(gait)*smoothstep(.22,.82,p.y)*(1.-smoothstep(.88,1.52,p.y));
   p.y+=run*weight*swing*swing*.30;
   p.z-=.16*run*max(0.,cos(gait))*(1.-weight);
 }else{
   if(abs(tag-1.)<.1||abs(tag-6.)<.1||abs(tag-8.)<.1){
     vec2 q=p.yz-vec2(2.07,-1.89);
     float j=-jaw*.71;
     p.yz=vec2(2.07,-1.89)+mat2(vec2(cos(j),sin(j)),vec2(-sin(j),cos(j)))*q;
   }
   float breath=sin(reaction.x*2.7);
   p.x*=1.+.025*breath*(1.-smoothstep(.22,1.1,abs(rest.z+.5)));
   float neck=smoothstep(.72,2.4,-rest.z);
   p.y+=neck*(.10*run*cos(a*2.-.42)+.18*jaw-reaction.z*strike+.032*sin(reaction.x*2.7));
   p.z-=neck*(strike*.62-jaw*.19);
   p.x+=neck*(.06*run*sin(a)+reaction.y*.17);
   float trail=max(0.,p.z-.74);
   p.x+=trail*trail*(.025*sin(reaction.x*1.55-p.z)+.046*run*sin(a-p.z*.75)+.023*strike);
   p.x-=trail*.09*strike;
   p.y+=trail*.044*cos(reaction.x*1.17-p.z*.7);
   p.y+=trail*.068*sin(a*.5-p.z)*run;
   p.x*=1.+morph*.14;
   p.y+=morph*.11*neck;
 }
 p.x+=.057*run*sin(a)*(1.-leg*weight);
 p.y+=(.046*run*abs(sin(a))+.024*sin(reaction.x*2.7)-reaction.y*.18)*(1.-leg*weight);
 p.y+=.27*smoothstep(.0,1.35,p.y);
 if(leg>.5 && rest.x>0.){
   float angle=kick*1.32*(1.-smoothstep(1.22,1.94,rest.y));
   mat2 rot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
   p.yz=vec2(1.71,0.)+rot*(p.yz-vec2(1.71,0.));
   p.z-=kick*weight*.7;
   NORMAL.yz=rot*NORMAL.yz;
 }
 }
 VERTEX=p;
}
void fragment(){
 vec2 uv=vec2(rest.z,rest.y+abs(rest.x)*.74);
 if(joint)uv=vec2(rest.z,rest.x+rest.y);
 vec3 hide=texture(hide_tex,uv*.33).rgb;
 float crown=smoothstep(.45,.94,1.-abs(rest.x)*1.6)*smoothstep(1.38,1.96,rest.y);
 hide=mix(hide,texture(hide_tex,rest.zx*.33).rgb,crown);
 hide=mix(hide,vec3(dot(hide,vec3(.25,.65,.1))),.39);
 float detail=texture(hide_tex,uv*2.3).r;
 float scales=texture(hide_tex,uv*5.2+vec2(detail*.14)).g;
 float back=smoothstep(1.37,2.,rest.y+.25*sin(rest.z*4.));
 if(player_palette){hide=vec3(dot(hide,vec3(.27,.58,.15)));}
 vec3 base=hide*tint*(1.48+detail*.79)*mix(1.23,.73,back);
 base=mix(base,vec3(.39,.281,.173)*(.7+detail),.57*(1.-smoothstep(.79,1.35,rest.y))*float(tag<.5));
 if(abs(tag-3.)<.2){base=vec3(.53,.205,.037);
  float glint=1.-smoothstep(.004,.016,length(rest.yz-vec2(2.60,-2.27)));
  EMISSION=vec3(.057,.023,.002)+vec3(.86)*glint;}
 if(abs(tag-4.)<.2||abs(tag-7.)<.2)base=vec3(.022,.014,.009);
 if(abs(tag-5.5)<.65)base=vec3(.84,.72,.44);
 if(abs(tag-8.)<.2)base=vec3(.32,.021,.022);
 if(tag>8.5)base*=.49;
 if(tag>9.5)base=mix(base,vec3(.62,.49,.30),smoothstep(2.69,3.54,rest.y));
 ALBEDO=base*mix(.60,1.,smoothstep(.0,1.15,rest.y));
 float ridge=sin(9.*rest.z+1.6*sin(rest.y*4.+rest.z));
 vec3 variation=vec3(dFdx(scales),dFdy(scales),0.);
 if(tag<2.5){
  ALBEDO*=1.-.18*back*smoothstep(.35,.91,ridge);
  float crease = smoothstep(.55,.98,sin(rest.y*34.+rest.z*5.+detail*3.));
  ALBEDO*=(.86+.25*detail+.30*scales)*(1.-.12*crease*smoothstep(1.25,2.1,-rest.z));
  NORMAL=normalize(NORMAL-clamp(variation,vec3(-.14),vec3(.14))*.52);
 }
 ROUGHNESS=.64+detail*.28;
 if(abs(tag-3.)<.2||abs(tag-8.)<.2)ROUGHNESS=.28;
}
