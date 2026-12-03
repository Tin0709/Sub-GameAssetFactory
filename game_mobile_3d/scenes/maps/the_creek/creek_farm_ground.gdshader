shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
// Packed track, muddy gravel, turned loam and harvested ground.
uniform int ground_kind = 0;
varying vec3 world_ground;

float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(grain(cell),grain(cell+vec2(1,0)),t.x),
		mix(grain(cell+vec2(0,1)),grain(cell+vec2(1,1)),t.x),t.y);
}

void vertex() {
	world_ground = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 coords = floor(world_ground.xz * 18.0) / 18.0;
	float moisture = noise2(coords * 0.43) * 0.67 + noise2(coords * 2.2) * 0.33;
	float stone = grain(floor(coords * vec2(14.0,19.0)));
	float crest = smoothstep(0.019,0.13,world_ground.y);
	vec3 source = texture(source_tile,UV).rgb;
	vec3 color;
	if (ground_kind == 0) {
		color = source * mix(vec3(0.52,0.44,0.35),vec3(0.77,0.67,0.53),moisture);
		color += smoothstep(0.87,0.98,stone) * vec3(0.037,0.027,0.017);
	} else if (ground_kind == 1) {
		float dust = smoothstep(0.37,0.70,moisture);
		vec3 mud = source * vec3(0.48,0.39,0.30);
		vec3 grit = source * vec3(0.86,0.80,0.68);
		color = mix(mud,grit,dust) + smoothstep(0.76,0.97,stone) * (0.016 + dust * 0.027);
	} else if (ground_kind == 2) {
		color = source * vec3(0.55,0.52,0.49) * (0.83 + 0.32*moisture + 0.17*crest);
		color += smoothstep(0.89,0.99,stone) * vec3(0.021,0.013,0.008);
	} else {
		color = source * vec3(0.50,0.43,0.28) * (0.82 + 0.27*moisture + 0.11*crest);
		color += smoothstep(0.79,0.97,stone) * vec3(0.055,0.035,0.014);
	}
	ALBEDO = color;
	ROUGHNESS = 0.97;
	SPECULAR = 0.14;
}
