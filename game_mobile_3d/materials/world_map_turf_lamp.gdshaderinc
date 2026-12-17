// Standard Mobile materials have no per-light callback. Keep the palette
// correction inside the overhead pool and leave shadowing to the renderer.
uniform vec4 turf_pool = vec4(0.0);
uniform float turf_pool_weight = 0.0;

vec3 gaf_pool_palette(vec3 base, vec3 position_world) {
    vec3 delta = position_world - turf_pool.xyz;
    float q = dot(delta, delta) * turf_pool.w;
    float fade = 1.0 - smoothstep(.18, .90, q);
    float green = smoothstep(1.04, 1.30, base.g / max(.001, max(base.r, base.b)));
    return base * (vec3(1.0) + vec3(.18, -.05, .02) * (fade * green * turf_pool_weight));
}
