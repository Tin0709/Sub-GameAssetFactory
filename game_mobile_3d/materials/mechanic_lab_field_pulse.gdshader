shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"

uniform bool neon = true;
uniform int palette = 0;
uniform float phase = 0.0;
uniform float trail_opacity = 1.0;
uniform float density = 1.0;
uniform float flash_opacity = 1.0;
varying flat float kind;

void vertex() {
	kind = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float light;
	float core;
	float alpha;
	if (kind > 0.5) {
		// Tapered streak with a narrow white spine and a feathered colored rim.
		float x = abs(p.x) / mix(0.38, 1.0, UV.y);
		float fade = (1.0 - smoothstep(0.0, 0.32, phase)) * 0.45 + 0.55;
		light = pow(max(1.0 - x, 0.0), 2.0);
		core = 1.0 - smoothstep(0.03, 0.22, x);
		alpha = trail_opacity * density * fade * mix(0.18, 1.0, UV.y);
	} else {
		// Expanding star with an asymmetric secondary set of rays.
		float d = length(p);
		vec2 a = abs(p);
		float rays = min(a.x, a.y);
		float diagonal = abs(a.x - a.y);
		float burst = max(1.0 - smoothstep(0.0, 0.095, rays),
			0.55 * (1.0 - smoothstep(0.0, 0.068, diagonal)) * (1.0 - smoothstep(0.28, 0.71, d)));
		light = max(0.0, 1.0 - d) * (burst * 1.7 + 0.75 * max(0.0, 1.0 - d));
		core = 1.0 - smoothstep(0.06, 0.33, d + 0.44 * rays + phase * 0.18);
		alpha = flash_opacity * (1.0 - smoothstep(0.55, 1.0, phase));
	}
	vec3 hue = neon ? lab_neon_hue(palette, light) : vec3(1.35, 0.49, 0.09);
	ALBEDO = hue * light * (neon ? 1.8 : 1.1) + vec3(1.75, 1.67, 1.43) * core;
	ALPHA = alpha * (1.0 - smoothstep(0.04, 1.0, phase));
}
