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
	float bank = COLOR.r;
	float creek = step(0.1, COLOR.a);
	float rapids = clamp((COLOR.a - 0.30) / 0.55, 0.0, 1.0);
	float cascade = step(0.94, COLOR.a);
	vec2 point = floor(world_point.xz * 18.0) / 18.0;
	vec2 flow = (COLOR.gb * 2.0 - 1.0) * mix(0.12, 0.29, rapids);
	vec2 drift = flow + vec2(0.010, -0.014) * (1.0 - creek);
	vec2 drift_point = point - drift * TIME;
	vec2 detail_uv = drift_point * mix(0.31, 0.41, creek);
	vec2 fall_uv = vec2(floor(UV.x * 18.0) / 18.0, floor(UV.y * 11.0) / 11.0);
	detail_uv = mix(detail_uv, fall_uv * vec2(1.05, 0.41) + vec2(0.0, TIME * 1.17), cascade);
	vec2 perturb = vec2(0.0);
	float ripples = sin(detail_uv.x * 14.0 + sin(detail_uv.y * 5.0) + detail_uv.y * 12.0) * 0.5 + 0.5;
	if (source_ready) {
		perturb = texture(flow_map, detail_uv * 0.54).rg - vec2(0.5);
		vec3 detail = texture(water_normals, detail_uv + perturb * 0.35).rgb;
		ripples = detail.g;
		NORMAL_MAP = detail;
		NORMAL_MAP_DEPTH = mix(0.23, 0.48, creek) + 0.09 * rapids;
	}

	vec3 deep = mix(vec3(0.022, 0.100, 0.115), vec3(0.024, 0.137, 0.184), creek);
	vec3 shallow = mix(vec3(0.115, 0.229, 0.148), vec3(0.078, 0.298, 0.322), creek);
	float bright = smoothstep(0.48, 0.70, ripples);
	vec3 water_color = mix(deep, shallow, clamp(bank * 0.76 + bright * 0.46, 0.0, 1.0));
	float wisps = sin(detail_uv.x * 24.0 + detail_uv.y * 12.0 + perturb.x * 4.0) * 0.5 + 0.5;
	float break_up = smoothstep(0.44, 0.65, ripples + 0.11 * wisps);
	float bank_foam = smoothstep(0.57, 0.78, bank) * break_up * 0.22;
	float rapid_foam = smoothstep(0.51, 0.99, rapids) * break_up * 0.74;
	float streaks = smoothstep(0.33, 0.7, ripples + 0.16 * wisps);
	float plunge = (1.0 - smoothstep(0.10, 0.59, fall_uv.y)) * 0.12;
	float whitecap = mix((bank_foam + rapid_foam) * creek, 0.27 + streaks * 0.46 + plunge, cascade);
	ALBEDO = mix(water_color, vec3(0.49, 0.69, 0.66), whitecap);
	ROUGHNESS = clamp(mix(0.26, 0.47, creek) + bank * 0.18 + whitecap * 0.19, 0.0, 1.0);
	SPECULAR = mix(0.46, 0.30, creek);
}
