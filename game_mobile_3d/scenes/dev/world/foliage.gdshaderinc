uniform sampler2D fleck:filter_nearest_mipmap,repeat_enable;
uniform sampler2D spray:filter_nearest_mipmap,repeat_disable;
uniform vec3 hero=vec3(0.,-900.,0.);
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
#include "walk_window.gdshaderinc"
uniform bool follow;
uniform int cp16_stone_view=0;
#ifdef TREE_CROWN
instance uniform float cp16_tip=0.;
uniform bool low_boughs=false;
uniform float skirt_pull=0.;
uniform float woodcut=0.;
uniform float root_lip=.495;
uniform float low_return=0.;
#endif
#include "res://scenes/dev/world/night_return.gdshaderinc"
uniform bool aged;
uniform vec3 canopy_gain=vec3(1.);
uniform vec3 tip_gain=vec3(1.);
uniform float root_gain=1.;
uniform float shade_lift=0.;
varying vec3 p;
varying vec3 tint;
varying float blade;
varying vec3 axis;
varying flat vec4 cp16_origin;

#ifdef TREE_CROWN
#include "stand_range.gdshaderinc"
#include "res://scenes/dev/world/cp16/crown_light.gdshaderinc"
#endif
uniform sampler2D leaf_print:filter_nearest_mipmap,repeat_enable;
void vertex(){
 cp16_origin=vec4(MODEL_MATRIX[3].xyz,max(2.4,10.65*length(MODEL_MATRIX[1].xyz)));
 blade=UV.x;
 tint=COLOR.rgb;
#ifdef TREE_CROWN
 stand_opening=vec2(0.);
 if(follow && cp16_window==0 && !IN_SHADOW_PASS && crown_clearance>0.)
    stand_opening=crown_window_at(MODEL_MATRIX[3].xyz,hero,6.*MODEL_MATRIX[1].y,mat3(VIEW_MATRIX));
 // Cultivated stands provide a measured crown height per tree.
 if(cp16_window>0 && INSTANCE_CUSTOM.w>2.)cp16_origin.w=INSTANCE_CUSTOM.w;
 if(cp16_window>=28 && cp16_tip>0.)cp16_origin.w=cp16_tip*length(MODEL_MATRIX[1].xyz);
 // Thin the outer branches independently of the height of the stand.
 // The collision-bearing trunk is unchanged below breast height.
 if(stand_range(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz)>0.)VERTEX=vec3(0.);
 float family=fract(dot(MODEL_MATRIX[3].xz,vec2(.731,.413)));
 float width=fract(dot(MODEL_MATRIX[3].xz,vec2(.175,.727)));
 // Stunted snags keep only the forks above the walker. All pieces
 // of a fork have one lower bound, including the broken tips at LOD 0.
 if(blade==.0625 && UV2.x*MODEL_MATRIX[1].y<2.04)VERTEX=vec3(0.);
 // Fade overhanging limbs of the tree the camera is actually under,
 // without punching holes through a tree being inspected from outside.
 if(clear_lens && skirt_pull>0. && (blade==-.25 || blade>1.5)){
    float span=length(MODEL_MATRIX[0].xyz);
    float inside=length(MAIN_CAM_INV_VIEW_MATRIX[3].xz-MODEL_MATRIX[3].xz)/max(.1,span);
    float shift=skirt_pull*(1.-smoothstep(3.91,6.47,inside));
    // Retire the far skirt with its leader when flying through a tree.
    // Using just fragment depth can leave a detached spray in the sky.
    float leader=-(MODELVIEW_MATRIX*vec4(0.,VERTEX.y,0.,1.)).z;
    UV2.y=mix(1.,smoothstep(1.44,3.31,leader),smoothstep(.0,1.1,shift));
    if(blade>1.5)UV2.x=shift;
    else UV.x=shift;
 }
 // The near side of this crown may be hidden, leaving the apples on
 // its far side unsupported. UV.y is unused on fruit. Pass the depth of
 // the central leader at the fruit's height without adding an attribute.
 if(clear_lens && blade<-.28){
    if(blade<-.36)UV.y=-(MODELVIEW_MATRIX*vec4(0.,VERTEX.y,0.,1.)).z;
    // UV.x remains available after storing the type in the blade varying.
    // Move the near fade towards the lens when below the pruned leader.
    float eye=(MAIN_CAM_INV_VIEW_MATRIX[3].y-MODEL_MATRIX[3].y)/max(.1,MODEL_MATRIX[1].y);
    UV.x=low_boughs?clamp(3.09-eye*1.31,0.,1.64):0.;
 }
 if(blade>=0. && blade<.5){
    // A horizontal arm extends slightly past the axis. Preserve its
    // signed coordinate until after interpolation across the face.
    float run=UV.y<-1.5?VERTEX.z:VERTEX.x;
    UV.x=UV.y<0.?-4.-run:max(0.,VERTEX.y);
    // Rotate the starting row per tree on whole texels. Bark does not
    // slide when the crown moves in the wind or the camera turns.
    UV2=floor(vec2(width,family)*128.)*.0625;
 }
 // Tie the terminal branches to their leader as the camera crosses it.
 if(clear_lens && low_boughs && blade>=0. && blade<.5)UV.y=-(MODELVIEW_MATRIX*vec4(0.,VERTEX.y,0.,1.)).z;
 // Preserve the snapped rest shape through both LODs. Keep the same
 // transform for leaders and fruit so nothing floats off its branch.
 if(!stepped_crowns){
    float crown=smoothstep(1.5,3.2,VERTEX.y);
    VERTEX.xz*=mix(1.,.78+.22*width,crown);
    VERTEX.xz+=vec2(family-.5,width-.5)*crown*VERTEX.y*.086;
 }
 if(blade>1.5 || blade<-.1){
    tint*=mix(vec3(.84,.93,1.11),vec3(1.19,1.06,.87),family);
 }
 // Keep top faces distinct. The side of a leaf block also catches
 // some sky through upward-facing leaves, unlike the timber and fruit.
 if(crown_wrap>0. && blade<-.1 && blade>-.36){
    float height=VERTEX.y*(blade<-.28?.215:.095);
    float rise=smoothstep(.30,1.,height);
    float side=1.-abs(NORMAL.y);
    NORMAL=normalize(NORMAL+vec3(0.,side*crown_wrap*mix(.28,.49,rise),0.));
    vec3 cool=mix(vec3(.68,.82,1.04),vec3(.97,1.,1.),rise);
    tint*=mix(vec3(1.),cool,crown_wrap);
 }
#endif
#ifndef TREE_CROWN
 // A fractured cap. Preserve the load-bearing base and keep the lower
 // polygon inside it even as the cap changes shape across the hillside.
 if(blade==-.75 && UV.y>.5){
    vec2 fault=fract(MODEL_MATRIX[3].xz*mat2(vec2(.738,.233),vec2(.314,.677)))-.5;
    float upper=smoothstep(.28,1.22,VERTEX.y);
    float cleft=smoothstep(-.14,.12,fault.x-fault.y);
    vec2 upper_edge=VERTEX.xz+vec2(.34*fault.x+.08*fault.y,.21*fault.y);
    upper_edge.x+=cleft*(.25-.28*VERTEX.x);
    VERTEX.xz=mix(VERTEX.xz*vec2(.87,.93)+vec2(.098,0.),upper_edge,upper);
    VERTEX.y+=upper*(.21*fault.x+VERTEX.x*(.067+.29*fault.y-.215*cleft)+(.25*fault.x-.08)*VERTEX.z-.23*cleft);
    tint*=mix(.69,1.,smoothstep(.63,.98,VERTEX.y));
 }
#endif
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=normalize(mat3(MODEL_MATRIX)*NORMAL);
#ifdef TREE_CROWN
 // Keep p at rest for the leaf and bark prints. One bend for the whole
 // tree in both colour and shadow passes. The root stays fixed.
 if(crown_wind>0. && VERTEX.y>1.5){
    float flex=clamp((VERTEX.y-1.5)/9.,0.,1.);
    float phase=dot(MODEL_MATRIX[3].xz,vec2(.45,.82));
    float sway=sin(TIME*2.2-phase+flex*.25)*crown_wind*flex;
    // All stand transforms have equal X/Z scale, including the orchard.
    vec3 direction=transpose(mat3(MODEL_MATRIX))*vec3(.917,0.,.399);
    VERTEX.xz+=direction.xz*(sway/max(.001,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz)));
 }
#endif
#ifndef TREE_CROWN
 if(blade < -1.5)UV=vec2(INSTANCE_CUSTOM.g,p.y-MODEL_MATRIX[3].y-INSTANCE_CUSTOM.r);
#endif
 if(blade>.5 && blade<1.5){
    tint*=mix(vec3(root_gain),tip_gain,UV.y);
 }else if(blade>1.5 || (blade>-.5 && (blade<-.1 || tint.g>tint.r*1.15))){
    // Softer cool skylight in the underside of the crown, no night emission.
    tint*=canopy_gain*(1.+vec3(.52,.72,1.)*shade_lift*max(-axis.y,0.));
 }
 if(blade>.5){
    vec2 stem=p.xz;
#ifndef TREE_CROWN
    if(blade>1.16 && blade<1.5){
        stem=MODEL_MATRIX[3].xz;
        float ripe=fract(dot(stem,vec2(.142,.275)));
        tint*=mix(vec3(.83,.81,.71),vec3(1.08,1.04,1.16),ripe);
    }
#endif
    vec2 d=stem-hero.xz;
    float crest=sin(TIME*2.2-stem.x*.45-stem.y*.82);
    vec2 sway=vec2(.061,.027)*crest;
    if(blade<1.5)sway+=d*.69*(1.-smoothstep(.04,.73,length(d)));
    // Transform the prevailing wind into the rotated plant's own coordinates.
    vec3 direction=transpose(mat3(MODEL_MATRIX))*vec3(sway.x,0.,sway.y);
    VERTEX.xz+=UV.y*direction.xz;
#ifndef TREE_CROWN
    // Local metres above the bed, independent of the height of each fan.
    if(blade==1.3125)UV.y=VERTEX.y*MODEL_MATRIX[1].y;
#endif
 }
#ifdef TREE_CROWN
 // Retreat around the individual stem in the player view only.
 if(cp16_window>=137 && cp16_window<=140 && follow && !IN_SHADOW_PASS && distance(cp16_origin.xyz,hero)<28.){
    vec3 root_view=mat3(VIEW_MATRIX)*(cp16_origin.xyz-hero);
    float back=-root_view.y;
    float span=cp16_origin.w;
    float rise=span*VIEW_MATRIX[1].y;
    float width_m=clamp(span*.23,1.05,3.8);
    float ahead=smoothstep(-.37,.83,back)*(1.-smoothstep(rise+.32,rise+width_m,back));
    float crossing=1.-smoothstep(.26*width_m,width_m+1.45,abs(root_view.x));
    float amount=ahead*crossing;
    float ratio=clamp((back-.64)/max(rise+.32*width_m,1.),.27,1.);
    if(cp16_window==140){
        // Let neighbouring crowns mask the retreat. Around an isolated
        // tree keep the silhouette attached to its full-size shadow.
        float shelter=smoothstep(.31,.89,cp16_understory);
        float ease=shelter*amount*(1.-ratio);
        float leader=smoothstep(.14,1.68,VERTEX.y*MODEL_MATRIX[1].y);
        vec3 slide=vec3(INV_VIEW_MATRIX[2].x,0.,INV_VIEW_MATRIX[2].z);
        vec2 heading=(transpose(mat3(MODEL_MATRIX))*slide).xz/max(.01,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
        VERTEX.xz*=1.-.36*leader*ease;
        VERTEX.xz+=heading*VERTEX.y*MODEL_MATRIX[1].y*leader*ease*.59;
        VERTEX.y*=1.-.56*ease;
    }else{
        float shift=VERTEX.y*MODEL_MATRIX[1].y*(1.-ratio)*amount;
        vec3 bend=INV_VIEW_MATRIX[2].xyz;
        bend.y=0.;
        VERTEX.xz+=(transpose(mat3(MODEL_MATRIX))*bend).xz*shift*.85/max(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),.01);
        VERTEX.y*=mix(1.,ratio,.67*amount);
        VERTEX.xz*=1.-.19*amount;
    }
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 }
#endif
#ifndef TREE_CROWN
 if(ranged && blade!=-.75){
    float reach=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,MODEL_MATRIX[3].xyz);
    VERTEX*=1.-smoothstep(58.,78.,reach);
 }
#endif
}
void fragment(){
 float cut_grain=-1.;
#ifdef TREE_CROWN
 if(IN_SHADOW_PASS && cp16_sun>0. && PROJECTION_MATRIX[3][3]>.5 &&
    (blade>1.5 || (blade<-.1 && blade>-.36))){
    if(cp16_light_gap(p,MODEL_MATRIX[3].xyz,mat3(VIEW_MATRIX)))discard;
 }
#endif
 if(!IN_SHADOW_PASS){
    // Keep the near lens clear when flying through a crown. Correlate
    // coverage across all layers, so nested leaf shells fade together.
#ifdef TREE_CROWN
    if(skip_stand(FRAGCOORD.xy))discard;
    if(crown_hidden(p.y,p-hero,mat3(VIEW_MATRIX),.5*VIEWPORT_SIZE,.5*VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1].y)))discard;
    // No actor collision in flight. Clear timber immediately in front
    // of the lens before the near plane slices through a solid stem.
    if(clear_lens && low_boughs && blade>=0. && blade<.5){
        float timber=min(smoothstep(.21,.92,-VERTEX.z),smoothstep(.52,1.51,UV.y));
        if(timber<=0. || (timber<1. && leaf_screen(FRAGCOORD.xy)>timber))discard;
    }
    // Orchard fruit must disappear before its supporting leaves. Keep
    // lumber intact, even after a warm late-afternoon colour shift.
    if(!follow && -VERTEX.z<8. && (blade>1.5 || blade<-.1)){
        float pull=clear_lens && blade<-.28?UV.x:0.;
        // A shallow canopy over the camera projects across a large part
        // of the sky. Ease the nearest fringe away before it fills the view.
        if(clear_lens && blade>=-.25 && skirt_pull>0.){
            float overhang=blade>1.5?UV2.x:UV.x;
            pull-=overhang*mix(.34,1.,smoothstep(.08,.38,VERTEX.y/max(.1,-VERTEX.z)));
        }
        float d=-VERTEX.z+pull;
        float coverage=blade<-.36?smoothstep(2.52,3.44,d):
                       (clear_lens?smoothstep(2.11,3.15,d):smoothstep(1.48,2.65,d));
        if(clear_lens && skirt_pull>0. && (blade==-.25 || blade>1.5)){
            coverage*=mix(UV2.y,1.,smoothstep(6.65,8.,-VERTEX.z));
        }
        if(clear_lens && blade<-.36)coverage*=smoothstep(2.28,3.25,UV.y+pull);
        // A paper-thin spray seen edge on can cross a clear sky as a
        // straight bright thread. Retire it only at grazing incidence.
        if(clear_lens && blade>1.5){
            float rake=abs(dot(normalize(VERTEX),NORMAL));
            coverage*=mix(smoothstep(.135,.285,rake),1.,smoothstep(5.5,8.,d));
        }
        if(coverage<=0.)discard;
        if(coverage<1. && (clear_lens?leaf_screen(FRAGCOORD.xy):threshold(FRAGCOORD.xy))>coverage)discard;
    }
#else
    if(!follow && -VERTEX.z<2.65 && (blade>1.5 || (blade>-.5 && blade<.5 && (blade<-.1 || tint.g>tint.r*1.07)))){
       if(threshold(FRAGCOORD.xy)>smoothstep(1.48,2.65,-VERTEX.z))discard;
    }
#endif
    if(follow && (p.y>hero.y+walk_base
#ifdef TREE_CROWN
       || (cp16_window>=28 && p.y>cp16_origin.y+.43)
#endif
       ) && length(p-hero)<35.){
       // A solid shelf can mask the boots. Keep its cap intact below
       // chest level instead of cutting a view into the dark stone core.
#ifndef TREE_CROWN
       // A packed UV tag varies by a few ulps across a rasterised face.
       // Use a band narrower than the spacing to the next tag.
       bool ledge=cp16_stone_view>=3?abs(blade+.75)<.006:blade==-.75;
       if(!ledge || p.y>hero.y+1.28)
#endif
       {
#ifndef TREE_CROWN
          // Narrow stalks need only clear the projected body, not the
          // wide opening reserved for solid canopies. Measure after wind.
          if(ledge && cp16_stone_view>0){
             // Only clear surfaces projected over the player. A broad
             // walk opening in a solid ledge exposes its back face.
             float radius=cp16_stone_view==2?.47:.31;
             if(behind_plant(p-hero,mat3(VIEW_MATRIX),FRAGCOORD.xy,1.,radius))discard;
          }else if(blade>1.30 && blade<1.33){
             vec3 gap=VERTEX-(VIEW_MATRIX*vec4(hero,1.)).xyz;
             vec3 spine=VIEW_MATRIX[1].xyz*1.72;
             gap-=spine*clamp(dot(gap.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.04,.97);
             float hide=smoothstep(.0,.38,gap.z)*(1.-smoothstep(.36,.83,length(gap.xy)));
             if(hide>leaf_screen(FRAGCOORD.xy))discard;
          }else
#endif
          if(behind_crown(p,hero,mat3(VIEW_MATRIX),FRAGCOORD.xy,1.,cp16_origin.xyz,cp16_origin.w,blade>=0. && blade<.5)){
#ifdef TREE_CROWN
              if(cp16_window>=28 && blade>=0. && blade<.5){
                  float half_width=length(MODEL_MATRIX[0].xyz)*(blade>.1?.246:.275);
                  cut_grain=cp16_end_grain(p,cp16_origin.xyz,INV_VIEW_MATRIX[2].xyz,.43,half_width);
              }
#endif
              if(cut_grain<0.)discard;
          }
       }
    }
 }
 vec2 q=abs(axis.y)>.75?p.xz:vec2(p.x+p.z,p.y);
 float v=texture(fleck,q/8.).r-.5;
 float tile=texture(fleck,q/32.).r-.5;
 ALBEDO=tint*(1.+.216*v+.288*tile);
#ifndef TREE_CROWN
 if(blade>1.30 && blade<1.33){
    ALBEDO*=mix(vec3(.30,.46,.52),vec3(1.),smoothstep(.44,1.04,UV.y));
 }
 if(blade>1.33 && blade<1.5){
    vec4 patch=texture(meadow,UV2);
    if(patch.a<.355)discard;
    ALBEDO*=patch.rgb*mix(1.21,1.,smoothstep(.0,.37,UV.y));
 }
#endif
 if(blade<-.5){
    vec2 face=abs(axis.y)>.75?p.xz:vec2(abs(axis.x)>abs(axis.z)?p.z:p.x,p.y);
    float bed=texture(fleck,face*vec2(.028,.064)).r;
    float stripe=texture(fleck,face*vec2(.016,.15)).r;
    ALBEDO=tint*(.68+.45*bed+.26*stripe+.17*v);
#ifndef TREE_CROWN
    if(cut_stone){
       vec4 chip=texture(slab_ink,vec3(face*.125,0.))-.502;
       if(blade==-.75)chip.b*=mix(.45,1.,smoothstep(-.06,.065,tile));
       float joint=smoothstep(.19,.30,-chip.b);
       float growth=smoothstep(.27,.51,axis.y*.35+chip.r+tile*.39);
       vec3 shard=tint*vec3(.98,1.04,1.31);
       vec3 patina=vec3(.122,.189,.037)*(1.+1.16*chip.a);
       ALBEDO=mix(shard,patina,growth*.81)*(.75+.34*bed+.18*stripe+1.19*chip.b-.23*joint+.085*v);
    }
    if(blade < -1.5){
       float above=UV.y+v*.048+tile*.037;
       float wet=1.-smoothstep(.028,.129,above);
       float crest=1.-smoothstep(.008,.042,abs(above));
       ALBEDO*=mix(vec3(1.),vec3(.39,.58,.66),wet);
       ALBEDO=mix(ALBEDO,vec3(.51,.66,.62),crest*clamp(.25+.48*UV.x+v,0.,.85));
    }
#endif
 }else if(blade>1.5){
    float fan=texture(spray,UV-vec2(2.,0.)).r;
    if(fan<.38)discard;
    ALBEDO*=.55+.69*fan;
 }else if(blade>.5){
   // Both sides of a rush blade face the same soft outdoor hemisphere.
   NORMAL=normalize(mat3(VIEW_MATRIX)*(blade==1.3125?axis:vec3(.07,1.,.14)));
   if(aged)ALBEDO*=vec3(1.06,.91,.76);
#ifdef TREE_CROWN
 }else if(blade<-.36){
   ALBEDO*=.95+.17*axis.y;
#endif
 }else if(blade<-.1 || tint.g>tint.r*1.15){
   if(blade<-.1){
      vec2 motif=texture(leaf_print,q*.125).rg;
      float leaf=mix(motif.r,motif.g,UV.y);
      float rim=max(abs(UV2.x),abs(UV2.y));
      float fine=1.-smoothstep(.06,.25,length(fwidth(q)));
      float gap=.045+smoothstep(.32,.51,rim)*.178;
      if(leaf<gap*fine)discard;
      float accents=smoothstep(.66,.94,leaf);
      ALBEDO*=.996+.17*axis.y+.24*tile+.57*(leaf-.45);
      ALBEDO+=tint*vec3(.23,.19,.04)*accents;
   }else ALBEDO*=.93+.19*axis.y+.38*tile;
#ifdef TREE_CROWN
 }else if(woodcut>0. && blade>=0. && blade<.5 && abs(axis.y)<.75){
    vec2 face=vec2(abs(axis.x)>abs(axis.z)?p.z:p.x,p.y);
    vec2 along=UV.x<0.?face.yx:face;
    vec2 print_wood=texture(leaf_print,(along+UV2)*.125).ba;
    float ridges=print_wood.r-.5;
    ALBEDO=tint*(vec3(1.017,1.055,1.034)+.26*tile+.14*v+vec3(1.1,1.17,1.25)*ridges);
    if(woodcut>1.5){
        float foot=UV.x<0.?.08:1.-smoothstep(.36,1.85,UV.x);
        float patina=print_wood.g*(.11+.66*foot);
        ALBEDO=mix(ALBEDO,vec3(.138,.135,.044)*(.74+print_wood.g*.64),patina);
        if(woodcut>2.5 && blade>.1){
            // Pruned tree: the collar rises from the turf, and all four arms
            // cross at 1.79 m. Shade only the actual timber contacts.
            float h=UV.x;
            float seam=h<0.?abs(abs(h+4.)-.246):min(abs(h-root_lip),max(0.,abs(h-1.79)-.14));
            ALBEDO*=.74+.26*smoothstep(.004,.108,seam);
            // A few flecks of pale exposed bark at the root collar.
            float lip=1.-smoothstep(.011,.041,abs(h-root_lip));
            ALBEDO*=1.+lip*.25*smoothstep(-.058,.14,ridges);
        }
    }
#endif
 }else if(tint.r>tint.g*1.42 && abs(axis.y)<.2){
   ALBEDO*=.78+.44*texture(fleck,q*vec2(.125,.016)).r;
 }
#ifdef GAF_SHARED_MIST
 if(!IN_SHADOW_PASS)FOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
#endif
 EMISSION=sky_return(ALBEDO);
#ifndef TREE_CROWN
 // UV.x=.3125 is cut hay and stays still. Upright stalks and shoots
 // retain their wind mask. Rush leaves also carry their outward tilt.
 if(!IN_SHADOW_PASS && clouds_enabled && field_sun.w>0. && (blade==.3125 || blade==-.25 || blade>.5)){
    ALBEDO*=harvest_light(p,(blade<.5 || blade==1.3125)?normalize(axis):vec3(0.,1.,0.));
 }
 if(soil_bounce>0. && cut_stone && blade<=-.5 && blade>=-1.){
    float side=1.-smoothstep(.25,.83,abs(axis.y));
    EMISSION+=bank_return(ALBEDO,axis,sun_axis,soil_bounce*.58*side);
 }
 // Apply only to the diffuse rock after computing independent bounced light.
 if(!IN_SHADOW_PASS && blade<-.5 && clouds_enabled && field_sun.w>0. && rock_clouds>0.){
    ALBEDO*=mix(1.,harvest_light(p,normalize(axis)),rock_clouds);
 }
#endif
#ifdef TREE_CROWN
 if(cut_grain>=0.){
    NORMAL=VIEW_MATRIX[1].xyz;
    ALBEDO=vec3(.36,.168,.065)*cut_grain;
    EMISSION=sky_return(ALBEDO);
 }else if(!IN_SHADOW_PASS && clouds_enabled && field_sun.w>0.){
    ALBEDO*=harvest_light(p,axis);
 }
 if(low_return>0. && blade>=0. && blade<.5 && abs(axis.y)<.75){
    float local=p.y-MODEL_MATRIX[3].y;
    float foot=smoothstep(.025,.48,local)*(1.-smoothstep(1.4,4.6,local));
    EMISSION+=ALBEDO*vec3(.78,1.17,.92)*low_return*foot;
 }
#endif
}
