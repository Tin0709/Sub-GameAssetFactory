uniform sampler2D penumbra_lookup : filter_nearest, repeat_disable;
uniform sampler2DArray penumbra_layers : filter_linear, repeat_disable;
uniform vec3 penumbra_cell_offset;
uniform ivec3 penumbra_cell_origin;
uniform ivec3 penumbra_span;
uniform vec3 penumbra_sun_direction;
uniform vec4 penumbra_profile; // strength, encoded range, samples per face, atlas stride
uniform vec3 penumbra_orbit; // first layer, interpolation weight, directional gain


float gaf_portable_penumbra_return(float visibility, vec3 world_position, vec3 world_normal, vec3 world_key) {
	if (penumbra_profile.x <= 0.0 || visibility <= .14 || visibility > .995) return 0.0;
	if (penumbra_orbit.z <= 0.0 || dot(world_key, penumbra_sun_direction) < .9998) return 0.0;
	int layer = int(penumbra_orbit.x);
	float blend = penumbra_orbit.y;
	float phase_gate = penumbra_orbit.z;
	vec3 local = world_position - penumbra_cell_offset;
	vec3 normal = normalize(world_normal);
	ivec3 cell = ivec3(floor(local - .026 * normal)) - penumbra_cell_origin;
	if (any(lessThan(cell, ivec3(0))) || any(greaterThanEqual(cell, penumbra_span))) return 0.0;
	int side = 0;
	vec2 uv = fract(local.xz);
	if (abs(normal.x) > .9) {
		side = normal.x > 0.0 ? 1 : 2;
		uv = fract(local.zy);
	} else if (abs(normal.z) > .9) {
		side = normal.z > 0.0 ? 3 : 4;
		uv = fract(local.xy);
	} else if (normal.y < .9) {
		return 0.0;
	}
	ivec2 cell_address = ivec2(cell.x, (cell.z * penumbra_span.y + cell.y) * 5 + side);
	int id = int(round(texelFetch(penumbra_lookup, cell_address, 0).r)) - 1;
	if (id < 0) return 0.0;
	int stride = int(penumbra_profile.w);
	float resolution = penumbra_profile.z;
	vec2 brick = vec2(float(id % stride), float(id / stride)) * (resolution + 2.0);
	vec2 atlas_uv = (brick + 1.0 + uv * resolution) / vec2(textureSize(penumbra_layers,0).xy);
	float lo = textureLod(penumbra_layers, vec3(atlas_uv, float(layer)), 0.0).r;
	float hi = textureLod(penumbra_layers, vec3(atlas_uv, float(layer+1)), 0.0).r;
	float amount = mix(lo, hi, blend) * phase_gate;
	return min(1.0 - visibility, amount * penumbra_profile.x * penumbra_profile.y * smoothstep(.14, .31, visibility));
}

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
		if (LIGHT_IS_DIRECTIONAL && penumbra_profile.x > 0.0) {
			shadow += gaf_portable_penumbra_return(shadow, surface_world, surface_normal, mat3(INV_VIEW_MATRIX) * LIGHT);
		}

		float diffuse = light_cosine / PI;
#ifndef GAF_PENUMBRA_LAMBERT
		float grazing = 2.0 * ROUGHNESS * incident_half_cosine * incident_half_cosine - 0.5;
		float incident_falloff = 1.0 + grazing * terrain_mobile_schlick(light_cosine);
		float view_falloff = 1.0 + grazing * terrain_mobile_schlick(view_cosine);
		diffuse *= incident_falloff * view_falloff;
#endif
		DIFFUSE_LIGHT += LIGHT_COLOR * (diffuse * shadow);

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
