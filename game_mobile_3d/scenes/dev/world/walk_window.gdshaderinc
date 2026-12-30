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

// Recover the end grain of the exposed trunk from its *front* wall.
// The view ray crosses that wall above the trimmed top, then the top,
// then the ground. Keep only rays inside the trunk at the cut height.
// Shadows retain the geometry of the intact tree.
float cp16_end_grain(vec3 point,vec3 root,vec3 to_camera,float cut,float width){
    float above=point.y-root.y-cut;
    if(above<-.015 || above>1.48 || to_camera.y<.32 || width<.04)return -1.;
    vec2 q=point.xz-root.xz-to_camera.xz*(above/to_camera.y);
    float r=max(abs(q.x),abs(q.y))/width;
    if(r>1.01)return -1.;
    float band=.08*floor(11.*fract(r*2.1));
    return r>.81?.41:1.-.28*band;
}
bool behind_crown(vec3 site,vec3 hero_at,mat3 camera_axes,vec2 pixel,float strength,vec3 root,float tree_height){
    vec3 delta=site-hero_at;
    if(cp16_window==0)return behind_plant(delta,camera_axes,pixel,strength,1.);
    vec3 foot=camera_axes*delta;
    if(foot.z<=-.018 || abs(foot.x)>8.75)return false;
    vec3 spine=camera_axes*vec3(0.,1.72,0.);
    vec2 up=normalize(spine.xy+vec2(.00001));
    float torso=clamp(dot(foot.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.07,.94);
    foot-=spine*torso;
    float limb=length(foot.xy*vec2(.95,1.));
    if(limb>11. || foot.z<=-.018)return false;
    float front=smoothstep(-.018,.34,foot.z)*strength;
    if(limb<.39 && front>=1.)return true;
    vec2 anchor=(camera_axes*site).xy;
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
    // 74 is the earlier spray test, 85 the wide strip, and 92
    // the trail opening that retains the wood beside the path.
    if(tree_height>1.5){
        // Keep an isolated trunk if it misses Jade. Roll back the overhang
        // nearest her first, then the rest of the branch, along the trail.
        vec2 lead=vec2(dot(motion,tangent),dot(motion,up));
        float h=tree_height*length(spine.xy)/1.72;
        float stand=smoothstep(.32,.86,cp16_understory)*smoothstep(3.5,7.5,tree_height);
        vec2 q=vec2(lateral,along);
        q-=lead*clamp(dot(q,lead)/max(.001,dot(lead,lead)),0.,.84);
        float side=clamp(drift*1.05,-1.,1.)*q.x;
        float centre=1.-smoothstep(.48,.84,length(before));
        float branch_pass;
        if(cp16_window>=85){
            // Protect a continuous strip to the next step. Open only
            // intersecting branches, not the whole tree as its trunk
            // passes through the eye line. The intact crown still casts.
            float crosswise=abs(q.x);
            float crown_depth=smoothstep(1.8,8.,foot.z);
            float shade=stand*crown_depth;
            float lobe=cp16_cluster(floor(anchor*vec2(1.85,2.6)));
            float frond=cp16_cluster(floor(anchor*vec2(5.6,6.7)));
            float serration=(lobe-.5)*.39+(frond-.5)*.14;
            float branch=clamp(sign(drift)*q.x*.095,-.16,.16);
            float upper=smoothstep(.06,1.72,q.y);
            float width=.99+.58*shade-.25*upper;
            float rear=.88+.54*shade;
            float tip=.81+.26*shade;
            float wall=max(crosswise+branch-width,max(q.y-tip,-q.y-rear));
            float diagonal=.76*crosswise+.57*abs(q.y)-(.865+.37*shade);
            float band=max(wall,diagonal)+serration;
            // Open a hillside towards the trail. Once a stem lines up
            // with the walker, trim its tallest sprays first. Avoid a
            // ring or two horns in the silhouette of an isolated tree.
            float xgap=abs(drift-.19*lead.x);
            float sun_gap=smoothstep(-.03,.83,back)*smoothstep(-1.44,1.51,h-back);
            float align=sun_gap*(1.-smoothstep(.0,2.47+.36*shade,xgap));
            float flank=abs(q.x)+.17*side;
            float reach_up=clamp((q.y+.83)*.52,.0,1.8);
            float shoulder=1.21+.76*shade+reach_up*(.77+.4*shade);
            float gate_side=flank-shoulder;
            float tipping=1.-align;
            float retreat=mix(0.,6.6,tipping*tipping);
            float tilt=clamp(drift*.47,-.65,.65);
            float climb=.36*flank+.11*abs(q.x)+tilt*q.x;
            float taper=clamp(.28*abs(q.x)+.28*shade,.11,.8);
            // Spare the low row of leaf clumps. Eliminate the
            // thin freestanding spars at the sides of a crown.
            float base_y=.65+.37*shade;
            float shear=clamp(climb,-.32,.53)-taper*max(0.,abs(q.x)-1.41);
            float trim=max(gate_side-.1,-q.y-base_y+.25*shear);
            float crown_face=-q.y-base_y+shear+retreat;
            band+=.16*max(0.,-q.y);
            float opened=min(trim,crown_face);
            band=min(band,mix(5.,opened,smoothstep(-.65,.56,back))+serration);
            if(cp16_window>=92){
                // Off-axis shoots should keep their outer leaves, even
                // in deep forest. Narrow the clearance from the tips
                // towards the stem, leaving the walking core intact.
                float central=1.-smoothstep(.05,.89,abs(drift));
                float lateral_cap=max(.61*crosswise+.41*abs(q.y),crosswise+.22*side);
                float safe=lateral_cap-.63-.27*shade+.51*serration;
                float visor=1.2*max(0.,q.y-.29)-.26*shade;
                float ankle=site.y-root.y;
                // A flank tree whose foot sits beside the walker
                // is already clear of the view over the trail.
                // Give it a shoulder-width clearance. A distant
                // canopy still needs an opening up to the path.
                float beside=1.-smoothstep(1.1,3.38,back);
                float shift=clamp((xgap-.26)*1.18,0.,1.);
                float spare_side=beside*shift;
                float safe_edge=max(safe,visor-.33);
                float offset=(1.-spare_side)*(2.94+.21*shade);
                float surface=safe_edge-offset;
                float base_cut=max(crosswise-.76, .446-ankle);
                // The deeper side of a cut sapling should
                // keep a crown above its stem. The tallest
                // trees can expose bark down to the first fork.
                float extension=smoothstep(8.65,13.4,tree_height);
                float fork=2.20+1.25*extension;
                float spread=1.-smoothstep(fork-.04,fork+.69,back);
                // A limit on off-centre growth must never
                // restore a sliver high up in a cleared top.
                float tall_mask=clamp(.82-xgap,.0,1.);
                float unmask=tall_mask*(.41*abs(q.x)+.74*max(.0,q.y));
                float outer=surface-unmask;
                band=max(band,outer);
                float core=central*smoothstep(.65,1.43,back)*spread;
                band=min(band,base_cut+(1.-core)*2.51-.15);
                if(cp16_window>=94){
                    // Trim the crown as a single unit when it would otherwise
                    // leave disjoint leaf planes in the air. The swept line
                    // follows the centre of the trunk, not a hole in screen UV.
                    float stem_margin=abs(drift-.14*lead.x);
                    float behind=smoothstep(.19,1.45,back);
                    float intersects=behind*(1.-smoothstep(h-.37,h+1.17,back));
                    float near_line=1.-smoothstep(.13,.99,stem_margin);
                    float section=intersects*near_line;
                    float foot_cut=ankle-.43;
                    float outside=abs(site.x-root.x)+abs(site.z-root.z);
                    float sweep=max(.0,foot_cut*.32)+min(1.7,outside*.42);
                    float trim_height=min(5.6,sweep)-6.3*(1.-section);
                    if(cp16_window>=97){
                        // The whole branch follows its root. At a crossing
                        // remove sprays from the tips inwards, then the trunk.
                        float depth_limit=smoothstep(.15,1.5,back)*(1.-smoothstep(h-.40,h+1.,back));
                        float height_range=clamp(foot_cut/tree_height,0.,1.);
                        float spread_x=clamp(outside/tree_height,0.,.5);
                        float radius=.14+smoothstep(2.,6.,back)*.39;
                        float fold_line=1.-smoothstep(.43+radius,1.34+radius,stem_margin);
                        float center_clear=depth_limit*fold_line;
                        float layer_cut=.88-.25*height_range-.24*spread_x;
                        float strip=6.*(layer_cut-center_clear);
                        band=min(band,strip);
                        if(cp16_window>=98 && cp16_window<104){
                            // Keep a short diagonal veil on both edges of a
                            // dense trail without carving a continuous loop.
                            float pinch=1.-smoothstep(.38,1.25,back);
                            float guard=smoothstep(.16,.99,abs(drift));
                            float lateral_keep=guard*pinch;
                            float arch=1.-smoothstep(.37,1.57,back-h);
                            float side_limit=flank-1.17-.52*shade;
                            float cover=max(side_limit, -q.y-1.73-.52*shade);
                            float shiftback=(1.-arch)*4.1+(1.-smoothstep(.68,2.16,back))*2.3;
                            float part=cover+.34*sign(drift)*q.x+shiftback+.65*serration;
                            band=min(band,part);
                            float corner=max(abs(q.x)-.75,q.y-.62);
                            band=max(band,corner-5.22*(1.-lateral_keep));
                        }
                    }else if(cp16_window==94){
                        band=min(band,-trim_height);
                    }else{
                        // Where the trunk crosses Jade's spine, hide shoots by
                        // branch height even if the crown is high on screen.
                        float verge=1.-smoothstep(.28,1.32,stem_margin);
                        float clear_top=intersects*verge;
                        float branch_height=clamp(ankle/tree_height,0.,1.);
                        float angle=clamp(outside/tree_height,.0,.32);
                        float slice=1.03-.53*branch_height-.37*angle;
                        float peel=4.1*(slice-clear_top-.085);
                        band=min(band,peel);
                        if(cp16_window==96){
                            // Give a deep forest two routes around a diagonal
                            // aperture. One side may keep leaves below Jade.
                            float layer=smoothstep(.64,1.,cp16_understory);
                            float off_centre=(1.-smoothstep(1.37,2.87,stem_margin))*layer;
                            float raise=intersects*off_centre;
                            float accent=.49-.33*raise+.27*side;
                            float cap=smoothstep(.11,.91,raise);
                            float serrate=serration*.55;
                            band=min(band,max(-q.y+accent,2.9-cap*4.2+flank*.27+serrate));
                        }
                    }
                }
            }
            if(cp16_window>=99){
                // A single tree on a lawn has daylight around it. Preserve the
                // stem up to the lowest visible foliage and peel the apex
                // towards one shoulder. Camera clearance still wins at Jade.
                float light_stand=1.-smoothstep(.27,.77,cp16_understory);
                float reach=smoothstep(.61,1.74,back)*(1.-smoothstep(h+.11,h+1.69,back));
                float width_slope=abs(drift-.13*lead.x);
                float swept=1.-smoothstep(.48,2.18,width_slope);
                float near_root=reach*swept;
                float slant=clamp(drift*.34,-.68,.68);
                float base_line=-q.y-.84+.26*serration;
                float shoulder_line=base_line+slant*q.x-.12*abs(q.x);
                float crown_fall=clamp((site.y-root.y)/tree_height,0.,1.);
                float feather=smoothstep(.2,.89,crown_fall);
                float open_lane=max(0.,width_slope-.62);
                float opening_limit=shoulder_line+open_lane*(1.26+2.*feather);
                float banked=1.-smoothstep(.10,1.12,abs(drift));
                if(cp16_window>=104){
                    // A near stem directly on the line of sight cannot
                    // hold its bottom sprays. Roll it back like dense wood.
                    float left_below=smoothstep(.57,.87,back/max(h,.1));
                    if(cp16_window>=106)left_below=smoothstep(.39,.51,back/max(h,.1));
                    float retain=left_below*light_stand;
                    float outside_tip=abs(q.x-drift)/max(1.12,.16*tree_height);
                    float tipped=smoothstep(.53,1.14,outside_tip);
                    float apron=opening_limit+(1.-near_root)*1.99;
                    float slim=max(.0,1.-1.09*width_slope)*near_root;
                    float veil=apron-.55*tipped*slim;
                    if(cp16_window==107){
                        float neck=abs(q.x-drift)/max(.73,.149*tree_height);
                        float sweep_tip=smoothstep(.41,.79,neck);
                        veil=apron+(.16-.97*sweep_tip)*slim;
                    }
                    if(cp16_window==105){
                        float fringe=1.-smoothstep(.44,.84,cp16_understory);
                        float side_shoot=smoothstep(.62,.98,abs(drift));
                        float swale=1.-smoothstep(.22,1.,near_root);
                        retain=max(retain,fringe*side_shoot*swale);
                        veil=apron-.29*tipped*slim;
                    }
                    band=mix(band,veil,retain);
                }else if(cp16_window==99){
                    band=mix(band,opening_limit+(1.-near_root)*1.99,light_stand);
                }else if(cp16_window==100){
                    // Keep a broken, honeycomb edge through isolated foliage.
                    // Avoid revealing a dark mass at the height of the head.
                    float far_branch=1.-smoothstep(.33,1.,crown_fall);
                    float density=mix(.20,.48,far_branch);
                    float thin=1.-smoothstep(.72,1.55,length(before));
                    float window_alpha=1.-density*smoothstep(.09,.95,limb);
                    float cone=1.-smoothstep(-.47,1.42,opening_limit);
                    float ghost=max(thin,window_alpha*near_root*cone);
                    float safety=1.-smoothstep(.68,1.19,length(q));
                    float defuse=1.-smoothstep(-.26,.32,band);
                    float fade=mix(defuse,max(ghost,safety),light_stand);
                    return front*fade>leaf_screen(pixel);
                }else if(cp16_window>=102){
                    // Roll a V-shaped opening down to the shoulder on an
                    // isolated tree. Keep the bark up to its actual section
                    // and return the shoots on the outside of the bend first.
                    float crown_span=max(.69,.165*tree_height);
                    float tip_distance=abs(lateral-drift)/crown_span;
                    float wide=smoothstep(.12,.71,tip_distance);
                    float lip=.54+.14*wide;
                    float eye_line=-q.y-lip+serration*.41;
                    float cheek=abs(q.x)-.98+.24*clamp(drift*q.x,-1.,1.);
                    float daylight=1.82*smoothstep(.13,1.94,open_lane);
                    float veil=eye_line+.45*cheek+1.14*daylight;
                    if(cp16_window==103){
                        float shell_width=max(.04,.14*tree_height);
                        float reach_x=abs(q.x)-.94-.06*feather;
                        float fringe=smoothstep(.36,.92,tip_distance);
                        float backing=1.-smoothstep(.61,1.24,abs(q.x-drift)/shell_width);
                        float top_line=-along-.76-.37*fringe+.28*serration;
                        float crownwall=reach_x-.11*q.y+.38*daylight;
                        float lower=top_line+daylight+.11*backing;
                        veil=max(lower,min(crownwall,lower+.85));
                    }
                    float gate_keep=.73*smoothstep(0.,.6,back)*smoothstep(0.,1.16,h+1.12-back);
                    float sloped=veil+3.8*max(0.,.72-gate_keep)+.63*(1.-near_root);
                    float which=smoothstep(.07,.89,light_stand);
                    float grain_mix=mix(band,sloped,which);
                    float wipe=1.-smoothstep(-.155,.23,grain_mix);
                    float safety=1.-smoothstep(.53,.81,length(q));
                    return front*max(wipe,safety)>leaf_screen(pixel);
                }else{
                    // Uncover the tips from bottom to top as the player exits.
                    float limiter=.67*feather+.27*min(abs(q.x-drift),1.);
                    float growth=2.78*open_lane+.8*(1.-near_root);
                    float loose=base_line+growth-limiter+.12*(1.-banked);
                    float spill=loose+.23*clamp(drift*q.x,-1.,1.);
                    float screen_blend=1.-smoothstep(-.29,.41,mix(band,spill,light_stand));
                    float buffer=1.-smoothstep(.61,.99,length(q));
                    return front*max(buffer,screen_blend)>leaf_screen(pixel);
                }
            }
            float ribbon=1.-smoothstep(-.12,.14,band);
            float close=1.-smoothstep(.47,.83,length(before));
            branch_pass=max(close,ribbon);
        }else{
            float stable=(glare-.5)*.11+(patch-.5)*.29;
            float fraction=clamp((site.y-root.y)/tree_height,0.,1.);
            float reach=clamp(.164*tree_height,.85,2.03);
            float sight=1.-smoothstep(h+.32*reach,h+1.04*reach,back);
            // Keep the leading shoulder clear. A neighbouring tree can
            // lose its inward branches without losing the outside stem.
            vec2 eye_xz=normalize(vec2(camera_axes[0].z,camera_axes[2].z)+vec2(.00001));
            float ahead=dot(root.xz-hero_at.xz,eye_xz);
            float facing=smoothstep(-.03,.86,ahead)*smoothstep(-.14,.76,back);
            float depth=smoothstep(-.36,.3,h-back+.82)*sight;
            float line=abs(drift-lead.x*clamp(drift*lead.x/max(.01,lead.x*lead.x),.0,.72));
            float grain=.83*stable;
            float wave=clamp(fraction-.10*side+grain,.0,1.);
            float twig_bias=mix(.53,.24,stand);
            // Irregular facets at a leaf-cluster scale. A second,
            // outward ledge on the open side follows the player's gaze.
            float skew2=.18*drift+.088*clamp(back,0.,3.)-.27;
            float qa=abs(q.x+clamp(skew2,-.54,.48))+.124*side;
            float forward=dot(normalize(lead+vec2(.0001)),q)*smoothstep(.06,.95,length(lead));
            float cut_y=q.y-.46-.26*stand;
            float span=1.26+1.38*stand+.19*forward;
            float depth2=1.58+1.11*stand+.20*forward;
            float shape=max(max(qa-.20*cut_y-span,abs(cut_y)-depth2),
                             .69*qa+.74*abs(cut_y)-.549*(span+depth2));
            float twig_spray=sign(drift)*(drift-lateral);
            float twig_slice=max(shape,twig_bias-twig_spray);
            float twig_reveal=1.-smoothstep(-.10,.119,twig_slice+grain);
            float edge_mask=smoothstep(.04,.83,ahead)*smoothstep(-.13,.67,h-back+1.09);
            float branch_open=smoothstep(.14,.89,twig_reveal*edge_mask);
            float centrality=1.-smoothstep(.71,1.1,line-.30*stand);
            float front_sweep=facing*depth*centrality;
            float peel_level=smoothstep(1.01,1.205,front_sweep*1.5+wave);
            branch_pass=max(centre,max(peel_level,branch_open));
        }
        float gate=smoothstep(.408,.50,site.y-root.y);
        float opacity=front*max(centre,gate*branch_pass);
        return opacity>=1. || (opacity>0. && opacity>leaf_screen(pixel));
    }
    // Low plants only. Taller trees have already returned above.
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
    weight=smoothstep(.21,.77,weight)*front;
    float rank_world=cp16_cluster(floor(anchor*9.));
    return weight>=1. || (weight>0. && weight>mix(rank_world,leaf_screen(pixel),.17));
}
