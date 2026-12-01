shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D particle_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 dust_tint : source_color;
uniform vec3 effect_origin;
uniform bool debris_arc = false;
uniform vec3 arc_midpoint;
uniform int cover_count = 0;
uniform int cover_cylinder_mask = 0;
uniform vec4 cover_axes[6];

varying vec3 world_point;

void vertex() {
	// Match Sprite3D's billboard transform to keep nearest-filtered texels aligned.
	mat4 billboard = mat4(MAIN_CAM_INV_VIEW_MATRIX[0], MAIN_CAM_INV_VIEW_MATRIX[1],
		MAIN_CAM_INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz));
	mat4 scale_matrix = mat4(vec4(scale.x, 0.0, 0.0, 0.0), vec4(0.0, scale.y, 0.0, 0.0),
		vec4(0.0, 0.0, scale.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = (VIEW_MATRIX * billboard) * scale_matrix;
	world_point = (billboard * vec4(VERTEX * scale, 1.0)).xyz;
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
		vec4 y = cover_axes[box * 3 + 1];
		vec4 z = cover_axes[box * 3 + 2];
		bool cylinder = (cover_cylinder_mask & (1 << box)) != 0;
		if (lab_unit_solid_occludes(leg_start, world_point, x, y, z, cylinder)
				|| (debris_arc && lab_unit_solid_occludes(effect_origin, arc_midpoint, x, y, z, cylinder))) {
			discard;
		}
	}
	ALBEDO = texel.rgb * dust_tint.rgb;
	ALPHA = opacity;
}
