#ifdef GAF_WORLD_MEADOW
#include "res://materials/meadow_paint.gdshaderinc"
uniform sampler2D meadow_page : filter_nearest_mipmap, repeat_enable;
uniform float meadow_print : hint_range(0.,1.) = 0.;

// shade_world_surface has already mixed in paths and root beds. Keep
// those colours intact. Both turf and grass use the planted position.
vec3 painted_turf(vec3 base, vec2 xz, float lod) {
    float green=smoothstep(1.06,1.35,base.g/max(.001,max(base.r,base.b)));
    vec3 stamp=turf_ink(meadow_page,xz,lod).rgb;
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

#include "res://materials/trail_pigment.gdshaderinc"

vec3 meadow_surface(vec3 base, vec3 world, vec3 face, float step_height) {
    float top=face.y;
    if (meadow_print<=0. || (ground_grade!=1 && ground_grade!=2)) return base;
    vec2 span=fwidth(world.xz)*16.;
    if (top<.998) {
        if (ground_grade!=1 || abs(top)>.1 || !path_blending || step_height>=.038) return base;
        // Read the higher cell, even when its top is below world zero.
        vec2 rim=world.xz-face.xz*.012;
        vec2 index=floor(rim)-path_map_origin;
        if (any(lessThan(index,vec2(0.))) || any(greaterThanEqual(index,path_map_size))) return base;
        vec4 survey=textureLod(path_surface_map,(index+.5)/path_map_size,0.);
        float down=survey.g-world.y;
        if (survey.b!=1. || down<0. || down>=.645) return base;
        vec3 turf=grade_surface_kind(textureLod(path_grass_atlas,rim,0.).rgb,1,texture_contrast);
        // A longer tuft under the greener edge texels. Retain the soil
        // under the lip, even on a one-block step.
        float tuft=clamp((turf.g-.235)*2.1,-.105,.105);
        float wrap=meadow_step_wrap(step_height,down-tuft);
        return mix(base,turf,wrap*meadow_print*.83);
    }
    float lod=log2(max(1.,max(span.x,span.y)));
#ifndef GAF_WORLD_TRAIL
    if (ground_grade!=1) return base;
    return painted_turf(base,world.xz,lod);
#else
    if (ground_grade==1 && base.g>=base.r) return painted_turf(base,world.xz,lod);

    // The blended edge can cross onto the grass mesh. Require a surveyed
    // dirt top or its same-height neighbour, never a buried or cut face.
    if (!path_blending || base.g>=base.r) return base;
    vec2 cell=floor(world.xz)-path_map_origin;
    if (any(lessThan(cell,vec2(0.))) || any(greaterThanEqual(cell,path_map_size))) return base;
    vec4 field=textureLod(path_surface_map,(cell+.5)/path_map_size,0.);
    bool shoulder=ground_grade==1 && field.b==1. && (int(round(field.r)) & 255)!=0;
    if (abs(field.g-world.y)>.02 || !(shoulder || (ground_grade==2 && field.b==2.))) return base;
    vec4 stamp=turf_ink(meadow_page,world.xz,lod);
    vec2 phase=vec2(dot(world.xz,vec2(.118,.071)),dot(world.xz,vec2(-.097,.162)));
    vec2 zone=abs(fract(phase)-.5)-.25;
    vec3 pigment=sqrt(max(base,vec3(0.)));
    vec3 paint=trail_paint(pigment,stamp,zone.x,zone.y,0.);
    return mix(base,paint*paint,meadow_print);
#endif
}
#endif
