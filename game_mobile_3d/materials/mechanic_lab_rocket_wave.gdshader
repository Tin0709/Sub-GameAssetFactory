shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float age;
uniform float wave_gain = 1.;
#include "res://materials/mechanic_lab_ground_slam_cover.gdshaderinc"
varying vec2 floor_pos;
void vertex(){
 floor_pos=VERTEX.xz;
 // Test against opaque geometry without forcing a depth copy on Mobile.
 // Bias only depth, preserving the projected footprint at every camera angle.
 vec4 view_pos=MODELVIEW_MATRIX*vec4(VERTEX,1.);
 vec4 clip=PROJECTION_MATRIX*view_pos;
 view_pos.z=min(view_pos.z+1.225,-0.05);
 vec4 biased=PROJECTION_MATRIX*view_pos;
 clip.z=biased.z/biased.w*clip.w;
 POSITION=clip;
}
void fragment(){
 float r=length(floor_pos);
 float edge_width=fwidth(r);

 float p=clamp(age/0.32,0.,1.);
 float d=r-(0.30+3.45*(1.-pow(1.-p,2.)));
 if(d>0.85+edge_width || !lab_ground_slam_covers(floor_pos)){discard;}
 float line=1.-smoothstep(0.018,0.060+edge_width,abs(d));
 float glow=exp(-abs(d)*9.);
 float inner=0.3*exp(-abs(d+0.29)*32.);
 ALBEDO=vec3(1.,0.74,0.34)*line+vec3(1.,0.32,0.035)*(glow+inner+0.85*exp(-r*r*1.5-age*15.));
 ALBEDO *= 3.2;
 ALPHA=wave_gain*(1.-smoothstep(0.08,0.32,age));
}
