shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D wake_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 wake_tint : source_color;
uniform vec3 effect_origin;
uniform int cover_count = 0;
uniform int cover_cylinder_mask = 0;
uniform vec4 cover_axes[6];

varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 color = texture(wake_texture, UV) * wake_tint;
	if (color.a <= 0.0) {
		discard;
	}
	for (int box = 0; box < cover_count; box++) {
		int row = box * 3;
		bool cylinder = (cover_cylinder_mask & (1 << box)) != 0;
		if (lab_unit_solid_occludes(effect_origin, world_point, cover_axes[row],
				cover_axes[row + 1], cover_axes[row + 2], cylinder)) {
			discard;
		}
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
