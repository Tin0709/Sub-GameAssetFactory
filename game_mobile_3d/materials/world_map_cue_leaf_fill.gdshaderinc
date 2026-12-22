// Both tree paths use a projected body and a UV-locked feather.
// The caller rejects rear leaves and provides the tile's native pixel grid.
bool gaf_fill_cue_gap(vec2 player_delta, vec2 cell, float strength) {
	vec2 q = vec2(player_delta.x, max(abs(player_delta.y - .14) - .39, 0.0) * 1.55);
	float fill = strength * (1.0 - smoothstep(.42, .73, length(q)));
	float rank = fract(52.9829189 * fract(dot(cell, vec2(.06711056, .00583715))));
	return fill > rank;
}