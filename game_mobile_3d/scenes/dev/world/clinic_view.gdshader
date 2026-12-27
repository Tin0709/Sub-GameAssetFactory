shader_type spatial;
render_mode cull_disabled;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"

// World-only adapter for the Clinic's two-sided opaque GLB surfaces.
// The atlas, albedo, specular and roughness are inherited per material.
uniform sampler2D exterior : source_color, filter_nearest_mipmap_anisotropic, hint_default_white;
uniform vec4 tint : source_color = vec4(1.);
uniform vec3 lamp : source_color = vec3(0.);
uniform vec3 properties = vec3(.8, .3, 0.);
uniform bool tracking = false;
void fragment() {
	if (tracking && !IN_SHADOW_PASS && obstructs(VERTEX,FRAGCOORD.xy)) discard;
	vec4 paint = tint * texture(exterior,UV);
	if(paint.a < properties.z) discard;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=paint.rgb;
	ROUGHNESS=properties.x;
	SPECULAR=properties.y;
	EMISSION=lamp;
}
