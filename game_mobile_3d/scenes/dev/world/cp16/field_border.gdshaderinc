// 1 carries the meadow over dry headlands and a narrow fringe of lawn.
// 2 adds broken, trampled ground next to paths and a wider mowing fringe.
uniform int cp16_border = 0;

bool cp16_border_source(int land_id, bool trail_side) {
    return trail_side ? (land_id==9 || land_id==10 || land_id==28) : land_id<=2;
}

// Metre survey cells. Never count asphalt, cultivated rows, marked
// pitches or a drive as wild ground. Resolve only the facing pair when
// the reach is half a metre. The far pair matters on wider shoulders.
float cp16_border_distance(vec2 pixel_at, bool trail_side) {
    vec2 pivot=floor(pixel_at)+.5;
    vec2 delta=pixel_at-pivot;
    vec2 along_x=vec2(sign(delta.x),0.);
    vec2 along_z=vec2(0.,sign(delta.y));
    float shortest=2.;
    if(cp16_border_source(cp16_neighbor(pivot+along_x),trail_side))shortest=.5-abs(delta.x);
    if(cp16_border_source(cp16_neighbor(pivot+along_z),trail_side))shortest=min(shortest,.5-abs(delta.y));
    if(cp16_border>1 && shortest>1.){
        if(cp16_border_source(cp16_neighbor(pivot-along_x),trail_side))shortest=.5+abs(delta.x);
        if(cp16_border_source(cp16_neighbor(pivot-along_z),trail_side))shortest=min(shortest,.5+abs(delta.y));
    }
    return shortest;
}

// Vary the cut on the native soil grid. Let the existing material
// renderer apply exactly the same turf and contact response across the
// seam. Whole clusters switch stock, so the footprint stays crisp.
bool cp16_meadow_fringe(vec2 pixel_at) {
    float distance_m=cp16_border_distance(pixel_at,false);
    if(distance_m>1.)return false;
    vec2 px=floor(pixel_at*16.);
    float tuft=creek_chip(floor(px/vec2(3.,2.)))-.5;
    float sod=creek_chip(floor((px+tuft*2.)/vec2(7.,6.)))-.5;
    float clump=creek_chip(floor((px+sod*3.)/vec2(23.,19.)))-.5;
    float length_m=cp16_border==1?.48:.97;
    float growth=clamp(.51+.41*tuft+.55*sod+.54*clump,.10,.99);
    return distance_m<length_m*growth;
}

// Keep the dry tile in pockets against a walked edge. Use the original
// clover on the open side, even along a diagonal series of single cells.
vec3 cp16_headland(vec3 green_bed, vec3 dry_bed, vec2 pixel_at) {
    if(cp16_border==1)return green_bed;
    float distance_m=cp16_border_distance(pixel_at,true);
    if(distance_m>1.)return green_bed;
    vec2 px=floor(pixel_at*16.);
    float chip=creek_chip(floor(px/vec2(2.,3.)))-.5;
    float scuff=creek_chip(floor((px+chip*2.)/vec2(7.,5.)))-.5;
    float soil_run=textureLod(wash_plate,(pixel_at+vec2(8.5,11.75))/213.,0.).r-.5;
    float patch=soil_run+.29*scuff+.13*chip;
    float wear=(1.-smoothstep(.12,.94,distance_m-.37*patch))*smoothstep(-.27,.21,patch);
    vec3 tread=mix(dry_bed*vec3(.78,.71,.76),vec3(.224,.132,.061),.41+.34*scuff);
    return mix(green_bed,tread,.83*wear);
}
