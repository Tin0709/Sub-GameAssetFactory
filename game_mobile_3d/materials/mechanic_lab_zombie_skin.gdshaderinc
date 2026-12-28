uniform sampler2D living_skin : source_color, filter_nearest, repeat_enable;
uniform sampler2D corpse_skin : source_color, filter_nearest, repeat_disable;
uniform float skin_eye_emission = 0.0;
// Preserve the corpse tint across skin swaps. Flash uses slot zero.
instance uniform float desaturation : instance_index(1) = 0.0;
instance uniform vec2 ledge_shift : instance_index(4) = vec2(0.0);

#ifdef MOSSY_SKIN
instance uniform bool moss_ground : instance_index(7) = false;
instance uniform vec4 moss_center : instance_index(5) = vec4(0.0);
instance uniform vec4 moss_half : instance_index(6) = vec4(0.0);
#endif

void vertex() {
#ifdef MOSSY_SKIN
	if (moss_ground && COLOR.r > 0.5) {
		float height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
		float fold = max(0.0, 0.04 - height);
		vec3 up = transpose(mat3(MODEL_MATRIX))[1];
		VERTEX += up * (fold * fold / ((fold + 0.034) * max(dot(up, up), 0.0001)));
	}
	if (moss_half.y > 0.0 && COLOR.r > 0.5) {
		vec3 n = vec3(moss_center.w, 0.0, moss_half.w);
		vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - moss_center.xyz;
		vec3 side = abs(p) - moss_half.xyz;
		float edge = max(side.y, dot(side.xz, abs(n.zx)));
		float gap = dot(p, n) - dot(moss_half.xyz, abs(n));
		// Ease into contact over 4 cm. Keep a small clearance for grazing views.
		float fold = max(0.0, 0.04 - gap);
		fold *= fold / (fold + 0.034);
		vec3 axis = transpose(mat3(MODEL_MATRIX)) * n;
		VERTEX += axis * (fold * (1.0 - smoothstep(0.0, 0.07, edge)) / max(dot(axis, axis), 0.0001));
	}
#endif
	// Presentation only. Keep skeleton samples, damage and ragdoll in world space.
	MODELVIEW_MATRIX[3].xyz += mat3(VIEW_MATRIX) * vec3(ledge_shift.x, 0.0, ledge_shift.y);
}

uniform vec3 hero_view = vec3(0.0);

void fragment() {
	// The same screen-space mask cuts through overlapping blockers, never shadows.
	if (!IN_SHADOW_PASS && hero_view.z < 0.0 && VERTEX.z > hero_view.z) {
		vec3 q = VERTEX - hero_view;
		q.y -= clamp(q.y, -0.40, 0.45);
		float r2 = dot(q.xy, q.xy);
		// Radii squared: clear core 0.35 m, feather ends at 0.50 m.
		if (r2 < 0.25) {
			float cover = (1.0 - smoothstep(0.1225, 0.25, r2)) * smoothstep(0.02, 0.30, q.z);
			float noise = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
			if (noise < cover) discard;
		}
	}
#ifdef ZOMBIE_CORPSE_FADE
	// One screen-space threshold removes pixels across the intact model.
	uvec2 pixel = uvec2(FRAGCOORD.xy);
	uint seed = pixel.x * 1973u + pixel.y * 9277u;
	seed ^= seed >> 16u;
	seed *= 0x7feb352du;
	seed ^= seed >> 15u;
	seed *= 0x846ca68bu;
	seed ^= seed >> 16u;
	float threshold = float(seed & 0xffu) / 256.0;
	if (threshold < corpse_fade) {
		discard;
	}
#endif
	vec4 skin = desaturation > 0.0 ? texture(corpse_skin, UV) : texture(living_skin, UV);
#ifdef MOSSY_SKIN
	// The right half contains double-sided foliage cards, the left half stores eye emission.
	if (UV.x >= 0.5) {
		if (skin.a < 0.5) { discard; }
		skin.a = 0.0;
	}
#endif
	vec3 color = skin.rgb;
	float gray = dot(color, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(color, vec3(gray), desaturation);
	ROUGHNESS = 1.0;
	SPECULAR = 0.5;
	// In the custom atlas, alpha marks the texels that glow in the Blender skin.
	EMISSION = skin_eye_emission * skin.a * color * (1.0 - desaturation);
#ifdef ZOMBIE_HIT_FLASH
	// Blend the existing unlit flash into the lit skin in Forward Mobile.
	float opacity = hit_flash * 0.88;
	AO_LIGHT_AFFECT = 1.0;
	if (neon_surface_flash) {
		// Leave the shadowed texels darker and carry the skin color into the flash.
		float lift = min(0.25 + gray * 0.85, 0.90);
		AO = 1.0 - opacity * 0.45;
		EMISSION += opacity * (vec3(flash_red, 1.70, 0.55) * lift + color * 1.05);
	} else {
		AO = 1.0 - opacity;
		EMISSION += vec3(flash_red, 1.93, 0.70) * opacity;
	}
#endif
}
