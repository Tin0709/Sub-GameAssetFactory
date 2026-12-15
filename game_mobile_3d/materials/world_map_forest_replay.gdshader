shader_type spatial;
render_mode cull_back;
#include "res://materials/world_map_mist.gdshaderinc"

uniform sampler2D base_atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D packed_atlas : filter_nearest, repeat_disable;
uniform float radiant_strength = 0.0;
uniform bool guard_atlas = false;
varying flat vec4 atlas_bounds;

void vertex() {
	atlas_bounds = guard_atlas ? COLOR : vec4(0.0, 0.0, 1.0, 1.0);
}

void fragment() {
	vec2 uv = clamp(UV, atlas_bounds.xy, atlas_bounds.zw);
	ALBEDO = texture(base_atlas, uv).rgb;
	ROUGHNESS = 1.0;
	// Blue is the recovered emission mask. Color and level are calibrated for Mobile HDR.
	EMISSION = vec3(1.0, 0.293, 0.0) * texture(packed_atlas, uv).b * radiant_strength;
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
}
