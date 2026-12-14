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
