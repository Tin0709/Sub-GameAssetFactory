// Both the walk and the road inherit their base pigment from the builder.
// Group chips into stepped colour blocks in world metres, including ramps.
uniform float street_day = 0.;
uniform float paving_clouds : hint_range(0.,1.) = 0.;
varying float street_sun;
#include "res://materials/paving_paint.gdshaderinc"
#include "res://materials/asphalt_paint.gdshaderinc"

vec3 print_paving(vec3 base, vec2 xz, vec2 local_uv, vec2 size_m, float tag) {
    // Same opaque IDs as street_kit.patch and county.bridge.
    int id=int(round(tag*255.));
    bool deck=id==254;
    bool asphalt=deck || id==231;
    if(!asphalt && id!=232 && id!=235)return base;
    vec2 edges=(.5-abs(local_uv))*size_m;
    float span=length(fwidth(xz));
    vec4 ink=texture(ground_motifs,xz*.125);
    vec3 original=deck?base:paving_coat(base,ink,span,min(edges.x,edges.y),id==235);
    if(!asphalt || asphalt_print<=0.)return original;
    // Convert the relative pigment to linear light. Keep the light and
    // contact already in the base, leaving markings on their own meshes.
    vec3 pigment=asphalt_pigment(xz,ink);
    float amount=asphalt_print*painted_ground*(1.-smoothstep(.083,.28,span));
    return mix(original,base*pigment*pigment,amount);
}

// street_massing uses matte Lambert diffuse, roughness 1, no specular.
// Only direct sun passes through the cloud field. Keep sky, shop spill,
// street lamps and the player's local light independent.
void light(){
	float direct=max(dot(NORMAL,LIGHT),0.);
	if(LIGHT_IS_DIRECTIONAL) direct*=street_sun;
	DIFFUSE_LIGHT+=LIGHT_COLOR*(direct*ATTENUATION/PI);
}
