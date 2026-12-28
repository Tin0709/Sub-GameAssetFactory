#include "res://materials/world_map_clouds.gdshaderinc"
uniform vec4 field_sun=vec4(0.);

// Approximate the sun share on the diffuse base as on the soil. Do not
// multiply sky return, mist, or night-time lanterns by the cloud mask.
float harvest_light(vec3 world_pos,vec3 axis_world){
    float sun=field_sun.w*smoothstep(-.07,.53,dot(axis_world,field_sun.xyz));
    return mix(1.,world_cloud_shade(world_pos),sun);
}
