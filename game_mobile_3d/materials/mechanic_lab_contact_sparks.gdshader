shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D streak_mask : filter_nearest, repeat_disable;
uniform float opacity_scale = 1.0;
uniform int wall_box_count = 0;
uniform int wall_cylinder_mask = 0;
uniform vec4 wall_box_axes[24];

varying flat vec3 emitter_world;
varying vec3 spark_world;

void vertex() {
	spark_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	emitter_world = MODEL_MATRIX[3].xyz - INSTANCE_CUSTOM.xyz;
}

void fragment() {
	for (int index = 0; index < wall_box_count; index++) {
		vec4 x = wall_box_axes[3 * index];
		vec4 y = wall_box_axes[3 * index + 1];
		vec4 z = wall_box_axes[3 * index + 2];
		if (lab_unit_solid_occludes(emitter_world, spark_world, x, y, z, (wall_cylinder_mask & (1 << index)) != 0)) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb * 3.0;
	ALPHA = texture(streak_mask, UV).a * COLOR.a * opacity_scale;
}
