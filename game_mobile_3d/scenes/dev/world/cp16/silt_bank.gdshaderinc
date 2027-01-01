// Only dry silt/sand immediately adjoining actual surface water.
// 1 interpolates a damp planform across convex and concave corners.
// 2 exposes clusters of broken plates where that planform cuts the lip.
uniform int cp16_silt_edge = 0;

float cp16_sb_wet(vec2 sb_cell) {
    float sb_id=round(textureLod(survey,(sb_cell-domain.xy)/domain.zw,0.).r*255.);
    return sb_id==4. || sb_id>=30. ? 1. : 0.;
}

void cp16_silt_bank(inout vec3 sb_soil, inout vec3 sb_normal, mat3 sb_view,
                    vec3 sb_pos, vec3 sb_face, int sb_kind, float sb_depth,
                    float sb_lee, float sb_stamp, float sb_span, inout float sb_ao) {
    bool sb_wall=abs(sb_face.y)<.12;
    if(cp16_silt_edge==0 || (sb_kind!=3 && sb_kind!=5) || sb_stamp<.89 ||
       sb_span>=.235 || (!sb_wall && sb_face.y<.995)) return;

    // The CP14 bank stores 128 + 68 * (water level - crest).
    // A 0.5 or 1 m apron only. Exclude deep cuts and buried walls.
    float sb_rise=(128.-round(sb_depth*255.))/68.;
    if(sb_rise<.48 || sb_rise>1.02) return;
    vec2 sb_q=(floor((sb_pos.xz-sb_face.xz*.018)*16.)+.5)/16.;
    vec2 sb_cell=floor(sb_q)+.5;
#ifdef BRUSH
    // The nearest bridge / jetty already supplies this oriented footprint.
    // Leave its landings in the existing shingle, on both sides of a span.
    if(cp16_span.z>0.) {
        vec2 sb_offset=sb_cell-cp16_span.xy;
        vec2 sb_size=cp16_span.zw+vec2(1.,1.25)+cp16_head;
        if(abs(dot(sb_offset,cp16_axis.xy))<sb_size.y &&
           abs(dot(sb_offset,vec2(cp16_axis.y,-cp16_axis.x)))<sb_size.x) return;
    }
#endif
    // Recover the continuous water fraction on the 2x2 stencil containing
    // this pixel. Two perpendicular wet edges form a single rounded tip.
    // An isolated dry corner carries the film only up to the shared point.
    vec2 sb_rel=sb_q-sb_cell;
    vec2 sb_side=sign(sb_rel);
    vec2 sb_w=abs(sb_rel);
    if(!sb_wall && max(sb_w.x,sb_w.y)<.094) return;
    float sb_wx=cp16_sb_wet(sb_cell+vec2(sb_side.x,0.));
    float sb_wz=cp16_sb_wet(sb_cell+vec2(0.,sb_side.y));
    if(sb_wall && dot(abs(sb_face.xz),vec2(sb_wx,sb_wz))<.5) return;
    if(sb_wx+sb_wz==0. && sb_w.x*sb_w.y<.10) return;
    float sb_diag=cp16_sb_wet(sb_cell+sb_side);
    float sb_turn=sb_diag-sb_wx-sb_wz;
    float sb_fill=dot(sb_w,vec2(sb_wx,sb_wz))+sb_turn*sb_w.x*sb_w.y;
    if(sb_fill<=.065) return;
    float sb_below=0.;
    if(sb_wall) {
        float sb_top=textureLod(relief_height,(sb_cell-domain.xy)/domain.zw,0.).r;
        if(sb_pos.y>sb_top+.01 || sb_pos.y<sb_top-sb_rise-.01) return;
        sb_below=(floor(max(0.,sb_top-sb_pos.y)*16.)+.5)/16.;
    }
    float sb_drop=clamp(sb_below/sb_rise,0.,1.);
    float sb_live=1.-smoothstep(.086,.235,sb_span);
    vec2 sb_run=vec2(.8*sb_q.x-.6*sb_q.y,.6*sb_q.x+.8*sb_q.y);
    float sb_fines=creek_chip(floor(sb_run*vec2(3.,4.)+sb_below*vec2(.5,4.)))-.5;
#ifdef BRUSH
    float sb_bank=textureLod(wash_plate,(sb_run*vec2(.31,.51)+vec2(22.,7.))/128.,0.).r-.5;
#else
    float sb_bank=creek_chip(floor(sb_run*vec2(.31,.51)))-.5;
#endif
    float sb_pool=smoothstep(-.167,.137,sb_bank+.145*sb_fines+.11*sb_lee);
    float sb_apron=smoothstep(.075,.49,sb_fill);
    float sb_tip=smoothstep(.38,.695,sb_fill);
    float sb_stain=smoothstep(.13,.62,sb_fill+.31*sb_drop+.24*(sb_pool-.5)+.083*sb_fines);
    float sb_power=sb_wall?1.:sb_apron;
    float sb_roll=0.;
    vec3 sb_coat;
    if(cp16_silt_edge==1) {
        // Broad soaked wedges, strongest where the former bright square
        // projects past the interpolated shoreline. Clods retain their print.
        vec3 sb_loam=sb_kind==5?vec3(.294,.193,.114):vec3(.229,.143,.089);
        vec3 sb_mud=mix(sb_loam,vec3(.135,.096,.072),sb_stain);
        sb_coat=mix(sb_soil*vec3(.92,.88,.85),sb_mud,.32+.37*sb_stain+.21*sb_tip);
        sb_coat*=1.+.115*sb_fines;
        sb_roll=.54+.19*sb_pool+.12*sb_tip-.14*sb_drop;
    } else {
        // Staggered, chamfered gravel plates under thin clay. Carry the
        // same fracture over the crest, opening it out towards the foot.
        vec2 sb_joint=sb_run*vec2(1.26,1.94)+vec2(.31,1.72)*sb_below;
        sb_joint.x+=.51*floor(sb_joint.y);
        float sb_split=creek_chip(floor(sb_joint));
        vec2 sb_mark=abs(fract(sb_joint)-.5);
        float sb_cut=max(max(sb_mark.x,sb_mark.y),.69*(sb_mark.x+sb_mark.y));
        float sb_slab=1.-smoothstep(.26,.435,sb_cut-.09*sb_split+.045*sb_fines);
        float sb_clump=smoothstep(.43,.86,sb_split+.64*sb_pool-.19);
        float sb_plate=sb_slab*sb_clump;
        vec3 sb_grit=mix(vec3(.16,.095,.049),vec3(.099,.074,.053),sb_stain);
        vec3 sb_stone=mix(vec3(.193,.170,.126),vec3(.348,.293,.208),sb_split);
        sb_stone*=1.-.31*sb_cut+.13*sb_fines-.16*sb_drop;
        sb_coat=mix(sb_soil,sb_grit,.28+.36*sb_stain);
        sb_coat=mix(sb_coat,sb_stone,sb_plate*.82);
        sb_roll=.39+.32*sb_plate+.14*sb_tip;
    }
    float sb_amount=sb_live*sb_power;
    sb_soil=mix(sb_soil,sb_coat,sb_amount);
    if(sb_wall) {
        // Face the eroded lip partway towards the neighbouring wet panel.
        // Keep the exact tread and object contacts. The shadow on the water
        // belongs to the water pass and is deliberately left untouched.
        vec2 sb_grad=sb_side*(vec2(sb_wx,sb_wz)+sb_turn*sb_w.yx);
        vec2 sb_out=mix(sb_face.xz,sb_grad,.55);
        vec3 sb_n=normalize(vec3(sb_out.x,sb_roll,sb_out.y));
        sb_normal=normalize(mix(sb_normal,sb_view*sb_n,sb_live));
        sb_ao*=1.-.34*sb_live*sb_roll*(1.-smoothstep(.7,1.,sb_drop));
    }
}
