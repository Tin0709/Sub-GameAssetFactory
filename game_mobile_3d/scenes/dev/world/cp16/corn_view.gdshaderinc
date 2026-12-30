// Near CP14 maize only. Root, UVs, instance count and the shadow mesh are
// shared across both treatments. Run after card folding and before sway.
uniform int cp16_corn_view = 0;

// A short run of late starts, staggered between neighbouring drills. Use
// planted coordinates, never the wind, camera or the current streaming page.
float cp16_corn_late(vec2 bed, float seed) {
    float lane = floor(bed.y * 1.13);
    float block = floor(bed.x * .314 + fract(lane * .386) * 2.7);
    vec3 k = fract(vec3(block, lane, block) * vec3(.1031, .1030, .0973));
    k += dot(k, k.yzx + 33.33);
    float stand = fract((k.x + k.y) * k.z);
    return 1. - smoothstep(.12, .47, stand + .24 * (seed - .5));
}

vec3 cp16_corn_shoot(vec3 shoot, mat3 axes, vec2 bed, float seed, float stage,
                     inout vec2 sway) {
    // H03, H05 and Y01 all drill roughly east-west. The individual yaw
    // includes a random eighth-turn, so resolve cross-row width in world Z.
    // Transform the whole shoot together, including both sides of every
    // fold and the silk. The stalk's axis retains its existing seasonal lean.
    vec2 across = vec2(axes[0].z, axes[2].z);
    float side = dot(shoot.xz, across) / max(.01, dot(across, across));
    float width;
    float depth;
    float rise;
    if (cp16_corn_view == 1) {
        // Upright, narrow fans. Keep the planted ribbons continuous along
        // the drill but leave daylight between each pair and the next.
        width = .89 + .07 * seed;
        depth = .49 + .13 * stage + .05 * seed;
        rise = .82 + .07 * stage + .04 * seed;
    } else {
        // Fuller mature plants with real breaks in their skyline. Small
        // starts still have a base and cast a correspondingly short shadow.
        float late = cp16_corn_late(bed, seed);
        width = mix(.96, .59, late);
        depth = mix(.79, .43, late);
        rise = mix(.95, .49, late) + .045 * (seed - .5);
        sway *= 1. - .46 * late;
    }
    shoot.xz = shoot.xz * width + across * (side * (depth - width));
    shoot.y *= rise;

    // Part the two sides of the planted strip at shoulder height. The
    // existing sway multiplier in corn.gdshader tapers the bend to zero at
    // the root. A small lead accommodates a turn without snapping sides.
    vec2 d = bed - hero.xz;
    if (follow && dot(d, d) < 16.) {
        d -= .35 * sight_lead.xz;
        float span = 1. - smoothstep(.58, 2.65, abs(d.x));
        float bend = d.y * (1. - smoothstep(.38, 1.06, abs(d.y)));
        sway.y += .62 * span * bend * rise;
    }
    return shoot;
}
