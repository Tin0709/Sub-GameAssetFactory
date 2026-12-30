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
uniform float cp16_understory=0.;
float cp16_cluster(vec2 cell){
    vec3 t=fract(cell.xyx*vec3(.1031,.1030,.0973));
    t+=dot(t,t.yzx+33.33);
    return fract((t.x+t.y)*t.z);
}
// The player silhouette is the only fully transparent core. Tree crowns
// closer to the screen get an opening towards the ground. Keep the
// shadow caster and the outer side of each crown intact.
bool behind_crown(vec3 site,vec3 hero_at,mat3 camera_axes,vec2 pixel,float strength,vec3 root,float tree_height){
    vec3 delta=site-hero_at;
    if(cp16_window==0)return behind_plant(delta,camera_axes,pixel,strength,1.);
    vec3 foot=camera_axes*delta;
    if(foot.z<=-.018 || abs(foot.x)>6.)return false;
    vec3 spine=camera_axes*vec3(0.,1.72,0.);
    vec2 up=normalize(spine.xy+vec2(.00001));
    float torso=clamp(dot(foot.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.07,.94);
    foot-=spine*torso;
    float limb=length(foot.xy*vec2(.95,1.));
    if(limb>5.75 || foot.z<=-.018)return false;
    float front=smoothstep(-.018,.34,foot.z)*strength;
    if(limb<.39 && front>=1.)return true;
    vec2 anchor=(camera_axes*site).xy;
    float rank=cp16_cluster(floor(anchor*8.));
    float glare=cp16_cluster(floor(anchor*3.));
    // On a trail we need to see the next step. Use the same smoothed lead as
    // the walking camera. Aperture changes through a stand, never per frame.
    vec2 motion=(camera_axes*sight_lead).xy;
    vec2 before=foot.xy-motion*clamp(dot(foot.xy,motion)/max(.01,dot(motion,motion)),0.,1.26);
    vec2 tangent=vec2(up.y,-up.x);
    vec2 axis=(camera_axes*(root-hero_at)).xy;
    float back=-dot(axis,up);
    float drift=dot(axis,tangent);
    float along=dot(foot.xy,up);
    float lateral=dot(foot.xy,tangent);
    float opening=smoothstep(1.1,7.75,foot.z);
    float patch=cp16_cluster(floor(anchor*vec2(2.,2.75)));
    float blade=(glare-.5)*.23+(patch-.5)*.49;
    float near_path=1.-smoothstep(.39,1.23,length(before)+blade*.49);
    float shape=max(abs(before.x),abs(before.y))+.24*min(abs(before.x),abs(before.y));
    float h=clamp(.39+.25*along,.0,1.);
    float break_up=.55*blade+.53*(cp16_cluster(floor(site.xz*.97))-.5);
    float centre=smoothstep(1.5,4.,back)*(1.-smoothstep(.88,2.9,abs(drift)));
    float wash=centre*(1.-smoothstep(.4,4.45+opening,shape+break_up));
    float arch=1.-smoothstep(.42+.26*h,1.35+opening*(.58+.73*h),shape+break_up);
    float keep=1.-smoothstep(.16,.81,abs(lateral-drift));
    float join=keep*(1.-smoothstep(-1.75,-.61,along));
    float weight=max(.97*near_path,arch*(1.-.70*join)+wash*.32*(1.-arch));
    weight=max(weight,1.-smoothstep(.39,.62,limb));
    float forest=smoothstep(2.96,5.71,back)*smoothstep(6.,9.8,tree_height)*cp16_understory;
    if(forest>0.){
        float bottom=-along;
        float side=abs(lateral);
        float pitch=clamp(.15+bottom*.58,.0,1.);
        float tall=smoothstep(3.4,7.5,back);
        float broad=smoothstep(.0,.86,abs(drift));
        float away=sign(drift)*lateral;
        float r=max(side-.35*broad*(side-away)+.14*abs(bottom),
                    max(-bottom+.21*side,bottom*(.7-.12*opening)));
        float reach=mix(.73,1.30,opening)+tall*.52+pitch*opening*1.37;
        float tuft=cp16_cluster(floor(site.xz*2.1)+floor(site.y*1.7));
        r+=(tuft-.5)*.53+(glare-.5)*.28;
        float edge=mix(.67,reach,forest);
        weight=max(weight,1.-smoothstep(edge-.42,edge+.41,r));
    }
    // A canopy over the path can enclose the entire visible silhouette.
    // Clear the occluding tree by its projected stem instead of drilling
    // concentric holes through independent leaves. Keep the foot of the stem.
    if(cp16_window>=2 && tree_height>1.5){
        vec3 base=camera_axes*(root-hero_at);
        float half_h=tree_height/1.72;
        vec3 peak=base+spine*half_h;
        float sx=abs(dot(base.xy-motion*.43,tangent));
        float reach_axis=dot(peak.xy,up);
        float radius=clamp(.23*tree_height,.57,2.6);
        float left=smoothstep(.08,1.18,back+.27*radius);
        float high=smoothstep(-1.2,.62,reach_axis+.42*radius);
        float clear=left*high*(1.-smoothstep(.57+.45*radius,1.55+.62*radius,sx));
        float trunk=site.y-root.y;
        float retain=smoothstep(.72,1.7,trunk);
        if(cp16_window>=4){
            // Keep foreground trees which only brush the edges of the view.
            // Resolve the higher crowns as a unit. Lower trunks stay in the
            // world and continue to indicate the physical obstruction.
            float overlap=min(reach_axis+.44*radius,back+.31*radius);
            float gap_y=max(.0,.35-overlap);
            float gap_x=max(.0,sx-.52*radius);
            float margin=length(vec2(gap_x,gap_y));
            float overlap_factor=(1.-smoothstep(.76,1.55,margin))*smoothstep(.08,.72,back);
            float root_bias=smoothstep(.10,.89,trunk);
            float aligned=(1.-smoothstep(.14,.83,margin))*smoothstep(.14,.58,back);
            float near_stem=smoothstep(.52,.94,aligned);
            float root_fade=mix(smoothstep(.50,1.19,trunk),root_bias,near_stem);
            float gate=smoothstep(.18,.88,overlap_factor);
            if(cp16_window>=6){
                float grove=smoothstep(.04,.68,cp16_understory);
                float crown_cross=1.-smoothstep(.03,.83,margin);
                float standalone=1.-smoothstep(.97,2.18,shape+.72*break_up);
                float core=max(1.-smoothstep(.4,.62,limb),near_path*.92);
                float local=max(core,standalone*smoothstep(.3,.89,weight));
                float pole=(1.-smoothstep(.24,.65,sx))*smoothstep(.72,2.30,back);
                float bias=smoothstep(3.24,6.68,tree_height);
                float clear_trail=grove;
                if(cp16_window==7){
                    clear_trail=max(grove,bias*max(pole,crown_cross*.65));
                    local=max(core,smoothstep(.3,.84,weight)*standalone);
                }
                float strength_cut=smoothstep(.15,.87,gate)*root_fade;
                float avoid=max(smoothstep(.31,.74,weight),strength_cut);
                weight=mix(local,avoid,clear_trail);
                if(cp16_window>=8){
                    // Test the footprint of this crown against the stem of
                    // the projected path. A tree on an intervening slope
                    // can hide the entire trail even far below the eye.
                    float group=smoothstep(.03,.52,cp16_understory);
                    float tall_scope=smoothstep(7.0,13.0,tree_height);
                    float behind=1.-smoothstep(-.83,.37,-reach_axis);
                    float inside=1.-smoothstep(.12,.65,sx);
                    float buried=inside*behind*smoothstep(.72,1.53,back);
                    float embrace=max(group,buried);
                    float extent=mix(.45,.82,tall_scope);
                    float hid=length(vec2(max(.0,sx-radius*extent),gap_y));
                    float focus=(1.-smoothstep(.86,1.73,hid))*smoothstep(.23,.97,back);
                    float ease=smoothstep(.11,.85,focus);
                    float hill=smoothstep(.27,.76,weight);
                    float footpath=1.-smoothstep(.68,1.54,shape+.59*break_up);
                    float branch=max(core,footpath*smoothstep(.38,.82,weight));
                    if(cp16_window==8){
                        weight=mix(branch,max(hill,ease*root_fade),embrace);
                    }else{
                        // When a sliver of the canopy covers the path, let
                        // its near side frame the view. Keep the outer side.
                        float soft=1.-smoothstep(1.,2.47,abs(lateral)+blade*.62);
                        float along_path=1.-smoothstep(2.14,3.86,abs(along)+blade);
                        float portal=soft*along_path*smoothstep(.65,2.48,foot.z);
                        float sweep=max(ease*root_fade,smoothstep(.27,.71,portal));
                        weight=mix(branch,max(sweep,hill),embrace);
                    }
                }
            }else if(cp16_window==4){
                weight=max(gate*root_fade,smoothstep(.36,.66,weight));
            }else{
                // Screen-space grain stays in narrow bands along the natural
                // silhouette of each leaf group rather than filling its centre.
                float card=cp16_cluster(floor(site.xz*1.52)+floor(site.y*1.6));
                float roll=(card-.5)*.37+(patch-.5)*.23;
                float rise=smoothstep(.05,1.,trunk+.6*roll);
                float amount=(.97-.27*margin+roll*.43)*gate;
                float w=smoothstep(.57,.82,weight+.32*roll);
                weight=max(w,smoothstep(.26,.68,amount)*rise);
            }
        }else if(cp16_window==2){
            weight=max(smoothstep(.18,.80,weight),clear*retain);
        }else{
            // A foreground branch is attached to its tree. Open
            // vertically into the trail, keeping a solid outer edge.
            float fall=1.-smoothstep(.42,1.6,along-reach_axis);
            float drift_side=abs(lateral-.23*drift);
            float gap=1.-smoothstep(.96+.41*radius,1.94+.58*radius,drift_side+blade);
            float below=1.-smoothstep(2.18,3.8,-along);
            float let_through=smoothstep(.31,.94,clear)*fall*gap*below;
            weight=max(weight,let_through);
            weight=max(weight,.86*near_path);
            weight=smoothstep(.25,.73,weight+.19*(rank-.5));
        }
    }
    weight*=front;
    return weight>=1. || (weight>0. && weight>mix(rank,leaf_screen(pixel),.85));
}
