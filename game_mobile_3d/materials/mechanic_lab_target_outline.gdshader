shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec4 outline_colour : source_color = vec4(0.93, 0.24, 0.15, 1.0);
uniform float stroke_pixels = 1.35;

instance uniform vec2 ledge_shift : instance_index(4) = vec2(0.0);

void vertex() {
	MODELVIEW_MATRIX[3].xyz += mat3(VIEW_MATRIX) * vec3(ledge_shift.x, 0.0, ledge_shift.y);
	vec4 view_point = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip_point = PROJECTION_MATRIX * view_point;
	vec3 normal_view = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec4 clip_normal = PROJECTION_MATRIX * vec4(view_point.xyz + normal_view, view_point.w);
	vec2 direction = (clip_normal.xy / clip_normal.w - clip_point.xy / clip_point.w) * VIEWPORT_SIZE;
	if (dot(direction, direction) > 0.00001) {
		clip_point.xy += normalize(direction) * (2.0 * stroke_pixels / VIEWPORT_SIZE) * clip_point.w;
	}
	POSITION = clip_point;
}

void fragment() {
	ALBEDO = outline_colour.rgb;
}
