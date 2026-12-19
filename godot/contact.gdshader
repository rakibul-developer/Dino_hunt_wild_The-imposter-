shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 vec2 q=UV*2.-1.;
 ALBEDO=vec3(.017,.024,.021);
 ALPHA=.54*(1.-smoothstep(.0,1.,dot(q,q)));
}
