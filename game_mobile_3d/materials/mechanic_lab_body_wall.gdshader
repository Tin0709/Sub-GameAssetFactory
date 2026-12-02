shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://materials/mechanic_lab_body_wall.gdshaderinc"

uniform sampler2D albedo_map : source_color, hint_default_white, filter_nearest, repeat_disable;
uniform sampler2D metallic_map : hint_default_white, filter_nearest, repeat_disable;
uniform sampler2D roughness_map : hint_default_white, filter_nearest, repeat_disable;
uniform sampler2D emission_map : source_color, hint_default_black, filter_nearest, repeat_disable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform vec3 source_pbr = vec3(0.0, 1.0, 0.5);
uniform vec4 metal_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 rough_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float cutout = 0.5;
uniform vec4 emission_tint : source_color = vec4(1.0);
uniform float emission_gain = 0.0;
uniform bool emission_add = false;

varying vec3 actor_world;

void vertex() {
	actor_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	lab_clip_body_cover(actor_world);
	vec4 base = texture(albedo_map, UV) * albedo_tint;
	ALBEDO = base.rgb;
	ALPHA = base.a;
	ALPHA_SCISSOR_THRESHOLD = cutout;
	METALLIC = dot(texture(metallic_map, UV), metal_channel) * source_pbr.x;
	ROUGHNESS = dot(texture(roughness_map, UV), rough_channel) * source_pbr.y;
	SPECULAR = source_pbr.z;
	if (emission_gain > 0.0) {
		vec3 glow = texture(emission_map, UV).rgb;
		EMISSION = (emission_add ? emission_tint.rgb + glow : emission_tint.rgb * glow) * emission_gain;
	}
}
