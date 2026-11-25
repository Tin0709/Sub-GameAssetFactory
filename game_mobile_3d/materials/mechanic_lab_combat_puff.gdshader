shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D particle_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 dust_tint : source_color;
uniform vec3 effect_origin;
uniform bool debris_arc = false;
uniform vec3 arc_midpoint;
uniform int cover_count = 0;
uniform vec4 cover_axes[6];

varying vec3 world_point;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 offset = INV_VIEW_MATRIX[0].xyz * VERTEX.x * length(MODEL_MATRIX[0].xyz)
		+ INV_VIEW_MATRIX[1].xyz * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	world_point = centre + offset;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_point, 1.0);
}

void fragment() {
	vec4 texel = texture(particle_texture, UV);
	float opacity = texel.a * COLOR.a;
	if (opacity <= 0.0) {
		discard;
	}
	vec3 leg_start = debris_arc ? arc_midpoint : effect_origin;
	for (int box = 0; box < cover_count; box++) {
		vec4 x = cover_axes[box * 3];
		vec4 z = cover_axes[box * 3 + 1];
		vec4 y = cover_axes[box * 3 + 2];
		if (lab_box_occludes_in_world(leg_start, world_point, x, z, y)
				|| (debris_arc && lab_box_occludes_in_world(effect_origin, arc_midpoint, x, z, y))) {
			discard;
		}
	}
	ALBEDO = texel.rgb * dust_tint.rgb;
	ALPHA = opacity;
}
