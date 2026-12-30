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
    if(foot.z<=-.018 || abs(foot.x)>(cp16_window>=10?8.75:6.))return false;
    vec3 spine=camera_axes*vec3(0.,1.72,0.);
    vec2 up=normalize(spine.xy+vec2(.00001));
    float torso=clamp(dot(foot.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.07,.94);
    foot-=spine*torso;
    float limb=length(foot.xy*vec2(.95,1.));
    if(limb>(cp16_window>=10?11.:5.75) || foot.z<=-.018)return false;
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
    if(cp16_window>=59 && tree_height>1.5){
        // Keep an isolated trunk if it misses Jade. Roll back the overhang
        // nearest her first, then the rest of the branch, along the trail.
        vec2 lead=vec2(dot(motion,tangent),dot(motion,up));
        float h=tree_height*length(spine.xy)/1.72;
        float stand=smoothstep(.32,.86,cp16_understory)*smoothstep(3.5,7.5,tree_height);
        float level=smoothstep(-.32,1.1,h-back)*smoothstep(.14,.94,back);
        float shoulder=abs(drift-.24*lead.x);
        float graze=1.-smoothstep(.08,.98+.37*stand,shoulder);
        float centred=level*graze;
        vec2 q=vec2(lateral,along);
        q-=lead*clamp(dot(q,lead)/max(.001,dot(lead,lead)),0.,.84);
        float side=clamp(drift*1.05,-1.,1.)*q.x;
        float wide=abs(q.x)+.33*side+.18*max(0.,q.y);
        float high=q.y+.26*abs(q.x)+.30*side;
        float low=-q.y+.17*abs(q.x)+.24*side;
        float extent=.75+.83*centred+stand*1.77;
        float edge=max(wide-extent,max(high-.68-.59*centred-1.14*stand,low-.57-.81*centred-.99*stand));
        float stable=(glare-.5)*.11+(patch-.5)*.29;
        float collar=1.-smoothstep(-.14,.3,edge+stable);
        float centre=1.-smoothstep(.48,.84,length(before));
        float stem=smoothstep(.05,.68,abs(drift));
        float crown=1.-smoothstep(.21,.91,shoulder);
        float over=smoothstep(.2,1.04,back)*(1.-smoothstep(h-.38,h+1.38,back));
        float fraction=clamp((site.y-root.y)/tree_height,0.,1.);
        float fall=smoothstep(.11,.86,crown*over+.39*(fraction-.45)+.14*(patch-.5));
        float branch_pass=max(centre,max(collar,fall));
        if(cp16_window==60){
            // Keep a solid outer rail of bark and leaves along the edge of
            // the opening. A cut-out in part of the canopy leaves a trunk.
            float around=length((camera_axes*(site-root)).xy-spine.xy*(site.y-root.y)/1.72);
            float rim=smoothstep(.07,.45,around);
            float peeled=1.-smoothstep(.73+1.45*stand,1.39+2.26*stand,length(before));
            float short_branch=mix(peeled,collar,.42);
            float keep=stem*(1.-.64*stand)*(1.-rim);
            branch_pass=max(centre,max(short_branch*(1.-keep),fall));
        }
        if(cp16_window>=61 && cp16_window<74){
            // Closed woods need a way through to the next landing. Open a
            // corridor facing the trail, not a halo around the player.
            float slope=abs(q.x)+.19*side+.23*max(q.y,0.);
            float bank=max(slope-3.29,max(q.y-2.08,-q.y-1.94));
            float root_side=abs(drift-.35*lead.x);
            float reach=clamp(.164*tree_height,.85,2.03);
            float sight=1.-smoothstep(h+.32*reach,h+1.04*reach,back);
            float peel=1.-smoothstep(.69+.51*reach,1.35+.68*reach,root_side);
            float wind=smoothstep(-.17,.91,back);
            float skew=.45*fraction+.08*clamp(-sign(drift)*q.x,-2.,2.);
            float amount=sight*peel*wind+skew-.13+stable;
            float opening2=1.-smoothstep(-.26,.33,bank+stable-.61*peel*wind);
            float slide=smoothstep(.23,.90,amount);
            float thick=max(slide,opening2);
            if(cp16_window==62){
                // Cut across the near side first. Retain a crown rim
                // outside the player's silhouette in open country.
                float wing=max(abs(q.x)+.27*side-1.2,abs(q.y)-1.12);
                float small=1.-smoothstep(-.3,.21,wing+.55*stable);
                float near=max(collar,min(fall,small));
                branch_pass=max(centre,near);
                thick=max(opening2,smoothstep(.39,1.07,amount));
            }
            branch_pass=mix(branch_pass,max(centre,thick),stand);
        }else if(cp16_window>=79){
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
            if(cp16_window==80){
                // Where the trunk crosses the walker let the aperture
                // move up the crown gradually. Keep the flanks to the
                // sides and bottom of frame as depth cues.
                float overlap_x=1.-smoothstep(.0,1.54,abs(drift-.2*lead.x));
                float presence=smoothstep(.0,1.69,back)*smoothstep(-.43,1.52,h-back);
                float lift=presence*overlap_x*smoothstep(-1.8,1.5,q.y);
                float expose=lift*(.57+.69*shade);
                band=max(wall,diagonal)-expose+serration;
            }
            if(cp16_window==81 || cp16_window==82){
                // Sweep *up* through an intervening crown, from the
                // walker's silhouette. A keyhole with its lid removed
                // admits a view of the path beyond the walker.
                float root_z=dot(root.xz-hero_at.xz,normalize(vec2(camera_axes[0].z,camera_axes[2].z)+vec2(.0001)));
                float saw=.4*(lobe-.5)+.058*(rank-.5);
                float low_edge=.90+.35*shade;
                float growth=clamp((q.y+.66)*.29,0.,1.);
                float flank=abs(q.x+.19*clamp(drift,-1.,1.))+.13*side;
                float cone=flank-(.97+.66*shade+growth*(1.06+.34*shade));
                float remove=max(cone,-q.y-low_edge+.07*side);
                float dismiss=smoothstep(-.11,1.24,root_z)*smoothstep(-.35,.6,back);
                if(cp16_window==82){
                    // Keep light entering from above even within a dense
                    // stand. A few clumps reach up from the near edge.
                    float bleed=smoothstep(1.,4.,q.y);
                    remove=max(cone-.34*growth,-q.y-.76-.51*shade+.123*side);
                    remove+=.49*bleed*smoothstep(1.4,3.,abs(drift));
                }
                band=mix(band,min(band,remove+saw),dismiss);
            }
            if(cp16_window>=83){
                // Open a hillside towards the trail. Once a stem lines up
                // with the walker, trim its tallest sprays first. Avoid a
                // ring or two horns in the silhouette of an isolated tree.
                float xgap=abs(drift-.19*lead.x);
                float sun_gap=smoothstep(-.03,.83,back)*smoothstep(-1.44,1.51,h-back);
                float align=sun_gap*(1.-smoothstep(.0,2.47+.36*shade,xgap));
                float away=clamp(-q.x*sign(drift),-.82,.82);
                float height_mask= q.y+.90+.31*shade+.08*away;
                float flank=abs(q.x)+.17*side;
                float reach_up=clamp((q.y+.83)*.52,.0,1.8);
                float shoulder=1.21+.76*shade+reach_up*(.77+.4*shade);
                float gate_side=flank-shoulder;
                // Feather as the standing trunk shifts relative to the
                // path. The last two rows protect the shape underfoot.
                float trim=max(gate_side,-height_mask);
                float slant=.28*flank-.12+.105*side;
                float crown_base=-height_mask+slant;
                float tipping=1.-align;
                float retreat=mix(0.,6.6,tipping*tipping);
                float crown_face=crown_base+retreat;
                if(cp16_window==84){
                    // Reveal an oblique cut following the shoulder on the
                    // side nearer the trail, including the far tips.
                    float lean=clamp(drift*.45,-.83,.83)*q.x;
                    crown_face=-height_mask+.12*flank+.33*lean+.24+retreat;
                    trim=max(gate_side-.19,-height_mask+.085*side);
                }
                if(cp16_window>=85){
                    float tilt=clamp(drift*.47,-.65,.65);
                    float climb=.36*flank+.11*abs(q.x)+tilt*q.x;
                    float taper=clamp(.28*abs(q.x)+.28*shade,.11,.8);
                    // Spare the low row of leaf clumps. Eliminate the
                    // thin freestanding spars at the sides of a crown.
                    float base_y=.65+.37*shade;
                    float shear=clamp(climb,-.32,.53)-taper*max(0.,abs(q.x)-1.41);
                    trim=max(gate_side-.1,-q.y-base_y+.25*shear);
                    crown_face=-q.y-base_y+shear+retreat;
                    band+=.16*max(0.,-q.y);
                }
                float opened=min(trim,crown_face);
                band=min(band,mix(5.,opened,smoothstep(-.65,.56,back))+serration);
                if(cp16_window>=86){
                    // Off-axis shoots should keep their outer leaves, even
                    // in deep forest. Narrow the clearance from the tips
                    // towards the stem, leaving the walking core intact.
                    float near_stem=1.-smoothstep(.23,1.34+.23*shade,xgap);
                    float central=1.-smoothstep(.05,.89,abs(drift));
                    float trunk=central*smoothstep(.58,1.68,back)*smoothstep(-1.36,.35,h-back);
                    float lateral_cap=max(.61*crosswise+.41*abs(q.y),crosswise+.22*side);
                    float safe=lateral_cap-.63-.27*shade+.51*serration;
                    float spare=smoothstep(.43,1.37+.15*shade,xgap);
                    float visor=1.2*max(0.,q.y-.29)-.26*shade;
                    float spare_shape=max(safe,visor-.35);
                    if(cp16_window<88)band=max(band,spare_shape-(1.-spare)*3.5);
                    float ankle=site.y-root.y;
                    float stump= .85-ankle;
                    if(cp16_window>=90){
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
                        float height_above=min(.0,q.y+.18);
                        float previous=band;
                        band=max(band,surface);
                        float mounted=trunk*(1.-smoothstep(2.82,4.11,back));
                        float base_cut=max(crosswise-.76, .446-ankle);
                        band=min(band,base_cut+(1.-mounted)*2.61-.15);
                        if(cp16_window>=92){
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
                            band=max(previous,outer);
                            float core=central*smoothstep(.65,1.43,back)*spread;
                            band=min(band,base_cut+(1.-core)*2.51-.15);
                            if(cp16_window==93){
                                // Reduce the standing cone at a long
                                // distance while still showing a stump.
                                float post=max(crosswise-.47,.76-ankle);
                                float overreach=trunk*smoothstep(8.,12.4,tree_height);
                                band=min(band,post+(1.-overreach)*3.85-.39);
                                band*=1.33;
                            }
                        }
                        if(cp16_window==91){
                            // Keep the fringe moving in little clumps and
                            // shorten the region with partial coverage.
                            band+=(frond-.5)*(.14+.09*shade);
                            band-=.22*min(1.,abs(height_above))*shade;
                            band*=1.88;
                        }
                    }else if(cp16_window>=88){
                        // Give a side tree a much longer staggered release.
                        // For tall trees let the path fan out again well
                        // above eye level. Do not clip a whole crown at
                        // once just because its trunk passes the edge.
                        float tall=smoothstep(3.4,7.2,tree_height);
                        float veil=mix(.32,1.,tall);
                        float transfer=clamp((xgap-.12)/2.5,.0,1.);
                        float upper_edge=.54*max(0.,q.y-.83);
                        float rim=abs(q.x)+.16*side+.11*abs(q.y);
                        float breadth=.68+.23*shade+(1.-transfer)*(.67+1.24*veil);
                        float spared=rim-breadth+.64*serration;
                        float higher=upper_edge-.26-(1.-transfer)*(1.25+.79*veil);
                        float far_tip=max(spared,higher);
                        if(cp16_window==89){
                            float shift=clamp(drift*.58,-1.,1.)*q.x;
                            float bias=.5+.5*clamp(.9*shift,-1.,1.);
                            float lift_above=clamp((q.y+.55)*.2,0.,.9);
                            float inside=1.-smoothstep(1.33,3.5,abs(q.x));
                            float tier=veil*(.56+lift_above*.51);
                            far_tip=max(spared+.26*shift,higher)+bias*(.61-.33*tall)-tier*inside;
                        }
                        band=max(band,far_tip);
                        // Keep the projected wood short while its axis
                        // crosses the feet. Do not expose a new rim all
                        // the way across the leaves below.
                        float intercept=max(crosswise-.64, .45-ankle);
                        band=min(band,intercept+(1.-trunk)*2.14-.14);
                    }else if(cp16_window==86){
                        // Reveal the base down to the end grain if it
                        // appears to support the player's feet.
                        float front_cut=max(crosswise-.97-.42*shade,stump);
                        band=min(band,front_cut+(1.-trunk)*4.-.35);
                    }else{
                        // Raise the outside of the fringe more slowly on
                        // densely planted trails. Keep central wood short.
                        float screen=max(crosswise-.69-.35*near_stem, .45-ankle);
                        float skirt=max(safe,visor-.43);
                        band=max(band,skirt-near_stem*2.9);
                        band=min(band,screen+(1.-trunk)*3.8-.10);
                    }
                }
            }
            float ribbon=1.-smoothstep(-.12,.14,band);
            float close=1.-smoothstep(.47,.83,length(before));
            branch_pass=max(close,ribbon);
        }else if(cp16_window==74){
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
    if(cp16_window>=29 && tree_height>1.5){
        // Return leaf layers from the tips toward Jade. Measure distance
        // per fragment, so one motion step cannot restore an entire tree.
        vec2 q=vec2(dot(before,tangent),dot(before,up));
        float tall=smoothstep(4.6,9.4,tree_height);
        float dense=tall*smoothstep(.26,.96,cp16_understory);
        float above=tree_height*length(spine.xy)/1.72-back;
        float tips=smoothstep(-.97,.82,above+.47*tall);
        float side=abs(drift);
        float central=1.-smoothstep(.08,1.7+.43*tall,side);
        float deep=smoothstep(.17,2.25,back);
        float crossing=smoothstep(-.22,.81,back)*tips;
        float room=mix(.69,1.15,tips)+.39*dense+.41*central*tall;
        // Capped distance to the sloping lip of the crown. Peel a small
        // isolated branch, widen up through a dense stand on the trail.
        float above_ground=site.y-root.y;
        float whisker=cp16_cluster(floor(anchor*vec2(2.4,3.4)));
        float blades=(patch-.5)*.32+(whisker-.5)*.20+(glare-.5)*.10;
        float nose=clamp(drift*.35,-.62,.62);
        float inner=abs(q.x-nose*.35*crossing);
        float bottom=max(0.,-q.y);
        float upper=max(0.,q.y);
        float dx=inner+.29*upper+.23*bottom;
        float lip=max(.56,room*mix(.72,1.,deep));
        float head=.73+tips*(.39+.35*dense+.76*central);
        float knee=.55+.43*tall+.22*dense;
        float radial=length(q*vec2(.94,1.))-.03;
        float seam=max(dx-lip,max(upper-head,bottom-knee));
        if(cp16_window==30){
            // At an off-axis trunk let the opening run to the closer
            // side of the canopy; keep the branch base on the far side.
            float flank=clamp(q.x*drift,-1.,1.);
            float cut=abs(q.x)+.48*flank+.15*upper+.28*bottom;
            float rise=mix(.29,1.28,central)*max(0.,upper);
            float ramp=max(cut-.85*lip,max(.58*rise-head,bottom-.94*knee));
            seam=mix(seam,ramp,.84*tips);
        }
        if(cp16_window>=31 && (cp16_window<=38 || cp16_window>=44)){
            // A diagonal leaf shelf stays connected to the ground.
            // Use a projected plane below the walker, then let it
            // tilt up from the outside branches as the player leaves.
            float toward=clamp(drift*.61,-1.,1.);
            float cross_slope=q.x*toward;
            float retreat=smoothstep(.0,2.7,side);
            float centre=1.-smoothstep(.42,2.42+.85*tall,side);
            float notch_start=mix(.44,.83,dense);
            float spring=abs(q.x)*mix(.16,.51,retreat)+max(0.,cross_slope)*(.87+1.12*retreat);
            float plane=q.y+notch_start-spring;
            float reach=2.72+.63*tall+.41*dense;
            float outer=abs(q.x)+.38*max(0.,q.y)+cross_slope*.26;
            float arc=max(-plane,outer-reach);
            arc=max(arc,upper-1.64-1.92*tall-.32*central);
            float transect=max(-plane,abs(q.x)+.62*upper-(1.57+.69*dense));
            float engagement=smoothstep(-.65,.89,above+tall*.46);
            float amount=deep*engagement*(.44+.56*centre);
            if(cp16_window==32){
                float slope=(q.x-drift)*toward;
                float diag=abs(q.x)*.48+.80*cross_slope+.33*max(0.,slope);
                float pitch=(.55+.69*dense)+q.y-diag;
                arc=max(-pitch,max(outer-(1.88+1.05*tall),upper-1.26-1.46*tall));
                amount*=.82;
            }
            seam=mix(seam,min(arc,transect),amount);
        }
        if(cp16_window>=33 && cp16_window!=39){
            // An exposed trunk under the boots reads as a pedestal.
            // Stop the bark at a local heel when its stem meets the
            // player's sightline; return it continuously from the sides.
            float bark=1.-smoothstep(.19,.92,abs(drift));
            float covered=smoothstep(.58,1.64,back)*(1.-smoothstep(2.4,4.27,back));
            float lower=bark*covered*mix(.55,1.37,tall);
            float through=abs(q.x)+.13*bottom+.19*upper;
            float trunk=max(through-.89-.25*dense,bottom-.52-lower);
            float side_pass=smoothstep(.36,1.46,abs(drift));
            float bending=max(abs(q.x)+.50*clamp(q.x*drift,-1.,1.)+.17*upper+.23*bottom-.89*lip,
                max(.52*upper-head,bottom-.89*knee));
            seam=mix(seam,bending,side_pass*.76*(1.-.75*dense)*tips);
            if(cp16_window==34){
                // A radial falloff at the upper tip, no disconnected
                // crumbs when the foremost bough just grazes a boot.
                float rim=radial-mix(.46,.83,tips);
                seam=mix(seam,rim,(1.-dense)*(1.-tips));
                trunk=max(through-.64-.20*dense,bottom-.60-1.26*lower);
            }
            seam=min(seam,max(trunk,upper-head));
        }
        if(cp16_window>=38 && cp16_window<44){
            // Measure the cut in projected metres. A small step across a
            // tall tree must not move its edge by a multiple of its height.
            float bank=smoothstep(4.72,8.15,tree_height);
            float stride=clamp(length(motion),0.,1.);
            float woods=bank*(.35+.65*dense);
            float lean=clamp(drift*.56,-1.,1.);
            float flank=clamp(q.x*lean,-1.25,1.25);
            float width=abs(q.x);
            if(cp16_window==38){
                // Keep the diagonal shelf of 31 on the near side. Protect
                // the top of the tree when its stem passes the sightline.
                float sliver=width+.54*clamp(q.x*drift,-1.,1.)+.21*upper+.19*bottom;
                float shoulder=max(sliver-.80*lip,max(.68*upper-head,bottom-.78*knee));
                seam=mix(shoulder,seam,.11+.89*bank);
                float ceiling=upper+.27*width+.18*flank-1.36-1.23*bank;
                seam=max(seam,ceiling);
                // Ease the lower shelf past the next step, including
                // branches overlapping the trail from a neighbouring tree.
                float rim=width+.26*flank+.33*upper+.14*bottom;
                float slope=bottom+.19*width+.23*flank;
                float path=max(rim-1.01-.88*woods-.26*stride,
                    max(slope-.73-.64*woods-.24*stride,upper-.98-.75*woods));
                seam=min(seam,mix(1.25,path,bank));
            }else{
                // Follow the walking direction through several overlapping
                // crowns. The near bank slopes down into the trail while
                // the far half stays attached to the tree on the outside.
                vec2 lead=vec2(dot(motion,tangent),dot(motion,up));
                float ahead=clamp(dot(q,lead)/max(.08,dot(lead,lead)),0.,.48);
                vec2 lane=q-lead*ahead;
                float across=abs(lane.x);
                float slope=clamp(lane.x*lean,-1.42,1.42);
                float span=.87+.43*bank+.73*woods+.16*stride;
                float base=.62+.48*bank+.74*woods;
                float fall=-lane.y+.21*across+.43*slope-base;
                float rise=lane.y+.28*across+.15*slope-1.01-.76*bank-.44*woods;
                float wall=across+.34*slope+.17*abs(lane.y)-span;
                seam=max(wall,max(fall,rise));
                // Keep the side facing away from Jade continuous, opening
                // just the lower corner of a crown grazing the path.
                float outer=across+.74*slope+.34*abs(lane.y)-.86;
                seam=mix(max(outer,seam),seam,.25+.75*bank);
            }
            // Where a low stem ends under the feet, carry the cut down to
            // the existing end grain. Use the root distance only near the
            // stem so this cannot take a whole branch with it.
            vec2 arm=abs(site.xz-root.xz);
            float stem=max(arm.x,arm.y);
            float pass_gap=abs(drift-.30*dot(motion,tangent));
            float heel_gap=max(pass_gap-.86-.27*woods,max(.44-back,back-2.52-1.08*woods));
            float bark=max(stem-.72,max(heel_gap,upper-.82));
            seam=min(seam,bark);
        }else if(cp16_window>=35){
            // If the camera is looking straight down the trunk, an
            // opening can strand a fringe of leaves over the path.
            // Recede from the crown towards the root on an inclined
            // plane. The edge travels through branches instead of
            // restoring the whole tree in a single step.
            float cross_path=abs(drift-.36*dot(motion,tangent));
            float extent=clamp(.188*tree_height,.85,2.28);
            float carry=clamp((cross_path-.21)/(1.37+extent*.82),0.,1.);
            float lean=clamp(drift,-1.,1.)*q.x;
            float escape=tree_height*smoothstep(.09,1.,carry);
            float ledge=back-.62-.36*dense+escape;
            float range_up=max(.22,length(spine.xy)/1.72);
            float trim=ledge-range_up*above_ground;
            float skirt=trim+.31*lean+.13*abs(q.x);
            float gate=smoothstep(.14,1.12,back)*(1.-smoothstep(.55,1.,carry));
            float side_rise=abs(q.x)+.39*max(0.,lean)-.36;
            if(cp16_window==36){
                // A second solution follows horizontal sprays as they
                // project toward the screen, independent of root width.
                skirt=-q.y-.54-.36*dense+.25*lean+.11*side_rise+escape;
                gate=smoothstep(.20,1.34,back)*(1.-smoothstep(.54,1.,carry));
            }
            if(cp16_window==37 || cp16_window>=44){
                // On open lawns a sapling has just one low shelf.
                // Preserve its outer branches. In a dense stand, keep
                // the trail open down to the foot of a blocking trunk.
                float bank=smoothstep(4.72,8.15,tree_height);
                gate*=mix(.26,1.,bank);
                skirt+=.16*abs(lean);
                float sliver=abs(q.x)+.54*clamp(q.x*drift,-1.,1.)+.21*upper+.19*bottom;
                float shoulder=max(sliver-.8*lip,max(.68*upper-head,bottom-.78*knee));
                seam=mix(shoulder,seam,.11+.89*bank);
            }
            seam=min(seam,mix(max(2.5,skirt),skirt,gate));
        }
        if(cp16_window==40 || cp16_window==41){
            // Looking straight through a small tree is different from
            // brushing its shoulder. Retire just that tree in layers,
            // keeping the ground shadow and exposing real end grain.
            float bank=smoothstep(5.75,9.5,tree_height);
            float axis_reach=mix(.71,1.04,bank);
            float through_axis=1.-smoothstep(axis_reach,axis_reach+1.53,side);
            float height_gate=smoothstep(-1.59,.28,above+.2*tall);
            float side_gate=smoothstep(.13,1.54,back);
            float weight=through_axis*min(height_gate,side_gate);
            float runout=min(5.5,tree_height*.67);
            float cover=abs(q.x)+.26*upper+.19*bottom;
            float exposure=weight*(1.-bank*.63);
            float centerline=abs(q.x)+.5*clamp(q.x*drift,-1.,1.)+.18*upper;
            float sail=max(centerline-.89*lip,max(upper-.98-.38*tall,bottom-.68));
            float radius=.22+exposure*runout;
            float cap=.75+exposure*(1.21+tree_height*.57);
            float headroom=.35+exposure*(1.26+back);
            float gate=max(cover-radius,max(upper-cap,bottom-headroom));
            if(cp16_window==41){
                // Lower the remaining outer edge like a clipped hedge.
                float slice=max(abs(q.x)-.94-radius*.72,bottom-.54-(.45+back)*weight);
                float stem=abs(drift)-1.06+max(.0,.55-back);
                gate=max(min(gate,max(slice,stem)),upper-.96-exposure*4.94);
            }
            seam=min(mix(sail,seam,.41+.59*bank),gate);
        }
        if(cp16_window==42 || cp16_window==43){
            // Start from the trunk. As it crosses the line of sight
            // shorten the remaining stem continuously down to its cap.
            float reach=clamp(tree_height*.17,1.,1.93);
            float gap=abs(drift-.16*dot(motion,tangent));
            float pay=smoothstep(.27,reach+1.61,gap);
            float lip_y=clamp(.66*back-.35,0.,2.1);
            float below=mix(lip_y,tree_height+.85,pay);
            float slide=mix(.02,below,smoothstep(.18,1.10,gap));
            float fade=smoothstep(-1.26,.18,above)*smoothstep(.02,1.12,back);
            float shelf=slide-above_ground+.33*abs(q.x)+.24*q.x*clamp(drift,-1.,1.);
            float hard=max(0.,gap-reach-1.16);
            if(cp16_window==43){
                shelf=clamp(tree_height*.087,.45,.84)*gap*gap
                   +.36*abs(q.x)+.26*q.x*clamp(drift,-1.,1.)-above_ground;
                shelf+=.96*max(0.,upper-1.7);
            }
            float let_go=1.-smoothstep(reach+.05,reach+1.18,gap);
            seam=min(seam,mix(4.,shelf+hard,fade*let_go));
        }
        if(cp16_window>=44){
            // At shoulder height a partially opened tree can reveal a
            // vertical sliver of bark directly behind the walker. Limit
            // the extra trim to that near stem, not the entire forest.
            float bank=smoothstep(4.72,8.15,tree_height);
            float s=abs(drift-.18*dot(motion,tangent));
            float return_y=.19+1.58*s*s;
            float gate=smoothstep(.12,.91,back)*(1.-smoothstep(1.48,3.36,back));
            float peak=max(upper-1.62,above_ground-tree_height-.55);
            float layer=return_y-above_ground+.22*abs(q.x)+.27*clamp(drift,-1.,1.)*q.x;
            float collar=abs(q.x)+.22*upper+.13*bottom;
            float rim=max(layer,max(collar-1.64-.52*bank,peak));
            if(cp16_window>=45){
                float lean=clamp(drift,-1.,1.)*q.x;
                float slope=bottom-.82-.25*bank+.32*lean+.24*abs(q.x);
                float wing=max(slope,max(abs(q.x)+.38*lean-1.55-.55*bank,upper-1.85));
                seam=mix(seam,wing,.68*bank*(1.-gate));
                rim=max(layer+.28*abs(q.x),max(upper-1.64+.26*abs(q.x),collar-1.91));
            }
            seam=min(seam,rim+2.83*(1.-gate)+.76*smoothstep(1.17,2.61,s));
            if(cp16_window>=46){
                // Over a garden tree, reach the end-grain instead of
                // leaving a bright stripe of bark across the player's feet.
                float flank=clamp(drift,-1.,1.);
                float ankle=clamp(.020+.49*s*s,.0,tree_height)
                    +.36*abs(q.x)+.26*q.x*flank-above_ground;
                ankle+=.96*max(0.,upper-1.7);
                float root_gate=smoothstep(-1.26,.18,above)
                    *smoothstep(.02,1.12,back)
                    *(1.-smoothstep(1.02,2.25,s));
                float nearby=1.-smoothstep(1.86,3.40,back);
                if(cp16_window==47)nearby*=1.-smoothstep(5.6,8.7,tree_height);
                if(cp16_window>=48){
                    float drop=smoothstep(3.36,4.78,back);
                    if(cp16_window==49 || cp16_window>=57)drop=mix(drop,1.,smoothstep(.35,.94,cp16_understory));
                    nearby=1.-drop;
                    // On the path, finish the trunk at a cap. Retain
                    // distant crowns to frame rather than widen the trail.
                    ankle-=.48*(1.-smoothstep(.64,1.21,s));
                }
                seam=min(seam,mix(4.,ankle,root_gate*nearby));
            }
        }
        if(cp16_window>=50){
            float saved=seam;
            // Follow the root under the obstruction. A solitary tree
            // crossing the line of sight can otherwise leave a floating
            // handful of leaves or a bare pole below the walking window.
            vec2 drift_lead=axis-.35*motion;
            float root_side=abs(dot(drift_lead,tangent));
            float root_back=-dot(drift_lead,up);
            float height=tree_height*length(spine.xy)/1.72;
            float radius=clamp(.164*tree_height,.85,2.03);
            float sight=1.-smoothstep(height+.32*radius,height+1.04*radius,root_back);
            float centre=1.-smoothstep(.69+.51*radius,1.35+.68*radius,root_side);
            float advance=smoothstep(-.17,.91,root_back);
            float target=advance*centre*sight;
            float drift_out=abs(lateral)+.42*upper+.24*bottom;
            float grouped=smoothstep(.21,.95,cp16_understory)*smoothstep(3.9,7.,tree_height);
            float strength2=mix(1.,.61,grouped);
            float stubble=1.-smoothstep(.42,.72,above_ground);
            float settle=.31*(patch-.5)+.18*(glare-.5);
            float crown=smoothstep(.26,.84,target+settle);
            if(cp16_window==51){
                // Width and headroom follow stand density. Lay the
                // boundary along nearby boughs instead of a round iris.
                float reach=2.25+.64*tall+grouped*.85;
                float corridor=max(abs(q.x)+.18*upper+.09*bottom-reach,
                    max(upper-1.55-.71*tall,bottom-1.13-.8*grouped));
                seam=min(seam,corridor+.45*(patch-.5));
                strength2=1.;
            }
            if(cp16_window>=52){
                float wing=sign(drift)*q.x;
                float arc=.36*max(0.,wing)-.13*abs(q.x);
                float eave=mix(1.47,3.24,grouped)+.28*tall;
                float through=max(abs(q.x)+arc+.31*upper-eave,
                    max(upper-1.4-.68*tall,bottom-1.38-.51*grouped));
                float widen=1.-smoothstep(1.06,2.16,root_side);
                through-=.64*widen*advance;
                seam=min(seam,through+.65*(whisker-.5));
                strength2=1.;
                if(cp16_window>=53){
                    // Sweep from branch tip to stem. Avoid dropping the
                    // complete projected canopy in one dither interval.
                    float offset=(site.y-root.y)/max(tree_height,1.);
                    float skew=.45*offset+.08*clamp(-wing,-2.,2.);
                    crown=smoothstep(.36,.88,target+skew-.13+settle);
                }
            }
            seam=min(seam,mix(6.,-1.,min(1.,crown*strength2)*(1.-stubble)));
            if(cp16_window>=57){
                // A tree standing on its own reappears one branch at a time.
                // The larger cut belongs only to a closed bank of tall trees.
                float grove=smoothstep(.28,.92,cp16_understory)*smoothstep(3.8,6.9,tree_height);
                float branch=mix(saved,seam,grove);
                float feather=smoothstep(.36,1.2,limb);
                if(cp16_window==58){
                    // Remove the near side on approach. Leave the outside
                    // of each branch attached to the stem as Jade passes.
                    float extra=.55*(1.-smoothstep(.12,2.26,root_side));
                    branch=mix(saved,seam,.18+.82*grove);
                    branch-=extra*target;
                }
                float retain=(cp16_window==58?.24:.135)*(1.-grove*.66);
                seam=max(branch,-.52+feather*retain);
            }
        }
        float notch=min(radial-.62,seam)+blades;
        float fade=mix(.14,.29,dense);
        float margin=1.-smoothstep(-fade,fade+.08,notch);
        float core=1.-smoothstep(.41,.62,radial);
        float peel=max(core,margin*mix(.83,1.,max(tips,tall)));
        float heel=smoothstep(.41,.52,above_ground);
        float opacity=max(core,heel*peel)*front;
        if(cp16_window>=57){
            float keep=(cp16_window==58?.24:.135)*(1.-smoothstep(.28,.92,cp16_understory)*.66);
            opacity=min(opacity,1.-keep*smoothstep(.54,1.40,limb));
            return opacity>=1. || (opacity>0. && opacity>leaf_screen(pixel));
        }
        if(cp16_window>=54){
            // Keep the central ray clear without losing the shadow's
            // source in open pasture. A screen-coherent remainder on
            // the whole tree leaves the same gaps in every leaf shell.
            float forest=smoothstep(.41,.87,cp16_understory);
            float edge=smoothstep(.54,1.25,limb);
            float about=1.-smoothstep(.4,2.1,abs(drift));
            float standing=smoothstep(.45,1.92,back);
            float crown_height=tree_height*length(spine.xy)/1.72;
            float close=standing*(1.-smoothstep(crown_height+.38,crown_height+1.86,back));
            float pattern136=leaf_screen(pixel);
            float cap=1.-smoothstep(.9,2.83,along);
            float small=1.-smoothstep(4.,7.8,tree_height);
            float ink=clamp(.26+.17*small+.15*cap,.0,.54);
            float room_edge=mix(1.,.18,forest);
            if(cp16_window==55){
                ink=.16+.21*cap+.21*small;
                room_edge=1.-.62*forest;
            }
            if(cp16_window==56){
                // A pale silhouette is continuous enough to suggest a
                // branch even when the camera passes through the tree.
                ink=.27+.19*small;
                room_edge=1.-.80*forest;
            }
            opacity=min(opacity,1.-ink*room_edge*edge);
            float ribbon=(1.-smoothstep(.54,1.49,limb))*.86;
            float haze=about*close*(1.-ink*.72)*(.46+.36*small);
            opacity=max(opacity,front*max(ribbon,haze));
            if(cp16_window==56)opacity=mix(opacity,max(ribbon,max(haze,about*close*(1.-ink*edge)))*front,
                (1.-forest)*smoothstep(.22,.78,about*close));
            return opacity>=1. || (opacity>0. && opacity>pattern136);
        }
        return opacity>=1. || (opacity>0. && opacity>mix(cp16_cluster(floor(anchor*16.)),leaf_screen(pixel),.24));
    }
    if(cp16_window>=28 && tree_height>1.5){
        // A mature tree between the camera and the walker fades as one.
        // Do not drill through isolated crowns just below the boots.
        vec2 line=axis-motion*.36;
        float side=abs(dot(line,tangent));
        float drop=-dot(line,up);
        // For a deep crown the near lip sits above its centre in
        // projection. A small fruit tree only grazes the ankles.
        float lip=smoothstep(5.6,8.6,tree_height);
        float end=drop-tree_height*length(spine.xy)/1.72-.65*lip;
        float width=clamp(.197*tree_height,.68,2.58);
        float forest=smoothstep(.36,.92,cp16_understory)*smoothstep(3.7,7.95,tree_height);
        float near_tree=smoothstep(.11,.83,drop);
        float overlap=1.-smoothstep(-.81,.02,end);
        float radius=.22+width*mix(.58,.84,forest);
        float centre=near_tree*(1.-smoothstep(radius-.22,radius+.29,side));
        float edge=side+.29*max(0.,end);
        float adjacent=near_tree*(1.-smoothstep(.33,.68+width*.22,end))
            *(1.-smoothstep(.54+.46*width,.91+.70*width,edge));
        centre=max(centre,.89*forest*adjacent)*mix(overlap,1.,forest*.35);

        // A single edge shared by a group of sprigs. Ease the lower
        // boundary towards a narrow, stepped leaf margin at an orchard.
        float bough=cp16_cluster(floor(site.xz*2.)+floor(site.y*1.41));
        float r=length(before)+.17*(patch-.5);
        float gap=mix(.86,1.57,forest);
        float rim=1.-smoothstep(gap-.16,gap+.28,r);
        float inset=length(before*vec2(.76,.86))+.46*(bough-.5);
        float reach=forest*(1.-smoothstep(1.07,1.86,inset))*near_tree;
        float open=max(rim*near_tree*(.37+.63*forest),reach)*mix(.14,1.,forest);
        float height=site.y-root.y;
        float rank_limb=clamp(.44+.21*(bough-.5)+.15*(glare-.5)-.21*height/tree_height,.08,.76);
        float part=smoothstep(rank_limb-.17,rank_limb+.23,max(centre,open));
        float heel=smoothstep(.39,.44,height);
        float core=1.-smoothstep(.41,.56,r);
        float cap=1.-smoothstep(.46,.70,length(before)+.09*(patch-.5));
        if(end>-.81 && lip<1.)core=max(core,cap*smoothstep(-.81,-.35,end));
        float halo=rim*smoothstep(.04,.65,foot.z)*mix(.18,.76,forest);
        float alpha=max(core,max(part*heel,halo));
        float threshold=mix(cp16_cluster(floor(anchor*16.)),leaf_screen(pixel),.34);
        return smoothstep(.08,.91,alpha)*front>threshold;
    }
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
    if(cp16_window>=8 && tree_height>1.5){
        vec3 base=camera_axes*(root-hero_at);
        float sx=abs(dot(base.xy-motion*.43,tangent));
        float top=dot(base.xy+spine.xy*(tree_height/1.72),up);
        float radius=clamp(.23*tree_height,.57,2.6);
        float group=smoothstep(.03,.52,cp16_understory);
        float isolated=(1.-smoothstep(.12,.65,sx))*smoothstep(.72,1.53,back)*smoothstep(-.37,.83,top);
        float mask=max(group,isolated);
        float extent=mix(.45,.82,smoothstep(7.,13.,tree_height));
        float vertical=max(.0,.35-min(top+.44*radius,back+.31*radius));
        float margin=length(vec2(max(.0,sx-radius*extent),vertical));
        float focus=(1.-smoothstep(.86,1.73,margin))*smoothstep(.23,.97,back);
        float body=smoothstep(.11,.85,focus);
        float root_height=site.y-root.y;
        float root_fade=smoothstep(.17,.92,root_height);
        float hill=smoothstep(.27,.76,weight);
        float footpath=1.-smoothstep(.68,1.54,shape+.59*break_up);
        float core=max(1.-smoothstep(.4,.62,limb),near_path*.92);
        float branch=max(core,footpath*smoothstep(.38,.82,weight));
        if(cp16_window>=10){
            // Preserve the outside half of a tree which borders a narrow
            // path, and retire the entire tip when the stem itself overlaps.
            float border=smoothstep(1.26,2.28,sx);
            float by=abs(lateral+.13*motion.x);
            float archway=by+.13*abs(along)+blade*.72;
            float edge_span=1.-smoothstep(1.61,2.48,archway);
            float sweeping=smoothstep(.55,2.37,foot.z);
            float lower=1.-smoothstep(1.84,3.53,-along+.34*blade);
            float near_gate=edge_span*lower*sweeping;
            float trim=mix(1.,edge_span,border);
            float exposed=max(min(body,trim),near_gate);
            float toes=mix(.42,1.31,smoothstep(1.9,4.,back));
            root_fade=smoothstep(.13,toes,root_height);
            if(cp16_window==11){
                float taper=smoothstep(.96,2.6,abs(drift));
                float keep_side=smoothstep(.5,1.27,by+.25*blade);
                float cut=mix(.61,1.94,taper);
                float soften=1.-smoothstep(cut-.44,cut+.47,by+.33*blade);
                branch=max(core,branch*mix(.54,1.,soften));
                mask=max(group,max(isolated,1.-smoothstep(.14,.68,sx))*smoothstep(.92,2.06,back));
                exposed=max(near_gate,mix(body,min(body,trim),keep_side));
                root_fade=smoothstep(.17,toes+.32,root_height);
            }
            if(cp16_window>=12){
                // A tree that rises behind a bend must keep its crown even
                // when the crown is closer to the camera than Jade's feet.
                float crossing=smoothstep(.18,1.24,back);
                float axis_gate=smoothstep(.64,2.28,back)*smoothstep(-.57,.67,top);
                float flanks=smoothstep(.82,2.06,sx);
                float taper=max(0.,along-.27)*.58+max(0.,-along-1.2)*.22;
                float over=by+.22*abs(along)+taper+break_up*.82;
                float gate=1.-smoothstep(1.36,2.06,over);
                // Distinguish a central trunk from a branch reaching in
                // from the side. Keep peripheral trees anchored.
                float depth=axis_gate*(1.-smoothstep(.67,1.9,sx));
                float core_wood=min(body,depth);
                float screen=mix(gate,max(gate,edge_span),.39*axis_gate);
                float wings=screen*lower*crossing*sweeping;
                float lip=mix(.28,.49,smoothstep(2.,4.,back));
                root_fade=smoothstep(lip,lip+.43,root_height);
                hill=max(core, hill*mix(.17,1.,crossing));
                mask=max(group,depth);
                exposed=max(core_wood,wings);
                if(cp16_window>=14){
                    // At a solitary tree, show the trunk instead of opening
                    // the entire crown together with its top and branches.
                    float path=clamp(length(motion),.0,1.);
                    float banks=smoothstep(.36,.91,cp16_understory);
                    float grove=banks*smoothstep(3.4,6.,tree_height);
                    float clear=1.-smoothstep(1.34,2.92,by+max(0.,along)*.61+.29*blade);
                    float lead_out=path*grove*clear*lower*crossing;
                    float limit=mix(.93,1.86,grove)+.42*path*grove;
                    float spell=max(0.,-along-1.45)+max(0.,along-1.52)*.46;
                    float bough=cp16_cluster(floor(site.xz*1.85)+floor(site.y*1.41));
                    float branch_edge=by+spell+blade*.63+(bough-.5)*.51;
                    float slot=1.-smoothstep(limit-.39,limit+.43,branch_edge);
                    exposed=max(lead_out,max(.92*depth*grove,slot*crossing*sweeping));
                    float lip_reach=1.-smoothstep(.59,1.46,shape+blade*.32);
                    float shrunk=max(core,min(lip_reach,weight*.91));
                    hill=mix(shrunk,hill,grove);
                    mask=mix(.48,1.,grove);
                    branch=shrunk;
                    if(cp16_window==15){
                        // Smaller lower screen limit for trees off the trail.
                        float bottom=1.-smoothstep(.97,2.18,-along+.15*blade);
                        float edge=smoothstep(1.18,2.9,back);
                        exposed=max(lead_out,mix(wings*bottom,exposed,grove));
                        mask=mix(.22+.28*edge,1.,grove);
                        branch=max(core,lip_reach*.63);
                    }
                }
                if(cp16_window==13){
                    float cleft=mix(1.28,2.12,opening);
                    float leaf=cp16_cluster(floor(site.xz*1.85)+floor(site.y*1.41));
                    float overhang=abs(lateral)+.28*abs(along)+max(0.,along-.7)*.36;
                    float arc=1.-smoothstep(cleft-.28,cleft+.26,overhang+(leaf-.5)*.85+blade*.34);
                    exposed=max(depth*body,arc*lower*crossing*sweeping);
                    hill=max(core,hill*mix(.25,1.,crossing)*(1.-.24*flanks));
                }
            }
            body=smoothstep(.16,.85,exposed);
        }
        weight=mix(branch,max(hill,body*root_fade),mask);
    }
    if(cp16_window>=16){
        // Slide a notch towards the nearer side of an isolated crown.
        // Keep the shape projected in world space, so the gaps travel
        // with foliage and are shared by all its layers.
        float stand=smoothstep(.36,.91,cp16_understory);
        if(cp16_window>=17 && tree_height>1.5 && stand<1. && back>.1){
            vec2 outward=normalize(vec2(-drift,.77));
            vec2 here=vec2(lateral,along);
            float away=dot(here,outward);
            float crosswise=abs(dot(here,outward.yx*vec2(1.,-1.)));
            float rim=clamp(tree_height*.32,1.18,3.47);
            float lip=max(-away,away-rim);
            float r=max(crosswise,lip)+.24*max(lip,0.);
            float noise=(patch-.5)*.39+.35*blade;
            float span=cp16_window==17?.86:.69;
            span+=.12*max(0.,away);
            float open=1.-smoothstep(span-.21,span+.32,r+noise);
            float light=max(near_path*.94,1.-smoothstep(.44,.66,limb));
            float shoulder=smoothstep(.24,.98,foot.z)*smoothstep(.33,1.,back);
            float corridor=max(light,open*shoulder);
            weight=mix(corridor,weight,stand);
        }
        weight=smoothstep(.21,.77,weight)*front;
        float rank_world=cp16_cluster(floor(anchor*(cp16_window==18?14.:9.)));
        return weight>=1. || (weight>0. && weight>mix(rank_world,leaf_screen(pixel),.17));
    }
    weight*=front;
    return weight>=1. || (weight>0. && weight>mix(rank,leaf_screen(pixel),cp16_window==13?.38:.85));
}
