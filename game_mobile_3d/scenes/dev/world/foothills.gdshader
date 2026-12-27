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
 float distance_fade=smoothstep(10.,181.,d);
 vec2 pixel=floor(p*2.)*.5;
 float gravel=texture(ink,pixel/81.).r-.5;
 float bankline=1.-smoothstep(8.2,9.7,brook+.87*moss+.7*grain.r);
 float shallows=brook+.64*gravel+.66*grain.r;
 vec3 close_leaf=vec3(.032,.181,.035)*(1.+moss*.67+patch*.5+trees*.44);
 vec3 rust=vec3(.308,.116,.045)*(1.+gravel*.41);
 float fern=smoothstep(.23,.52,brush*.84+patch*.59+.41*grain.r);
 leaf=mix(leaf,mix(close_leaf,rust,fern),.87*(1.-distance_fade));
 vec3 opening=mix(grass,vec3(.312,.295,.058)*(1.+moss*.57),.48+.39*brush);
 ALBEDO=mix(grass,leaf,bank);
 ALBEDO=mix(ALBEDO,opening,smoothstep(.13,.87,UV2.y+.37*patch));
 ALBEDO*=1.+.21*smoothstep(0.,1.,UV2.y)*(1.-distance_fade);
 vec3 gravel_tone=mix(vec3(.137,.058,.032),vec3(.262,.187,.11),smoothstep(-.18,.43,gravel+.44*moss));
 ALBEDO=mix(ALBEDO,gravel_tone,bankline);
 if(lane<5.7){
   ALBEDO=vec3(.178,.153,.108);
   if(lane<4.){
     ALBEDO=vec3(.087,.083,.082);
     if(lane<.21)ALBEDO=vec3(.69,.451,.091);
     if(abs(lane-3.51)<.07)ALBEDO=vec3(.66);
   }
   ALBEDO*=1.+moss*.56;
 }
 if(shallows<6.3){
   float shallow=smoothstep(3.71,6.11,shallows);
   float rake=1.-abs(normalize(CAMERA_POSITION_WORLD-loc).y);
   float sheen=smoothstep(.24,.86,rake+moss*.27);
   vec3 dye=mix(vec3(.122,.321,.333),vec3(.385,.578,.481),shallow);
   dye=mix(dye,vec3(.531,.706,.773),sheen*.69);
   dye=mix(dye,vec3(.48,.42,.293)+gravel*.35,shallow*(.55-.36*sheen));
   ALBEDO=pow(dye*(1.+moss*.17+grain.r*.16),vec3(2.2));
 }
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.03,1.,.05));
 ALBEDO*=1.-smoothstep(0.,120.,d)*.25;
 ROUGHNESS=1.;
}
