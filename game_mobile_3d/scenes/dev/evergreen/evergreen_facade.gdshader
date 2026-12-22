shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// An exterior cut must not turn the hidden building into an open floor.
// Draw a sealed section using the existing stone atlas and retain depth
// in front of room contents. Orthographic projection keeps the edge fixed.
uniform float coverage = 0.;
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec4 tile;
uniform vec2 extent;
varying vec3 surface;

void vertex() {
	surface = VERTEX;
	VERTEX += INV_VIEW_MATRIX[2].xyz * 6.;
}

void fragment() {
	float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
	if (threshold >= coverage) { discard; }
	vec2 p = surface.xz + extent * .5;
	vec2 block = floor(p);
	vec2 inner = min(p, extent-p);
	float edge = min(inner.x, inner.y);
	float seed = fract(dot(block, vec2(.3219, .6815)));
	vec2 pixel = floor(fract(p) * tile.zw) + .5;
	vec3 stone = textureLod(atlas, (tile.xy + pixel) / vec2(textureSize(atlas,0)), 0.).rgb;
	vec3 tone = mix(vec3(.39,.45,.49), vec3(.60,.65,.66), seed);
	if (edge < 1.) { tone = vec3(.49,.85,.75); }
	if (edge >= 1. && edge < 1.25) { tone *= .42; }
	if (edge < .25) { tone = vec3(.95,.98,.96); }
	if (surface.y < .539) {
		tone = vec3(.53,.62,.63) * (.68 + .32 * smoothstep(-.54,.54,surface.y));
	}
	ALBEDO = stone * tone;
	EMISSION = stone * tone * .09;
}
