uniform float paving_print : hint_range(0.,1.) = 0.;

vec3 paving_coat(vec3 base,vec4 ink,float span,float edge_m,bool sandy) {
    float lip=(1.-smoothstep(.024,.055,edge_m))*(1.-smoothstep(.018,.059,span));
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

// Untrimmed concrete uses the same pigment without inventing a curb.
vec3 paving_pigment(vec3 base, vec2 xz, float edge_m, bool sandy) {
    return paving_coat(base,texture(ground_motifs,xz*.125),length(fwidth(xz)),edge_m,sandy);
}
