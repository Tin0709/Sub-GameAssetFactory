shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_inverted, cull_back;
// A tree marks 122. The first covered player fragment changes it to 121,
// the same value as a visible player sample, so overlapping surfaces blend only once.
stencil_mode read, write, compare_less, 121;

uniform sampler2D opacity_texture : filter_nearest, repeat_disable;
uniform float cutoff = 0.0;
uniform float cue_weight : hint_range(0.0, 1.0) = 0.0;
uniform float day_tone_weight : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cue_tint = vec3(1.0);
uniform float clarity_weight : hint_range(0.0, 1.0) = 0.0;
uniform float shape_weight : hint_range(0.0, 1.0) = 0.0;

// x = biome weight, y = torso center in view space.
uniform vec2 night_relief = vec2(0.0);

void vertex() {
	vec4 view_vertex = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view_vertex;
	// The visible pass already protects exposed skin with stencil 121.
	// Bias only near-coincident samples. A body-sized gap loses the cue
	// when a jumping player is just behind the front plane of a leaf block.
	const float contact_bias = 0.025;
	vec4 nearer = PROJECTION_MATRIX * (view_vertex + vec4(0.0, 0.0, contact_bias, 0.0));
	POSITION = vec4(clip.xy, (nearer.z / nearer.w) * clip.w, clip.w);
}

void fragment() {
	if (cutoff > 0.0 && texture(opacity_texture, UV).a < cutoff) {
		discard;
	}
	ALBEDO = mix(vec3(0.030, 0.047, 0.068), vec3(0.031, 0.044, 0.047), day_tone_weight);
	ALBEDO *= cue_tint * mix(1.0, 1.35, clarity_weight);
	// Shade only the occluded proxy. Up follows the sky, grazing faces follow
	// the orthographic view. Suppress leaf detail inside the same stencil.
	float up = max(0.0, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
	float grazing = 1.0 - max(0.0, NORMAL.z);
	float lift = up + 0.45 * grazing * grazing;
	ALBEDO *= mix(vec3(1.0), vec3(0.95, 1.06, 1.27) + lift * vec3(0.95, 1.0, 1.18), shape_weight);
	float opacity = mix(0.52, 0.64, clarity_weight);
	ALPHA = mix(opacity, 1.0, 0.58 * shape_weight) * cue_weight;
	// At night, adjacent triangles under the same leaf must agree even when
	// the stencil accepts a different surface first. Keep the feet subdued.
	float height = smoothstep(-0.95, 0.95, VERTEX.y - night_relief.y);
	ALBEDO *= 1.0 + night_relief.x * (0.38 * height - 0.29);
	ALPHA = min(1.0, ALPHA * (1.0 + 0.30 * night_relief.x));
}
