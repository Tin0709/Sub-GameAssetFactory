shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// The street sees a closed footprint in the house's own roof material.
// Draw toward the camera to cover the interior without moving its outline.
uniform float coverage = 0.;
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D yard_levels : filter_nearest, repeat_disable;
uniform vec4 tile;
uniform vec2 origin;
varying vec2 surface;

void vertex() {
	surface = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	VERTEX += INV_VIEW_MATRIX[2].xyz * 5.;
}

void fragment() {
	float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	if (threshold >= coverage) { discard; }
	vec2 flags = texelFetch(yard_levels,ivec2(floor(surface-origin)),0).rg;
	if (flags.y < .5) { discard; }
	vec2 pixel = floor(fract(surface) * tile.zw) + .5;
	vec3 color = textureLod(atlas,(tile.xy+pixel)/vec2(textureSize(atlas,0)),0.).rgb;
	float seed = fract(dot(floor(surface),vec2(.3219,.6815)));
	color = mix(color, vec3(.18,.19,.20), .28) * (.57 + .12*seed);
	if (flags.x > .5) { color = mix(color,vec3(.44,.42,.38),.60); }
	ALBEDO = color;
	EMISSION = color * .115;
}
