// CP16 opaque surfaces. Work in world metres so the street slab and
// the metre grid agree. Respect the underlying line paint and shadows.
uniform int cp16_paving=0;
vec3 cp16_road(vec3 base,vec2 at,float span,float line,bool kerb,float margin){
    float detail=1.-smoothstep(.055,.20,span);
    if(detail<.01 || line>.985)return base;
    vec2 tile=(floor(at*16.)+.5)/16.;
    vec4 brush=textureLod(ground_motifs,tile*.125,0.);
    vec3 paint=asphalt_pigment(tile,brush);
    if(cp16_paving!=2)return base*mix(vec3(1.),paint*paint,detail*(1.-line)*(kerb?.39:.91));
    // Keep the noise floor down. A few broad, overlapping groups of
    // worn aggregate do more for readability than per-texel contrast.
    vec2 step4=floor(tile*4.)*.25;
    vec4 age=textureLod(ground_motifs,step4/27.35,0.);
    vec4 chip=textureLod(ground_motifs,vec2(-tile.y,tile.x)*.0877,0.);
    float broad=clamp((age.r-.5)*2.3+(age.a-.5)*1.6,-.8,.8);
    float wear=clamp((brush.r-.5)*2.+(chip.a-.5)*1.8,-1.,1.);
    float stone=broad+.38*wear+.15*(chip.r-.5);
    float flake=smoothstep(.19,.48,stone)-smoothstep(.21,.48,-stone);
    float dust=(1.-smoothstep(.015,.39,margin+.18*wear))*smoothstep(-.61,.18,stone);
    vec3 mixin=mix(vec3(.971,.998,1.054),vec3(1.044,1.013,.964),smoothstep(-.19,.33,broad));
    vec3 pigment=mixin*(1.+.21*flake+.22*broad+.16*wear);
    pigment*=mix(vec3(1.),paint*paint,.48);
    pigment*=mix(vec3(1.),vec3(.88,.80,.69),dust*.69);
    if(kerb)pigment=mix(vec3(1.),pigment,.43);
    return base*mix(vec3(1.),pigment,detail*(1.-line));
}
