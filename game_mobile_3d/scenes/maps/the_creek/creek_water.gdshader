shader_type spatial;
render_mode cull_disabled;

// Both source maps are transient, hash-checked MD2 inputs from the local workspace.
uniform bool source_ready = false;
uniform sampler2D flow_map : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D water_normals : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 point = world_point.xz;
	vec2 coarse = floor(point * 12.0) / 12.0;
	vec2 drift = vec2(0.045, -0.12);
	vec2 flow_uv = coarse * 0.14 + drift * TIME;
	vec2 ripple_uv = coarse * 0.3 + vec2(-0.06, 0.083) * TIME;
	float flecks = sin(coarse.x * 1.9 + coarse.y * 4.3 - TIME * 0.7) * 0.5 + 0.5;
	if (source_ready) {
		vec2 sample_flow = texture(flow_map, flow_uv).rg - vec2(0.5);
		flecks = texture(water_normals, ripple_uv + sample_flow * 0.43).g;
		NORMAL_MAP = texture(water_normals, ripple_uv + sample_flow * 0.5).rgb;
		NORMAL_MAP_DEPTH = 0.39;
	}
	float edge = COLOR.r;
	float pale = smoothstep(0.51, 0.71, flecks);
	vec3 dark = vec3(0.032, 0.155, 0.204);
	vec3 soft = vec3(0.075, 0.32, 0.39);
	ALBEDO = mix(dark, soft, clamp(pale * 0.49 + 0.37 * edge, 0.0, 1.0));
	ROUGHNESS = mix(0.38, 0.63, edge);
	SPECULAR = 0.38;
}
