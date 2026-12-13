shader_type spatial;
render_mode cull_disabled;
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec3 idle;
uniform vec3 stride;
uniform float gait_mix;
uniform vec3 airborne;
uniform float jump_mix;

vec3 sample_take(int index, vec3 pair) {
	return mix(texelFetch(poses, ivec2(index, int(pair.x)), 0).xyz,
		texelFetch(poses, ivec2(index, int(pair.y)), 0).xyz, pair.z);
}

void vertex() {
	int index = int(UV2.x + 0.5);
	VERTEX = sample_take(index, idle);
	if (gait_mix > 0.0) {
		VERTEX = mix(VERTEX, sample_take(index, stride), gait_mix);
	}
	if (jump_mix > 0.0) {
		VERTEX = mix(VERTEX, sample_take(index, airborne), jump_mix);
	}
}

void fragment() {
	vec3 n = cross(dFdx(VERTEX), dFdy(VERTEX));
	NORMAL = faceforward(normalize(n), -VIEW, n);
	ALBEDO = texture(atlas, UV).rgb;
	METALLIC = step(0.5, UV2.y);
	ROUGHNESS = mix(0.84, 0.43, METALLIC);
}
