shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"

uniform bool neon = true;
uniform int palette = 0;
uniform float flash_fade_end = 0.86;
uniform float phase = 0.0;
uniform float flash_opacity = 1.0;
varying flat vec3 cue;

void vertex() {
	cue = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 hot = vec3(2.4, 1.91, 1.14);
	vec3 amber = vec3(1.65, 0.53, 0.065);
	float gain = neon ? 1.0 : 0.72;
	if (cue.x > 2.5) {
		float core = max(0.0, 1.0 - abs(p.x));
		float streak = core * core * (1.0 - p.y * p.y);
		ALBEDO = mix(amber, hot, smoothstep(-0.45, 0.9, p.y));
		ALPHA = flash_opacity * gain * streak * (1.0 - cue.y * cue.y);
	} else if (cue.x > 1.5) {
		// A colored accent only where the Lab actually reported a contact.
		float d = length(p);
		float rays = 1.0 - smoothstep(0.015, 0.16, min(abs(p.x), abs(p.y)));
		float glow = max(0.0, 1.0 - d);
		vec3 hue = neon ? lab_neon_hue(palette, glow) : amber;
		ALBEDO = hue * glow * (1.7 * rays + glow) + hot * (1.0 - smoothstep(0.0, 0.27, d));
		ALPHA = flash_opacity * cue.z * gain * (1.0 - cue.y);
	} else {
		vec2 q = floor(p * 8.0 + 0.5);
		vec2 a = abs(q);
		float d = length(p);
		float glow = max(0.0, 1.0 - d);
		float core = 1.0 - step(2.5, a.x + a.y + phase * 3.0);
		bool petals = (a.y < 0.5 && q.x > -5.0 && q.x < 7.0)
			|| (a.x < 0.5 && q.y > -6.0 && q.y < 4.0)
			|| (a.x + a.y < 3.5) || (q.x == -3.0 && q.y == 3.0)
			|| (q.x == 4.0 && q.y == -2.0);
		ALBEDO = hot * core + amber * (glow * glow + (petals ? 0.84 : 0.0));
		ALPHA = flash_opacity * gain * (1.0 - smoothstep(0.06, flash_fade_end, phase));
	}
}
