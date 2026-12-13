shader_type spatial;
render_mode cull_disabled;
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform sampler2D weave : filter_nearest, repeat_enable;
uniform vec3 idle;
uniform vec3 stride;
uniform float gait_mix;
uniform vec3 airborne;
uniform float jump_mix;

vec3 point_at(ivec2 address, float frame) {
	return texelFetch(poses, address + ivec2(0, int(frame) * 4), 0).xyz;
}

vec3 sample_take(ivec2 address, vec3 pair) {
	return mix(point_at(address, pair.x), point_at(address, pair.y), pair.z);
}

void vertex() {
	int index = int(UV2.x + 0.5);
	ivec2 address = ivec2(index % 2048, index / 2048);
	VERTEX = sample_take(address, idle);
	if (gait_mix > 0.0) {
		VERTEX = mix(VERTEX, sample_take(address, stride), gait_mix);
	}
	if (jump_mix > 0.0) {
		VERTEX = mix(VERTEX, sample_take(address, airborne), jump_mix);
	}
}

void fragment() {
	vec3 n = cross(dFdx(VERTEX), dFdy(VERTEX));
	NORMAL = faceforward(normalize(n), -VIEW, n);
	ALBEDO = COLOR.rgb * (UV2.y > 0.5 ? texture(weave, UV).rrr : vec3(1.0));
	METALLIC = UV2.y < -0.5 ? 0.6 : 0.0;
	ROUGHNESS = METALLIC > 0.0 ? 0.38 : 0.83;
}
