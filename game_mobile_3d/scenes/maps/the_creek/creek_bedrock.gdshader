shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D source_dirt : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool worn_path = false;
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
	vec3 clean = mix(vec3(0.79, 0.82, 0.84), vec3(1.15, 1.10, 0.96), cell);
	vec3 weathered = mix(clean, vec3(1.04, 0.91, 0.64), stain * 0.57);
	vec3 stone = texture(source_tile, UV).rgb;
	ALBEDO = stone * weathered * (0.82 + 0.20 * ledge) * (1.0 - bedding * 0.28);
	if (worn_path) {
		vec3 dirt = texture(source_dirt, UV * 0.83).rgb;
		vec2 pixels = floor(rock_coords.xz * 13.0) / 13.0;
		float wear = smoothstep(0.33, 0.78, sin(pixels.x*1.43+pixels.y*0.81) * 0.32 + ledge * 0.52);
		float grit = smoothstep(0.68, 0.98, grain * 0.73 + wear * 0.44);
		float stone_mix = 0.13 + 0.32 * wear + 0.47 * grit;
		ALBEDO = mix(dirt * vec3(0.67,0.62,0.52), stone * vec3(1.13,1.05,0.89), stone_mix);
	}
	ROUGHNESS = 0.96;
	SPECULAR = 0.19;
}
