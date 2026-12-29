// Stylized sky return for the outdoor cover only. Energy follows
// the diffuse value, including any contact ink. No flat black lift.
uniform vec3 night_return=vec3(0.);
vec3 sky_return(vec3 soil){
    float light=dot(soil,vec3(.24,.61,.15));
    return night_return*min(light,.163);
}

// Soil faces and loose slabs see the same secondary light on the
// sheltered side. Keep the texture, fissures and foot shading intact.
// Shadow-derived shading loses direction as the key light goes dark.
uniform float ground_direction_weight=1.;
vec3 bank_return(vec3 pigment,vec3 normal,vec3 sun,float scale){
    return pigment*vec3(.87,1.02,1.16)*(scale*(1.-smoothstep(.02,.45,dot(normal,sun))*.8*ground_direction_weight));
}
