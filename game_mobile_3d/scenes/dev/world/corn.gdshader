shader_type spatial;
render_mode cull_disabled,specular_disabled;

// One atlas and one opaque cutout pass shared by every corn patch.
// UV2.x labels woody parts (0), leaf fans (1) and silk/distant cards (2) and tassels (3).
uniform sampler2D corn_sheet:source_color,filter_linear_mipmap,repeat_disable;
uniform float corn_wind:hint_range(0.,1.)=1.;
uniform vec3 hero=vec3(0.,-900.,0.);
uniform bool follow=false;
uniform bool aged=false;
uniform bool wheat=false;
uniform int cp16_rosette=0;
uniform bool ranged=false;
uniform vec3 tip_gain=vec3(1.);
uniform float root_gain=1.;
#include "res://materials/harvest_light.gdshaderinc"
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
#include "res://scenes/dev/world/walk_window.gdshaderinc"
#include "res://scenes/dev/world/cp16/corn_view.gdshaderinc"
#include "res://scenes/dev/world/night_return.gdshaderinc"

varying vec3 corn_world;
varying vec3 corn_tint;
varying vec3 corn_normal;
varying flat float row_clear;
varying flat float overhead;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    float seed=INSTANCE_CUSTOM.x;
    float dry=clamp(INSTANCE_CUSTOM.y,0.,1.);
    float mature=INSTANCE_CUSTOM.z;
    // Young plants have a closed whorl. The ear and silk move as one.
    if(UV2.y>.5){
        if(mature<.827 || seed<.19)VERTEX=vec3(0.);
        else {
            // Lean about the collar, rotating silk and husk together.
            float lean=fract(seed*7.13)-.5;
            VERTEX.xz+=vec2(.29*lean,.21*(seed-.55))*(VERTEX.y-.94);
            VERTEX.y+=(seed-.55)*.255;
        }
    }else if(UV2.x==3.){
        VERTEX.y=1.82+(VERTEX.y-1.82)*(.56+.54*seed);
    }
    // Only the CP16 near sunflower buffer carries this opening fraction.
    // The head is the (1,3) tile of CP14's 4x4 sheet, on a single card.
    bool sun_disc=wheat && INSTANCE_CUSTOM.a>=.3125 && INSTANCE_CUSTOM.a<=.4375 &&
                  UV2.x==1. && UV.y>.75 && UV.x>.25 && UV.x<.5;
    if(sun_disc){
        float opened=(INSTANCE_CUSTOM.a-.3125)*8.;
        float span=.31+.56*opened;
        float nod=.69*fract(seed*11.31)+.31*opened;
        vec2 pitch=normalize(vec2(.53+.52*nod,-1.22+1.13*nod))*(.33*span);
        // Never lower a petal beyond the 1.36 m slope check on the CPU.
        pitch*=sign(VERTEX.y-1.6);
        vec2 right=normalize(vec2(1.,(seed-.5)*.94));
        VERTEX.xz=right*(VERTEX.x*span)+vec2(-right.y,right.x)*pitch.y;
        VERTEX.y=1.6+clamp(pitch.x,-.24,.24);
        vec3 rays=mix(vec3(.26,.62,.40),vec3(1.05,.76,.73),smoothstep(.06,.43,opened));
        COLOR.rgb*=mix(rays,vec3(1.,1.03,1.06),smoothstep(.47,.95,opened));
    }
    // The whole bloom uses the height and wind of the top of both .93 m
    // stalk cards. Seasonal lodging then leaves their shared centre intact.
    float h=clamp((sun_disc?1.6:VERTEX.y)*.47,0.,1.);
    // At steep camera angles two vertical maize cards are seen edge-on.
    // Fold them across one another at mid-height, keeping the same atlas,
    // draw and triangle count. Silk, ears, full leaves and wheat are distinct.
    overhead=0.;
    if(cp16_rosette>0 && !wheat && INSTANCE_CUSTOM.a<.5 && UV2.x==2. && UV2.y<.5 && UV.x<.5){
        float high=smoothstep(.788,.982,abs(MAIN_CAM_INV_VIEW_MATRIX[2].y));
        vec2 perpendicular=vec2(abs(VERTEX.z),-abs(VERTEX.x))*(1./.6575);
        if(cp16_rosette==3)overhead=high;
        float opening=(cp16_rosette==2?.74:.55)*high;
        VERTEX.xz+=perpendicular*(VERTEX.y-1.02)*opening;
    }
    float distance_m=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,root);
    vec2 offset=root.xz-hero.xz;
    vec2 sway=offset*.66*(1.-smoothstep(.04,.78,length(offset)));
    row_clear=0.;
    // A negative radius selects a short boot clearance on CP16 berry canes.
    // Positive values remain the existing whole-stalk maize mask.
    if(wheat && INSTANCE_CUSTOM.a==.25 && follow && !IN_SHADOW_PASS && dot(offset,offset)<9.){
        row_clear=-.31-.06*min(1.,dot(sight_lead,sight_lead));
    }
    if(!wheat && follow && dot(offset,offset)<25. && INSTANCE_CUSTOM.a<.5){
        // A short physical push at the collar, independent of camera angle.
        float pressure=1.-smoothstep(.14,1.05,length(offset));
        sway+=offset*pressure*1.14;
        VERTEX.y-=h*.13*pressure;
        if(!IN_SHADOW_PASS && cp16_corn_view==0){
            // Treat the entire stalk as one silhouette. If its tip crosses
            // Jade, fade the base with it instead of chopping the stem.
            vec3 foot=mat3(VIEW_MATRIX)*(root-hero);
            vec3 head=foot+mat3(VIEW_MATRIX)*MODEL_MATRIX[1].xyz*2.12;
            float front=smoothstep(-.27,.42,foot.z);
            float side=1.-smoothstep(.44,.69,abs(foot.x));
            row_clear=front*side*smoothstep(-.63,-.24,head.y)*(1.-smoothstep(4.,5.,foot.z));
        }
    }
    // All organs agree at their collars. Only the outlying leaf vertices
    // flutter separately. The broad front follows the other field plants.
    if(corn_wind>0. && distance_m<58. && INSTANCE_CUSTOM.a<.5){
        float phase=TIME*2.2-dot(root.xz,vec2(.45,.82));
        float gust=sin(phase+seed*.79);
        float flap=0.;
        if(distance_m<28.){
            float reach=smoothstep(.19,.59,sun_disc?.465:length(VERTEX.xz))*step(.5,UV2.x)*(1.-UV2.y);
            flap=reach*sin(phase*1.69+seed*5.+h*4.)*(1.-smoothstep(17.,28.,distance_m));
        }
        sway+=corn_wind*(1.-smoothstep(38.,58.,distance_m))*
              (vec2(.057,.026)*gust+vec2(-.021,.037)*flap);
    }
    if(wheat && INSTANCE_CUSTOM.a<.5){
        // Lodging follows soil patches across chunks. Push the heads
        // downwind while keeping the entire planted edge anchored.
        float lodged=aged?smoothstep(.34,.94,mature)*(.51+.49*seed):0.;
        VERTEX.y*=1.04-.14*mature-.68*lodged;
        sway+=vec2(.75,.31)*lodged;
        dry=aged?.19+.7*mature:dry;
        mature=.94;
    }
    if(cp16_corn_view>0 && !wheat && INSTANCE_CUSTOM.a<.5){
        if(cp16_corn_view<=2){
            VERTEX=cp16_corn_shoot(VERTEX,mat3(MODEL_MATRIX),root.xz,seed,mature,sway);
        }else if(follow && dot(offset,offset)<16.){
            float wind_axis=clamp((INSTANCE_CUSTOM.a-.2375)/.2375,-1.,1.);
            vec2 across=vec2(wind_axis,sqrt(max(0.,1.-wind_axis*wind_axis)));
            vec2 delta=root.xz-hero.xz-.25*sight_lead.xz;
            float side=dot(delta,across);
            float ahead=dot(delta,vec2(across.y,-across.x));
            float bend=(1.-smoothstep(.43,2.31,abs(ahead)))*(1.-smoothstep(.38,1.1,abs(side)));
            sway+=.57*side*bend*across;
        }
    }
    VERTEX.xz+=h*(transpose(mat3(MODEL_MATRIX))*vec3(sway.x,0.,sway.y)).xz;
    if(INSTANCE_CUSTOM.a>.5){
        // Mirror only the canopy print. Rows stay aligned across sector edges.
        if(UV2.x==1.){
            if(seed>.5)UV.x=86./64.-UV.x;
            // Preserve the cross-row troughs in neighbouring crowns.
            if(fract(seed*7.15)>.52)UV.y=108./64.-UV.y;
            vec2 span=vec2(length(MODEL_MATRIX[0].xz),length(MODEL_MATRIX[2].xz));
            if(wheat)span.x=min(1.,span.x);
            UV=vec2(34.,45.)/64.+(UV-vec2(34.,45.)/64.)*span;
        }
        // Let the low canopy close before separate maize leaves swap to cards.
        float lift=(wheat?smoothstep(46.+seed*6.,68.,distance_m):smoothstep(17.+seed*5.,52.,distance_m))
                  *(1.-smoothstep(245.,290.,distance_m));
        // Lift along the planted strip without exposing an expanding
        // perimeter of soil at each three-metre stand. Keep near stands
        // fully collapsed and the far retire distance unchanged.
        if(!wheat && distance_m<68. && lift>0.){
            VERTEX.y=VERTEX.y*lift-.35*(1.-lift);
        }else VERTEX*=vec3(min(1.,lift*2.),lift,min(1.,lift*2.));
        if(aged){
            VERTEX.y*=.96-.31*mature-.06*seed;
            dry=clamp(.16+dry*2.3+.41*mature,0.,1.);
        }
        mature=.91;
    }else if(ranged)VERTEX*=1.-smoothstep(58.,78.,distance_m);
    corn_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    corn_tint=COLOR.rgb*mix(vec3(root_gain),tip_gain,h);
    corn_tint*=mix(vec3(.68,.79,.83),vec3(.92,1.08,.96),1.-smoothstep(1.,1.48,tip_gain.g));
    corn_tint*=mix(vec3(.90,.97,1.02),vec3(1.09,1.03,.92),seed);
    corn_tint*=mix(vec3(.91,1.,1.),vec3(1.07,1.,.96),mature);
    // The solid distant print fills gaps between plants. Keep its
    // reflected brightness near the mixed leaf/soil value at handover.
    if(INSTANCE_CUSTOM.a>.5)corn_tint*=vec3(.78,.82,.87);
    if(!wheat && aged && INSTANCE_CUSTOM.a<.5)dry=max(dry,smoothstep(.36,.96,seed));
    corn_tint*=mix(vec3(1.),wheat?vec3(.72,.58,.45):vec3(1.64,.82,.61),dry);
    // A shared up-biased diffuse normal keeps both sides legible in dusk.
    vec3 axis=mat3(MODEL_MATRIX)*NORMAL;
    corn_normal=mat3(VIEW_MATRIX)*(vec3(.07,1.,.14)+axis*(UV2.x<.5?.48:.22));
}

void fragment(){
    // Preserve nearest colour at Jade's scale. Ease across texel edges
    // only as the pixel footprint grows, using the original mip derivatives.
    vec2 texel=UV*64.;
    vec2 extent=clamp(fwidth(texel),vec2(.012),vec2(1.));
    vec2 delta=fract(texel)-.5;
    vec2 sub=(delta-clamp(delta,extent*.5-.5,.5-extent*.5))/extent;
    vec2 tap=(floor(texel)+.5+sub)/64.;
    vec4 ink=textureGrad(corn_sheet,tap,dFdx(UV),dFdy(UV));
    if(overhead>0.){
        vec2 spray=(vec2(49.,14.)+UV*64.*vec2(13./32.,17./44.))/64.;
        ink=mix(ink,texture(corn_sheet,spray),overhead);
    }
    if(ink.a<.5)discard;
    if(row_clear>0. && row_clear>leaf_screen(FRAGCOORD.xy))discard;
    if(row_clear<0. && corn_world.y>hero.y+.045 && corn_world.y<=hero.y+.58){
        // Test the actual leaf after wind and seasonal bending. The small
        // capsule stops at the shins and keeps the rear row and roots intact.
        vec3 gap=mat3(VIEW_MATRIX)*(corn_world-hero);
        vec3 shin=VIEW_MATRIX[1].xyz*.46;
        gap-=shin*clamp(dot(gap.xy,shin.xy)/max(.001,dot(shin.xy,shin.xy)),0.,1.);
        if(gap.z>.025 && dot(gap.xy,gap.xy)<row_clear*row_clear)discard;
    }
    if(!IN_SHADOW_PASS && follow && corn_world.y>hero.y+(wheat?.58:.04) && distance(corn_world,hero)<35.){
        // Keep the shared spine and depth test, but leave nearby rows
        // standing right up to Jade's shoulders instead of opening a tree-sized gap.
        if(behind_plant(corn_world-hero,mat3(VIEW_MATRIX),FRAGCOORD.xy,1.,wheat?1.:(cp16_corn_view>0?.33:.39)))discard;
    }
    NORMAL=normalize(corn_normal);
    ALBEDO=ink.rgb*corn_tint;
    EMISSION=sky_return(ALBEDO);
    if(!IN_SHADOW_PASS && clouds_enabled && field_sun.w>0.){
        ALBEDO*=harvest_light(corn_world,vec3(0.,1.,0.));
    }
#ifdef GAF_SHARED_MIST
    if(!IN_SHADOW_PASS)FOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
#endif
}
