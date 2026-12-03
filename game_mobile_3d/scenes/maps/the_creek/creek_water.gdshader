shader_type spatial;
render_mode cull_disabled;

// These maps are loaded from the local MD2 reference dump when available.
uniform bool source_ready = false;
uniform bool caustics_ready = false;
uniform sampler2D flow_map : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D water_normals : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D caustics_map : filter_nearest_mipmap, repeat_enable, hint_default_black;
varying vec3 world_point;

float fallback_ripple(vec2 point) {
	return sin(point.x * 14.0 + sin(point.y * 5.0) + point.y * 12.0) * 0.5 + 0.5;
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float depth = COLOR.r * 2.0;
	float creek = step(0.1, COLOR.a);
	float rapids = clamp((COLOR.a - 0.30) / 0.55, 0.0, 1.0);
	float cascade = step(0.94, COLOR.a);
	vec2 point = floor(world_point.xz * 24.0) / 24.0;
	vec2 current = (COLOR.gb * 2.0 - 1.0) * mix(0.15, 0.44, rapids);
	vec2 breeze = vec2(0.018, -0.026) * (1.0 - creek);
	vec2 ripple_uv = (point - breeze * TIME) * mix(0.25, 0.36, creek);
	if (cascade > 0.5) {
		ripple_uv = vec2(UV.x * 0.82, UV.y * 0.30 + TIME * 1.18);
	}
	vec2 distortion = vec2(0.0);
	// Offset phases keep the UVs from stretching over time in bends.
	float phase = fract(TIME / 8.0);
	float secondary_phase = fract(phase + 0.5);
	vec2 run = current * 2.88 * (1.0 - cascade);
	float phase_blend = abs(phase * 2.0 - 1.0) * creek * (1.0 - cascade);
	vec2 first_uv = ripple_uv - run * phase;
	vec2 second_uv = ripple_uv - run * secondary_phase + vec2(0.28, 0.42);
	float ripple;
	if (source_ready) {
		distortion = texture(flow_map, ripple_uv * 0.54).rg * 0.18;
		vec3 normal_detail = texture(water_normals, first_uv + distortion).rgb;
		if (creek > 0.5 && cascade < 0.5) {
			vec3 second = texture(water_normals, second_uv + distortion).rgb;
			normal_detail = mix(normal_detail, second, phase_blend);
		}
		ripple = normal_detail.g;
		NORMAL_MAP = normal_detail;
		NORMAL_MAP_DEPTH = mix(0.15, 0.31, creek) + 0.10 * rapids;
	} else {
		ripple = mix(fallback_ripple(first_uv), fallback_ripple(second_uv), phase_blend);
	}

	// Depth is measured against the shaped riverbed, including the zero-depth
	// dry cells at the shoreline. Keep backwater slightly greener and quieter.
	float body = 1.0 - exp(-2.35 * depth);
	vec3 shoal = mix(vec3(0.116, 0.224, 0.132), vec3(0.092, 0.309, 0.270), creek);
	vec3 pool = mix(vec3(0.014, 0.067, 0.102), vec3(0.019, 0.108, 0.201), creek);
	vec3 color = mix(shoal, pool, body);
	float glow = 0.72 + 0.28 * smoothstep(0.32, 0.84, ripple);
	color *= glow;

	// The original pixel pattern is strongest on shallow runs. Scroll more
	// slowly than the surface so the bottom light reads through the current.
	vec2 bed_uv = point * mix(0.48, 0.65, creek) - breeze * TIME;
	bed_uv += vec2(ripple - 0.5, distortion.x - distortion.y) * 0.075;
	float cells = smoothstep(0.59, 0.84, ripple);
	if (caustics_ready) {
		cells = smoothstep(0.48, 0.92, texture(caustics_map, bed_uv).r);
	}
	float shallows = exp(-2.5 * depth) * smoothstep(0.025, 0.14, depth);
	color += vec3(0.079, 0.125, 0.073) * cells * shallows;

	float seam = smoothstep(0.44, 0.69, ripple);
	float edge = 1.0 - smoothstep(0.055, 0.21, depth);
	float upstream = edge * rapids * 0.23;
	float churn = smoothstep(0.30, 0.98, rapids) * (seam * 0.69 + cells * 0.11);
	float plunge = (1.0 - smoothstep(0.0, 0.59, UV.y)) * (0.08 + 0.11 * seam);
	float foam = mix((upstream * seam + churn) * creek, 0.20 + seam * 0.49 + plunge, cascade);
	float glint = smoothstep(0.64, 0.85, ripple) * mix(0.055, 0.093, creek);
	color += glint * vec3(0.48, 0.72, 0.78) * (1.0 - foam);
	ALBEDO = mix(color, vec3(0.60, 0.78, 0.79), foam);
	ROUGHNESS = clamp(mix(0.31, 0.29, creek) + shallows * 0.21 + foam * 0.42, 0.0, 1.0);
	SPECULAR = mix(0.42, 0.37, creek);
}
