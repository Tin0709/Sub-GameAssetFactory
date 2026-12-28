// Large areas of packed clay, with isolated warmer chips and cool stone
// clusters. Use the existing 16 texel/metre page and preserve grassy edges.
vec3 trail_paint(vec3 base, vec4 stamp, float broad, float patch, float worn){
    float clod=stamp.r-.502;
    float chip=stamp.a-.502;
    float bed=smoothstep(-.03,.33,.71*broad-.52*patch+.53*clod+.23*stamp.g);
    float green=smoothstep(-.127,-.006,base.g-base.r);
    vec3 clay=base*vec3(.986,.964,.998);
    vec3 stone=mix(base,vec3(.493,.415,.385),.53)+.12*clod;
    vec3 soil=mix(clay,stone,bed*.79);
    soil+=clod*.101+chip*(.146+.19*bed)+stamp.g*.023-.016*worn;
    return mix(base,soil,(.87-.27*worn)*(1.-green));
}
