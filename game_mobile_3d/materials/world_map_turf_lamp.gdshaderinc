// Standard Mobile materials have no per-light callback. Keep the palette
// correction inside the overhead pool and leave shadowing to the renderer.
uniform vec4 turf_pool = vec4(0.0);
uniform float turf_pool_weight = 0.0;

// Same snapped 12 x 24 x 12 half-height occupancy as lantern mist.
// Test from the continuous light position. Skip the receiver itself.
uniform vec4 turf_grid = vec4(0.0);
uniform ivec4 turf_columns[36];

float gaf_turf_visibility(vec3 delta) {
    float reach = min(length(delta), 5.4);
    vec3 stride = delta * (reach * inversesqrt(max(dot(delta, delta), 1e-6)) / 8.0);
    vec3 start = turf_pool.xyz - turf_grid.xyz;
    float covered = 0.0;
    for (int i = 0; i < 8; i++) {
        vec3 point = start + (float(i) + .5) * stride;
        ivec3 cell = clamp(ivec3(floor(point * vec3(1., 2., 1.))), ivec3(0), ivec3(11, 23, 11));
        int col = cell.z * 12 + cell.x;
        covered += float((turf_columns[col >> 2][col & 3] >> cell.y) & 1);
    }
    return 1.0 - turf_grid.w * smoothstep(0.0, .48, covered * reach / 8.0);
}

vec3 gaf_pool_palette(vec3 base, vec3 position_world) {
    vec3 delta = position_world - turf_pool.xyz;
    float q = dot(delta, delta) * turf_pool.w;
    float fade = 1.0 - smoothstep(.18, .90, q);
    float green = smoothstep(1.04, 1.30, base.g / max(.001, max(base.r, base.b)));
    if (fade * green > 0.0 && turf_grid.w > 0.0) {
        fade *= gaf_turf_visibility(delta);
    }
    return base * (vec3(1.0) + vec3(.18, -.05, .02) * (fade * green * turf_pool_weight));
}
