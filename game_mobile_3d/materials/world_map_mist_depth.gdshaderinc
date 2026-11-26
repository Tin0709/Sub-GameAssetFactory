// The volume writer and both readers use the same view-depth mapping.
// Schedule holds the first possibly occupied depth, the far-layer entry and the blend weight.
const float GAF_MIST_LAST_SLICE = 31.0;
const float GAF_MIST_FAR_ENTRY_SLICE = 11.0;

float gaf_mist_depth_at_slice(float index, float far_m, vec3 schedule) {
	float original = far_m * pow(index / GAF_MIST_LAST_SLICE, 2.0);
	if (schedule.z <= 0.0) return original;
	float compact = index <= GAF_MIST_FAR_ENTRY_SLICE
		? mix(schedule.x, schedule.y, index / GAF_MIST_FAR_ENTRY_SLICE)
		: mix(schedule.y, far_m, (index - GAF_MIST_FAR_ENTRY_SLICE) / (GAF_MIST_LAST_SLICE - GAF_MIST_FAR_ENTRY_SLICE));
	return mix(original, compact, schedule.z);
}

float gaf_mist_slice_at_depth(float depth_m, float far_m, vec3 schedule) {
	if (schedule.z <= 0.0) return sqrt(clamp(depth_m / far_m, 0.0, 1.0)) * GAF_MIST_LAST_SLICE;
	float cut = gaf_mist_depth_at_slice(GAF_MIST_FAR_ENTRY_SLICE, far_m, schedule);
	float step_m = (schedule.y - schedule.x) / GAF_MIST_FAR_ENTRY_SLICE;
	float offset_m = schedule.x;
	if (depth_m > cut) {
		step_m = (far_m - schedule.y) / (GAF_MIST_LAST_SLICE - GAF_MIST_FAR_ENTRY_SLICE);
		offset_m = schedule.y - step_m * GAF_MIST_FAR_ENTRY_SLICE;
	}
	float a = (1.0 - schedule.z) * far_m / (GAF_MIST_LAST_SLICE * GAF_MIST_LAST_SLICE);
	float b = schedule.z * step_m;
	float distance_m = max(depth_m - schedule.z * offset_m, 0.0);
	// Invert the blend of quadratic spacing and linear spacing without cancellation.
	float index = 2.0 * distance_m / (b + sqrt(b * b + 4.0 * a * distance_m));
	return clamp(index, 0.0, GAF_MIST_LAST_SLICE);
}
