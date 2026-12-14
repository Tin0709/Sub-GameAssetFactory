shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_health_fill.gdshaderinc"

uniform int focused_instance = -1;
uniform float focused_height_scale = 1.0;
uniform vec4 crowd_center_weight;
varying flat vec3 bar_data;

void vertex() {
	bool focused = INSTANCE_ID == focused_instance;
	float height_scale = focused ? focused_height_scale : 1.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1] * height_scale, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec3 offset = MODEL_MATRIX[3].xyz - crowd_center_weight.xyz;
	float local_weight = 1.0 - smoothstep(4.0, 25.0, dot(offset, offset));
	// Keep wounded enemies distinguishable while the sparks pass over the crowd.
	float dim = INSTANCE_CUSTOM.r < 0.999 ? 0.37 : 0.66;
	float opacity = focused ? 1.0 : 1.0 - dim * local_weight * crowd_center_weight.w;
	bar_data = vec3(INSTANCE_CUSTOM.rg, opacity);
}

void fragment() {
	ALBEDO = health_bar_colour(UV, bar_data.xy);
	ALPHA = bar_data.z;
}
