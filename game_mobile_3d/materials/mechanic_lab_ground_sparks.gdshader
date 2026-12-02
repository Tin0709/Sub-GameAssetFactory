shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform float opacity_scale = 1.0;
uniform int cover_count = 0;
uniform int cover_cylinder_mask = 0;
uniform vec4 cover_axes[6];
uniform int blade_cover_count = 0;
uniform int blade_cover_cylinder_mask = 0;
uniform vec4 blade_cover_axes[6];

varying flat vec3 emitter_world;
varying flat float blade_spark;
varying vec3 spark_world;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	// Match the legacy billboard size. Its fade is carried in vertex alpha.
	vec3 offset = INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y;
	spark_world = centre + offset;
	emitter_world = centre - INSTANCE_CUSTOM.xyz;
	blade_spark = INSTANCE_CUSTOM.w;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(spark_world, 1.0);
}

void fragment() {
	float opacity = COLOR.a * opacity_scale;
	if (opacity <= 0.0) {
		discard;
	}
	bool blade = blade_spark > 0.5;
	int count = blade ? blade_cover_count : cover_count;
	int cylinder_mask = blade ? blade_cover_cylinder_mask : cover_cylinder_mask;
	for (int i = 0; i < count; i++) {
		int row = 3 * i;
		vec4 x = blade ? blade_cover_axes[row] : cover_axes[row];
		vec4 y = blade ? blade_cover_axes[row + 1] : cover_axes[row + 1];
		vec4 z = blade ? blade_cover_axes[row + 2] : cover_axes[row + 2];
		if (lab_unit_solid_occludes(emitter_world, spark_world, x, y, z, (cylinder_mask & (1 << i)) != 0)) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb;
	ALPHA = opacity;
}
