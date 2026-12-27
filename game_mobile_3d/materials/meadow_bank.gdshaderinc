// Coordinates follow the high cell of the exposed quad. Down is in
// metres from its surveyed top, panel_fraction is 0 at the upper pair.
uniform float meadow_bank : hint_range(0.,1.) = 0.;
float meadow_bank_finish(inout vec3 color,vec2 rim,vec3 print_color,
        float coverage,float down,float panel_fraction,float footprint,float woods,float amount){
    // The existing print is 16 texels/m. Read the actual top pixel, not
    // another copy of the pattern projected through the vertical face.
    float close_up=amount*(1.-smoothstep(.035,.11,footprint));
    if(coverage>0. && close_up>0.){
        vec3 top=textureLod(ground_motifs,rim*.125,0.).rgb;
        vec3 cap=color+(top.r-.502)*vec3(.19,.15,.075)+(top.b-.502)*vec3(.19,.15,.042);
        vec3 worn=mix(vec3(.561,.43,.295),vec3(.37,.32,.217),woods);
        cap=mix(cap,worn,top.g*.84);
        color=mix(color,cap,close_up*coverage);
    }
    float height=down/max(panel_fraction,.001);
    float above=max(0.,height-down);
    // Keep the contact attached to the sole of the wall, even on tall
    // banks. Avoid dark seams on shallow joins to paving.
    float toe=1.-smoothstep(.012,.46,above);
    float occlusion=toe*.255+(1.-smoothstep(.0,.115,above))*.071;
    float weight=amount*smoothstep(.14,.36,height)*(1.-smoothstep(.045,.20,footprint));
    vec3 clay=mix(vec3(.609,.46,.331),vec3(.412,.337,.266),woods);
    float soil=(1.-coverage)*(1.-smoothstep(.40,.92,down));
    color=mix(color,clay+print_color.x*vec3(.18,.16,.11),soil*weight*.50);
    color+=soil*close_up*print_color.z*vec3(.086,.072,.05);
    return 1.-occlusion*weight*(1.+print_color.x*.23);
}
