// Stylized sky return for the outdoor cover only. Energy follows
// the diffuse value, including any contact ink. No flat black lift.
uniform vec3 night_return=vec3(0.);
vec3 sky_return(vec3 soil){
    float light=dot(soil,vec3(.24,.61,.15));
    return night_return*min(light,.163);
}
