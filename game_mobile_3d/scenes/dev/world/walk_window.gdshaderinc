// One silhouette in camera space for overlapping leaf shells, spruce,
// branches and trunks. Keep the light view intact, even within the window.
uniform vec3 sight_lead=vec3(0.);
uniform bool tight_walk=false;
uniform float brush_rim=0.;
uniform float dusk_feather=0.;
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
#if defined(WALK_TREE) || defined(TREE_CROWN)
// Share the trunk opening across tree representations. Leave the
// collision-bearing base visible and never trim the light's view.
uniform float crown_clearance : hint_range(0.,1.)=1.;
uniform bool test_bypass=false;
varying flat vec2 stand_opening;
vec2 crown_window_at(vec3 root,vec3 actor,float reach,mat3 view_axes){
    vec3 base=view_axes*(root-actor);
    vec3 up=view_axes[1];
    if(test_bypass && abs(base.x)>1.721+abs(up.x)*max(.6,reach))return vec2(0.);
    float h=clamp((.72*up.y-base.y)/max(.1,up.y),.6,max(.6,reach));
    vec3 pass=base+up*h;
    float proximity=length(pass.xy-vec2(0.,.72*up.y));
    float front=smoothstep(.52,1.7,pass.z-.72*up.z);
    return vec2(crown_clearance*front*(1.-smoothstep(.56,1.72,proximity)),root.y);
}
bool crown_hidden(float y,vec3 relative,mat3 axes,vec2 center,float scale){
    if(stand_opening.x<=0.)return false;
    float fade=stand_opening.x*smoothstep(.26,.88,y-stand_opening.y);
    if(fade>=.975)return true;
    if(fade<=0.)return false;
    // Same walker-relative coverage as behind_crown, including during a pan.
    vec2 pixel=center+(axes*relative).xy*vec2(1.,-1.)*scale;
    return fade>leaf_screen(pixel);
}
const float walk_base=-2.6;
#else
const float walk_base=.58;
#endif
bool behind_crown(vec3 delta,mat3 camera_axes,vec2 screen_center,float pixels_per_meter){
    vec3 gap=camera_axes*delta;
    vec2 walker_xy=gap.xy;
#if defined(WALK_TREE) || defined(TREE_CROWN)
    // Judge a downhill trunk at knee level so its lower half does not
    // reappear as an open box when the camera looks through the top.
    gap+=camera_axes[1]*max(0.,.55-delta.y);
#endif
    vec3 spine=camera_axes*vec3(0.,1.72,0.);
    gap-=spine*clamp(dot(gap.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.06,.97);
    vec3 reach=camera_axes*sight_lead;
    if(!tight_walk)gap-=reach*clamp(dot(gap.xy,reach.xy)/max(.001,dot(reach.xy,reach.xy)),0.,1.);
    float front=tight_walk?smoothstep(-.04,.64,gap.z):smoothstep(.012,.46,gap.z);
    float r=length(gap.xy*vec2(.92,1.));
    float edge=tight_walk?smoothstep(.68,2.34,r):smoothstep(1.12,1.88,r);
    if(brush_rim>0.){
        float overhead=smoothstep(1.5,6.,gap.z);
        edge=mix(edge,smoothstep(.86,2.08+.39*overhead,r),brush_rim);
    }
    // Keep the centre open for the actor. A broader transition on high
    // branches breaks up the hard lamp silhouette without moving the light.
    if(dusk_feather>0. && !tight_walk){
        float high=smoothstep(1.5,6.,gap.z);
        float shoulder=abs(gap.x)*.12;
        float soft=smoothstep(.76,2.03+.32*high,r+shoulder);
        edge=mix(edge,soft,dusk_feather);
    }
    // All overlapping layers share one coverage rank. Keep the grid for
    // LOD swaps, but avoid its 16 visible steps around the player.
    float coverage=front*(1.-edge);
#if defined(WALK_TREE) || defined(TREE_CROWN)
    // Include the step below the walker and fade the trunk into the same
    // coverage mask as the crown. Rocks retain their solid shelf.
    // Resolve nearly open foreground stems below the knee. Keep the
    // broad, graded transition on foliage above the player's waist.
    float lower=1.-smoothstep(.55,1.15,delta.y);
    coverage=mix(coverage,smoothstep(.04,.78,coverage),lower);
    coverage*=smoothstep(walk_base,-1.8,delta.y);
#endif
    if(coverage<=0.)return false;
    if(coverage>=1.)return true;
    // Anchor both axes to the walker so a camera pan cannot re-roll
    // the shared coverage pattern across overlapping crowns.
    vec2 pixel=screen_center+walker_xy*vec2(1.,-1.)*pixels_per_meter;
    return coverage>leaf_screen(pixel);
}
