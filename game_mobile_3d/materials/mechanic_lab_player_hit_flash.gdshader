shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

#include "res://materials/mechanic_lab_body_wall.gdshaderinc"

instance uniform float player_hit_flash = 0.0;

void fragment() {
	lab_clip_body_cover((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	ALBEDO = vec3(1.25, 0.025, 0.035);
	ALPHA = player_hit_flash * 0.72;
}
