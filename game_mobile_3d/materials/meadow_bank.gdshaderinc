// Coordinates follow the high cell of the exposed quad. Down is in
// metres from its surveyed top, panel_fraction is 0 at the upper pair.
uniform float meadow_bank : hint_range(0.,1.) = 0.;
float meadow_bank_finish(inout vec3 color,vec2 rim,vec3 print_color,
        float coverage,float down,float panel_fraction,float footprint,float woods,float amount){
    float height=down/max(panel_fraction,.001);
    float above=max(0.,height-down);
    // Shallow paving joins are not grassy terrain steps.
    float weight=amount*smoothstep(.14,.36,height)*(1.-smoothstep(.045,.20,footprint));
    if(weight<=0.)return 1.;
    // The existing print is 16 texels/m. Read the actual top pixel, not
    // another copy of the pattern projected through the vertical face.
    float close_up=weight*(1.-smoothstep(.035,.11,footprint));
    if(coverage>0. && close_up>0.){
        vec3 top=textureLod(ground_motifs,rim*.125,0.).rgb;
        vec3 cap=color+(top.r-.502)*vec3(.135,.11,.041)+(top.b-.502)*vec3(.12,.09,.03);
        // The raw G channel includes potential bare patches, many of
        // which the broad horizontal wash suppresses. Factor that field
        // back in at the rim to avoid brown rectangles below green tops.
        if(top.g>0.){
            float field=textureLod(wash_plate,rim*(.104/128.),0.).r-.5;
            float broad=textureLod(wash_plate,rim*(.55/128.),0.).r-.5;
            float wear=top.g*smoothstep(-.27,.37,.13+field-.39*broad);
            vec3 worn=mix(vec3(.561,.43,.295),vec3(.37,.32,.217),woods);
            cap=mix(cap,worn,wear*.78);
        }
        color=mix(color,cap,close_up*coverage);
    }
    // Keep the contact attached to the sole of the wall, even on tall
    // banks. Avoid dark seams on shallow joins to paving.
    float toe=1.-smoothstep(.012,.46,above);
    float occlusion=toe*.264+(1.-smoothstep(.0,.115,above))*.092;
    vec3 clay=mix(vec3(.609,.46,.331),vec3(.412,.337,.266),woods);
    float soil=(1.-coverage)*(1.-smoothstep(.40,.92,down));
    color=mix(color,clay+print_color.x*vec3(.22,.19,.13),soil*weight*.34);
    color+=soil*close_up*print_color.z*vec3(.14,.105,.082);
    color*=vec3(1.)-toe*weight*vec3(.065,.021,-.042);
    return 1.-occlusion*weight*(1.+print_color.x*.23);
}
