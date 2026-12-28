// Same metre-scale brush on dry silt and submerged gravel. The caller
// supplies the wetness, depth and ripple fields for the active map.
uniform float shore_print : hint_range(0.,1.) = 0.;

vec3 paint_shingle(vec3 pigment,float wet,float sand,float broad){
    vec3 dry=mix(vec3(.589,.504,.401),vec3(.748,.613,.424),sand);
    vec3 clay=mix(vec3(.354,.352,.368),vec3(.485,.397,.309),sand);
    vec3 ground=mix(dry,clay,wet);
    ground+=pigment.x*vec3(.184,.166,.137)+broad*vec3(.082,.076,.068);
    // Larger two-tone chips, fewer where the sand covers them.
    ground+=pigment.z*mix(vec3(.34,.342,.337),vec3(.218,.19,.151),sand);
    return ground;
}

vec3 paint_shallows(vec2 chips,float shallow,float broad,float ripple,float grazing,float contact){
    vec3 channel=vec3(.095,.313,.386);
    vec3 bar=mix(vec3(.222,.521,.552),vec3(.413,.627,.524),
                 smoothstep(-.39,.43,broad+chips.x*.62));
    bar+=chips.x*vec3(.126,.105,.091)+chips.y*vec3(.282,.269,.205);
    vec3 water=mix(channel,bar,shallow);
    water=mix(water,vec3(.469,.691,.767),.52*smoothstep(.19,.94,grazing+.17*ripple));
    // Under the bank, cool shadow interrupted by small patches of reflected sky.
    water*=1.-contact*vec3(.34,.245,.172);
    float gleam=smoothstep(.026,.30,ripple+chips.x*.68+.46*broad);
    return water+gleam*contact*vec3(.346,.368,.316);
}
