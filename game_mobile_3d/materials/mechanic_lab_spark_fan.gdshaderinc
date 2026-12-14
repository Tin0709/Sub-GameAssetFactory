// In an orthographic view, moving the billboard toward the camera changes
// only its depth test. Stay within the local cover query even at full reach.
float lab_spark_lift(mat4 model, vec3 eye, vec3 offset, float radius) {
	float depth = dot(offset, eye);
	vec3 far_xy = abs(offset - eye * depth) + 0.5 * (abs(model[0].xyz) + abs(model[1].xyz));
	float limit = sqrt(max(0.0, radius * radius - dot(far_xy, far_xy)));
	return clamp(limit - depth, 0.0, 1.65);
}

// Sweep the entire quad, not individual vertices, so the streak never
// bends through a wall. The enclosing box is conservative for cylinders.
float lab_spark_wall_lift(float lift, mat4 model, vec3 eye, vec4 x, vec4 y, vec4 z) {
	mat3 axes = mat3(x.xyz, y.xyz, z.xyz);
	vec3 center = model[3].xyz * axes + vec3(x.w, y.w, z.w);
	vec3 half_size = vec3(1.0) + 0.5 * (abs(model[0].xyz * axes) + abs(model[1].xyz * axes));
	vec3 dir = eye * axes;
	vec3 inv = (step(vec3(0.0), dir) * 2.0 - 1.0) / max(abs(dir), vec3(0.000001));
	vec3 a = (-half_size - center) * inv;
	vec3 b = (half_size - center) * inv;
	vec3 near_t = min(a, b);
	vec3 far_t = max(a, b);
	float entry = max(0.0, max(near_t.x, max(near_t.y, near_t.z)));
	float exit_t = min(lift, min(far_t.x, min(far_t.y, far_t.z)));
	return entry <= exit_t ? max(0.0, entry - 0.003) : lift;
}

// Pointed streak, a pale filament inside a wider colored rim. UV.y = 0 at
// the moving tip. Keep subpixel tips connected at distant camera sizes.
vec4 lab_spark_fan(vec2 uv, vec3 tint) {
	float x = abs(2.0 * uv.x - 1.0);
	float y = uv.y;
	float taper = min(1.0, min(5.0 * y, 1.38 * (1.0 - y)));
	float edge = clamp(fwidth(uv.x) * 0.85, 0.035, 0.38);
	float line = 1.0 - smoothstep(0.16 * taper - edge, 0.16 * taper + edge, x);
	float flame = 1.0 - smoothstep(0.12 * taper, 0.46 * taper + edge, x);
	float halo = 1.0 - smoothstep(0.0, 0.94, x);
	float alpha = max(max(line, flame * 0.78), halo * halo * 0.55) * smoothstep(0.0, 0.30, taper);
	return vec4(mix(tint, vec3(4.8, 3.75, 1.8), line * 0.94), alpha);
}
