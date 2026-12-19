shader_type spatial;
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
#if defined(GAF_WORLD_LEAF_SAMPLING) || defined(GAF_LEAF_ROOF_COVERAGE)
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
#ifdef GAF_LEAF_ROOF
#include "res://materials/world_map_roof_opening.gdshaderinc"
#endif
#endif
void vertex() {
#ifdef GAF_PORTABLE_LEAF_LAMP
	leaf_focus_view = (VIEW_MATRIX * vec4(leaf_opening.xyz, 1.0)).xyz;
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
#ifdef GAF_LEAF_ROOF_COVERAGE
	float roof_coverage = 1.0;
#endif
	leaf_to_lamp = (VIEW_MATRIX * vec4(leaf_player_lamp.xyz, 1.0)).xyz - VERTEX;
	vec4 source=texture(atlas,UV)*albedo_tint;
#ifdef GAF_PORTABLE_LEAF_LAMP
	// Compare depth against the upright body, not a single plane at its waist.
	// Preserve the original shadow caster, rear leaves and all other geometry.
	if (!IN_SHADOW_PASS && leaf_opening.w > 0.0) {
		vec3 offset = VERTEX - leaf_focus_view;
		vec3 up_view = VIEW_MATRIX[1].xyz;
#ifdef GAF_LEAF_ROOF
		if (roof_min.w > 0.0 && PROJECTION_MATRIX[3][3] > 0.5) {
			// Align the 0.92 m leaf focus with the 0.90 m terrain opening.
			vec3 travel = offset + up_view * 0.02;
			float roof = roof_opening(leaf_world, travel.z, length(travel.xy));
			// Open matching screen samples through every layer. An alpha
			// multiplier alone makes opaque leaves vanish at half weight.
			float rank = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
#ifdef GAF_LEAF_ROOF_COVERAGE
			float samples = (1.0 - roof) * 2.0;
			roof_coverage = 0.5 * (floor(samples) + (fract(samples) > rank ? 1.0 : 0.0));
#else
			if (roof > rank) {
				source.a = 0.0;
			}
#endif
		}
#endif
		float height = clamp(offset.y / max(up_view.y, 0.01), -0.48, 0.60);
		offset -= up_view * height;
		float radius = leaf_opening.w * smoothstep(0.02, 0.35, offset.z);
		float r2 = radius * radius;
		// Equal bias keeps the centre fully covered when the leaf is behind the player.
		source.a *= smoothstep(0.5 * r2, r2 + 0.00001, dot(offset.xy, offset.xy) + 0.00001);
	}
#endif
	ALBEDO=source.rgb;
#ifdef GAF_WORLD_DIRECT_CLOUD
	cloud_transmission=world_cloud_shade(leaf_world);
#else
	ALBEDO*=world_cloud_shade(leaf_world);
#endif
#ifdef GAF_LEAF_ROOF_COVERAGE
	ALPHA = source.a >= 0.5 ? roof_coverage : 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.001;
	ALPHA_ANTIALIASING_EDGE = roof_coverage == 0.5 ? 0.499 : 0.0;
	ALPHA_TEXTURE_COORDINATE = FRAGCOORD.xy;
#else
	ALPHA=source.a;
	ALPHA_SCISSOR_THRESHOLD=0.5;
#endif
#ifdef GAF_WORLD_LEAF_SAMPLING
	ALPHA_ANTIALIASING_EDGE=0.3;
	ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(atlas,0));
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
