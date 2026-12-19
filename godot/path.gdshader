shader_type spatial;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
vec3 a=texture(grass,p*.18).rgb;
vec3 b=texture(soil,p*.22).rgb;
float d=min(abs(p.x+5.0*sin(p.y*.12)),abs(length(p)-32.0+sin(p.x*.31)*2.0));
vec3 earth=mix(b,a,smoothstep(1.7,3.8,d+a.g*3.0))*(.8+.15*sin(p.x*.5)*cos(p.y*.4));
float grain=texture(soil,p*.98).g;
ALBEDO=mix(earth,vec3(dot(earth,vec3(.24,.68,.08))),.22)*(.93+grain*.29);
ROUGHNESS=.96;
}
