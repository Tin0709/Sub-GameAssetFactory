shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://materials/world_map_clouds.gdshaderinc"
#ifdef GAF_NIGHT_RETURN
#include "res://materials/world_map_actor_night.gdshaderinc"
#else
#include "res://materials/world_map_actor_sky.gdshaderinc"
#include "res://materials/world_map_local_diffuse.gdshaderinc"
#endif
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float native_roughness = 1.0;
uniform float native_metallic = 0.0;
uniform float native_specular = 0.5;
#ifdef GAF_WORLD_DIRECT_CLOUD
#define GAF_WORLD_BURLEY
#include "res://materials/world_map_direct_cloud.gdshaderinc"
#endif
varying vec3 actor_world;
void vertex() {
	actor_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	ALBEDO = texture(atlas, UV).rgb * albedo_tint.rgb;
	ROUGHNESS = native_roughness;
	METALLIC = native_metallic;
	SPECULAR = native_specular;
#ifdef GAF_NIGHT_RETURN
	EMISSION = gaf_actor_night_return(ALBEDO, METALLIC, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
#else
	AO = actor_sky_visibility(actor_world, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
	AO_LIGHT_AFFECT = 0.0;
	EMISSION += gaf_local_environment_delta(ALBEDO, METALLIC, actor_world, mat3(INV_VIEW_MATRIX) * NORMAL) * AO;
#endif
#ifdef GAF_WORLD_DIRECT_CLOUD
	cloud_transmission = world_cloud_shade(actor_world);
#endif
}
