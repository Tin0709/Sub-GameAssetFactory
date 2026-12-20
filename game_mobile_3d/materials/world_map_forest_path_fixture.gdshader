shader_type spatial;
render_mode cull_back;
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif

uniform sampler2D fixture_atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D lamp_atlas : filter_nearest, repeat_disable;
uniform float lamp_emission = 0.0;
uniform float phase_coverage = 0.0;
uniform float shell_opening = 0.0;
uniform bool guard_atlas = false;
varying flat vec4 atlas_bounds;
varying vec3 world_position;

void vertex() {
	atlas_bounds = guard_atlas ? COLOR : vec4(0.0, 0.0, 1.0, 1.0);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Hide only the attached mesh. Keep the original caster and emitter.
	if (!IN_SHADOW_PASS && shell_opening > 0.0) {
		float rank = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
		if (rank < shell_opening) discard;
	}
	if (phase_coverage < 1.0) {
		vec3 cell = floor(world_position * 40.0);
		float threshold = fract(sin(dot(cell, vec3(19.19, 41.13, 93.71))) * 4375.13);
		if (threshold >= phase_coverage) discard;
	}
	vec2 uv = clamp(UV, atlas_bounds.xy, atlas_bounds.zw);
	ALBEDO = texture(fixture_atlas, uv).rgb;
	if (lamp_emission > 0.0) {
		EMISSION = vec3(1.0, 0.42, 0.105) * lamp_emission * texture(lamp_atlas, uv).b;
	}
	ROUGHNESS = 1.0;
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
