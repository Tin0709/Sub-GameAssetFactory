uniform sampler2D fleck:filter_nearest_mipmap,repeat_enable;
uniform sampler2D spray:filter_nearest_mipmap,repeat_disable;
uniform vec3 hero=vec3(0.,-900.,0.);
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform bool follow;
uniform bool aged;
uniform vec3 canopy_gain=vec3(1.);
uniform vec3 tip_gain=vec3(1.);
uniform float root_gain=1.;
uniform float shade_lift=0.;
varying vec3 p;
varying vec3 tint;
varying float blade;
varying vec3 axis;

void vertex(){
 blade=UV.x;
 tint=COLOR.rgb;
#ifdef TREE_CROWN
 // Thin the outer branches independently of the height of the stand.
 // The collision-bearing trunk is unchanged below breast height.
 float family=fract(dot(MODEL_MATRIX[3].xz,vec2(.731,.413)));
 float width=fract(dot(MODEL_MATRIX[3].xz,vec2(.175,.727)));
 float crown=smoothstep(1.5,3.2,VERTEX.y);
 VERTEX.xz*=mix(1.,.78+.22*width,crown);
 VERTEX.xz+=vec2(family-.5,width-.5)*crown*VERTEX.y*.086;
 if(blade>1.5 || blade<-.1){
    tint*=mix(vec3(.84,.93,1.11),vec3(1.19,1.06,.87),family);
 }
#endif
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=normalize(mat3(MODEL_MATRIX)*NORMAL);
 if(blade>.5 && blade<1.5){
    tint*=mix(vec3(root_gain),tip_gain,UV.y);
 }else if(blade>1.5 || (blade>-.5 && (blade<-.1 || tint.g>tint.r*1.15))){
    // Softer cool skylight in the underside of the crown, no night emission.
    tint*=canopy_gain*(1.+vec3(.52,.72,1.)*shade_lift*max(-axis.y,0.));
 }
 if(blade>.5){
    vec2 d=p.xz-hero.xz;
    float crest=sin(TIME*2.2-p.x*.45-p.z*.82);
    vec2 sway=vec2(.061,.027)*crest;
    if(blade<1.5)sway+=d*.69*(1.-smoothstep(.04,.73,length(d)));
    // Transform the prevailing wind into the rotated plant's own coordinates.
    vec3 direction=transpose(mat3(MODEL_MATRIX))*vec3(sway.x,0.,sway.y);
    VERTEX.xz+=UV.y*direction.xz;
 }
}
void fragment(){
 if(!IN_SHADOW_PASS){
    // Keep the near lens clear when flying through a crown. Correlate
    // coverage across all layers, so nested leaf shells fade together.
    if(!follow && -VERTEX.z<2.65 && (blade>1.5 || (blade>-.5 && blade<.5 && (blade<-.1 || tint.g>tint.r*1.07)))){
       if(threshold(FRAGCOORD.xy)>smoothstep(1.48,2.65,-VERTEX.z))discard;
    }
    if(follow && p.y>hero.y+.58 && length(p-hero)<35.){
       // Orthographic rays are parallel, even behind a negative near plane.
       // Project the full player capsule, including the tip of the hair.
       vec3 gap=mat3(VIEW_MATRIX)*(p-hero);
       vec3 spine=mat3(VIEW_MATRIX)*vec3(0.,1.72,0.);
       float section=clamp(dot(gap.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.06,.97);
       gap-=spine*section;
       float front=smoothstep(-.04,.64,gap.z);
       float mask=1.-smoothstep(.68,2.34,length(gap.xy*vec2(.92,1.)));
       if(front*mask>threshold(FRAGCOORD.xy))discard;
    }
 }
 vec2 q=abs(axis.y)>.75?p.xz:vec2(p.x+p.z,p.y);
 float v=texture(fleck,q/8.).r-.5;
 float tile=texture(fleck,q/32.).r-.5;
 ALBEDO=tint*(1.+.216*v+.288*tile);
 if(blade<-.5){
    vec2 face=abs(axis.y)>.75?p.xz:vec2(abs(axis.x)>abs(axis.z)?p.z:p.x,p.y);
    float bed=texture(fleck,face*vec2(.028,.064)).r;
    float stripe=texture(fleck,face*vec2(.016,.15)).r;
    ALBEDO=tint*(.68+.45*bed+.26*stripe+.17*v);
 }else if(blade>1.5){
    float fan=texture(spray,UV-vec2(2.,0.)).r;
    if(fan<.38)discard;
    ALBEDO*=.55+.69*fan;
 }else if(blade>.5){
   NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.07,1.,.14));
   if(aged)ALBEDO*=vec3(1.06,.91,.76);
 }else if(blade<-.1 || tint.g>tint.r*1.15){
   ALBEDO*=.93+.19*axis.y+.38*tile;
 }else if(tint.r>tint.g*1.42 && abs(axis.y)<.2){
   ALBEDO*=.78+.44*texture(fleck,q*vec2(.125,.016)).r;
 }
}
