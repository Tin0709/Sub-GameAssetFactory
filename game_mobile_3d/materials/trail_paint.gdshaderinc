// Tangent planes in the track survey can switch abruptly near a junction.
// Evaluate each at the *same* pixel before blending. Mixing the encoded
// angles or signed offsets themselves would invent a rut at a wraparound.
uniform float track_blend : hint_range(0.,1.) = 0.;
uniform float trail_print : hint_range(0.,1.) = 0.;

vec3 track_sample(sampler2D chart, vec4 bounds, vec2 pixel, vec2 local,
                  vec2 offset, vec2 jitter, float weight){
    vec2 address=(pixel+offset-bounds.xy)/bounds.zw;
    if(any(lessThan(address,vec2(0.))) || any(greaterThanEqual(address,vec2(1.))))return vec3(0.);
    vec3 record=round(textureLod(chart,address,0.).rgb*255.);
    if((record.r!=9. && record.r!=10.) || record.g==0.)return vec3(0.);
    float turn=(record.g-1.)*(TAU/254.)-PI;
    float dist=(record.b-128.)/32.+dot(local-offset,vec2(cos(turn),sin(turn)));
    return vec3(abs(dist+jitter),1.)*weight;
}

vec2 track_distances(sampler2D chart, vec4 bounds, vec2 pixel, float axis, vec2 jitter){
    vec2 local=fract(pixel)-.5;
    vec2 across=sign(local);
    vec2 w=smoothstep(vec2(.08),vec2(.92),abs(local));
    vec3 both=vec3(abs(axis+jitter),1.)*((1.-w.x)*(1.-w.y));
    if(w.x>0.)both+=track_sample(chart,bounds,pixel,local,vec2(across.x,0.),jitter,w.x*(1.-w.y));
    if(w.y>0.)both+=track_sample(chart,bounds,pixel,local,vec2(0.,across.y),jitter,w.y*(1.-w.x));
    if(w.x*w.y>0.)both+=track_sample(chart,bounds,pixel,local,across,jitter,w.x*w.y);
    return both.xy/both.z;
}

#include "res://materials/trail_pigment.gdshaderinc"
