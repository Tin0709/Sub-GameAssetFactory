shader_type spatial;
#ifdef CANOPY_MASK
render_mode cull_back, unshaded, depth_draw_never, fog_disabled;
stencil_mode write, compare_always, 122;
#else
render_mode cull_back, diffuse_lambert, specular_disabled;
#endif

// CUSTOM2 belongs only to tree-tagged EVG1 opaque batches. Sample the
// weight once per vertex and keep it identical across the whole quad.
uniform bool tree_groups = false;
uniform sampler2D tree_fades : filter_nearest, repeat_disable;
varying flat float tree_fade;
uniform bool canopy_cue = false;
uniform vec3 crown_sky = vec3(0.);
uniform vec4 earth_sun = vec4(0.);
uniform vec4 field_sky = vec4(0.);
uniform vec4 grain_wind = vec4(0.);
varying float crown_exposure;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 horizon : source_color = vec3(0.76, 0.855, 0.925);
uniform vec2 range_xz = vec2(102.0, 165.0);

#include "res://materials/world_map_player_opening.gdshaderinc"
varying flat float foliage;
uniform bool cut_vines = false;
uniform vec4 entry_sight = vec4(0.);
uniform float entry_focus = 0.;
#define COLUMN_VINES
#define COLUMN_ROOFS
#include "res://materials/world_map_roof_opening.gdshaderinc"
#include "res://materials/world_map_player_contact.gdshaderinc"

uniform sampler2D foliage_types : filter_nearest, repeat_disable;
uniform vec3 player_focus;
varying vec3 face_owner;
uniform float reveal = 0.;
uniform bool forest_grass = false;
uniform bool follow_player = false;
uniform bool high_foreground = false;
uniform vec4 combat_bounds = vec4(0.);
uniform vec4 combat_diagonals = vec4(0.);
uniform bool indoor_focus = true;
uniform vec4 hall_field = vec4(0.);
uniform sampler2D yard_levels : filter_nearest, repeat_disable;
uniform vec4 yard_field = vec4(0.);
uniform vec4 port_field = vec4(0.);
uniform ivec2 field_rows = ivec2(0);
uniform int hall_count = 0;
uniform vec4 hall_lower[8];
uniform vec4 hall_upper[8];
uniform vec2 hall_tile[8];
uniform bool tidy_sections = false;

// The registered portion of a roof or wall can only follow its own
// building. Keep the local fallback for unclassified objects and props.
bool belongs_to_shell(vec3 owner, vec4 field, int row) {
	vec2 cell = floor(owner.xz - field.xy);
	if (any(lessThan(cell, vec2(0.))) || any(greaterThanEqual(cell, field.zw))) { return false; }
	int stride = textureSize(roof_columns, 0).x;
	int sheet = int(cell.x) / stride;
	ivec2 uv = ivec2(int(cell.x) - sheet * stride, row + int(cell.y) + sheet * int(field.w));
	vec2 levels = round(texelFetch(roof_columns, uv, 0).rg * 255.);
	return owner.y >= levels.x && owner.y < levels.y;
}

bool yard_shell(vec3 owner) {
	vec2 cell = floor(owner.xz - yard_field.xy);
	if (any(lessThan(cell,vec2(0.))) || any(greaterThanEqual(cell,yard_field.zw))) { return false; }
	ivec2 levels = ivec2(round(texelFetch(yard_levels,ivec2(cell),0).rg * 255.)) & ivec2(63,127);
	return owner.y >= float(levels.x) - .012 && owner.y < float(levels.y) + .1;
}

// Read only the active plan near the avatar. Keep wall tops and sides
// together. Fade both blocks of a door by its bay, never by pixel radius.
vec2 section_cut(vec3 owner, vec4 low, vec4 tile, float base, vec3 eye, vec3 sight) {
	if (low.w <= 0. || tile.z >= 0.) { return vec2(0.); }
	vec2 cell = floor(owner.xz - low.xz);
	if (any(lessThan(cell, vec2(0.))) || any(greaterThanEqual(cell, -tile.zw))) { return vec2(0.); }
	int tag = int(round(texelFetch(roof_columns, ivec2(tile.xy + cell), 0).g * 255.));
	if (tag == 0) { return vec2(0.); }
	float y = owner.y - base - (tag > 2 ? 1. : 0.);
	bool door = (tag & 1) == 0;
	if (y < 0. || y >= (door ? 2. : 1.)) { return vec2(0.); }
	if (!door) { return vec2(low.w, 0.); }
	vec2 delta = low.xz + cell + .5 - eye.xz;
	vec2 axis = sight.xz / max(.001, length(sight.xz));
	float along = dot(delta, axis);
	float across = abs(dot(delta, vec2(-axis.y, axis.x)));
	float overlap = smoothstep(-.15, .35, along) * (1. - smoothstep(2.2, 2.8, along));
	overlap *= 1. - smoothstep(.53, 1.12, across);
	return vec2(low.w, overlap * low.w);
}
varying vec3 relative_pos;
varying vec3 tint;
#ifdef LAMP_FIELD
uniform vec2 lamp_energy = vec2(1., 0.);
varying vec3 lamp_return;
#endif
varying float glow;
varying float water_depth;
// Positive identifies sign glyphs. Negative stores -(trail mask + 1).
varying flat float glyph;
#ifndef CANOPY_MASK
#ifndef TRANSPARENT_BATCH
#define TRAIL_SURFACE
#include "res://materials/biome_wall_sky.gdshaderinc"
#include "res://materials/biome_edge_noise.gdshaderinc"
#include "res://materials/biome_trail_edge.gdshaderinc"
uniform sampler2DArray trail_tiles : source_color, filter_linear_mipmap, repeat_enable;
uniform bool forest_ground = false;
uniform int furrow_layer = -2;
varying flat float ground_code;
#ifndef LAMP_FIELD
instance uniform float cut_coverage = -1.;
#endif
uniform vec3 room_sky = vec3(0.);
varying float interior;

float floor_light(vec3 owner, vec4 low, vec4 tile, float base) {
	if (low.w <= 0. || tile.z >= tile.x || owner.y < base - .1 || owner.y >= low.y + 1.) { return 0.; }
	vec2 cell = floor(owner.xz - low.xz);
	if (any(lessThan(cell, vec2(0.))) || any(greaterThanEqual(cell, -tile.zw))) { return 0.; }
	float value = texelFetch(roof_columns, ivec2(tile.xy + cell), 0).r;
	return low.w * step(.5, value);
}

uniform float trail_strength = 0.;
uniform float trail_filter = 1.;

// Stable dihedral symmetry per block. Flip only horizontally on walls
// to keep the green lip above the soil, including across sector seams.
vec2 orient_ground(vec2 uv, vec3 cell, bool top) {
	float roll = fract(52.9829189 * fract(dot(cell, vec3(.06711056, .02141113, .00583715))));
	if (top && roll >= .5) { uv = uv.yx; }
	if (fract(2. * roll) >= .5) { uv.x = 1. - uv.x; }
	if (top && fract(4. * roll) >= .5) { uv.y = 1. - uv.y; }
	return uv;
}

vec3 trail_color(vec3 base, vec2 world, vec2 span, float lod, bool soil, int mask) {
	float distance_to_edge = 1.;
	float dirt = 1.;
	if (mask != 0) {
		dirt = gaf_trail_edge(mask, soil, world, span, trail_filter, 1., .46, distance_to_edge);
	}
	vec2 uv = world * vec2(1., -1.);
	if (ground_code > 0.) { uv = orient_ground(uv, floor(face_owner), true); }
	// Preserve baked corner occlusion in the local tint on either surface.
	float shade = soil || ground_code > 0. ? tint.g : tint.g / .517;
	vec3 trail = textureLod(trail_tiles, vec3(uv, 6.), lod).rgb * shade;
	float inner = smoothstep(.04, .52, distance_to_edge);
	if (soil) {
		if (foliage > .074) {
			vec2 cell = fract(world) - .5;
			float radius = length(cell) + .17 * (.5 - edge_noise(world * 8.));
			float stones = smoothstep(.08, .225, base.g) * (1. - smoothstep(.18, .42, radius));
			trail = mix(trail, base, stones * .9);
		} else {
			trail = mix(trail, base, .28 * inner);
		}
	}
	if (mask == 0) { return mix(base, trail, trail_strength); }
	vec3 grass = textureLod(trail_tiles, vec3(uv, 0.), lod).rgb * shade * vec3(1.29, .97, 1.36);
	if (!soil) { grass = ground_code > 0. ? base : mix(grass, base, inner); }
	return mix(base, mix(grass, trail, dirt), trail_strength);
}
#endif
#endif
varying vec2 delta_xz;

void vertex() {
	tree_fade = -1.;
	if (tree_groups && CUSTOM2.b > .9 && CUSTOM2.a < .1) {
		tree_fade = texelFetch(tree_fades, ivec2(round(CUSTOM2.rg * 255.)), 0).r;
	}
	// The native face direction and luminance share one byte in the archive.
	int code = int(round(CUSTOM0.a * 255.0));
	bool trail = (code & 7) == 7;
	float trail_id = 0.;
	if (trail) {
		trail_id = -float(code & 248) - floor(-UV.x) - 1.;
		UV.x = fract(-UV.x);
		code = 1;
	}
	// Matched grass cards keep their original face in bits 3-5 for instant A/B.
	if ((code & 7) == 6) {
		if (forest_grass) { VERTEX = vec3(0.); }
		code = code >> 3;
	}
	int face = code & 7;
	float sign_axis = (face & 1) == 0 ? -1.0 : 1.0;
	NORMAL = face < 2 ? vec3(0., sign_axis, 0.) :
			(face < 4 ? vec3(0., 0., sign_axis) : vec3(sign_axis, 0., 0.));
	tint = pow(CUSTOM0.rgb, vec3(2.2));
#ifdef LAMP_FIELD
	// Two spectral groups, each split by sky visibility at the fixture.
	vec2 energy = CUSTOM1.xy * lamp_energy.x + CUSTOM1.zw * lamp_energy.y;
	lamp_return = energy.x * vec3(.85, .42, .16) + energy.y * vec3(.73, .65, .54);
#endif
	glyph = trail ? trail_id : ((code >> 3) == 16 ? 1. : 0.);
	water_depth = float(max(0, (code >> 3) - 16));
	glow = code >= 128 ? 0. : float(code >> 3) / 15.0;
	relative_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - player_focus;
	bool sheltered = UV.y < 0.;
	UV.y = abs(UV.y);
	vec2 tags = textureLod(foliage_types, UV, 0.).rg;
	foliage = tags.r;
#ifdef TRAIL_SURFACE
	ground_code = forest_ground && !sheltered ? round(tags.g * 255.) : 0.;
	// MD2 paints the turf lip on the side directly. Collapse the redundant
	// Minecraft cutout in both the colour and shadow passes.
	if (ground_code >= 252.) {
		VERTEX = vec3(0.);
		ground_code = 0.;
	} else if (ground_code > 0.) {
		// Turf already contains colour. Recover EVG1's baked AO from
		// its green channel (189/255)^2.2, without a second biome tint.
		if (tint.g > tint.r * 1.3) { tint = vec3(tint.g / .517); }
		vec2 patch_xz = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
		float patch = sin(dot(patch_xz, vec2(.47, .28))) * sin(dot(patch_xz, vec2(-.22, .61)));
		tint *= 1. + patch * .075;
		if (face < 2) { ground_code += 256.; }
	}
#endif
	crown_exposure = (.4 + .6 * smoothstep(0., 15., water_depth)) * (face == 1 ? 1. : .74);
#ifdef CANOPY_MASK
	if (foliage < .75) { VERTEX = vec3(0.); }
#endif
	face_owner = (MODEL_MATRIX * vec4(VERTEX - NORMAL * .025, 1.)).xyz;
	// Keep geometry, ownership and alpha coverage intact. Reuse the sky
	// weight after the canopy classification to avoid a second interpolant.
	if (foliage > .03 && foliage < .20) {
		if (foliage < .095) {
			float facing = dot(NORMAL, earth_sun.xyz);
			crown_exposure = face >= 2 ? earth_sun.w * (1. - field_sky.w * smoothstep(-.32, .34, facing)) : 0.;
		} else {
			// A crossed grain card represents a cluster of upright stems.
			// A sky-facing normal avoids a black reverse side every other row.
			float ear = 1. - step(.16, foliage);
			float transmission = grain_wind.w;
			vec2 world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
			float along = dot(world, grain_wind.xy);
			float gust = sin(.6283185 * along + grain_wind.z);
			float patch = sin(world.x * .87 + world.y * 1.19 + .7 * gust);
			VERTEX.xz += grain_wind.xy * (.101 * transmission * ear * gust);
			NORMAL = normalize(mix(NORMAL, vec3(0., 1., 0.), transmission));
			crown_exposure = .46 * transmission;
			tint *= mix(vec3(1.), mix(vec3(.42,.39,.36), vec3(1.,.93,.86), ear)
					* (1. + .14 * patch), transmission * mix(.20, 1., field_sky.w));
		}
	}
#ifdef TRAIL_SURFACE
	interior = 0.;
	if (room_sky.r > 0. && foliage < .75) {
		// Interpolate over the edge of the window reveals, never across
		// floors. The same two cover weights are used on the stairs.
		interior = floor_light(face_owner, roof_min, roof_walls[0], roof_wall_floors.x);
		interior += floor_light(face_owner, outgoing_roof_min, roof_walls[1], roof_wall_floors.y);
		interior *= face == 1 ? 1. : (face == 0 ? .28 : .72);
	}
	if ((foliage > .005 && foliage < .03) || (foliage > .25 && foliage < .75)) {
		crown_exposure = 0.;
		if (face >= 2 && sky_bounds.z > 0. && wall_sky.y > 0. && glow == 0.) {
			crown_exposure = wall_visibility(face_owner + NORMAL * .025, NORMAL, earth_sun.xyz, foliage > .25);
		}
	}
#endif
	delta_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - CAMERA_POSITION_WORLD.xz;
}

void fragment() {
	// Four pixels of atlas padding. Stop before mip levels bleed into adjacent sprites.
	vec2 px = UV * vec2(textureSize(atlas, 0));
	float footprint = max(length(dFdx(px)), length(dFdy(px)));
	float lod = clamp(log2(max(footprint, 1.0)) - 0.35, 0., 2.);
	// Preserve nearest pixels at close range and smooth sub-pixel edges at a distance.
	vec2 width = clamp(fwidth(px), vec2(.001), vec2(1.0));
	vec2 sample_px = floor(px) + .5 + clamp((fract(px) - .5) / width, vec2(-.5), vec2(.5));
#ifdef TRAIL_SURFACE
	vec2 block_width = fwidth(face_owner.xz);
#ifndef LAMP_FIELD
	// Newly exposed faces share the same dither and body aperture as
	// the original wall. Ordinary sectors leave this instance value at -1.
	if (cut_coverage >= 0.) {
		float rank = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
		if (rank >= cut_coverage) { discard; }
	}
#endif
#endif
	// A sign uses adjacent glyphs in a shared bitmap without gutters.
	if (glyph > .5) {
		sample_px = floor(px) + .5;
		lod = 0.;
	}
	vec4 texel;
#ifdef TRAIL_SURFACE
	if (ground_code > 0.) {
		int packed_tile = int(ground_code) & 255;
		vec2 phase = vec2(4. + 8. * float(packed_tile & 1), 4. * float(packed_tile & 2));
		// Use the EVG1 face UV (including cropped slabs). Clamp to texel
		// centres so the grass lip never repeats at the foot of a bank.
		vec2 tile_px = sample_px - phase - floor((px - phase) / 16.) * 16.;
		vec2 local_uv = clamp(tile_px, vec2(.5), vec2(15.5)) / 16.;
		int layer = packed_tile >> 2;
		if (layer != furrow_layer && layer != furrow_layer + 1) {
			local_uv = orient_ground(local_uv, floor(face_owner), ground_code >= 256.);
		}
		texel = textureLod(trail_tiles, vec3(local_uv, float(layer)), lod);
	} else {
		texel = textureLod(atlas, sample_px / vec2(textureSize(atlas, 0)), lod);
	}
#else
	texel = textureLod(atlas, sample_px / vec2(textureSize(atlas, 0)), lod);
#endif
#ifdef TRANSPARENT_BATCH
	// Minecraft has separate underwater fog. Approximate its attenuation for the static mesh.
	ALPHA = mix(texel.a, 0.98, smoothstep(1., 10., water_depth));
#else
	if (texel.a < 0.4) { discard; }
#endif
	// Matched crowns bypass the radial opening even when fully visible.
	// Include the stencil pass so vanished leaves cannot draw a ghost.
	if (!IN_SHADOW_PASS && tree_fade > 0.) {
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
		if (tree_fade > grain) { discard; }
	}
#ifdef CANOPY_MASK
	// Re-use the exact atlas alpha test and depth of the underlying leaf.
	// Only the visible leaves immediately in front of the player mark it.
	vec3 axis = INV_VIEW_MATRIX[2].xyz;
	vec3 delta = relative_pos - vec3(0., 1., 0.);
	if (foliage < .75 || length(cross(delta, axis)) > 2.25) { discard; }
	ALPHA = 0.;
#else
	// Use the same screen-space threshold for all overlapping faces. Keep
	// the original geometry in light views, even while an entire roof fades.
	if (follow_player && !IN_SHADOW_PASS && tree_fade < 0.) {
		vec3 sight = INV_VIEW_MATRIX[2].xyz;
		vec3 ray = relative_pos - vec3(0., .95, 0.);
		float depth = dot(ray, sight);
		float alpha = 0.;
		float room = min(1., roof_min.w + outgoing_roof_min.w);
		if (roof_min.w > 0. && (foliage < .75 || cut_vines)) {
			vec2 weights = roof_weights(relative_pos + player_focus, face_owner, depth);
			alpha = max(alpha, weights.y + weights.x * (1. - smoothstep(2.05, 3.3, length(ray - sight * depth))));
		}
		float section_alpha = alpha;
		float local_cut = 0.;
		if (depth > -.5 && relative_pos.y > .1) {
			float body = gaf_player_opening(ray, sight);
			if (foliage > .75) {
				// A tree outside an open room must not hide its furniture.
				// Follow the very same fade as the wall and ceiling.
				if (canopy_cue) { body *= room; }
				if (room > 0.) {
					body = max(body, room * smoothstep(.2, 1.2, depth)
							* (1. - smoothstep(1.65, 3., length(ray - sight * depth))));
				}
			}
			// Keep foliage around the silhouette. Wood posts and trunks taper
			// toward their roots. Trunk UVs can also be timber in buildings.
			float spread = foliage > .75 ? .21 : (foliage > .25 ? .62 : 1.);
			// A hidden ceiling still hits the physics probe. Once the room
			// opens, keep the body aperture but let nearby rails and furniture
			// stay visible beyond the player and their equipment.
			float context = gaf_exterior_view(ray, sight) * reveal * spread;
			if (indoor_focus && room > 0.) {
				context *= 1. - room * smoothstep(.85, 1.55, length(ray - sight * depth));
			}
			local_cut = max(body, context);
		}
		if (tidy_sections && room > 0. && relative_pos.y > -.2 && relative_pos.y < 3.1 &&
				dot(relative_pos.xz, relative_pos.xz) < 16.) {
			vec2 cut = section_cut(face_owner, roof_min, roof_walls[0], roof_wall_floors.x, player_focus, sight);
			cut += section_cut(face_owner, outgoing_roof_min, roof_walls[1], roof_wall_floors.y, player_focus, sight);
			local_cut = local_cut * (1. - min(cut.x, 1.)) + cut.y;
		}
		alpha = max(alpha, local_cut);
		// High structures can pass behind the orthographic camera. The physics
		// cache ends earlier, so use their actual depth along the sight line.
		// Keep the walking surface, near walls and the HUD-facing canopy cue.
		if (high_foreground && depth > 1.5 && relative_pos.y > 2.1) {
			if (depth > 16. && relative_pos.y > 3.) {
				// Finish the fade before the extended near plane on tall cliffs.
				alpha = max(alpha, smoothstep(61., 70., depth));
				if (foliage < .75 || !canopy_cue) {
					float opening = 1.95 + .65 * smoothstep(26., 40., depth);
					float radius = length(ray - sight * depth);
					alpha = max(alpha, smoothstep(16., 21., depth) *
							(1. - smoothstep(opening, opening + 1., radius)));
				}
			}
			// A nearby eave can cover the combatants well below the skyline.
			// Leave full-height doors, furniture and the canopy cue intact.
			if (combat_bounds.x > 0. && room < 1. && (foliage < .75 || !canopy_cue)) {
				vec2 p = vec2(dot(ray, INV_VIEW_MATRIX[0].xyz), dot(ray, INV_VIEW_MATRIX[1].xyz));
				float radius = length(p);
				float near_limit = mix(3.9, 9., smoothstep(9., 18., depth));
				if (radius < near_limit) {
					// Include the hit number just above the upper edge of a body.
					p.y -= min(max(p.y, 0.), .44 * smoothstep(0., 1., combat_bounds.x));
					vec2 d = vec2(p.x + p.y, p.x - p.y) * .70710678;
					vec4 edge = max(vec4(p.x, -p.x, p.y, -p.y) - combat_bounds,
							vec4(d.x, -d.x, d.y, -d.y) - combat_diagonals);
					float gap = max(max(edge.x, edge.y), max(edge.z, edge.w));
					float cut = (1. - smoothstep(0., .9, gap)) * (1. - smoothstep(near_limit - .8, near_limit, radius));
					cut *= smoothstep(1.5, 3.4, depth) * smoothstep(2.1, 2.85, relative_pos.y);
					alpha = max(alpha, (1. - room) * cut);
				}
			}
		}
		if (entry_sight.w > 0. && relative_pos.y > .12 && room < 1.) {
			// Closest point along the projected clear line through the door.
			vec3 span = entry_sight.xyz;
			vec3 projected = span - sight * dot(span, sight);
			float t = clamp(dot(ray, projected) / max(.001, dot(projected, projected)), 0., 1.);
			vec3 passage = ray - span * t;
			float z = dot(passage, sight);
			float r = length(passage - sight * z);
			float open_lane = (1. - smoothstep(1.03, 1.66, r)) * smoothstep(.3, 1.2, z);
			float body = gaf_player_opening(passage, sight);
			alpha = max(alpha, max(open_lane, body) * entry_sight.w * (1. - room));
		}
		if (tidy_sections && alpha > section_alpha &&
				(belongs_to_shell(face_owner, port_field, field_rows.y) ||
				belongs_to_shell(face_owner, hall_field, field_rows.x) ||
				(room <= 0. && yard_shell(face_owner)))) {
			alpha = section_alpha;
		}
		// Bind only the buildings actually intersecting this sight line.
		// A negative tile is a freestanding canopy with no sealed volume.
		if (tidy_sections && hall_count > 0) {
			for (int h = 0; h < hall_count; h++) {
				vec4 lo = hall_lower[h];
				vec4 hi = hall_upper[h];
				if (hi.w < 0.) {
					// MSAA may shade just beyond the owning slab. Clamp at the
					// footprint, never at another building or the walking floor.
					vec3 u = clamp(face_owner, lo.xyz, hi.xyz - vec3(.001));
					if (any(greaterThan(abs(u - face_owner),vec3(.09,.005,.09)))) { continue; }
					vec2 seam = fract(u.xz) - .5;
					vec2 pad = step(vec2(.405), abs(seam)) * sign(seam) * .10;
					vec3 adjacent = clamp(u + vec3(pad.x,0.,pad.y), lo.xyz, hi.xyz - vec3(.001));
					if (yard_shell(u) || (u.y > lo.y + 1.75 && yard_shell(adjacent))) {
						alpha = max(alpha,min(1., section_alpha + lo.w));
					}
					continue;
				}
				if (any(lessThan(face_owner, lo.xyz)) || any(greaterThanEqual(face_owner, hi.xyz))) { continue; }
				if (hi.w > 0.) {
					if (face_owner.y < lo.y + hi.w) { continue; }
				} else if (hall_tile[h].x >= 0. && face_owner.y < lo.y + 5.) {
					ivec2 cell = ivec2(hall_tile[h] + floor(face_owner.xz - lo.xz));
					int bits = int(round(texelFetch(roof_columns, cell, 0).r * 255.));
					if (bits < 128 && face_owner.y < lo.y + float((bits & 63) - 1)) { continue; }
				}
				alpha = max(alpha, lo.w);
			}
		}
		if (alpha > 0.) {
			// Narrow the stippled rim once a room opens. Preserve the wider
			// fade during entry, and the original silhouette outdoors.
			alpha = mix(alpha, smoothstep(.18, .56, alpha), smoothstep(.7, 1., room));
			// At an exterior door use a tighter soft edge. Preserve the
			// full storey transition and the canopy silhouette.
			if (entry_focus > 0. && foliage < .75) {
				alpha = mix(alpha, smoothstep(.26, .77, alpha), entry_focus * (1. - room));
			}
			float rank = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
			if (alpha > rank) { discard; }
		}
	}
	vec3 color = texel.rgb * tint;
#ifdef TRAIL_SURFACE
	if (glyph < -.5 && trail_strength > 0. && !IN_SHADOW_PASS) {
		color = trail_color(color, face_owner.xz, block_width, lod, foliage > .03, int(-glyph) - 1);
	}
#endif
	if (follow_player && !IN_SHADOW_PASS && dot(NORMAL, VIEW_MATRIX[1].xyz) > .9) {
		color *= gaf_player_contact(relative_pos + player_focus, CAMERA_POSITION_WORLD);
	}
	float haze = smoothstep(range_xz.x, range_xz.y, length(delta_xz));
	ALBEDO = color * (1. - haze);
	EMISSION = mix(color * glow * 0.85, horizon, haze);
	if (foliage > .75) {
		// Keep the atlas hue at the tips. Diffuse through the darker layers
		// with a less saturated response than a second albedo multiply.
		vec3 diffuse = mix(color, sqrt(color), .48) * vec3(1.25, 1.06, .89);
		EMISSION += diffuse * crown_sky * (crown_exposure * (1. - haze));
	} else if (foliage > .25) {
		EMISSION += ALBEDO * crown_sky * .24;
#ifdef TRAIL_SURFACE
		EMISSION += wall_diffuse(color) * wall_sky * (.88 * crown_exposure * (1. - haze));
#endif
	} else if (foliage > .03) {
		EMISSION += ALBEDO * field_sky.rgb * crown_exposure;
#ifdef TRAIL_SURFACE
	} else if (foliage > .005) {
		EMISSION += wall_diffuse(color) * wall_sky * (crown_exposure * (1. - haze));
#endif
	}
#ifdef LAMP_FIELD
	EMISSION += ALBEDO * lamp_return;
#endif
#ifdef TRAIL_SURFACE
	if (interior > 0.) {
		EMISSION += wall_diffuse(ALBEDO) * room_sky * interior * (1. - glow);
	}
#endif
	ROUGHNESS = 1.0;
#endif
}
