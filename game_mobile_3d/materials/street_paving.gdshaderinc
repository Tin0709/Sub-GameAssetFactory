// Both the walk and the road inherit their base pigment from the builder.
// Group chips into stepped colour blocks in world metres, including ramps.
uniform float street_day = 0.;
uniform float paving_clouds : hint_range(0.,1.) = 0.;
uniform float paving_print : hint_range(0.,1.) = 0.;
varying float street_sun;

vec3 print_paving(vec3 base, vec2 xz, vec2 local_uv, vec2 size_m, bool sandy) {
    float span=length(fwidth(xz));
    vec4 ink=texture(ground_motifs,xz*.125);
    vec2 edges=(.5-abs(local_uv))*size_m;
    float lip=(1.-smoothstep(.024,.055,min(edges.x,edges.y)))*(1.-smoothstep(.018,.059,span));
    float amount=paving_print*painted_ground*(1.-smoothstep(.083,.28,span));
    float mass=ink.r-.502;
    float grit=ink.a-.502;
    vec3 slab=base*(1.+mass*.39+grit*.58+lip*.09);
    slab+=vec3(.013,.011,.008)*step(.66,ink.a);
    if(sandy){
        slab*=1.-.13*ink.g;
        slab=mix(slab,base*vec3(.62,.88,.47),smoothstep(.55,.86,ink.b));
    }
    return mix(base,slab,amount);
}

// street_massing uses matte Lambert diffuse, roughness 1, no specular.
// Only direct sun passes through the cloud field. Keep sky, shop spill,
// street lamps and the player's local light independent.
void light(){
	float direct=max(dot(NORMAL,LIGHT),0.);
	if(LIGHT_IS_DIRECTIONAL) direct*=street_sun;
	DIFFUSE_LIGHT+=LIGHT_COLOR*(direct*ATTENUATION/PI);
}
