shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
varying vec2 terrain_world;

void vertex() {
	terrain_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float grain(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453);
}

float patches(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(grain(cell),grain(cell+vec2(1.0,0.0)),f.x),
		mix(grain(cell+vec2(0.0,1.0)),grain(cell+vec2(1.0)),f.x),f.y);
}

void fragment() {
	vec2 grid = floor(terrain_world * 7.0) / 7.0;
	float pattern = patches(grid * 0.21) * 0.68 + patches(grid * 0.70) * 0.32;
	vec3 tint = mix(vec3(0.82,0.93,0.79),vec3(1.29,1.15,0.68),smoothstep(0.20,0.82,pattern));
	ALBEDO = texture(source_tile,UV).rgb * tint;
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
}
