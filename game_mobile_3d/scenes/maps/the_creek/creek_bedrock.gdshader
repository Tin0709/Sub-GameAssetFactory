shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
varying vec3 world_point;
varying vec3 world_face;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_face = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 rock_coords = world_point - world_face * 0.02;
	vec3 block = floor(rock_coords);
	float cell = hash(block);
	float ledge = hash(floor(vec3(rock_coords.xz * 0.38, rock_coords.y * 0.72)));
	float grain = hash(floor(rock_coords * 9.0));
	float vertical = 1.0 - abs(world_face.y);
	float bedding_y = fract(rock_coords.y + step(0.65, cell) * 0.06);
	float bedding = (1.0 - smoothstep(0.01, 0.105, bedding_y)) * vertical;
	float stain = smoothstep(0.42, 0.83, ledge + grain * 0.18);
	vec3 clean = mix(vec3(0.84, 0.87, 0.89), vec3(1.21, 1.15, 1.04), cell);
	vec3 weathered = mix(clean, vec3(0.82, 0.80, 0.63), stain * 0.46);
	ALBEDO = texture(source_tile, UV).rgb * weathered * (0.88 + 0.15 * ledge) * (1.0 - bedding * 0.30);
	ROUGHNESS = 0.96;
	SPECULAR = 0.19;
}
