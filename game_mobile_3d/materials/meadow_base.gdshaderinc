#include "res://materials/meadow_paint.gdshaderinc"
uniform sampler2D meadow_pigment : filter_linear_mipmap, repeat_enable;
uniform float meadow_tint : hint_range(0.,1.) = 0.;

// Share the local turf hue but keep the authored blade's linear luma.
// A softened footprint avoids sharp flecks travelling up swaying blades.
vec3 meadow_base_color(vec3 blade,vec3 moss,vec2 xz,float cool,float warm,
        float climate,float woods,float height_ratio){
    vec3 stamp=textureLod(meadow_pigment,xz*.125,1.5).rgb;
    float dry=clamp(.5+cool+.38*warm+climate,0.,1.);
    float wear=meadow_wear(stamp,smoothstep(-.27,.37,.13+cool-.39*warm));
    vec3 base=meadow_paint(moss,stamp,dry,woods,wear*.52,.86);
    // Warm the reflected green at the foot. The opaque turf and blades
    // show different blue/green ratios under the same light.
    vec3 tone=base*base*vec3(1.045,1.,.60);
    const vec3 luminance=vec3(.2126,.7152,.0722);
    tone*=dot(blade,luminance)/max(dot(tone,luminance),.0001);
    // Preserve some cool tint on deep-green stems near sunset.
    // Transfer excess red into green at equal luminance.
    float spill=max(tone.r-blade.r*1.28,0.);
    tone.rg+=vec2(-1.,.29726)*spill;
    return mix(blade,tone,meadow_tint*(1.-smoothstep(.12,.59,height_ratio)));
}
