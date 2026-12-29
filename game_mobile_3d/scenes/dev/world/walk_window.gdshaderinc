// One silhouette in camera space for overlapping leaf shells, spruce,
// branches and trunks. Keep the light view intact, even within the window.
uniform vec3 sight_lead=vec3(0.);
uniform bool tight_walk=false;
uniform float lantern_rim=0.;
uniform float brush_rim=0.;
uniform bool clear_lens=false;
float leaf_screen(vec2 pixel){
    // Static screen coordinates shared by every nested shell. Avoid
    // temporal jitter or the need for a transparent pass in Mobile.
    vec2 cell=floor(pixel);
    cell+=floor(cell/7.)*vec2(19.,43.);
    return fract(52.9829189*fract(dot(cell,vec2(.06711056,.00583715))));
}

// Adjacent levels cover disjoint screen pixels. One shadow caster remains.
// Positive values reveal the new level, negative values retain the old.
instance uniform float stand_mix=1.;
bool skip_stand(vec2 pixel){
    if(stand_mix>=1.)return false;
    float gate=threshold(pixel);
    return stand_mix<0.? gate<1.+stand_mix:gate>=stand_mix;
}
bool behind_plant(vec3 delta,mat3 camera_axes,vec2 pixel,float reveal_weight,float radius_scale){
    vec3 gap=camera_axes*delta;
    vec3 spine=camera_axes*vec3(0.,1.72,0.);
    gap-=spine*clamp(dot(gap.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.06,.97);
    vec3 reach=camera_axes*sight_lead;
    if(!tight_walk)gap-=reach*clamp(dot(gap.xy,reach.xy)/max(.001,dot(reach.xy,reach.xy)),0.,1.);
    float front=tight_walk?smoothstep(-.04,.64,gap.z):smoothstep(.012,.46,gap.z);
    // A blade meeting the player can cross a moving boot or sleeve
    // before reaching the deeper tree threshold. Protect just that core.
    if(radius_scale<.5){
        float core=1.-smoothstep(.31,.45,length(gap.xy));
        front=mix(front,smoothstep(-.055,.12,gap.z),core);
    }
    float r=length(gap.xy*vec2(.92,1.))/radius_scale;
    float edge=tight_walk?smoothstep(.68,2.34,r):smoothstep(1.12,1.88,r);
    if(brush_rim>0.){
        float overhead=smoothstep(1.5,6.,gap.z);
        edge=mix(edge,smoothstep(.86,2.08+.39*overhead,r),brush_rim);
    }else if(lantern_rim>0.){
        // Protect Jade's shoulders, return leaves sooner over the head.
        float cap=smoothstep(.0,.76,gap.y);
        float fade=smoothstep(.73-.26*cap,2.12-.31*cap,r);
        edge=mix(edge,fade*(1.+(.28+.33*cap)*(1.-fade)),lantern_rim);
    }
    // All overlapping layers share one coverage rank. Keep the grid for
    // LOD swaps, but avoid its 16 visible steps around the player.
    float coverage=front*(1.-edge)*reveal_weight;
    if(coverage<=0.)return false;
    if(coverage>=1.)return true;
    return coverage>leaf_screen(pixel);
}
bool behind_crown(vec3 delta,mat3 camera_axes,vec2 pixel,float reveal_weight){
    return behind_plant(delta,camera_axes,pixel,reveal_weight,1.);
}
