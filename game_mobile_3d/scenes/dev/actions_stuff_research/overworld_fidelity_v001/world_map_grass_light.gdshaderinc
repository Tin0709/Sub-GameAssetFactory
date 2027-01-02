#include "res://materials/world_map_far_terrain_shadow.gdshaderinc"
// Original Mobile response using existing GAF direct-light/cloud helpers.
#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_sun_opening.gdshaderinc"
#define GAF_WORLD_FOLIAGE_LOBE_ONLY
#include "res://materials/world_map_foliage_light.gdshaderinc"
uniform float study_grass_up_weight=0.0;
uniform float study_transmission=0.1248;
#ifdef GAF_SHRUB_DIFFUSE
uniform float shrub_wrap : hint_range(0.,1.) = 0.;
#endif
uniform vec4 study_grass_direct_light = vec4(0.0);
#ifdef GAF_FLOWER_DAYLIGHT_RESPONSE
uniform vec4 petal_sun = vec4(0.0);
uniform float petal_shadow_return = 0.0;
uniform float petal_open_return = 0.0;
uniform float petal_overcast_return = 0.0;
uniform float petal_blue_return = 0.0;
#endif
varying vec3 study_face;
varying float study_tip_weight;
#ifdef GAF_GRASS_SELF_SHADE
// xyz points toward the daylight key. Keep the sky, lamp and other
// directional lights independent of the projected blade cover.
uniform float blade_sky_gain : hint_range(0.0, 2.35) = 1.0;
uniform float blade_tip_sun : hint_range(0.0, 1.0) = 0.0;
uniform vec4 grass_self_shade = vec4(0.0);
uniform vec4 meadow_lamp = vec4(0.0);
#endif
varying float study_cloud;
varying vec3 grass_opening_incident;
// Keep both terrain responses in one interpolator on Mobile.
varying flat vec2 grass_terrain_responses;
varying flat float grass_canopy_ground_ev;
#ifdef GAF_SHRUB_LANTERN_EDGE
uniform float shrub_lantern_edge = 0.0;
varying float shrub_coverage;
#else
varying vec3 grass_canopy_incident;
#endif
float grass_fresnel(float x){float q=1.0-x;float q2=q*q;return q2*q2*q;}
void light(){
	float shadow_attenuation = GAF_RESOLVE_TERRAIN_SHADOW;
	float front=clamp(dot(NORMAL,LIGHT),0.0,1.0);
	float cloud=LIGHT_IS_DIRECTIONAL?study_cloud:1.0;
#ifdef GAF_FLOWER_DAYLIGHT_RESPONSE
	bool flower_key = LIGHT_IS_DIRECTIONAL && (petal_sun.w > 0.0 || petal_shadow_return > 0.0) &&
		dot(mat3(INV_VIEW_MATRIX) * LIGHT, petal_sun.xyz) > .9999;
	float head = 0.0;
	if (flower_key) {
		head = smoothstep(.53, .82, study_tip_weight);
		// Distinguish leaf and stem texels from petals on a shared atlas.
		float leaf = smoothstep(.012, .040, ALBEDO.g - max(ALBEDO.r, ALBEDO.b));
		head *= 1.0 - leaf;
		// Lower tulip facets carry the rose pigment even below the flower-tip mask.
		float rose_pigment = smoothstep(.03, .10, min(ALBEDO.r, ALBEDO.b) - ALBEDO.g);
		float rose_petal = rose_pigment * smoothstep(.26, .57, study_tip_weight);
		if (rose_petal > head) {
			head = mix(head, rose_petal, .85);
		}
	}
	float overcast_weight = 0.0;
	if (petal_overcast_return > 0.0 && head > 0.0) {
		overcast_weight = petal_overcast_return * head * petal_sun.w * (1.0 - smoothstep(.35, .72, cloud));
		// Spread part of the muted key across canted petals, with less sky visible under the canopy.
		float sky = mix(.30, 1.0, study_canopy_sky_at_root);
		float shelter = mix(.55, 1.0, smoothstep(.20, .80, shadow_attenuation));
		float incident = dot(LIGHT_COLOR, vec3(.2126, .7152, .0722)) / PI;
		DIFFUSE_LIGHT += vec3(1.076, .990, .884) * (incident * sky * shelter * .42 * overcast_weight);
	}
	if (petal_shadow_return > 0.0 && shadow_attenuation < .78 && head > 0.0) {
		// The local return tapers through the geometric penumbra and under the canopy.
		float shade = 1.0 - smoothstep(.12, .72, shadow_attenuation);
		// Preserve returned light through the flower's geometric penumbra.
		shade += .45 * smoothstep(.22, .42, shadow_attenuation) *
			(1.0 - smoothstep(.48, .78, shadow_attenuation));
		float canopy = mix(.30, 1.0, study_canopy_sky_at_root);
		float incident = dot(LIGHT_COLOR, vec3(.2126, .7152, .0722)) / PI;
		vec3 bounced_tint = vec3(1.076, .990, .884);
		DIFFUSE_LIGHT += bounced_tint * (incident * canopy * mix(.48, 1.0, cloud) *
			shade * head * petal_shadow_return);
	}
#endif
#ifdef GAF_GRASS_SELF_SHADE
	// Residual beam tint vanishes in full shadow. Return a little open
	// sky to the tips while preserving the dark contact at the roots.
	bool blade_key = tinted_grass && LIGHT_IS_DIRECTIONAL && grass_self_shade.w > 0.0 &&
			dot(mat3(INV_VIEW_MATRIX) * LIGHT, grass_self_shade.xyz) > .9999;
	if (blade_key) {
		float cover = 1.0 - smoothstep(.06, .79, shadow_attenuation);
		float sky = cover * grass_self_shade.w * (.28 + .72 * study_tip_weight) * cloud;
		vec3 sky_tint = vec3(.018, .086, .32);
#ifdef GAF_MEADOW_SKY
		// Keep sunlight, point lights and the soil independent. Only the
		// residual daylight on the tinted fans borrows the turf hue.
		if (cp16_blade > 0) sky_tint = vec3(.083, .101, .123);
#endif
		DIFFUSE_LIGHT += sky_tint * sky * blade_sky_gain;
	}
#endif
	float ground_fill = 1.0;
	if (LIGHT_IS_DIRECTIONAL && gaf_ground_shadow_fill_reduction.x > 0.0) {
		ground_fill = gaf_ground_shadow_fill_multiplier(gaf_ground_shadow_fill_reduction.x, shadow_attenuation);
	}
	vec3 shade_fill = gaf_shadow_diffuse(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX,
		shadow_attenuation, cloud, sqrt(front), .82);
	if (gaf_grass_terrace_shadow_state.z > 0.0 && shade_fill.g > 0.0) {
		ground_fill *= mix(1.0, grass_terrain_responses.x, gaf_terrace_shadow_weight(shadow_attenuation));
	}
	vec2 canopy_delta = vec2(0.0);
	if (gaf_canopy_ground_fill.x > 0.0 && shade_fill.g > 0.0 &&
			grass_canopy_ground_ev != 0.0 && shadow_attenuation < .58) {
		canopy_delta = gaf_canopy_ground_delta(grass_canopy_ground_ev, shadow_attenuation);
	}
	float shade_fill_scale = 1.0;
#ifndef GAF_SHRUB_LANTERN_EDGE
	if (gaf_turf_cast_shade_fill.y > 0.0 && shade_fill.g > 0.0 && shadow_attenuation < .47 && tinted_grass) {
		shade_fill_scale -= gaf_turf_cast_shade_fill.y *
			gaf_turf_open_cast_shade(shadow_attenuation, study_canopy_sky_at_root, grass_terrain_responses.y);
	}
#endif
	DIFFUSE_LIGHT += shade_fill * (ground_fill * (1.0 + canopy_delta.y) * shade_fill_scale);
#ifndef GAF_SHRUB_LANTERN_EDGE
	DIFFUSE_LIGHT += grass_canopy_incident * canopy_delta.x;
	if (grass_terrain_responses.y > 0.0 && shade_fill.g > 0.0 && shadow_attenuation < .58) {
		float coverage = grass_terrain_responses.y * gaf_terrace_shadow_weight(shadow_attenuation);
		vec3 reduction = gaf_near_wall_fill.w * shade_fill * ground_fill + gaf_near_wall_fill.z * grass_canopy_incident;
		DIFFUSE_LIGHT -= reduction * coverage;
	}
#endif
	float opening_fill = gaf_diffuse_opening_weight(LIGHT_IS_DIRECTIONAL, LIGHT, LIGHT_COLOR, INV_VIEW_MATRIX, shadow_attenuation * cloud);
	if (opening_fill > 0.0) {
		DIFFUSE_LIGHT += grass_opening_incident * (0.65 * opening_fill);
	}
	// Preserve the fill above when the key cannot contribute to direct lighting.
	if (shadow_attenuation > 0.0 && cloud > 0.0) {
		float point_transfer = gaf_point_transfer(LIGHT_IS_DIRECTIONAL, LIGHT, SCREEN_UV, FRAGCOORD.z,
			INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, LIGHT_COLOR.b);
		vec3 response = vec3(front);
#ifndef GAF_GRASS_FORCE_LAMBERT
		bool burley = true;
#ifdef GAF_FLOWER_LANTERN_LAMBERT
		// White petals in the captured Forest follow the cosine response for the player lamp.
		burley = point_transfer >= 1.0 || !gaf_is_player_point(LIGHT_IS_DIRECTIONAL, LIGHT_COLOR.b);
#endif
		if (burley) {
			float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			float lh = clamp(dot(LIGHT, normalize(LIGHT + VIEW)), 0.0, 1.0);
			float grazing = 2.0 * ROUGHNESS * lh * lh - 0.5;
			response *= (1.0 + grazing * grass_fresnel(nv)) * (1.0 + grazing * grass_fresnel(front));
		}
#endif
#ifdef GAF_GRASS_SELF_SHADE
		// At hip height the light hits the upper parts of a fan at grazing
		// incidence. Borrow a fraction of its footprint's cosine response.
		// This stays inside the light pass for range, occlusion and dimming.
		if (!LIGHT_IS_DIRECTIONAL && tinted_grass && meadow_lamp.w > 0.0) {
			vec3 offset = meadow_lamp.xyz - foliage_world;
			vec3 axis = offset * inversesqrt(max(dot(offset, offset), .0001));
			vec3 delta = axis - mat3(INV_VIEW_MATRIX) * LIGHT;
			// Reject lights on other axes without a hard threshold at the edge.
			float match_light = 1.0 - smoothstep(.000025, .0004, dot(delta, delta));
			float rise = max(0.0, meadow_lamp.y - grass_support_cell.z);
			float bed = rise * inversesqrt(max(.0001, rise * rise + dot(offset.xz, offset.xz)));
			float missing = max(0.0, bed - front);
			float tip = .32 * bed * smoothstep(.02, .65, study_tip_weight);
			response += meadow_lamp.w * match_light * (missing * vec3(1., .95, .83) + tip * vec3(1.12, 1., .76));
		}
#endif
		// Reinforce the existing diffuse response where the Sun reaches the blades.
		if (tinted_grass && study_grass_direct_light.w > 0.0 && LIGHT_IS_DIRECTIONAL &&
				dot(normalize(mat3(INV_VIEW_MATRIX) * LIGHT), study_grass_direct_light.xyz) > .9999) {
			float open_sun = smoothstep(.54, .87, shadow_attenuation) * smoothstep(.42, .80, cloud);
			response *= exp2(study_grass_direct_light.w * open_sun);
		}
		if (LIGHT_IS_DIRECTIONAL) {
			response += world_foliage_lobe(study_face, LIGHT, VIEW, front, study_tip_weight, study_transmission);
#ifdef GAF_MEADOW_WRAP
			if (cp16_blade > 0 && tinted_grass && (grass_support_cell.w == 1. || grass_support_cell.w == 3.)) {
				response += gaf_meadow_wrap(LIGHT, study_face, front, (mat3(INV_VIEW_MATRIX) * LIGHT).y, clamp(study_tip_weight, 0., 1.));
			}
#endif
		}
#ifdef GAF_FLOWER_DAYLIGHT_RESPONSE
		if (flower_key && petal_sun.w > 0.0) {
			vec3 world_light = mat3(INV_VIEW_MATRIX) * LIGHT;
			// Blend toward a wider diffuse response on the flower heads.
			float broad_diffuse = .65 * front + .35 * max(world_light.y, 0.0);
			response = mix(response, vec3(broad_diffuse), head * petal_sun.w);
		}
#endif
#ifdef GAF_SHRUB_DIFFUSE
		// A block of leaves exposes upward-facing leaflets even on a side
		// face. Keep its top, the lower core and the actual light attenuation.
		vec3 up=vec3(INV_VIEW_MATRIX[0].y,INV_VIEW_MATRIX[1].y,INV_VIEW_MATRIX[2].y);
		float crown=mix(.39,1.,study_tip_weight);
		float side=1.-clamp(abs(dot(up,NORMAL)),0.,1.);
		response=mix(response,vec3(max(0.,dot(up,LIGHT))),
			shrub_wrap*side*crown*(LIGHT_IS_DIRECTIONAL?.45:.28));
#endif
#ifdef GAF_SHRUB_LANTERN_EDGE
		// Preserve AA coverage and suppress only the carried lamp on partially covered leaf edges.
		if (shrub_lantern_edge > 0.0 && point_transfer < 1.0 && gaf_is_player_point(LIGHT_IS_DIRECTIONAL, LIGHT_COLOR.b)) {
			float edge = 1.0 - smoothstep(.08, .86, shrub_coverage);
			response *= 1.0 - shrub_lantern_edge * edge;
		}
#endif
		float gain = gaf_opening_gain(LIGHT_IS_DIRECTIONAL, shadow_attenuation * cloud);
		vec3 diffuse_color = LIGHT_COLOR * gain;
#ifdef GAF_GRASS_SELF_SHADE
		if (blade_key) {
			float low = 1.0 - study_tip_weight;
			float shelter = 1.0 - smoothstep(.23, .78, shadow_attenuation * cloud);
			// Dense blades screen the warm beam most near the soil. The
			// residual beam in a cast shadow shifts toward diffuse skylight.
			vec3 absorbed = mix(vec3(.13, .09, .01), vec3(.59, .47, .24), low);
			absorbed = mix(absorbed, vec3(.76, .48, .04), shelter);
			diffuse_color *= vec3(1.0) - absorbed * grass_self_shade.w;
			// Warm exposed tips only. Reuse cloud and shadow visibility.
			float tip_sun = blade_tip_sun * grass_self_shade.w * study_tip_weight * (1.0 - shelter);
			diffuse_color *= vec3(1.0) + vec3(1.0, .53, .14) * tip_sun;
		}
#endif
		if (tinted_grass && gaf_turf_shade_key.w > 0.0) {
			diffuse_color *= gaf_turf_shade_scale(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX,
				shadow_attenuation, ALBEDO, diffuse_color);
		}
		float turf_sun = gaf_turf_sun_weight(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX, shadow_attenuation * cloud);
		if (tinted_grass && turf_sun > 0.0) {
			diffuse_color *= gaf_diffuse_chroma_scale(ALBEDO, diffuse_color,
				vec3(gaf_turf_sun_lobe.y, 1.0, gaf_turf_sun_blue.y), turf_sun) * (1.0 + gaf_turf_sun_lobe.w * turf_sun);
		}
		// The identity transfer is returned for non-lantern lights and other cameras.
		if (tinted_grass && gaf_lantern_grass_tone > 0.0 && point_transfer < 1.0 && gaf_is_player_point(LIGHT_IS_DIRECTIONAL, LIGHT_COLOR.b)) {
			diffuse_color *= gaf_diffuse_chroma_scale(ALBEDO, LIGHT_COLOR, vec3(1.247, 1.0, 1.078), gaf_lantern_grass_tone);
		}
		float patch_scale = gaf_projected_patch_scale(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX,
			cloud, shadow_attenuation, .58);
#ifdef GAF_FLOWER_DAYLIGHT_RESPONSE
		if (flower_key && petal_open_return > 0.0 && head > 0.0) {
			float open_weight = petal_open_return * head * petal_sun.w *
				smoothstep(.55, .93, shadow_attenuation) * smoothstep(.30, .80, cloud);
			if (open_weight > 0.0) {
				// Match the old diffuse energy at a representative sun-facing angle.
				// The transferred energy keeps the sky/ground tint on tilted petals.
				const vec3 luma = vec3(.2126, .7152, .0722);
				const vec3 return_tint = vec3(1.098, .985, .829);
				float previous_at_anchor = .65 * .70 + .35 * max(petal_sun.y, 0.0);
				float returned = previous_at_anchor - .34 * .70;
				float direct_scale = shadow_attenuation * cloud * patch_scale / PI;
				DIFFUSE_LIGHT += return_tint * (dot(diffuse_color, luma) * returned * open_weight * direct_scale);
				response = mix(response, vec3(.34 * front), open_weight);
			}
		}
		if (overcast_weight > 0.0) {
			response *= 1.0 - .65 * overcast_weight;
		}
		if (petal_blue_return > 0.0 && flower_key && head > 0.0 && shadow_attenuation > .53
				&& cloud > .18 && cloud < .91) {
			float blue_balance = (ALBEDO.b - max(ALBEDO.g, ALBEDO.r)) / max(ALBEDO.b, .001);
			float blue_pigment = smoothstep(.16, .42, blue_balance);
			if (blue_pigment > 0.0) {
				// Transfer part of the key at the projected light edge into a broader return.
				float beam_edge = smoothstep(.18, .37, cloud) * (1.0 - smoothstep(.58, .91, cloud));
				float sky_access = mix(.55, 1.0, study_canopy_sky_at_root);
				float amount = petal_blue_return * head * blue_pigment * petal_sun.w * sky_access
					* beam_edge * smoothstep(.53, .93, shadow_attenuation);
				vec3 weights = ALBEDO * vec3(.2126, .7152, .0722);
				vec3 return_light = diffuse_color * vec3(1.07, 1.02, .89);
				return_light *= dot(diffuse_color, weights) / max(dot(return_light, weights), .00001);
				float centered_response = .65 * .66 + .35 * max(petal_sun.y, 0.0);
				float incident = shadow_attenuation * cloud * patch_scale / PI;
				DIFFUSE_LIGHT += return_light * (centered_response * amount * incident);
				response *= 1.0 - amount;
			}
		}
#endif
		DIFFUSE_LIGHT += response * diffuse_color * (shadow_attenuation * point_transfer * cloud * patch_scale / PI);
	}
}
