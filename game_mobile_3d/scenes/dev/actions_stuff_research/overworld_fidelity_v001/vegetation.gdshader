shader_type spatial;
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
#ifdef GAF_LAB_GRASS_STENCIL
// Keep the filtered leaf mask and depth test, but only the visible grass
// should apply alpha-to-coverage. Reapplying it here darkens MSAA edges.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 123;
uniform vec4 lab_grass_stencil_window;
#elif defined(GAF_GRASS_EDGE_SAMPLING)
render_mode cull_disabled, diffuse_burley, specular_disabled, alpha_to_coverage_and_one;
#else
render_mode cull_disabled, diffuse_burley, specular_disabled;
#endif
#include "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_splay.gdshaderinc"
#include "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_wind.gdshaderinc"
#ifdef GAF_LAB_GRASS_SLAM
#include "res://materials/mechanic_lab_grass_slam.gdshaderinc"
#endif
varying vec3 foliage_world;
uniform bool tinted_grass=false;
#ifdef GAF_GRASS_GRAZING
uniform float grass_grazing : hint_range(0.,1.) = 0.;
#ifdef GAF_GRASS_GRAZING
uniform float grass_samples = 0.;
#endif
#endif
#ifdef GAF_REFERENCE_GRASS_LIGHTING
#include "res://materials/world_map_replay_bounce.gdshaderinc"
#include "res://materials/world_map_local_diffuse.gdshaderinc"
#include "res://materials/world_map_turf_ambient.gdshaderinc"
#ifdef GAF_MEADOW_SUPPORT
varying flat vec4 grass_support_cell;
#else
varying flat vec3 grass_support_cell;
#endif
varying flat float study_canopy_sky_at_root;
#include "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/world_map_grass_light.gdshaderinc"
#ifdef GAF_FLOWER_DAYLIGHT_RESPONSE
uniform vec4 petal_sky_tint = vec4(0.0);
#endif
#include "res://materials/world_map_spruce_sky.gdshaderinc"
#include "res://materials/world_map_local_diffuse_field.gdshaderinc"
#include "res://materials/world_map_player_contact.gdshaderinc"
#include "res://materials/world_map_regional_sky.gdshaderinc"
#include "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/graphics_review_v001/grass_normal_v001/world_normal.gdshaderinc"
uniform sampler2D study_ground_sky : filter_nearest, repeat_disable;
uniform vec2 study_ground_sky_origin;
uniform vec3 study_ground_sky_scale = vec3(1.0);
uniform float study_ground_sky_mix = 0.0;
uniform float study_twilight_ground_ambient = 1.0;
uniform vec3 study_grass_shade_color = vec3(0.0);
uniform float study_grass_root_tone = 0.0;
uniform vec2 study_grass_ground_tone = vec2(0.0);
uniform vec2 study_grass_root_palette = vec2(0.0);
#include "res://materials/world_map_grass_contact.gdshaderinc"
uniform sampler2DArray study_grass_root_tiles : source_color, filter_linear_mipmap, repeat_enable;
uniform float study_grass_sky_height = 0.0;
uniform float study_grass_night_albedo = 0.0;
uniform float study_grass_shadow_height = 1.0;
uniform float study_grass_shadow_tip_taper = 0.0;
uniform float study_grass_shadow_footprint = 1.0;
uniform float study_grass_shadow_wind = 1.0;
uniform float study_grass_sunlight_stability = 0.0;
varying vec3 study_cloud_position;
varying flat vec4 study_ground_sky_at_root;
varying flat float study_raw_canopy_sky;
varying flat vec3 study_day_bounce_at_root;

vec3 grass_day_bounce(vec2 world_position) {
	if (dot(day_bounce_key.rgb, vec3(1.0)) <= 0.0) return vec3(0.0);
	ivec2 extent = ivec2(day_bounce_roots.zw);
	ivec2 cell = ivec2(floor(world_position - day_bounce_roots.xy));
	if (any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, extent))) return vec3(0.0);
	return gaf_day_bounce(day_bounce_grass_start + cell.y * extent.x + cell.x);
}

vec4 grass_ground_sky(vec2 world_position) {
	ivec2 cell = ivec2(floor(world_position - study_ground_sky_origin));
	ivec2 extent = textureSize(study_ground_sky, 0);
	if (any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, extent))) {
		return vec4(0.0);
	}
	vec4 incident = texelFetch(study_ground_sky, cell, 0);
	if (regional_sky_state.x > 0.0 && incident.a > 0.0 &&
			all(equal(study_ground_sky_origin, regional_sky_roots.xy)) &&
			all(equal(extent, ivec2(regional_sky_roots.zw)))) {
		int receiver = int(regional_sky_state.y) + cell.y * extent.x + cell.x;
		incident.rgb = gaf_regional_sky(incident.rgb, study_ground_sky_scale, world_position, receiver);
	}
	if (night_sky_state.x > 0.0 && incident.a > 0.0 &&
			all(equal(study_ground_sky_origin, night_sky_roots.xy)) &&
			all(equal(extent, ivec2(night_sky_roots.zw)))) {
		int receiver = night_sky_grass_start + cell.y * extent.x + cell.x;
		incident.rgb = gaf_night_sky(incident.rgb, receiver);
	}
	return incident;
}
#endif
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
#ifdef GAF_FOLIAGE_COLOR_MIPS
uniform sampler2D foliage_color_mips : filter_linear_mipmap, repeat_disable;
#endif
#ifdef GAF_GRASS_EDGE_SAMPLING
#ifdef GAF_GRASS_COVERAGE_MIPS
uniform sampler2D edge_atlas : filter_linear_mipmap, repeat_disable;
#else
uniform sampler2D edge_atlas : filter_linear, repeat_disable;
#endif
#endif
uniform sampler2D mre_map : filter_nearest, repeat_disable;
uniform sampler2D interaction_field : filter_linear, repeat_disable;
uniform sampler2D interaction_previous : filter_linear, repeat_disable;
uniform sampler2D ground_atlas : source_color, filter_nearest, repeat_disable;
uniform vec4 ground_uv=vec4(0.0);
uniform bool has_mre=false;
uniform bool native_grass_albedo=false;
uniform vec3 base_tint=vec3(0.0);
uniform vec3 tip_tint=vec3(0.0);
uniform float cutoff=0.3333;
uniform float wind_time=0.0;
uniform float wind_intensity=0.0;
uniform vec2 wind_direction=vec2(1.0,0.0);
uniform float frequency=0.375;
uniform float interaction_alpha=1.0;
uniform float interaction_strength=1.0;
uniform float field_extent=34.0;
// For streamed maps, the spring texture covers a small area around the actor.
uniform vec2 interaction_center=vec2(0.0);
uniform float lighting_grade=1.0;
// Optional map-cell constraint; legacy private meadow keeps its original path.
uniform bool cell_limited_motion=false;
uniform bool splayed_rest_motion=false;
uniform bool ground_mask_enabled=false;
uniform sampler2D ground_coverage_map : filter_nearest, repeat_disable;
uniform vec2 ground_coverage_origin=vec2(0.0);
uniform vec2 ground_coverage_extent=vec2(1.0);
#ifdef GAF_REFERENCE_GRASS_LIGHTING
uniform float grass_step_coverage = 0.0;
#endif
varying float height_fraction;
varying vec3 root_color;
varying vec3 wrapped_normal_world;
void vertex(){
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	// The patch origin stays in its own cell while the blades bend.
#ifdef GAF_MEADOW_SUPPORT
	grass_support_cell = vec4(floor(MODEL_MATRIX[3].xz), MODEL_MATRIX[3].y, floor(INSTANCE_CUSTOM.b));
#else
	grass_support_cell = vec3(floor(MODEL_MATRIX[3].xz), MODEL_MATRIX[3].y);
#endif
	grass_terrain_responses = vec2(1.0, 0.0);
	if (!IN_SHADOW_PASS && gaf_grass_terrace_shadow_state.z > 0.0 &&
			distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= .005) {
		grass_terrain_responses.x = gaf_terrace_shadow_fill(MODEL_MATRIX[3].xz);
	}
	if (!IN_SHADOW_PASS && tinted_grass) {
		grass_terrain_responses.y = gaf_near_wall_strength(MODEL_MATRIX[3].xz);
	}
	study_ground_sky_at_root = study_ground_sky_mix > 0.0 ? grass_ground_sky(MODEL_MATRIX[3].xz) : vec4(0.0);
	if (tinted_grass && !IN_SHADOW_PASS) {
		study_ground_sky_at_root.rgb *= gaf_local_diffuse_field_gain(
			MODEL_MATRIX[3].xyz, INV_VIEW_MATRIX[3].xyz, gaf_local_diffuse_field_strength.y);
	}
	study_raw_canopy_sky = gaf_spruce_sky(MODEL_MATRIX[3].xyz, INV_VIEW_MATRIX[3].xyz);
	study_canopy_sky_at_root = gaf_ground_canopy_sky(study_raw_canopy_sky);
	grass_canopy_ground_ev = !IN_SHADOW_PASS && tinted_grass && gaf_canopy_ground_fill.x > 0.0
		? gaf_canopy_ground_ev(study_canopy_sky_at_root) : 0.0;
	study_day_bounce_at_root = grass_day_bounce(MODEL_MATRIX[3].xz);
#endif
	// Full float custom attribute: normalized height, blade height, phase, response.
	float u=CUSTOM0.x;
	float h=CUSTOM0.y;
	height_fraction=u;
	vec3 root=(MODEL_MATRIX*vec4(UV2.x,0.0,UV2.y,1.0)).xyz;
	vec2 direction=normalize(wind_direction);
	float spatial=dot(root.xz,direction);
	float phase=CUSTOM0.z+spatial*0.6283185+INSTANCE_CUSTOM.r;
	vec2 bend=vec2(0.0);
	float cast_wind = 1.0;
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	if (tinted_grass && IN_SHADOW_PASS && PROJECTION_MATRIX[3][3] > .5) {
		cast_wind = study_grass_shadow_wind;
	}
#endif
	if(!review_source_wind){
		bend=direction*(0.28*sin(wind_time*frequency*6.2831853+phase)+0.055*sin(wind_time*6.2831853*0.625+spatial*0.34));
		bend+=vec2(-direction.y,direction.x)*0.025*sin(wind_time*6.2831853*0.25+phase);
		bend*=wind_intensity*CUSTOM0.w*cast_wind;
	}
	vec2 field_uv=(root.xz-interaction_center+vec2(field_extent*0.5))/field_extent;
	float inside=step(0.0,field_uv.x)*step(field_uv.x,1.0)*step(0.0,field_uv.y)*step(field_uv.y,1.0);
	vec2 contact=mix(textureLod(interaction_previous,field_uv,0.0).rg,textureLod(interaction_field,field_uv,0.0).rg,interaction_alpha)*inside;
	bend+=contact*interaction_strength;
	float theta=min(length(bend),0.75);
	vec2 heading=bend/max(length(bend),0.000001);
	float planar=h*(1.0-cos(theta*u))/max(theta,0.000001);
	float vertical=h*sin(theta*u)/max(theta,0.000001)-h*u;
	if(theta<0.0001){planar=0.5*h*theta*u*u;vertical=-h*theta*theta*u*u*u/6.0;}
	vec3 world_offset=vec3(heading.x*planar,vertical,heading.y*planar);
	if(splayed_rest_motion){
		world_offset=gaf_grass_rest_arc(normalize(MODEL_NORMAL_MATRIX*NORMAL),heading,planar,vertical);
	}
	if(review_source_wind && wind_intensity>0.0){
		world_offset+=cast_wind*gaf_source_grass_wind((MODEL_MATRIX*vec4(VERTEX,1.0)).xyz,root,wind_time);
	}
	if(cell_limited_motion){
		world_offset*=INSTANCE_CUSTOM.a;
		vec3 target=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz+world_offset;
		target.xz=clamp(target.xz,INSTANCE_CUSTOM.gb-vec2(0.48),INSTANCE_CUSTOM.gb+vec2(0.48));
		world_offset=target-(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	}
#ifdef GAF_LAB_GRASS_SLAM
	if (lab_grass_blast.w > 0.0) {
		vec3 rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		world_offset += lab_grass_blast_bend(root, rest.y + world_offset.y - root.y);
	}
	if (lab_grass_slam_rim.y > 0.0) {
		float blade_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y + world_offset.y - root.y;
		world_offset += lab_grass_slam_bend(root, blade_height);
	}
#endif
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(world_offset,0.0)).xyz;
#ifdef GAF_LAB_GRASS_STENCIL
	// Compensate for depth quantization between the two vegetation pipelines.
	VERTEX += (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.001, 0.0)).xyz;
#endif
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	// Only the orthographic shadow draw uses the corrected blade height.
	if (tinted_grass && IN_SHADOW_PASS && PROJECTION_MATRIX[3][3] > .5) {
		if (study_grass_shadow_tip_taper > 0.0 && u > .45) {
			// Pull the tip down in the caster while preserving the lower blade silhouette.
			VERTEX.y -= h * study_grass_shadow_tip_taper * (u - .45) * smoothstep(.45, .65, u);
		}
		VERTEX.y *= study_grass_shadow_height;
		if (study_grass_shadow_footprint < 1.0) {
			VERTEX.xz = mix(UV2.xy, VERTEX.xz, study_grass_shadow_footprint);
		}
	}
#endif
	foliage_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	// Retain part of the rest position for the patterned sun on moving blades.
	study_cloud_position = foliage_world - world_offset * study_grass_sunlight_stability;
#endif
#ifndef GAF_REFERENCE_GRASS_LIGHTING
	if(tinted_grass)NORMAL=normalize(NORMAL*0.35+vec3(0.0,0.65,0.0));
#endif
	wrapped_normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec2 root_uv = vec2(root.x, -root.z);
	float palette_mix = 0.0;
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	if (tinted_grass && !IN_SHADOW_PASS) {
		palette_mix = study_grass_root_palette.x;
	}
#endif
	if (palette_mix < 1.0) {
		root_color = textureLod(ground_atlas, mix(ground_uv.xy, ground_uv.zw, fract(root_uv)), 0.0).rgb;
	}
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	if (palette_mix > 0.0) {
		// Layer 5 is the alternate grass top in the terrain array.
		vec3 top_color = textureLod(study_grass_root_tiles, vec3(root_uv, 5.0), 0.0).rgb;
		root_color = palette_mix >= 1.0 ? top_color : mix(root_color, top_color, palette_mix);
	}
#endif
}
void fragment(){
	vec4 texel=texture(atlas,UV);

	vec3 color=texel.rgb;
#ifdef GAF_FOLIAGE_COLOR_MIPS
	if (!IN_SHADOW_PASS) {
		vec2 dx = dFdx(UV);
		vec2 dy = dFdy(UV);
		vec2 atlas_size = vec2(textureSize(foliage_color_mips, 0));
		float footprint = max(length(dx * atlas_size), length(dy * atlas_size));
		float amount = 0.5 * smoothstep(.72, 1.60, footprint);
		if (amount > 0.0) {
			vec4 filtered = textureGrad(foliage_color_mips, UV, dx, dy);
			color = mix(color, filtered.rgb / max(filtered.a, .03), amount * smoothstep(.035, .15, filtered.a));
		}
	}
#endif
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	// Flowers and broad leaves use their mesh normals for direct light.
	study_face=normalize(NORMAL);
#endif
	if(tinted_grass){
		// Preserve the authored upward grass normals on both sides, as in the
		// existing lab. Automatic backface flipping otherwise makes dark stripes.
		vec3 world_normal=wrapped_normal_world;
#ifdef GAF_REFERENCE_GRASS_LIGHTING
		study_face=normalize(mat3(VIEW_MATRIX)*(FRONT_FACING?world_normal:-world_normal));
		world_normal=gaf_foliage_world_normal(world_normal,study_grass_up_weight);
#endif
		NORMAL=normalize(mat3(VIEW_MATRIX)*world_normal);
		if (!native_grass_albedo) {
			color=mix(base_tint,tip_tint,clamp(height_fraction,0.0,1.0))*(vec3(0.65)+0.35*texel.rgb);
		}
		color=mix(root_color,color,smoothstep(0.0,0.18,height_fraction));
#ifdef GAF_REFERENCE_GRASS_LIGHTING
		if (max(study_grass_ground_tone.x, study_grass_ground_tone.y) > 0.0 &&
				height_fraction < 0.74 && !IN_SHADOW_PASS) {
			const vec3 ground_luma = vec3(0.2126, 0.7152, 0.0722);
			float base = dot(color, ground_luma);
			float turf_luma = dot(root_color, ground_luma);
			if (turf_luma > 0.00001) {
				vec3 turf_tone = root_color * (base / turf_luma);
				float blend = study_grass_ground_tone.x * (1.0 - smoothstep(0.12, 0.74, height_fraction));
				color = mix(color, turf_tone, blend);
				color *= exp2(-study_grass_ground_tone.y * (1.0 - smoothstep(0.03, 0.52, height_fraction)));
			}
		}
		if (study_grass_root_tone > 0.0 && height_fraction < 0.62) {
			// Calibrated against adjacent terrain and foliage in the Forest
			// G-buffer. Preserve luminance and taper towards the blade tip.
			const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
			vec3 ground_tone = color * vec3(0.91, 1.0, 1.25);
			ground_tone *= dot(color, luma) / max(dot(ground_tone, luma), 0.000001);
			float tone_mix = study_grass_root_tone * (1.0 - smoothstep(0.19, 0.62, height_fraction));
			color = mix(color, ground_tone, tone_mix);
		}
		if (study_grass_night_albedo > 0.0) {
			float tip = smoothstep(0.0, 0.58, height_fraction);
			float above_root = smoothstep(0.03, 0.23, height_fraction);
			color *= mix(1.0, mix(0.75, 0.62, tip), study_grass_night_albedo * above_root);
		}
#endif
	}
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	float dawn_turf = tinted_grass ? gaf_dawn_turf_weight(foliage_world, CAMERA_POSITION_WORLD) : 0.0;
	color = gaf_dawn_turf_chroma(color, vec3(1.21, 1.0, 1.08), 0.68 * dawn_turf);
	if (tinted_grass && !IN_SHADOW_PASS) {
		if (study_grass_root_palette.y > 0.0) {
			color *= gaf_grass_root_attenuation(height_fraction, study_grass_root_palette.y);
		}
		color *= gaf_grass_blade_color(height_fraction);
	}
#endif
	ALBEDO=color;ALPHA=texel.a;ALPHA_SCISSOR_THRESHOLD=cutoff;
#ifdef GAF_GRASS_EDGE_SAMPLING
	// Filter coverage from the same atlas, separately from the nearest color.
	// Retain the original binary shape for the shadow-map pass.
	ALPHA_ANTIALIASING_EDGE=-1.0;
	if(!IN_SHADOW_PASS){
#ifdef GAF_GRASS_COVERAGE_MIPS
		vec2 size = vec2(textureSize(edge_atlas, 0));
		vec2 dx = dFdx(UV) * size;
		vec2 dy = dFdy(UV) * size;
		float footprint = sqrt(max(dot(dx, dx), dot(dy, dy)));
		float weight = smoothstep(1.08, 2.30, footprint);
		// Grow the sample footprint only once a texel is smaller than a pixel.
		float lod = .95 * weight * clamp(log2(max(footprint, 1.0)) - .22, 0.0, 1.65);
		ALPHA = textureLod(edge_atlas, UV, lod).r;
#ifdef GAF_GRASS_GRAZING
		// A tilted card can collapse into a bright thread. The normalized
		// area drops only for narrow projections, not for ordinary zoom.
		// Keep resolved blades, the shadow silhouette and perspective intact.
		if (PROJECTION_MATRIX[3][3] > .5) {
			float shape = 2.0 * abs(dx.x*dy.y - dx.y*dy.x) / max(.000001, dot(dx,dx) + dot(dy,dy));
			float thread = (1.0 - smoothstep(.265, .56, shape)) * smoothstep(.33, 1.02, footprint);
			ALPHA *= 1.0 - grass_grazing * thread;
		}
#endif
#else
		ALPHA=texture(edge_atlas,UV).a;
#endif
		ALPHA_SCISSOR_THRESHOLD=min(cutoff,0.02);
		ALPHA_ANTIALIASING_EDGE=cutoff-ALPHA_SCISSOR_THRESHOLD;
		ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(edge_atlas,0));
	}
#endif
	if(ground_mask_enabled){
		vec2 mask_uv=(floor(foliage_world.xz)-ground_coverage_origin+vec2(0.5))/ground_coverage_extent;
		float inside=step(0.0,mask_uv.x)*step(mask_uv.x,1.0)*step(0.0,mask_uv.y)*step(mask_uv.y,1.0);
		vec4 ground_sample = texture(ground_coverage_map, mask_uv);
		float kind = ground_sample.b;
#ifdef GAF_REFERENCE_GRASS_LIGHTING
		// The existing map stores top elevation in G and terrain kind in B.
		if (grass_step_coverage > 0.0 && kind == 1.0 && grass_support_cell.z - ground_sample.g >= 0.25) {
			vec2 beyond = abs(foliage_world.xz - grass_support_cell.xy - vec2(0.5)) - vec2(0.5);
			// Keep a narrow overhang where the taller turf meets the drop.
			float fade = smoothstep(0.04, 0.25, max(beyond.x, beyond.y));
			ALPHA *= 1.0 - grass_step_coverage * fade;
		}
#endif
		ALPHA*=inside*(1.0-step(0.25,abs(kind-1.0)));
	}

	ROUGHNESS=1.0;SPECULAR=0.0;
#ifdef GAF_GRASS_GRAZING
	// Snap final coverage to whole MSAA samples before hardware dithering.
	// Preserve the binary shadow silhouette and close perspective view.
	if (!IN_SHADOW_PASS && PROJECTION_MATRIX[3][3] > .5 && grass_samples > 1.0) {
		ALPHA = floor(ALPHA * grass_samples + .5) / grass_samples;
	}
#endif
	if(has_mre){vec3 packed=texture(mre_map,UV).rgb;METALLIC=packed.r;ROUGHNESS=packed.g;}
	// Inferred wrapped backlighting; no claim of matching native two-sided shader.
	BACKLIGHT=color*0.18;
#ifdef GAF_REFERENCE_GRASS_LIGHTING
	BACKLIGHT=vec3(0.0);
	float ground_mix = study_ground_sky_at_root.a * study_ground_sky_mix;
	// Crossfade the ambient terms. AO_LIGHT_AFFECT keeps direct light separate.
	AO = (1.0 - ground_mix) * study_canopy_sky_at_root;
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = color * (1.0 - METALLIC) * study_ground_sky_at_root.rgb * study_ground_sky_scale * ground_mix * study_canopy_sky_at_root;
	vec3 ungraded_sky = EMISSION;
	// The canopy field weights the color change without altering sky irradiance.
	float shade_mix = study_grass_shade_color.z * (1.0 - smoothstep(0.73, 0.96, study_canopy_sky_at_root));
	if (shade_mix > 0.0) {
		const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
		vec3 cool_fill = EMISSION * vec3(study_grass_shade_color.x, 1.0, study_grass_shade_color.y);
		cool_fill *= dot(EMISSION, luma) / max(dot(cool_fill, luma), 0.000001);
		EMISSION = mix(EMISSION, cool_fill, shade_mix);
	}
	if (gaf_canopy_sky_color > 0.0) {
		// Fade out the old grass-only treatment as the common sky color takes over.
		vec3 shared_sky = gaf_canopy_diffuse_color(ungraded_sky, study_raw_canopy_sky, 1.0);
		EMISSION = mix(EMISSION, shared_sky, gaf_canopy_sky_color);
	}
	EMISSION = gaf_local_diffuse(EMISSION, foliage_world, vec3(0., 1., 0.));
	float sole = gaf_player_contact(foliage_world, CAMERA_POSITION_WORLD);
	AO *= sole * study_twilight_ground_ambient;
	EMISSION *= study_twilight_ground_ambient;
	if (tinted_grass && turf_ambient_color != vec3(1.0)) {
		EMISSION = gaf_turf_ambient(EMISSION);
		EMISSION = gaf_dawn_turf_chroma(EMISSION, vec3(1.65, 1.0, .81), .55 * dawn_turf);
	}
	EMISSION = gaf_pre_twilight_diffuse(EMISSION, CAMERA_POSITION_WORLD);
	if (tinted_grass && study_grass_sky_height > 0.0) {
		// Vary sky fill through a blade while keeping baked bounce and local emitters independent.
		float height_response = smoothstep(.12, .76, height_fraction);
		float grass_sky = exp2(study_grass_sky_height * (height_response - .42));
		EMISSION *= grass_sky;
		AO = min(AO * grass_sky, 1.0);
	}
#ifdef GAF_FLOWER_DAYLIGHT_RESPONSE
	IRRADIANCE = vec4(0.0);
	if (petal_sky_tint.w > 0.0 && !IN_SHADOW_PASS) {
		float rose = smoothstep(.03, .10, min(ALBEDO.r, ALBEDO.b) - ALBEDO.g);
		float tip = smoothstep(.26, .85, height_fraction);
		float petal = rose * smoothstep(.26, .57, tip);
		if (petal > 0.0) {
			vec3 world_normal = mat3(INV_VIEW_MATRIX) * normalize(NORMAL);
			float side = 1.0 - smoothstep(.32, .83, world_normal.y);
			float weight = petal * side * petal_sun.w * petal_sky_tint.w;
			// Preserve the irradiance luma after the petal's albedo has filtered it.
			const vec3 luma = vec3(.2126, .7152, .0722);
			float horizon = dot(world_normal.xz, vec2(.616, -.788));
			vec3 incident = petal_sky_tint.rgb;
			incident += (2.0 / 3.0) * incident * (vec3(.15, .25, .45) * world_normal.y + .18 * horizon);
			vec3 bounced = vec3(1.04, 1.004, .894);
			bounced *= dot(ALBEDO * incident, luma) / max(dot(ALBEDO * bounced, luma), .00001);
			IRRADIANCE = vec4(bounced, weight);
		}
	}
#endif
#ifdef GAF_SHRUB_LANTERN_EDGE
	shrub_coverage = ALPHA;
#else
	grass_canopy_incident = vec3(0.0);
	if (grass_canopy_ground_ev != 0.0 || (grass_terrain_responses.y > 0.0 && gaf_near_wall_fill.z > 0.0)) {
		grass_canopy_incident = EMISSION / max(color, vec3(.001));
	}
#endif
	EMISSION += color * (1.0 - METALLIC) * study_day_bounce_at_root;
	EMISSION *= sole;
	EMISSION += color * (1.0 - METALLIC) * gaf_replay_incident(foliage_world,vec3(0.0,1.0,0.0)) * (0.64 * sole);
	if (gaf_diffuse_opening.w > 0.0) {
		grass_opening_incident = study_ground_sky_at_root.rgb * study_ground_sky_scale * ground_mix * study_canopy_sky_at_root * sole;
	}
	study_tip_weight=smoothstep(0.26,0.85,height_fraction);
	study_cloud=world_cloud_shade(study_cloud_position);
#endif
#ifdef GAF_SHARED_MIST
	FOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
#endif
#ifdef GAF_LAB_GRASS_STENCIL
	if (any(lessThan(VERTEX.xy, lab_grass_stencil_window.xy)) ||
			any(greaterThan(VERTEX.xy, lab_grass_stencil_window.zw))) {
		discard;
	}
	ALBEDO = vec3(0.0);
	EMISSION = vec3(0.0);
#endif
}
