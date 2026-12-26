shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D fleck:filter_nearest_mipmap,repeat_enable;
uniform vec3 hero=vec3(0.,-900.,0.);
uniform bool follow;
uniform bool aged;
varying vec3 p;
varying vec3 tint;
varying float blade;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 blade=UV.x;
 tint=COLOR.rgb;
 if(blade>.5){
    vec2 d=p.xz-hero.xz;
    vec2 sway=vec2(.056,.022)*sin(TIME*2.+p.x*.45+p.z*.82);
    VERTEX.xz+=UV.y*(sway+d*.69*(1.-smoothstep(.04,.73,length(d))));
 }
}
void fragment(){
 if(follow && !IN_SHADOW_PASS && p.y>hero.y+1. && length(p-hero)<27.){
    vec3 ray=normalize(CAMERA_POSITION_WORLD-hero);
    vec3 gap=p-hero-vec3(0.,.87,0.);
    if(dot(gap,ray)>0. && length(cross(gap,ray))<1.18)discard;
 }
 vec2 q=abs(NORMAL.y)>.75?p.xz:vec2(p.x+p.z,p.y);
 float v=texture(fleck,q/8.).r*.21+texture(fleck,q/37.).r*.28;
 ALBEDO=tint*(.76+v);
 if(blade>.5){
   NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.07,1.,.14));
   if(aged)ALBEDO*=vec3(1.06,.91,.76);
 }
}
