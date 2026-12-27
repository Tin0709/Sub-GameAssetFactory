// Original algebraic bridge from Godot's quartic range window to a
// source-verified squared-radius window. No native shader code is embedded.
#ifndef GAF_POINT_KERNEL_HELPER
#define GAF_POINT_KERNEL_HELPER
global uniform vec4 gaf_point_kernel;
global uniform vec3 gaf_point_kernel_camera;
global uniform bool gaf_point_mixed;
global uniform vec4 gaf_path_beam;
global uniform float gaf_lantern_grass_tone;

float gaf_path_beam_weight(vec3 to_source_world, vec3 axis) {
 float angle = clamp((dot(to_source_world, axis) - 0.0164524354) * 1.016727686, 0.0, 1.0);
 return angle * angle;
}
bool gaf_is_player_point(bool directional, float light_blue) {
 return !directional && gaf_point_kernel.w > 0.0 && (!gaf_point_mixed || light_blue > 0.0);
}
// Compress incident light before applying the atlas. A brighter texel on the
// same face keeps its ratio to a darker one, even right next to the lamp.
float gaf_leaf_lamp_gain(vec3 incident, float strength) {
 float energy = max(dot(incident, vec3(.2126, .7152, .0722)), 0.0);
 return inversesqrt(1.0 + 96.0 * strength * energy);
}
// Apply the color difference to diffuse reflection at the original luminance.
vec3 gaf_diffuse_chroma_scale(vec3 albedo, vec3 incident, vec3 factors, float strength) {
 vec3 reflected = albedo * incident;
 vec3 luma = vec3(0.2126, 0.7152, 0.0722);
 float original = dot(reflected, luma);
 float adjusted = dot(reflected * factors, luma);
 return mix(vec3(1.0), factors * (original / max(adjusted, 0.00001)), strength);
}
vec3 gaf_turf_cast_scale(vec3 albedo, vec3 incident, float visibility, float weight) {
	float amount = weight * (1.0 - smoothstep(.23, .63, visibility));
	return gaf_diffuse_chroma_scale(albedo, incident, vec3(.48, 1.0, 2.6), amount);
}

float gaf_point_transfer(bool directional,vec3 light_dir,vec2 screen,float depth,mat4 inverse_projection,mat4 inverse_view,float light_blue){
 if (!directional && light_blue == 0.0 && gaf_path_beam.w > 0.0
   && distance(inverse_view[3].xyz, gaf_point_kernel_camera) <= .005) {
  vec3 to_source_world = mat3(inverse_view) * light_dir;
  return mix(1.0, gaf_path_beam_weight(to_source_world, gaf_path_beam.xyz), gaf_path_beam.w);
 }
 if(!gaf_is_player_point(directional, light_blue))return 1.;
 if(distance(inverse_view[3].xyz,gaf_point_kernel_camera)>.005)return 1.;
 vec4 view=inverse_projection*vec4(screen*2.-1.,depth,1.);
 vec3 world=(inverse_view*vec4(view.xyz/view.w,1.)).xyz;
 vec3 offset=gaf_point_kernel.xyz-world;
 float length2=dot(offset,offset);
 vec3 direction=(inverse_view*vec4(light_dir,0.)).xyz;
 if(length2>.000001&&dot(direction,offset*inversesqrt(length2))<.9999)return 1.;
 float q=length2/(gaf_point_kernel.w*gaf_point_kernel.w);
 float denominator=1.+max(q,0.);
 return 1./(denominator*denominator);
}
#endif
