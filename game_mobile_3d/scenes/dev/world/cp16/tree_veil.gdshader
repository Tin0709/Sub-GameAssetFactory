shader_type spatial;
render_mode blend_mix,depth_draw_always,cull_back,specular_disabled,world_vertex_coords;
uniform bool atlas_tree=false;
uniform int mode=1;
uniform vec3 feet;
uniform sampler2D atlas : source_color,filter_nearest_mipmap,repeat_disable;
uniform sampler2D tips : source_color,filter_nearest_mipmap,repeat_disable;
uniform bool has_tips;
uniform float lift;
uniform sampler2D leaf_print:filter_nearest_mipmap,repeat_enable;
uniform sampler2D leaf_fringe:filter_nearest_mipmap,repeat_disable;
uniform float openness_sun=1.;
uniform vec3 motion;
uniform float thicket;
instance uniform float cp16_tip : instance_index(1) =0.;
varying vec3 axis;
varying vec3 field;
varying flat vec3 hedge;
varying flat float openness;
varying vec3 dye;
void vertex(){
    vec3 origin=atlas_tree?INSTANCE_CUSTOM.xyz:MODEL_MATRIX[3].xyz;
    float size_m=INSTANCE_CUSTOM.w;
    if(!atlas_tree && size_m<2.)size_m=max(2.4,10.65*length(MODEL_MATRIX[1].xyz));
    if(!atlas_tree && cp16_tip>0.)size_m=cp16_tip*length(MODEL_MATRIX[1].xyz);
    float height=clamp((VERTEX.y-origin.y)/max(size_m,1.),0.,1.);
    vec3 offset=mat3(VIEW_MATRIX)*(origin-feet);
    float drift=(mat3(VIEW_MATRIX)*motion).x;
    float line=abs(offset.x-drift*clamp(offset.x*drift/max(.01,drift*drift),.0,.72));
    float reach=smoothstep(.05,.71,-offset.y)*(1.-smoothstep(.75,1.53,line));
    float core=1.-smoothstep(.74,1.13,-offset.y-length(VIEW_MATRIX[1].xy)*size_m);
    openness=reach*core;
    if(mode>=4){
        float tall=smoothstep(6.2,10.,size_m);
        openness*=(1.-smoothstep(.21,.78,thicket))*(1.-(mode>=6?.29:.86)*tall);
        openness*=smoothstep(1.06,1.95,-offset.y);
    }
    dye=COLOR.rgb;
    axis=NORMAL;
    hedge=origin;
    if(openness>.001 && offset.z>.02){
        if(atlas_tree){
            float phase=origin.x*.45+origin.z*.82;
            VERTEX.y+=lift*(1.-height)*smoothstep(0.,.081,height)*size_m;
            VERTEX.xz+=vec2(.092,.04)*sin(2.2*TIME-phase+height*.25)*height*height;
        }
    }else{
        VERTEX=origin;
        openness=0.;
    }
    field=VERTEX;
}
void fragment(){
    if(openness<=0. || field.y-hedge.y<.43)discard;
    vec3 eye=mat3(VIEW_MATRIX)*(field-feet);
    vec3 spine=VIEW_MATRIX[1].xyz*1.72;
    eye-=spine*clamp(dot(eye.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.02,1.);
    if(eye.z<=.02)discard;
    float distance_m=length(eye.xy*vec2(.97,1.));
    if(distance_m<.44)discard;
    bool leaf=atlas_tree?UV.x<.5:dye.g>dye.r;
    vec3 pigment=dye;
    if(atlas_tree){
        vec4 col=texture(atlas,UV);
        if(leaf && has_tips)col=texture(tips,UV*vec2(2.,1.));
        if(col.a<.45)discard;
        pigment=col.rgb;
    }
    // Use the original pixel sprays and foliage grain. A canopy in
    // front of the camera retains a handful of distinct leaf clusters.
    float grain=.59;
    if(!atlas_tree && leaf){
        vec2 patch=abs(axis.y)>.75?field.xz:vec2(field.x+field.z,field.y);
        if(UV.x>1.5){
            grain=texture(leaf_fringe,UV-vec2(2.,0.)).r;
            if(grain<.48)discard;
        }else{
            vec2 motif=texture(leaf_print,patch*.125).rg;
            grain=mix(motif.r,motif.g,clamp(UV.y,0.,1.));
            if(grain<.29)discard;
        }
        pigment*=.79+.5*grain;
    }
    vec2 lead=(mat3(VIEW_MATRIX)*motion).xy;
    vec2 ahead=eye.xy-lead*clamp(dot(eye.xy,lead)/max(.01,dot(lead,lead)),0.,.84);
    float ramp=smoothstep(.56,1.98,length(ahead));
    float weight=leaf?.145:.354;
    if(mode==2)weight=leaf?.212:.515;
    if(mode==3)weight=leaf?.089:.30;
    if(mode>=4){
        // Let the lobes of the original crown dissolve into the world,
        // while a little more pigment remains in its leaf tips.
        weight=leaf?mix(.024,.225,smoothstep(.43,.83,grain)):.326;
        if(mode==5)weight*=.57;
        if(mode==6){
            // Keep the bole legible without forming a pillar under
            // the boots. Keep leaf tips, not a pane of canopy colour.
            float tips_only=smoothstep(.38,.84,grain);
            float height=field.y-hedge.y;
            float face_eye=1.-smoothstep(1.5,4.45,height);
            float bottom=1.-smoothstep(.57,1.12,height);
            if(leaf)weight=.064+.33*tips_only;
            else weight=.145+.263*face_eye+.22*bottom;
            if(!leaf)ramp*=smoothstep(.59,1.13,distance_m);
        }
        if(mode>=7){
            float tuft=smoothstep(.28,.61,grain);
            float margin=smoothstep(.54,1.85,distance_m);
            float reach=smoothstep(.73,2.75,distance_m);
            ramp*=margin;
            weight=leaf?tuft*(.135+.39*reach):.253;
            if(mode==8)weight*=.51;
            if(!leaf)weight*=smoothstep(1.15,2.1,distance_m);
        }
        if(atlas_tree && leaf)weight*=mode>=7?.82:.6;
    }else if(leaf)weight*=.62+.79*grain;
    float trunk=1.-smoothstep(.43,1.66,field.y-hedge.y);
    if(mode>=4)trunk*=smoothstep(1.1,2.2,distance_m);
    weight=mix(weight,1.,trunk*.97);
    ALPHA=weight*ramp*openness;
    ALBEDO=pigment;
    EMISSION=pigment*vec3(.043,.077,.094)*openness_sun;
    if(ALPHA<.01)discard;
}
