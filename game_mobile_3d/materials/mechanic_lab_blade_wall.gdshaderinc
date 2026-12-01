#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

#ifdef SABRE_PACKED_SURFACE
uniform sampler2D blade_texture : source_color, filter_nearest, repeat_disable;
uniform sampler2D metallic_map : filter_nearest, repeat_disable;
uniform sampler2D roughness_map : filter_nearest, repeat_disable;
uniform sampler2D emission_map : source_color, filter_nearest, repeat_disable;
#else
uniform sampler2D blade_texture : source_color, hint_default_white, filter_nearest, repeat_enable;
uniform vec4 surface_tint : source_color = vec4(1.0);
uniform vec4 emission_tint : source_color = vec4(0.0);
uniform float emission_gain = 0.0;
#endif
uniform int blade_blocker_count = 0;
uniform int blade_blocker_cylinders = 0;
uniform vec4 blocker_axes[12];
uniform vec2 actor_xz;
varying vec3 blade_world;

void vertex() {
	blade_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	for (int i = 0; i < blade_blocker_count; i++) {
		if (lab_solid_occludes_melee(actor_xz, blade_world,
				blocker_axes[3 * i], blocker_axes[3 * i + 1], blocker_axes[3 * i + 2],
				(blade_blocker_cylinders & (1 << i)) != 0)) {
			discard;
		}
	}
	ALBEDO = texture(blade_texture, UV).rgb;
	SPECULAR = 0.5;
#ifdef SABRE_PACKED_SURFACE
	METALLIC = texture(metallic_map, UV).b;
	ROUGHNESS = texture(roughness_map, UV).g;
	EMISSION = texture(emission_map, UV).rgb;
#else
	ALBEDO *= surface_tint.rgb;
	EMISSION = emission_tint.rgb * emission_gain;
	ROUGHNESS = 1.0;
#endif
}
