shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D leaf_print : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D mres : filter_nearest_mipmap, repeat_enable;
varying vec3 tint;

void vertex() {
	tint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec4 leaf = texture(leaf_print, UV);
	vec4 surface = texture(mres, UV);
	ALPHA = leaf.a;
	// Ease the cutoff only when a screen pixel covers several texels.
	float footprint = max(length(dFdx(UV)), length(dFdy(UV))) * 64.;
	ALPHA_SCISSOR_THRESHOLD = mix(.5, .36, smoothstep(1., 5., footprint));
	vec3 up = VIEW_MATRIX[1].xyz;
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, up, .24));
	ALBEDO = tint * leaf.rgb;
	METALLIC = surface.r;
	ROUGHNESS = surface.g;
	SPECULAR = .17;
	EMISSION = ALBEDO * surface.b;
	BACKLIGHT = ALBEDO * surface.a * vec3(.44,.50,.28);
}
