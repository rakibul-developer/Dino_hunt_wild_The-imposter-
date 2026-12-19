shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf : source_color,filter_linear_mipmap,repeat_enable;
uniform float clearance=8.0;
uniform bool bark=false;
uniform float gust=1.;
varying float canopy_tone;
void vertex(){
 vec3 anchor=MODEL_MATRIX[3].xyz;
 canopy_tone=.91+.12*sin(dot(anchor.xz,vec2(.77,1.37)));
 if(!bark){
  vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  VERTEX.x+=gust*(1.-UV.y)*(.053*sin(TIME*1.7+world.z*.7)+.031*sin(TIME*2.4+world.x));
 }
}
void fragment(){
 vec4 tex=texture(leaf,UV);
 float depth=-VERTEX.z;
 float limit=clearance-smoothstep(0.65,2.4,length(VERTEX.xy))*1.65;
 if(depth<limit || tex.a<0.44){ discard; }
 ALBEDO=tex.rgb*(bark?vec3(.39,.30,.23):vec3(.60,.68,.57));
 if(!bark){
 ALBEDO*=canopy_tone*mix(1.13,.54,UV.y);
 NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 BACKLIGHT=vec3(.09,.1,.07);
 }
 ROUGHNESS=.95;
}
