shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 horizon : source_color = vec3(0.76, 0.855, 0.925);
uniform vec2 range_xz = vec2(102.0, 165.0);

uniform vec3 player_focus;
uniform float reveal = 0.;
uniform bool follow_player = false;
varying vec3 relative_pos;
varying vec3 tint;
varying float glow;
varying float water_depth;
varying flat float glyph;
varying vec2 delta_xz;

void vertex() {
	// The native face direction and luminance share one byte in the archive.
	int code = int(round(CUSTOM0.a * 255.0));
	int face = code & 7;
	float sign_axis = (face & 1) == 0 ? -1.0 : 1.0;
	NORMAL = face < 2 ? vec3(0., sign_axis, 0.) :
			(face < 4 ? vec3(0., 0., sign_axis) : vec3(sign_axis, 0., 0.));
	tint = pow(CUSTOM0.rgb, vec3(2.2));
	glyph = (code >> 3) == 16 ? 1. : 0.;
	water_depth = float(max(0, (code >> 3) - 16));
	glow = code >= 128 ? 0. : float(code >> 3) / 15.0;
	relative_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - player_focus;
	delta_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - CAMERA_POSITION_WORLD.xz;
}

void fragment() {
	// Four pixels of atlas padding. Stop before mip levels bleed into adjacent sprites.
	vec2 px = UV * vec2(textureSize(atlas, 0));
	float footprint = max(length(dFdx(px)), length(dFdy(px)));
	float lod = clamp(log2(max(footprint, 1.0)) - 0.35, 0., 2.);
	// Preserve nearest pixels at close range and smooth sub-pixel edges at a distance.
	vec2 width = clamp(fwidth(px), vec2(.001), vec2(1.0));
	vec2 sample_px = floor(px) + .5 + clamp((fract(px) - .5) / width, vec2(-.5), vec2(.5));
	// A sign uses adjacent glyphs in a shared bitmap without gutters.
	if (glyph > .5) {
		sample_px = floor(px) + .5;
		lod = 0.;
	}
	vec4 texel = textureLod(atlas, sample_px / vec2(textureSize(atlas, 0)), lod);
#ifdef TRANSPARENT_BATCH
	// Minecraft has separate underwater fog. Approximate its attenuation for the static mesh.
	ALPHA = mix(texel.a, 0.98, smoothstep(1., 10., water_depth));
#else
	if (texel.a < 0.4) { discard; }
#endif
	// Local cutaway for roofs, canopies and walls between camera and actor.
	if (follow_player && relative_pos.y > 0.12) {
		vec3 v = mat3(VIEW_MATRIX) * (relative_pos - vec3(0., 1., 0.));
		float width_m = mix(1.2, 5.7, reveal);
		float radius = mix(0.46, width_m, smoothstep(.8, 2.7, relative_pos.y));
		radius = min(radius, max(.5, v.z * 1.2));
		if (v.z > .6 && length(v.xy) < radius) { discard; }
	}
	vec3 color = texel.rgb * tint;
	float haze = smoothstep(range_xz.x, range_xz.y, length(delta_xz));
	ALBEDO = color * (1. - haze);
	EMISSION = mix(color * glow * 0.85, horizon, haze);
	ROUGHNESS = 1.0;
}
