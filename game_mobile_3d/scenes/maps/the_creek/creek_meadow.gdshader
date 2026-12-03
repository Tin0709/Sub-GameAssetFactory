shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D source_side : source_color, filter_nearest_mipmap, repeat_enable;
varying vec2 terrain_world;
varying float cap_face;

void vertex() {
	terrain_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	cap_face = abs((MODEL_NORMAL_MATRIX * NORMAL).y);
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
	vec3 tint = mix(vec3(0.93,0.83,0.85),vec3(1.36,0.99,0.72),smoothstep(0.20,0.82,pattern));
	if (cap_face > 0.5) {
		ALBEDO = texture(source_tile,UV).rgb * tint;
	} else {
		// The MD2 atlas has the lip at the bottom of this swatch.
		vec2 side_uv = vec2(UV.x,-UV.y);
		ALBEDO = texture(source_side,side_uv).rgb * tint;
	}
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
}
