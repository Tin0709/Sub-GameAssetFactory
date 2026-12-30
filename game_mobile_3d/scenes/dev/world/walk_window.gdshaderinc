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
// A cutaway proxy for a lone sapling. The full crown continues to
// cast, keeping a stable light field as the walking camera crosses it.
vec2 cp16_sprout(vec4 root,vec3 actor,mat3 axes){
    vec3 shift=axes*(root.xyz-actor);
    if(shift.z<-.4 || abs(shift.x)>3.62 || shift.y>-.34 || root.w<1.)return vec2(1.);
    float back=-shift.y;
    float h=root.w*length(axes[1].xy);
    float radius=clamp(.24*root.w,1.24,2.65);
    float edge=abs(shift.x-.18*(axes*sight_lead).x);
    float weight=1.-smoothstep(radius*.23,radius*1.26+.41,edge);
    float branch=1.-smoothstep(6.92,10.8,root.w);
    float lawn=1.-smoothstep(.34,.77,cp16_understory);
    weight*=mix(lawn,1.,branch)*smoothstep(.34,1.19,back);
    float above=clamp((back-.49+.19*edge)/(h+.44*radius),.18,1.);
    float compression=(1.-above)*weight;
    return vec2(1.-compression*(cp16_window==115?.74:.32),1.-compression);
}
bool behind_crown(vec3 site,vec3 hero_at,mat3 camera_axes,vec2 pixel,float strength,vec3 root,float tree_height,bool bark){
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
        // Open from Jade outward, keeping the tree in a fixed world position.
        // Old trunks and twigs at the edge of a crown need different widths.
        float meadow_pass=0.;
        bool in_stand=stand>.36;
        if(cp16_window>=117 && (cp16_window<120 || stand<.57 || cp16_window==122 || (cp16_window>=129 && stand<.87))){
            vec2 footpath=vec2(lateral,along);
            vec2 travel=lead*clamp(dot(footpath,lead)/max(.001,dot(lead,lead)),0.,.66);
            vec2 lane=footpath-travel;
            float behind=smoothstep(.51,4.9,foot.z);
            float closure=smoothstep(.3,.78,cp16_understory);
            float margin=abs(lane.x)+.16*abs(lane.y);
            float worn=max(margin,.34*abs(lane.x)+.77*abs(lane.y));
            float gap=1.-smoothstep(.39,.69,length(footpath));
            float ladder=1.-smoothstep(.29,.62,length(lane));
            float outer;
            if(bark){
                // One gate for both walls of a trunk. No retaining slivers.
                float root_line=abs(drift-.11*lead.x);
                float aligned=1.-smoothstep(.29,.85,root_line);
                float stem=smoothstep(.04,.62,back)*(1.-smoothstep(h-.1,h+.91,back))*aligned;
                float open_wood=1.-smoothstep(.55,1.19,worn);
                outer=cp16_window==117?open_wood:min(1.,open_wood*.87+stem*.62);
                if(cp16_window>=126){
                    float low=1.-smoothstep(.06,.62,-along);
                    outer=max(1.-smoothstep(.41,.66,length(lane)),open_wood*low);
                }
                if(cp16_window>=129){
                    // Hide the grain of a trunk only below the projected
                    // boot, feather it into a solid base farther down.
                    float weight=1.-smoothstep(.24,.82,abs(drift));
                    float heel=-along+.26*abs(lateral);
                    float shoe=cp16_window==129?.61:1.05;
                    float cover=1.-smoothstep(shoe,shoe+.63,heel);
                    float foot_zone=(1.-smoothstep(.25,.68,abs(lateral)))*weight*cover;
                    outer=max(outer,foot_zone);
                }
                if(cp16_window==119)outer=max(open_wood,stem*(1.-smoothstep(.32,2.7,worn))*.63);
            }else{
                // Group the feather into immobile sprigs. Layered foliage
                // uses one coverage rank, regardless of its shell count.
                float leaf=cp16_cluster(floor(anchor*vec2(3.67,4.19)));
                float clump=cp16_cluster(floor(anchor*vec2(1.52,2.1)));
                float rim=worn+(clump-.5)*.39+(leaf-.5)*.28;
                float deep=closure*behind;
                float strip=1.-smoothstep(.43+.21*deep,1.13+.51*deep,rim);
                float paw=1.-smoothstep(.63,1.79+.58*deep,rim);
                if(cp16_window==117){
                    outer=strip;
                }else if(cp16_window==118){
                    float centreline=1.-smoothstep(.39,clamp(tree_height*.34,1.52,3.2),abs(drift));
                    float aligned=smoothstep(.27,1.3,back)*(1.-smoothstep(h-.28,h+1.,back))*centreline;
                    outer=max(strip,.72*aligned*(1.-smoothstep(1.13,3.62,rim)));
                    outer=max(outer,paw*.79);
                }else if(cp16_window>=126){
                    float aperture=length(lane*vec2(1.,.91));
                    float grain=rim-worn;
                    float breadth=.96+.43*deep;
                    float loft=mix(1.26,.92,smoothstep(.32,1.1,-along));
                    float gallery=max(abs(lane.x)-breadth,abs(lane.y)-loft);
                    float centered=1.-smoothstep(.37,1.65,abs(drift));
                    float silhouette=1.-smoothstep(.54,1.39+deep*.38,aperture);
                    float sleeve=1.-smoothstep(-.26,.37,gallery+grain);
                    float fill=1.-smoothstep(.37,1.04,worn);
                    float shoulder=1.-smoothstep(.27,.66,-along);
                    if(cp16_window==126 || cp16_window>=129)outer=max(fill,.88*sleeve*shoulder);
                    if(cp16_window==127)outer=max(silhouette,.64*(1.-smoothstep(.19,1.78,gallery))*centered);
                    if(cp16_window==128){
                        float arch=max(.69*abs(lane.x)+.53*lane.y-1.03,-lane.y-.72);
                        outer=max(fill,1.-smoothstep(-.19,.46,arch+.7*grain));
                    }
                }else if(cp16_window>=120){
                    // Brush back towards the nearest outside edge. If the
                    // walker lines up exactly with the trunk, open over
                    // the apex instead of swapping sides in a single frame.
                    float turn=clamp((drift-.14*lead.x)*1.19,-1.,1.);
                    vec2 slide=normalize(vec2(-turn,1.-.94*abs(turn)));
                    float drive=max(dot(lane,slide),0.);
                    vec2 stripe=lane-slide*drive;
                    float group=rim-worn;
                    float trail=length(stripe)+group-.21*min(1.1,drive);
                    float canopy_span=clamp(.62*tree_height,2.6,6.9);
                    float fade_end=1.-smoothstep(canopy_span-1.38,canopy_span,drive);
                    float vent=fade_end*(1.-smoothstep(.53,1.08+.21*deep,trail));
                    outer=max(vent,strip);
                    if(cp16_window>=123){
                        // Move the seam diagonally through one edge of the canopy.
                        // A tree keeps its choice when the viewer changes sides.
                        float hand=cp16_cluster(floor(root.xz*3.))>.5?1.:-1.;
                        float nearby=1.-smoothstep(.14,1.47,abs(drift));
                        float lean=mix(-turn,hand,nearby);
                        vec2 shoot=normalize(vec2(lean,.51+.47*(1.-abs(lean))));
                        float inset=max(dot(lane,shoot),0.);
                        float boundary=length(lane-shoot*inset)+group;
                        float rate=cp16_window==123?.19:.33;
                        float taper=1.-smoothstep(.64,1.12+rate*inset,boundary);
                        float end=1.-smoothstep(canopy_span-1.36,canopy_span,inset);
                        outer=max(strip,taper*end);
                        if(cp16_window==125){
                            // Lift out the whole lobe facing the viewer, feather
                            // the far edge and keep the taller crown intact.
                            float cap=clamp(.14*tree_height,.7,1.8);
                            float outboard=max(-lean*lane.x-.49,lane.y-cap-.19*inset);
                            float opening=max(outboard,-lane.y-.99+.22*inset);
                            outer=max(outer,end*(1.-smoothstep(.09,.63,opening+group)));
                        }
                    }
                    if(cp16_window==121){
                        float toss=length(vec2(abs(lane.x)-.26,lane.y-.34));
                        float splay=clamp(.52*(1.-abs(turn)),.11,.46);
                        outer=max(outer,1.-smoothstep(.64,1.22,toss+group-splay));
                    }
                    if(cp16_window==122){
                        // Asymmetry from world-space clumps, with the
                        // narrowest opening pointing away from the trunk.
                        float trim_spray=1.-smoothstep(.45,1.37+.15*deep,rim-.22*drive);
                        float awning=1.-smoothstep(.06,.76,trail-.18*drive);
                        outer=max(strip,max(trim_spray,awning*fade_end));
                    }
                }else{
                    float tilt=clamp(.29*drift,-.53,.53);
                    float easing=clamp(-.45*lane.y,-.35,.56);
                    float under=-lane.y-1.17-.43*deep+tilt*lane.x;
                    float border=abs(lane.x)-1.05-.49*deep+easing;
                    float opening=max(max(border,under),lane.y-1.37-deep);
                    float live=1.-smoothstep(-.08,.45,opening+rim-worn);
                    outer=max(strip,max(paw*.78,live));
                }
            }
            float alpha=front*max(max(gap,ladder),outer*smoothstep(.405,.50,site.y-root.y));
            // Blend the lower trail into the broad woodland corridor.
            // Camera movement changes density continuously at tree lines.
            if(cp16_window<129)return alpha>=1. || (alpha>0. && alpha>leaf_screen(pixel));
            meadow_pass=alpha;
            if(!in_stand)return alpha>=1. || (alpha>0. && alpha>leaf_screen(pixel));
        }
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
                if(cp16_window>=97){
                    float stem_margin=abs(drift-.14*lead.x);
                    float foot_cut=ankle-.43;
                    float outside=abs(site.x-root.x)+abs(site.z-root.z);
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
                    if(cp16_window==98 || cp16_window==99){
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
                if(cp16_window>=104){
                    // A near stem directly on the line of sight cannot
                    // hold its bottom sprays. Roll it back like dense wood.
                    float left_below=smoothstep(.39,.51,back/max(h,.1));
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
                    band=mix(band,veil,retain);
                }else if(cp16_window==99){
                    band=mix(band,opening_limit+(1.-near_root)*1.99,light_stand);
                }
            }
            if(cp16_window>=111){
                // Reserve a corridor on the foreground bank of the canopy.
                // Where a stem lines up with the walker, let a whole low
                // tier go instead of leaving a window cut out of the leaves.
                float near_x=abs(drift-.24*lead.x);
                float height_screen=length(spine.xy)/1.72;
                float reach=clamp(.225*tree_height,1.46,3.7);
                float total=smoothstep(.07,.86,back)*(1.-smoothstep(h+.05*reach,h+1.13*reach,back));
                float crown=1.-smoothstep(.54*reach,reach+1.16,near_x);
                float align_x=1.-smoothstep(.14*reach,.82*reach,near_x);
                float wood=clamp((tree_height-3.1)*.24,0.,1.);
                float corridor=.93+.42*wood+.42*shade;
                float above=max(0.,q.y);
                float broad=clamp(.52*above-.24,-.12,1.63);
                float bank=abs(q.x+.22*drift)-corridor-.57*broad;
                float angle=clamp(sign(drift)*lateral*.19,-.36,.43);
                float under=-q.y-1.11-.41*wood-.55*shade+angle;
                float gap=max(bank,under);
                float stretch=clamp(back-.73,0.,3.62)*.79;
                float art=gap+.32*(lobe-.5)+.13*(frond-.5);
                float facing=1.-smoothstep(1.,3.16,abs(drift));
                float to_sky=1.-smoothstep(1.9,3.3,foot.z);
                art=max(art,q.y-1.47-stretch-1.02*shade-1.3*facing+1.1*to_sky);
                float trunk=(.43+max(0.,back-.73)/max(.24,height_screen))-(site.y-root.y);
                float twig=length(site.xz-root.xz)/reach;
                float lower_limit=back/max(h,.1);
                float high_stem=1.-smoothstep(.36,.68,lower_limit);
                float clip_top=trunk-.61*twig-5.8*high_stem;
                float cutoff=max(-back-.1,clip_top);
                float rooted=cutoff+(1.-total*align_x)*(h+4.7);
                band=min(art,rooted);
                if(cp16_window>=112){
                    float mass=(1.-smoothstep(.2,reach*.83,near_x))*total;
                    float top=-q.y-.43-.23*shade-.25*abs(q.x-drift);
                    float slash=.35*sign(drift)*q.x;
                    float sole=max(abs(q.x)-.49,-q.y-.57);
                    float skirt=max(sole,top+slash);
                    float sheltered=max(art,skirt);
                    float live_cut=min(sheltered,top+slash+(1.-mass)*6.8);
                    float lateral=max(art,abs(q.x)-.92+.21*angle);
                    float shed=mix(live_cut,lateral,.12*(1.-crown));
                    float pass_band=mix(band,shed,1.-smoothstep(.29,.85,cp16_understory));
                    band=pass_band;
                }
                if(cp16_window==114){
                    float near_stem=1.-smoothstep(.72,1.61,near_x);
                    float tuck=near_stem*(1.-smoothstep(.34,.69,back/max(.1,h)));
                    float canopy=1.-smoothstep(.36,.77,cp16_understory);
                    band=mix(band,rooted,canopy*tuck);
                    band=min(band,art+2.04*(1.-tuck));
                }
                if(cp16_window>=115 && cp16_window<=116){
                    vec2 reduction=cp16_sprout(vec4(root,tree_height),hero_at,camera_axes);
                    float keep=1.-smoothstep(.86,1.,reduction.y);
                    band=mix(band,max(abs(q.x)-.51,abs(q.y)-.46),keep);
                }
                if(cp16_window==113){
                    // Dense stands can open farther from the shoe, but
                    // the cut should follow a broad tier rather than a lens.
                    float bank_height=-q.y-1.51-.79*shade-.39*wood;
                    float wing=abs(q.x)+.14*side-.33*clamp(q.y+.9,-1.,2.)-1.67-.5*shade;
                    float front_cut=max(wing,bank_height);
                    float rung=clamp(floor((site.y-root.y)*2.)*.5,0.,20.);
                    float tier_side=abs(drift)*.36+abs(lateral)*.54;
                    float plane=back-rung*height_screen-2.35+.59*tier_side;
                    float trim_fan=min(plane+(1.-total*crown)*8.9,front_cut);
                    float contour=max(trim_fan,q.y-2.74-1.38*shade-stretch);
                    band=min(band,contour+.29*(patch-.5)+.08*(frond-.5));
                }
                band*=1.88;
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
        if(cp16_window>=129)opacity=mix(meadow_pass,opacity,smoothstep(.36,.87,stand));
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
