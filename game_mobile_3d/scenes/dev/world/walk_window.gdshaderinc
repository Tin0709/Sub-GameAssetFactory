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
// Resolve a whole cluster in the same frame of reference as the tree.
// Never called in a shadow pass. Tree sizes and view depth are metres.
uniform int cp16_window=0;
float cp16_cluster(vec2 cell){
    vec3 t=fract(cell.xyx*vec3(.1031,.1030,.0973));
    t+=dot(t,t.yzx+33.33);
    return fract((t.x+t.y)*t.z);
}
bool behind_crown(vec3 site,vec3 hero_at,mat3 camera_axes,vec2 pixel,float reveal_weight,vec3 root,float tree_height){
    vec3 delta=site-hero_at;
    if(cp16_window==0)return behind_plant(delta,camera_axes,pixel,reveal_weight,1.);
    vec3 gap=camera_axes*delta;
    if(gap.z<-.04)return false;
    vec3 spine=camera_axes*vec3(0.,1.72,0.);
    gap-=spine*clamp(dot(gap.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.06,.97);
    vec3 reach=camera_axes*sight_lead;
    if(!tight_walk)gap-=reach*clamp(dot(gap.xy,reach.xy)/max(.001,dot(reach.xy,reach.xy)),0.,1.);
    float dist=length(gap.xy);
    if(dist>9.)return false;
    float front=smoothstep(-.028,.32,gap.z)*reveal_weight;
    float relief=smoothstep(.7,5.2,gap.z);
    vec2 anchor=(camera_axes*site).xy;
    float rank=cp16_cluster(floor(anchor*8.));
    float tuft=cp16_cluster(floor(site.xz*1.8)+floor(site.y*1.6));
    vec2 up=normalize(spine.xy+vec2(.00001));
    vec2 across=vec2(up.y,-up.x);
    vec3 axis=camera_axes*(root-hero_at);
    float side=abs(dot(axis.xy,across));
    float back=-dot(axis.xy,up);
    float h=site.y-root.y;
    float height_m=max(2.4,tree_height);
    float size=smoothstep(4.6,10.,height_m);
    float offset=max(0.,back-.83*height_m-1.07);
    float width=.86+2.41*size;
    float skirt=1.-smoothstep(.57,.83,dist);
    float lower=dot(gap.xy,up);
    float spread=mix(.7,2.02,relief)+1.71*smoothstep(.12,3.72,-lower);
    float edge_x=abs(dot(gap.xy,across));
    float edge_y=max(0.,lower+.22*edge_x);
    float edge=max(edge_x,edge_y)+(.5-tuft)*.85;
    float far_apron=1.-smoothstep(spread*.82,spread*1.14,edge);
    // Hold saplings to the side of the actor. Raise the cut towards
    // whole branch levels for trees whose centre is farther from the ray.
    float margin=side+max(0.,offset-.3)*.4;
    float show=smoothstep(width-.17,width+.88,margin);
    float base=max(0.,.66-back)*2.+show*height_m*1.86;
    float level=smoothstep(base-.39,base+.39,h+(.5-tuft)*.63);
    float mid=smoothstep(1.9,4.6,gap.z)*far_apron*size;
    float body=smoothstep(.32,1.42,h);
    float axis_hit=1.-smoothstep(.72,1.17,side);
    float center=axis_hit*smoothstep(.26,1.1,back)*(1.-smoothstep(1.,3.7,offset));
    float fade=max(skirt,max(max((1.-smoothstep(.91,1.68,offset))*level,center)*body,
                    mid*(1.-smoothstep(3.4,6.,side))));
    float coverage=fade*front;
    if(coverage<=0. || coverage>=1.)return coverage>=1.;
    return coverage>mix(rank,leaf_screen(pixel),.22);
}
