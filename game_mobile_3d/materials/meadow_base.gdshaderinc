#include "res://materials/meadow_paint.gdshaderinc"
uniform sampler2D meadow_pigment : filter_linear_mipmap, repeat_enable;
uniform float meadow_tint : hint_range(0.,1.) = 0.;

#ifdef GAF_MEADOW_SUPPORT
uniform float blade_match : hint_range(0.,1.) = 0.;
// The support code comes from the planted cell before the vegetation
// lottery. The wind can carry a tip over a trail without recolouring it.
vec3 meadow_blade(vec3 blade, vec3 turf, float family, float tone, float h, float daylight){
    bool field=family>=2.;
    if(field){
        // Pasture, old grass and grassy headlands share the harvest palette.
        float warmth=clamp(.38+tone,0.,1.);
        vec3 grass=mix(vec3(.345,.518,.214),vec3(.842,.639,.278),warmth);
        vec3 bed=family<2.5 ? vec3(.426,.546,.248) : vec3(.52,.555,.271);
        if(family>3.5)bed=vec3(.54,.57,.285);
        else bed=mix(bed,vec3(.731,.634,.31),.6*smoothstep(.05,.48,tone));
        turf=mix(bed,grass,.19+.12*tone);
    }
    vec3 pigment=turf*turf;
    const vec3 Y=vec3(.2126,.7152,.0722);
    float base=max(dot(pigment,Y),.001);
    float light=dot(blade,Y);
    float rise=smoothstep(.03,.83,h);
    float fill=clamp(light/base,.42,1.23);
    fill=mix(fill,.61+.48*rise,(field?.67:.32)*daylight);
    float weight=blade_match*(field?1.:.64)*(.99-.22*rise);
    return mix(blade,pigment*fill,weight);
}
#endif

// Share the local turf hue but keep the authored blade's linear luma.
// A softened footprint avoids sharp flecks travelling up swaying blades.
vec3 meadow_base_color(vec3 blade,vec3 moss,vec2 xz,float cool,float warm,
        float climate,float woods,float height_ratio){
    vec3 stamp=turf_ink(meadow_pigment,xz,1.5).rgb;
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
