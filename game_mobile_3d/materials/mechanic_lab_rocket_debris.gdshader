shader_type spatial;
render_mode unshaded;
#include "res://materials/mechanic_lab_ground_slam_cover.gdshaderinc"
uniform bool flight_batch = false;
uniform bool clipped = false;
uniform vec3 wave_origin;
void vertex(){
 // The flight batch tags its first instance. Local -Z faces the target.
 if(flight_batch && COLOR.a > 0.49 && COLOR.a < 0.51 && VERTEX.z < 0.0){
  VERTEX.xy = vec2(0.0);
 }
 if(clipped){
  vec3 pos=MODEL_MATRIX[3].xyz-wave_origin;
  // Ground dust stays on connected surfaces. Airborne sparks can clear an edge.
  bool hidden=false;
  if(COLOR.a==0.0){
   hidden=!lab_ground_slam_covers(pos.xz);
  }else{
   for(int i=0;i<blocker_count;i++){
    if(lab_unit_solid_occludes(vec3(0.),pos,blocker_axes[3*i],blocker_axes[3*i+1],blocker_axes[3*i+2],i<cylinder_count)){
     hidden=true;
     break;
    }
   }
  }
  if(hidden){VERTEX=vec3(0.);}
 }
}
void fragment(){
 float k=0.8+0.4*max(0.,NORMAL.y);
 ALBEDO=COLOR.rgb*k*vec3(4.,2.5,1.6);
}
