shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D source_dirt : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool worn_path = false;
uniform bool ridge_detail = false;
uniform vec4 ridge_domain = vec4(0.0,0.0,1.0,1.0);
uniform sampler2D ridge_tread : filter_linear, repeat_disable;
uniform float ridge_tread_range = 3.0;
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

vec3 ridge_stone(vec3 base, vec3 pixel, float vertical, float fine) {
	// Sediment follows the outcrop across block boundaries.
	float exposed_bed = sin(pixel.y * 2.62 + pixel.x * 0.22 + pixel.z * 0.17);
	vec3 bedding_tone = mix(vec3(0.85,0.88,0.91),vec3(1.04,0.99,0.90),exposed_bed * 0.5 + 0.5);
	float fissure = 1.0-smoothstep(0.028,0.15,abs(exposed_bed+0.39));
	float break_mask = hash(floor(vec3(pixel.x*1.05,pixel.y*0.63,pixel.z*1.05)));
	vec3 stone = base * mix(vec3(1.0),bedding_tone,0.80);
	stone *= 1.0-0.18*fissure*vertical*fine*smoothstep(0.17,0.70,break_mask);
	// Stains sit on ledges and in shallow clusters rather than covering each block.
	float weather = hash(floor(pixel*vec3(0.85,1.6,0.85)));
	float chips = hash(floor(pixel*vec3(5.4,7.5,5.1)));
	float patina = smoothstep(0.72,0.93,weather)*smoothstep(0.35,0.67,chips);
	return stone * mix(vec3(1.0),vec3(0.93,0.96,0.72),patina*mix(0.66,0.42,vertical)*fine);
}

vec3 ridge_path(vec3 stone, vec3 dirt, vec2 coords, vec3 pixel, float fine) {
	float edge = texture(ridge_tread,coords).r * ridge_tread_range;
	float grit = hash(floor(pixel*vec3(5.9,15.9,6.4)));
	float shoulder = smoothstep(0.54,1.17,edge+(grit-0.5)*0.14*fine);
	float packed = 1.0 - smoothstep(0.31,0.65,edge);
	vec3 dust = dirt * mix(vec3(0.71,0.65,0.53),vec3(0.90,0.81,0.67),packed);
	float stone_mix = 0.12 + shoulder*0.44 + smoothstep(0.87,0.98,grit)*0.20*fine;
	return mix(dust,stone*vec3(1.04,1.01,0.90),stone_mix);
}

void fragment() {
	vec3 rock_coords = world_point - world_face * 0.02;
	vec3 stone = texture(source_tile, UV).rgb;
	vec2 region = (world_point.xz-ridge_domain.xy)/ridge_domain.zw;
	bool refined = ridge_detail && all(greaterThanEqual(region,vec2(0.0))) && all(lessThan(region,vec2(1.0)));
	float footprint = max(length(dFdx(world_point)),length(dFdy(world_point)));
	float fine = 1.0-smoothstep(0.046,0.17,footprint);
	vec3 pixel = (floor(rock_coords*16.0)+0.5)/16.0;
	vec2 uv_dx = dFdx(UV);
	vec2 uv_dy = dFdy(UV);
	if (worn_path && refined) {
		vec3 dirt = textureGrad(source_dirt,UV,uv_dx,uv_dy).rgb;
		ALBEDO = ridge_path(stone,dirt,region,pixel,fine);
	} else if (worn_path) {
		float ledge = hash(floor(vec3(rock_coords.xz * 0.38, rock_coords.y * 0.72)));
		float grain = hash(floor(rock_coords * 9.0));
		vec3 dirt = textureGrad(source_dirt,UV*0.83,uv_dx*0.83,uv_dy*0.83).rgb;
		vec2 pixels = floor(rock_coords.xz * 13.0) / 13.0;
		float wear = smoothstep(0.33, 0.78, sin(pixels.x*1.43+pixels.y*0.81) * 0.32 + ledge * 0.52);
		float grit = smoothstep(0.68, 0.98, grain * 0.73 + wear * 0.44);
		float stone_mix = 0.13 + 0.32 * wear + 0.47 * grit;
		ALBEDO = mix(dirt * vec3(0.67,0.62,0.52), stone * vec3(1.13,1.05,0.89), stone_mix);
	} else {
		float cell = hash(floor(rock_coords));
		float ledge = hash(floor(vec3(rock_coords.xz * 0.38, rock_coords.y * 0.72)));
		float grain = hash(floor(rock_coords * 9.0));
		float vertical = 1.0 - abs(world_face.y);
		float bedding_y = fract(rock_coords.y + step(0.65, cell) * 0.06);
		float bedding = (1.0 - smoothstep(0.01, 0.105, bedding_y)) * vertical;
		float stain = smoothstep(0.42, 0.83, ledge + grain * 0.18);
		vec3 clean = mix(vec3(0.79, 0.82, 0.84), vec3(1.15, 1.10, 0.96), cell);
		vec3 weathered = mix(clean, vec3(1.04, 0.91, 0.64), stain * 0.57);
		ALBEDO = stone * weathered * (0.82 + 0.20 * ledge) * (1.0 - bedding * 0.28);
		if (refined) {
			ALBEDO = ridge_stone(ALBEDO,pixel,vertical,fine);
		}
	}
	ROUGHNESS = 0.96;
	SPECULAR = 0.19;
}
