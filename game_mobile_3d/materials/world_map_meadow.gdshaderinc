#ifdef GAF_WORLD_MEADOW
#include "res://materials/meadow_paint.gdshaderinc"
uniform sampler2D meadow_page : filter_nearest_mipmap, repeat_enable;
uniform float meadow_print : hint_range(0.,1.) = 0.;

// shade_world_surface has already mixed in paths and root beds. Keep
// those colours intact. Both turf and grass use the planted position.
vec3 painted_turf(vec3 base, vec2 xz, float lod) {
    float green=smoothstep(1.06,1.35,base.g/max(.001,max(base.r,base.b)));
    vec3 stamp=textureLod(meadow_page,xz*.125,lod).rgb;
    vec3 pigment=sqrt(max(base,vec3(0.)));
    float dry=smoothstep(.54,.96,pigment.r/max(.001,pigment.g));
    // Imported maps have no Creek wash plate. Two oblique, continuous
    // fields vary soil and shoots without another texture or map bake.
    vec2 phase=vec2(dot(xz,vec2(.106,.048)),dot(xz,vec2(-.064,.133)));
    vec2 zone=abs(fract(phase)-.5);
    float exposed=smoothstep(.23,.79,zone.x+zone.y);
    float wear=meadow_wear(stamp,exposed);
    vec3 paint=meadow_paint(pigment,stamp,dry,0.,wear*.69,.48);
    return mix(base,paint*paint,meadow_print*green);
}

vec3 turf_surface(vec3 base, vec2 xz, float top) {
    if (meadow_print<=0. || ground_grade!=1) return base;
    vec2 span=fwidth(xz)*16.;
    if (top<.998) return base;
    float lod=log2(max(1.,max(span.x,span.y)));
    return painted_turf(base,xz,lod);
}
#endif
