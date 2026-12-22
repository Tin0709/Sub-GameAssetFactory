shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_health_fill.gdshaderinc"

uniform int focused_instance = -1;
uniform float focused_height_scale = 1.0;
uniform vec4 crowd_center_weight;
// Optional, in view space. The arena leaves this disabled.
uniform vec3 protected_player = vec3(0.);
uniform float release_cover = 0.;
varying flat vec3 bar_data;

void vertex() {
	VERTEX *= 1. - INSTANCE_CUSTOM.b;
	bool focused = INSTANCE_ID == focused_instance;
	float height_scale = focused ? focused_height_scale : 1.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1] * height_scale, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec3 offset = MODEL_MATRIX[3].xyz - crowd_center_weight.xyz;
	float local_weight = 1.0 - smoothstep(4.0, 25.0, dot(offset, offset));
	// Keep wounded enemies distinguishable while the sparks pass over the crowd.
	float dim = INSTANCE_CUSTOM.r < 0.999 ? 0.37 : 0.66;
	float opacity = focused ? 1.0 : 1.0 - dim * local_weight * crowd_center_weight.w;
	if (protected_player.z < 0. && (!focused || release_cover > 0.)) {
		// Protect the same vertical strip as the crowd skin shader. Dim
		// the whole bar so partial exposure never reads like lost HP.
		vec3 delta = MODELVIEW_MATRIX[3].xyz - protected_player;
		vec2 gap = max(abs(delta.xy - vec2(0., .025)) - vec2(.43, .5075), vec2(0.));
		float cover = (1. - smoothstep(.3, .58, length(gap))) * smoothstep(0., .3, delta.z);
		float strength = focused ? release_cover : 1.;
		opacity *= 1. - cover * strength * (INSTANCE_CUSTOM.r < .999 ? .67 : .91);
	}
	bar_data = vec3(INSTANCE_CUSTOM.rg, opacity);
}

void fragment() {
	ALBEDO = health_bar_colour(UV, bar_data.xy);
	ALPHA = bar_data.z;
}
