shader_type spatial;
render_mode cull_disabled;

uniform sampler2D paint : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D mres : filter_nearest_mipmap, repeat_enable;
varying vec3 tint;

void vertex() {
	tint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 patch_color = texture(paint, UV).rgb;
	vec4 surface = texture(mres, UV);
	// Older, shaded leaves at the base are less waxy than new growth.
	float maturity = 1.0 - smoothstep(.055, .38, tint.g);
	surface.g = mix(surface.g, .94, maturity * .58);
	surface.a *= 1.0 - maturity * .65;
	if (COLOR.a < .25) {
		surface = vec4(0., .92, 0., 0.);
		patch_color = vec3(1.);
	} else if (COLOR.a < .75) {
		// A single unbroken leaf, with a fine sunlit rim at close range.
		vec2 edge = min(UV, 1.0 - UV);
		float rim = 1.0 - smoothstep(.014, .045, min(edge.x, edge.y));
		float width = max(fwidth(UV.x), fwidth(UV.y));
		patch_color = vec3(1. + .28 * rim * (1. - smoothstep(.03,.15,width)));
		surface = mix(surface, vec4(0.,.56,0.,.58), .94 - .21 * maturity);
	}
	ALBEDO = tint * patch_color;
	METALLIC = surface.r;
	ROUGHNESS = surface.g;
	EMISSION = ALBEDO * surface.b;
	SPECULAR = .23;
	// Leaf transmission approximation for Mobile, independent of opacity.
	BACKLIGHT = ALBEDO * surface.a * vec3(.48,.52,.28);
}
