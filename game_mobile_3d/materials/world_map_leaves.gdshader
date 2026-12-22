shader_type spatial;
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
#ifdef GAF_LEAF_ROOF
// Keep the opaque core and shadows, blend only the moving roof edge.
render_mode cull_disabled, diffuse_lambert, specular_disabled, depth_prepass_alpha, depth_draw_always;
#elif defined(GAF_WORLD_LEAF_SAMPLING)
render_mode cull_disabled, diffuse_lambert, specular_disabled, alpha_to_coverage;
#else
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#endif
#include "res://materials/world_map_wind.gdshaderinc"
#include "res://materials/world_map_clouds.gdshaderinc"
varying vec3 leaf_world;
#ifdef GAF_WORLD_LEAF_SAMPLING
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
#else
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
#endif
uniform vec4 albedo_tint : source_color = vec4(1.0);
#ifdef GAF_PORTABLE_LEAF_LAMP
// Focus and opening radius in world units, independent of the night lamp.
uniform vec4 leaf_opening = vec4(0.0);
varying vec3 leaf_focus_view;
#ifdef GAF_GROVE_PLAYER_CUE
stencil_mode write, compare_always, 122;
uniform float tree_cue = 0.0;
uniform float cue_leaf_fill = 0.0;
uniform sampler2D cue_leaf_mips : source_color, filter_linear_mipmap, repeat_disable;
#include "res://materials/world_map_cue_leaf_fill.gdshaderinc"
#endif
#ifdef GAF_LEAF_ROOF
#include "res://materials/world_map_roof_opening.gdshaderinc"
// Only used on maps with explicit roofs and no biome brush radius.
uniform vec4 roof_focus = vec4(0.0);
varying flat float roof_block;
varying flat vec3 roof_centre;
#endif
#endif
void vertex() {
#ifdef GAF_PORTABLE_LEAF_LAMP
	vec3 focus = leaf_opening.xyz;
#ifdef GAF_LEAF_ROOF
	roof_block = INSTANCE_CUSTOM.g;
	// Foliage cards extend beyond the voxel. Keep the whole tuft with its
	// source block, even where wind carries it across the section boundary.
	roof_centre = MODEL_MATRIX[3].xyz + vec3(0.0, INSTANCE_CUSTOM.b, 0.0);
	if (roof_focus.w > 0.0) {
		focus = roof_focus.xyz;
	}
#endif
	leaf_focus_view = (VIEW_MATRIX * vec4(focus, 1.0)).xyz;
#endif
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	leaf_world=world;
	// Same continuous field and base for all touching blocks, including half blocks.
	float height=max(0.0,world.y-INSTANCE_CUSTOM.r);
	float weight=smoothstep(0.0,1.4,height);
	vec3 root=vec3(world.x,INSTANCE_CUSTOM.r,world.z);
	vec2 offset=(world_breeze(world)*0.048+world_passage(root)*0.55)*weight;
	VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(offset.x,0.0,offset.y);
}
#define GAF_WORLD_LEAF_BLOCK
#include "res://materials/world_map_point_kernel.gdshaderinc"
// Map-local lamp position and strength. Match in view space after wind deformation.
uniform vec4 leaf_player_lamp = vec4(0.0);
varying vec3 leaf_to_lamp;
float leaf_block_lamp_gain(vec3 incident, vec3 direction, vec3 offset) {
	float d2 = dot(offset, offset);
	if (d2 < .000001 || dot(direction, offset) < .9999 * sqrt(d2)) return 1.0;
	return gaf_leaf_lamp_gain(incident, leaf_player_lamp.w);
}
#ifdef GAF_WORLD_FOLIAGE_LIGHT
#include "res://materials/world_map_foliage_light.gdshaderinc"
#else
#ifdef GAF_WORLD_DIRECT_CLOUD
#include "res://materials/world_map_direct_cloud.gdshaderinc"
#elif defined(GAF_PORTABLE_LEAF_LAMP)
// The portable preset normally uses the built-in Lambert path without a
// cloud or transmission pass. Keep that response for all other lights.
void light() {
	float front = max(dot(NORMAL, LIGHT), 0.0);
	vec3 incident = LIGHT_COLOR * (ATTENUATION * front / PI);
	if (!LIGHT_IS_DIRECTIONAL && leaf_player_lamp.w > 0.0) {
		incident *= leaf_block_lamp_gain(incident, LIGHT, leaf_to_lamp);
	}
	DIFFUSE_LIGHT += incident;
}
#endif
#endif

void fragment() {
	leaf_to_lamp = (VIEW_MATRIX * vec4(leaf_player_lamp.xyz, 1.0)).xyz - VERTEX;
	vec4 source=texture(atlas,UV)*albedo_tint;
#ifdef GAF_LEAF_ROOF
	float roof_opacity = 1.0;
#endif
#ifdef GAF_PORTABLE_LEAF_LAMP
	// Compare depth against the upright body, not a single plane at its waist.
	// Preserve the original shadow caster, rear leaves and all other geometry.
	bool opening = leaf_opening.w > 0.0;
#ifdef GAF_LEAF_ROOF
	opening = opening || roof_focus.w > 0.0;
#endif
	if (!IN_SHADOW_PASS && opening) {
		vec3 offset = VERTEX - leaf_focus_view;
		vec3 up_view = VIEW_MATRIX[1].xyz;
#ifdef GAF_LEAF_ROOF
		if (roof_min.w > 0.0 && PROJECTION_MATRIX[3][3] > 0.5) {
			// Align the 0.92 m leaf focus with the 0.90 m terrain opening.
			vec3 travel = offset + up_view * 0.02;
			// Sweep through all aligned layers together. Leave the outer
			// feather to the masonry instead of cutting a second hard ring.
			vec2 weights = roof_weights(leaf_world, roof_centre, travel.z);
			weights.y *= roof_block;
			float roof = weights.x;
			if (roof > 0.0) {
				float radius = roof * (2.8 + 0.1 * roof);
				float feather = min(0.54, radius * 0.8);
				roof_opacity = smoothstep(radius - feather, min(3.3, radius + feather), length(travel.xy));
			}
			roof_opacity = max(0.0, roof_opacity - weights.y);
		}
#endif
#ifdef GAF_PORTABLE_CROWN
		// From the 0.92 m focus, follow the boots through the top of the
		// head before rounding the ends. Keep the lateral reach unchanged.
		float height = clamp(offset.y / max(up_view.y, 0.01), -0.68, 0.90);
#else
		float height = clamp(offset.y / max(up_view.y, 0.01), -0.48, 0.60);
#endif
		offset -= up_view * height;
		float facing = smoothstep(0.02, 0.35, offset.z);
		float radius = leaf_opening.w * facing;
#ifdef GAF_GROVE_PLAYER_CUE
		// The 512 px block atlas contains a 16 px pattern at mip 5.
		// Only sample its local coverage for holes ahead of the body.
		if (cue_leaf_fill > 0.0 && source.a < .5 && facing > 0.0) {
			vec2 p = (VERTEX.xy - leaf_focus_view.xy) / vec2(.70, 1.16);
			if (gaf_fill_cue_gap(p, floor(UV * 16.0), cue_leaf_fill * facing)) {
				vec4 leaf = textureLod(cue_leaf_mips, UV, 6.5);
				if (leaf.a > .22) source = vec4(leaf.rgb * albedo_tint.rgb, 1.);
			}
		}
		radius *= 1.0 - tree_cue;
#endif
#ifdef GAF_LEAF_ROOF
		// The actor can still be behind an eave after leaving the room.
		// Use the roof blend for a soft body opening, even in a biome
		// without a brush radius. Leave other instances in this batch alone.
		if (roof_block > 0.5 && PROJECTION_MATRIX[3][3] > 0.5) {
			// Leave room for the arms at the usual 0.48 m brush radius.
			float span = max(1.27 * leaf_opening.w, 0.61 * roof_focus.w);
			// Keep the widest slider setting within the existing roof feather.
			// Use a single rounded opening for hands and gear.
			vec2 gear = VERTEX.xy - leaf_focus_view.xy;
			gear.y -= clamp(gear.y, -0.33 * up_view.y, 0.42 * up_view.y);
			float reach = length(gear * vec2(0.46, 0.65));
			float gear_width = min(span, 0.488 + span * 0.2) * facing;
			float edge = smoothstep(gear_width, gear_width * 1.62 + 0.00001, reach + 0.00001);
			roof_opacity = min(roof_opacity, edge);
			radius = 0.0;
		}
#endif
#ifdef GAF_PORTABLE_CROWN
		// Keep the crown in the opaque pass. Stacked leaves use the same
		// sample so a second layer cannot fill the opening with noise.
		if (radius > 0.0) {
			float span = min(radius * 1.28, radius * 0.48 + 0.385 * facing);
			float width = span * (1.0 - 0.26 * min(1.0, abs(offset.y) * 3.0));
			// Limit stippling to a four-pixel band even when zoomed in.
			float pixel = 2.0 / max(1.0, VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
			float rim = min(0.21 * width, 2.0 * pixel);
			float opacity = smoothstep(width - rim, width + rim + 0.00001, length(offset.xy));
			float rank = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			source.a *= 1.0 - step(opacity, rank);
		}
#else
		float r2 = radius * radius;
		// Equal bias keeps the centre fully covered when the leaf is behind the player.
		source.a *= smoothstep(0.5 * r2, r2 + 0.00001, dot(offset.xy, offset.xy) + 0.00001);
#endif
	}
#endif
	ALBEDO=source.rgb;
#ifdef GAF_WORLD_DIRECT_CLOUD
	cloud_transmission=world_cloud_shade(leaf_world);
#else
	ALBEDO*=world_cloud_shade(leaf_world);
#endif
#ifdef GAF_LEAF_ROOF
	// Keep atlas cutouts separate from the soft opening.
	if (source.a < 0.5 || roof_opacity < 0.001) {
		discard;
	}
	ALPHA = roof_opacity;
#else
	ALPHA=source.a;
	ALPHA_SCISSOR_THRESHOLD=0.5;
#ifdef GAF_WORLD_LEAF_SAMPLING
	ALPHA_ANTIALIASING_EDGE=0.3;
	ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(atlas,0));
#endif
#endif
#ifdef GAF_WORLD_FOLIAGE_LIGHT
	foliage_face = normalize(NORMAL);
	foliage_weight = 1.0;
#endif
	vec3 face=FRONT_FACING ? NORMAL : -NORMAL;
	vec3 up=(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz;
	NORMAL=normalize(mix(face,up,0.16));
	ROUGHNESS=1.0;
	SPECULAR=0.0;
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
