// Lightweight moving shade field; no sky/cloud geometry or volumetric claim.
uniform bool clouds_enabled = false;
uniform float cloud_time = 0.0;
// World metres per field texel, density start/end and maximum shade.
uniform vec4 cloud_shape = vec4(13.0, 0.50, 0.73, 0.20);
uniform sampler2D cloud_field : filter_linear, repeat_enable;
global uniform float gaf_projected_sun_strength;
global uniform vec2 gaf_projected_sun_shift;
global uniform vec4 gaf_projected_sun_local_region;
global uniform vec2 gaf_projected_sun_local_shift;
global uniform float gaf_projected_sun_softness;
global uniform float gaf_projected_sun_mip_bias;
global uniform float gaf_projected_sun_openings;
global uniform vec4 gaf_projected_path_recovery_region;
global uniform float gaf_projected_path_recovery_amount;
global uniform sampler2D gaf_projected_sun_mask : filter_linear_mipmap, repeat_enable;
float cloud_noise(vec2 p) {
	return texture(cloud_field,(p+0.5)/64.0).r;
}
float world_cloud_shade_at(vec3 world, float at_time) {
	if (!clouds_enabled) return 1.0;
	vec2 p=(world.xz+vec2(at_time*0.48,at_time*0.19))/cloud_shape.x;
	float density=(cloud_noise(p)+cloud_noise(p*2.07+vec2(17.0,9.0))*0.32)/1.32;
	float current_shade = 1.0-smoothstep(cloud_shape.y,cloud_shape.z,density)*cloud_shape.w;
	if (gaf_projected_sun_strength <= 0.0) return current_shade;
	// Convert the measured Forest projection to Godot metres. The offset
	// places openings over the WorldMap path and adjacent rock shelves.
	vec2 plane = 0.809017 * world.xz + 0.587785 * world.y * vec2(-1.0, 1.0) + vec2(3.5, -1.2) + gaf_projected_sun_shift;
	// Feather a scene-local translation of the mask. Geometric shadows are evaluated separately.
	if (dot(gaf_projected_sun_local_shift, gaf_projected_sun_local_shift) > 0.0) {
		vec2 offset = world.xz - gaf_projected_sun_local_region.xy;
		float radius_sq = dot(offset, offset);
		float influence = 1.0 - smoothstep(gaf_projected_sun_local_region.z, gaf_projected_sun_local_region.w, radius_sq);
		plane += gaf_projected_sun_local_shift * influence;
	}
	float warp = texture(gaf_projected_sun_mask, plane * 0.2 + at_time * vec2(0.6, -0.6)).g;
	vec3 projected = texture(gaf_projected_sun_mask, plane / 30.0 + warp * 0.003,
		gaf_projected_sun_mip_bias).rgb;
	float mask = mix(projected.r, projected.b, gaf_projected_sun_softness);
	float transmission = mix(current_shade, 0.1 + 0.9 * mask, gaf_projected_sun_strength);
	if (gaf_projected_sun_openings > 0.0) {
		// In clear gaps of the projected pattern, ease the procedural cloud term toward white.
		// Receiver shaders still apply geometric shadows independently.
		float opening = smoothstep(0.46, 0.90, mask);
		float cloud_loss = (1.0 - current_shade) * (1.0 - gaf_projected_sun_strength);
		transmission += cloud_loss * opening * gaf_projected_sun_openings;
	}
	if (gaf_projected_path_recovery_amount > 0.0) {
		vec2 offset = world.xz - gaf_projected_path_recovery_region.xy;
		float weight = 1.0 - smoothstep(gaf_projected_path_recovery_region.z,
			gaf_projected_path_recovery_region.w, dot(offset, offset));
		// Ease projection losses locally. The receiver still applies geometric shadows.
		transmission += (1.0 - transmission) * weight * gaf_projected_path_recovery_amount;
	}
	return transmission;
}
// Optional phase for receivers without a separate direct sunlight weight.
uniform float cloud_beam_share : hint_range(0.,1.) = 1.;
float world_cloud_shade(vec3 world) {
	if (cloud_beam_share <= 0.) return 1.;
	return mix(1.,world_cloud_shade_at(world,cloud_time),cloud_beam_share);
}
