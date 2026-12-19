shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float x = world.x + world.z;
    float y = world.y;
    float t = TIME;
    float h = y - (.68*sin(world.x*.14+world.z*.04)+.52*cos(world.z*.19)+.18*sin(world.z*.36+world.x*.21));
    float sweep = fract(h*.22-t*.31);
    float wave = sin(y*2.7+t*2.)*.23 + sin(y*7.9-t)*.09;
    float strand = pow(abs(cos(world.x*.47-world.z*.37+wave+t*.35)),42.);
    float ring = 1.-smoothstep(.0,.13,abs(h-.19));
    float spark = pow(max(0.,sin(t*3.1+x*.6)),6.)*strand;
    float light = clamp(.85*strand + .64*smoothstep(.88,1.,sweep) + ring + spark,0.,1.);
    ALBEDO=mix(vec3(.015,.24,.89),vec3(.39,.99,1.),light);
    ALPHA=(.34+.63*light)*(1.-smoothstep(7.,23.,h));
}
