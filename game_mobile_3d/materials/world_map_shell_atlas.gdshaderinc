// Static atlas surfaces and rigid door panels share one camera opening.
#include "res://materials/world_map_shell_view.gdshaderinc"
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif

uniform sampler2D source_atlas : source_color, filter_nearest_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform bool guard_atlas = false;
varying flat vec4 shell_uv_bounds;
uniform float cutout : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow : source_color = vec4(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
#ifdef SHELL_FADE
// Several layers of a roof can cross the same ray. Reduce their combined
// opacity during the transition without changing the two endpoints.
uniform float overlap_relief : hint_range(0.0, 1.0) = 0.0;
// An upper floor's missing wall faces must fade with that floor when
// looking down into the next room. Ignore local doorway openings here.
uniform bool interior_cap = false;
#endif
#ifdef SHELL_OPAQUE
// Interior faces normally hidden under a wall use complementary samples.
uniform bool interior_cap = false;
// A blended wall needs a solid receiver behind it even at partial coverage.
uniform bool solid_backing = false;
#endif

void vertex() {
#ifdef SHELL_FADE
	vec2 limits = interior_trim_y.y > interior_trim_y.x ? interior_trim_y : interior_panel_y;
	float span = limits.y - limits.x;
	interior_height = span > 0.0 ? (VERTEX.y - limits.x) / span : 0.0;
#endif
	// An MSAA sample can cover a triangle while the pixel centre is outside
	// it. Clamp only the lookup, preserving the original coverage and tint.
	shell_uv_bounds = vec4(0.0, 0.0, 1.0, 1.0);
	if (guard_atlas && CUSTOM0.x > 0.0) {
		vec2 texel = 1.0 / vec2(textureSize(source_atlas, 0));
		shell_uv_bounds = (CUSTOM0 - 0.5) * texel.xyxy;
	}
}

void fragment() {
	float opening = 0.0;
	if (!IN_SHADOW_PASS) {
		opening = building_opening;
		if (PROJECTION_MATRIX[3][3] > 0.5 && max(interior_sightline.w, building_sightline.w) > 0.0) {
			opening = gaf_shell_view((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, INV_VIEW_MATRIX[2].xyz);
		}
	}
#ifdef SHELL_FADE
	if (interior_cap) opening = IN_SHADOW_PASS ? 1.0 : 1.0 - building_opening;
	if (opening >= 0.9999) discard;
	ALPHA = (1.0 - opening) * (1.0 - overlap_relief * opening);
#endif
#ifdef SHELL_OPAQUE
	if (interior_cap && solid_backing) {
		if (opening <= 0.0001) discard;
	} else if (gaf_hide_exterior(opening, FRAGCOORD.xy) != interior_cap) {
		discard;
	}
#endif
	vec4 pixel = texture(source_atlas, clamp(UV, shell_uv_bounds.xy, shell_uv_bounds.zw));
	if (pixel.a * COLOR.a < cutout) discard;
#ifdef SHELL_GLASS
	if (opening >= 0.9999) discard;
	ALPHA = pixel.a * COLOR.a * (1.0 - opening);
#endif
	ALBEDO = pixel.rgb * COLOR.rgb;
	ROUGHNESS = roughness;
	EMISSION = pixel.rgb * glow.rgb;
	if (!FRONT_FACING) NORMAL = -NORMAL;
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
