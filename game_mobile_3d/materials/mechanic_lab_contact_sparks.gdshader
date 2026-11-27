shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D streak_mask : filter_nearest, repeat_disable;
uniform float opacity_scale = 1.0;
uniform int wall_box_count = 0;
uniform vec4 wall_box_axes[24];

varying flat vec3 emitter_world;
varying vec3 spark_world;

void vertex() {
	spark_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	emitter_world = MODEL_MATRIX[3].xyz - INSTANCE_CUSTOM.xyz;
}

void fragment() {
	vec3 offset = spark_world - emitter_world;
	for (int index = 0; index < wall_box_count; index++) {
		vec4 x = wall_box_axes[3 * index];
		vec4 y = wall_box_axes[3 * index + 1];
		vec4 z = wall_box_axes[3 * index + 2];
		vec3 start = vec3(dot(emitter_world, x.xyz) + x.w, dot(emitter_world, y.xyz) + y.w, dot(emitter_world, z.xyz) + z.w);
		vec3 path = vec3(dot(offset, x.xyz), dot(offset, y.xyz), dot(offset, z.xyz));
		if (lab_box_occludes_segment(start, path, vec3(1.0))) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb * 3.0;
	ALPHA = texture(streak_mask, UV).a * COLOR.a * opacity_scale;
}
