uniform mat4 lab_grass_slash_view;
uniform vec4 lab_grass_slash_window;
uniform vec4 lab_grass_slash_footprint;
uniform vec2 lab_grass_slash_depth;
uniform float lab_grass_slash_weight = 0.0;

vec3 lab_grass_slash_bend(vec3 root, vec3 blade) {
	if (any(lessThan(root.xz, lab_grass_slash_footprint.xy)) ||
			any(greaterThan(root.xz, lab_grass_slash_footprint.zw))) {
		return vec3(0.0);
	}
	float height = max(blade.y - root.y, 0.0);
	vec3 top = (lab_grass_slash_view * vec4(blade, 1.0)).xyz;
	vec3 base = (lab_grass_slash_view * vec4(root, 1.0)).xyz;
	// Fold the blade only if its projected height can overlap the ribbon,
	// and it lies on the camera side of the ribbon's far edge.
	vec2 lower = vec2(top.x, max(top.y, base.y));
	vec2 upper = vec2(top.x, min(top.y, base.y));
	vec2 feather = vec2(0.27, 0.19);
	vec2 coverage = smoothstep(lab_grass_slash_window.xy - feather, lab_grass_slash_window.xy, lower)
		* (vec2(1.0) - smoothstep(lab_grass_slash_window.zw, lab_grass_slash_window.zw + feather, upper));
	float depth = smoothstep(lab_grass_slash_depth.x - 0.08, lab_grass_slash_depth.x, max(top.z, base.z))
		* (1.0 - smoothstep(lab_grass_slash_depth.y - 0.6, lab_grass_slash_depth.y, min(top.z, base.z)));
	float fold = lab_grass_slash_weight * coverage.x * coverage.y * depth;
	return vec3(0.0, -height * 0.96 * fold, 0.0);
}
