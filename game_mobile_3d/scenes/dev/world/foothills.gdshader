shader_type spatial;
render_mode cull_disabled,world_vertex_coords,specular_disabled;
uniform sampler2D ink:filter_nearest_mipmap,repeat_enable;
uniform sampler2D haze_field:filter_linear_mipmap,repeat_enable;
varying vec3 loc;
void vertex(){
 loc=VERTEX;
 NORMAL=vec3(0.,1.,0.);
}
void fragment(){
 float d=UV.x;
 float side=round(UV.y);
 vec2 p=loc.xz;
 float t=side<1.5?p.y:p.x;
 float lane=abs(t-(side<1.5?24.:(side<2.5?-46.:37.)));
 float brook=abs(UV2.x);
 vec3 grain=texture(ink,p/716.).rgb-.5;
 float moss=texture(ink,p/64.).r-.5;
 float trees=texture(ink,p/104.).r-.5;
 float brush=texture(haze_field,p*.00027).r-.5;
 float patch=texture(haze_field,p*.00127).r-.5;
 float swale=.53+.7*brush+.4*patch+.41*grain.g+.74*trees;
 vec3 leaf=mix(vec3(.036,.095,.046),vec3(.185,.31,.074),smoothstep(.09,1.,swale));
 leaf*=1.+moss*.8+grain.r*.71;
 vec3 grass=vec3(.164,.32,.051)*(1.+moss*.74+grain.r*.56);
 float bank=smoothstep(5.,16.,min(lane,brook));
 float bankline=1.-smoothstep(6.2,7.68,brook+.23*moss);
 vec3 opening=mix(grass,vec3(.312,.295,.058)*(1.+moss*.57),.48+.39*brush);
 ALBEDO=mix(grass,leaf,bank);
 ALBEDO=mix(ALBEDO,opening,smoothstep(.13,.87,UV2.y+.37*patch));
 ALBEDO=mix(ALBEDO,vec3(.199,.142,.093)*(1.+grain.g),bankline);
 if(lane<5.7){
   ALBEDO=vec3(.178,.153,.108);
   if(lane<4.){
     ALBEDO=vec3(.087,.083,.082);
     if(lane<.21)ALBEDO=vec3(.69,.451,.091);
     if(abs(lane-3.51)<.07)ALBEDO=vec3(.66);
   }
   ALBEDO*=1.+moss*.56;
 }
 if(brook<6.18+.34*patch)ALBEDO=vec3(.042,.114,.107)*(1.+moss*.54+grain.g*.38);
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.03,1.,.05));
 ALBEDO*=1.-smoothstep(0.,120.,d)*.25;
 ROUGHNESS=1.;
}
