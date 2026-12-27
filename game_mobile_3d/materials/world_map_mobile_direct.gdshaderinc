// Direct response for the unextended Mobile terrain material.
// Model terms follow Godot's Burley and isotropic GGX paths at zero light size.
// Reference: Godot 4.7.2, ed1daf0bf, scene_forward_lights_inc.glsl.

float terrain_mobile_schlick(float cosine) {
	float edge = 1.0 - cosine;
	float squared = edge * edge;
	return squared * squared * edge;
}

void light() {
	float light_cosine = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	if (light_cosine > 0.0 && ATTENUATION > 0.0) {
		float view_cosine = clamp(dot(NORMAL, VIEW), .0001, 1.0);
		vec3 half_angle = normalize(VIEW + LIGHT);
		float incident_half_cosine = clamp(dot(LIGHT, half_angle), 0.0, 1.0);
		float shadow = ATTENUATION;
#ifndef GAF_TURF_SURFACE
		if (LIGHT_IS_DIRECTIONAL && penumbra_profile.x > 0.0) {
			shadow += gaf_portable_penumbra_return(shadow, surface_world, surface_normal, mat3(INV_VIEW_MATRIX) * LIGHT);
		}

#endif
		float diffuse = light_cosine / PI;
#ifndef GAF_PENUMBRA_LAMBERT
		float grazing = 2.0 * ROUGHNESS * incident_half_cosine * incident_half_cosine - 0.5;
		float incident_falloff = 1.0 + grazing * terrain_mobile_schlick(light_cosine);
		float view_falloff = 1.0 + grazing * terrain_mobile_schlick(view_cosine);
		diffuse *= incident_falloff * view_falloff;
#endif
		vec3 beam = LIGHT_COLOR;
#ifdef GAF_TURF_SURFACE
		if (LIGHT_IS_DIRECTIONAL && ground_grade == 1 && surface_top > .998)
			beam *= gaf_portable_turf_scale(mat3(INV_VIEW_MATRIX) * LIGHT, shadow, ALBEDO, LIGHT_COLOR);
#endif
		DIFFUSE_LIGHT += beam * (diffuse * shadow);

		// Keep the reflected component at the engine's unmodified attenuation.
		if (ROUGHNESS > 0.0 && SPECULAR_AMOUNT > 0.0) {
			float normal_half_cosine = clamp(dot(NORMAL, half_angle), 0.0, 1.0);
			float spread = ROUGHNESS * ROUGHNESS;
			float spread2 = spread * spread;
			float ggx = 1.0 + (spread2 - 1.0) * normal_half_cosine * normal_half_cosine;
			float distribution = spread2 / max(PI * ggx * ggx, 1e-12);
			float reflection_mask = .5 / max(mix(2.0 * light_cosine * view_cosine, light_cosine + view_cosine, spread), 1e-6);
			vec3 reflectance = mix(vec3(.16 * native_specular * native_specular), ALBEDO, METALLIC);
			float grazing_reflectance = clamp(16.5 * (reflectance.r + reflectance.g + reflectance.b), METALLIC, 1.0);
			vec3 fresnel = mix(reflectance, vec3(grazing_reflectance), terrain_mobile_schlick(incident_half_cosine));
			SPECULAR_LIGHT += LIGHT_COLOR * fresnel * (ATTENUATION * SPECULAR_AMOUNT * light_cosine * distribution * reflection_mask);
		}
	}
}
