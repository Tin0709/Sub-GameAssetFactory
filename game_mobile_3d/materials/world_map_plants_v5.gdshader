shader_type spatial;
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://materials/world_map_wind.gdshaderinc"
#include "res://materials/world_map_clouds.gdshaderinc"
#ifdef GAF_WORLD_CANOPY
#include "res://materials/world_map_canopy.gdshaderinc"
#endif
#include "res://materials/world_map_surface_v5.gdshaderinc"
#include "res://materials/world_map_meadow.gdshaderinc"
#include "res://materials/world_map_local_diffuse.gdshaderinc"
#include "res://materials/world_map_turf_lamp.gdshaderinc"
#include "res://materials/world_map_grass_contact.gdshaderinc"
uniform bool ground_blending = false;
uniform float grass_root_contact_ev = 0.0;
uniform int plant_kind = 0; // short blades / flower / golden tall stems
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform bool use_albedo_texture = false;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float short_height_scale = 0.72;
varying vec3 plant_root;
varying float tip;
#ifdef GAF_WORLD_PORTABLE_PLANT_SKY
uniform float portable_plant_sky_gain = 0.;
varying vec2 portable_plant_sky_transfer;
#endif
void vertex() {
#ifdef GAF_WORLD_PORTABLE_PLANT_SKY
	// Materials can be shared with batches that have no baked receiver data.
	float encoded = step(abs(INSTANCE_CUSTOM.b - .625), .0001);
	portable_plant_sky_transfer = mix(vec2(1.), INSTANCE_CUSTOM.rg, encoded);
#endif
	vec3 local_root=vec3(UV2.x-0.5,0.0,UV2.y-0.5);
	plant_root=(MODEL_MATRIX*vec4(local_root,1.0)).xyz;
	tip=plant_kind==0 ? COLOR.g : UV.x;
	vec2 breeze=world_breeze(plant_root);
	vec2 passage=world_passage(plant_root);
	if (plant_kind==0) {
		VERTEX.y*=short_height_scale;
		vec2 offset=(breeze*0.038+passage*2.1)*COLOR.r;
		float cap=max(VERTEX.y*0.55,0.001);
		offset*=min(1.0,cap/max(length(offset),0.00001));
		vec3 local_offset=inverse(mat3(MODEL_MATRIX))*vec3(offset.x,0.0,offset.y);
		VERTEX.xz+=local_offset.xz;
		VERTEX.y=sqrt(max(VERTEX.y*VERTEX.y-dot(local_offset.xz,local_offset.xz),0.0));
	} else {
		// Authored UV attachment masks are identical across every rigid head/leaf.
		vec2 angles=(breeze*(plant_kind==1 ? 0.10 : 0.12)+passage*2.0)*tip*tip;
		angles*=min(1.0,0.38/max(length(angles),0.00001));
		vec3 local_bend=inverse(mat3(MODEL_MATRIX))*vec3(angles.x,0.0,angles.y);
		VERTEX=local_root+rotate_plant(VERTEX-local_root,local_bend.xz);
		NORMAL=rotate_plant(NORMAL,local_bend.xz);
	}
}
#ifdef GAF_WORLD_FOLIAGE_LIGHT
#include "res://materials/world_map_foliage_light.gdshaderinc"
#else
#ifdef GAF_WORLD_DIRECT_CLOUD
#include "res://materials/world_map_direct_cloud.gdshaderinc"
#endif
#endif

void fragment() {
#ifdef GAF_WORLD_CANOPY
	vec2 contact = canopy_ao(plant_root);
	AO = mix(1.0, contact.x, 1.0 - clamp(tip, 0.0, 1.0) * 0.30);
	AO_LIGHT_AFFECT = contact.y;
#endif
	vec3 source=plant_kind==0 ? texture(atlas,UV).rgb : COLOR.rgb*albedo_tint.rgb;
	if (plant_kind==0) {
		float field=0.5+0.5*sin(plant_root.x*0.23+sin(plant_root.z*0.18))*sin(plant_root.z*0.27);
		vec3 green=source*vec3(0.96,1.00,1.13)*mix(0.90,1.08,smoothstep(0.0,1.0,tip));
		float straw=smoothstep(0.42,0.85,field)*smoothstep(0.45,0.90,tip)*0.50;
		ALBEDO=mix(green,vec3(0.43,0.35,0.12),straw);
		if (ground_blending) {
			// Sample the same world-space grass grade, path and root-bed field.
			// Root attachment positions stay fixed while the leaf sways above them.
			vec3 ground_source=texture(path_grass_atlas,plant_root.xz).rgb;
			vec3 meadow=vary_grass_surface(grade_surface_kind(ground_source,1,texture_contrast),plant_root);
			vec3 bed=shade_world_surface(ground_source,plant_root,1.0);
#ifdef GAF_WORLD_MEADOW
			if (meadow_print>0. && !IN_SHADOW_PASS) bed=painted_turf(bed,plant_root.xz,1.5);
#endif
			bed*=terrain_contact_shade(plant_root,vec3(0.0,1.0,0.0));
			vec3 fresh=mix(meadow,source*vec3(0.92,1.0,1.12),0.35)*vec3(0.98,1.10,1.01);
			ALBEDO=mix(bed,fresh,smoothstep(0.0,0.90,tip));
		}
	} else {
		float luma=dot(source,vec3(0.2126,0.7152,0.0722));
		ALBEDO=mix(vec3(luma),source,0.88);
		// Warm the authored seed heads only; flower petal palettes stay distinct.
		if (plant_kind==2 && source.r>source.g*0.86 && source.r>source.b*1.45) {
			ALBEDO*=vec3(1.02,0.96,0.76);
		} else if (plant_kind==2 && ground_blending) {
			// Match the approved low-grass base on tall green stems/leaves.
			// Authored golden seed heads retain the V1/V2 color and lighting.
			vec3 ground_source=texture(path_grass_atlas,plant_root.xz).rgb;
			vec3 meadow=vary_grass_surface(grade_surface_kind(ground_source,1,texture_contrast),plant_root);
			vec3 bed=shade_world_surface(ground_source,plant_root,1.0);
#ifdef GAF_WORLD_MEADOW
			if (meadow_print>0. && !IN_SHADOW_PASS) bed=painted_turf(bed,plant_root.xz,1.5);
#endif
			bed*=terrain_contact_shade(plant_root,vec3(0.0,1.0,0.0));
			vec3 fresh=mix(meadow,source*vec3(0.92,1.0,1.12),0.35)*vec3(0.98,1.10,1.01);
			ALBEDO=mix(bed,fresh,smoothstep(0.0,0.90,tip));
		}
	}
	vec3 face=FRONT_FACING ? NORMAL : -NORMAL;
	#ifdef GAF_WORLD_DIRECT_CLOUD
	cloud_transmission=world_cloud_shade(plant_root);
#else
	ALBEDO*=world_cloud_shade(plant_root);
#endif
	// Contact darkening is confined to attached roots, never the flower heads.
	if (!((plant_kind==0 || plant_kind==2) && ground_blending)) ALBEDO*=mix(0.70,1.0,smoothstep(0.0,0.40,tip));
	vec3 up=(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz;
	float soft=plant_kind==0 ? 0.58 : (plant_kind==2 ? 0.50 : 0.18);
	if (plant_kind==0 && ground_blending) soft=mix(1.0,0.65,smoothstep(0.0,0.75,tip));
	bool tall_green=plant_kind==2 && !(source.r>source.g*0.86 && source.r>source.b*1.45);
	if (tall_green && ground_blending) soft=mix(1.0,0.60,smoothstep(0.0,0.75,tip));
#ifdef GAF_WORLD_FOLIAGE_LIGHT
	foliage_face = normalize(NORMAL);
	// Keep the existing ground join and the golden seed head lighting.
	foliage_weight = (plant_kind == 0 || tall_green) ? smoothstep(0.26, 0.85, tip) : 0.0;
#endif
	NORMAL=normalize(mix(face,up,soft));
	ROUGHNESS=1.0;
	SPECULAR=0.0;
#ifdef GAF_WORLD_PORTABLE_PLANT_SKY
	float blade_sky = mix(portable_plant_sky_transfer.r, portable_plant_sky_transfer.g, smoothstep(.1, .9, tip));
	float previous_ao = AO;
	AO *= mix(1., max(.52, blade_sky), portable_plant_sky_gain);
	AO_LIGHT_AFFECT *= (1. - previous_ao) / max(1. - AO, .00001);
#endif
	if (ground_blending && (plant_kind == 0 || tall_green) && !IN_SHADOW_PASS) {
		if (grass_root_contact_ev > 0.0) {
			ALBEDO *= gaf_grass_root_attenuation(tip, grass_root_contact_ev);
		}
		ALBEDO *= gaf_grass_blade_color(tip);
	}
	EMISSION += gaf_local_environment_delta(ALBEDO, 0.0, plant_root, vec3(0., 1., 0.)) * AO;
	if (turf_pool_weight > 0.0 && ground_blending && (plant_kind == 0 || tall_green)) {
		ALBEDO = gaf_pool_palette(ALBEDO, plant_root);
	}
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
