shader_type spatial;
render_mode world_vertex_coords,cull_disabled,specular_disabled;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform sampler2D atlas : source_color,filter_nearest_mipmap,repeat_disable;
uniform vec3 walker;
uniform vec3 sky_gain=vec3(1.);
uniform float wind=1.;
uniform bool follow;
varying float height;
varying float family;
varying vec3 site;

void vertex(){
 vec3 root=INSTANCE_CUSTOM.xyz;
 height=clamp((VERTEX.y-root.y)/max(1.,INSTANCE_CUSTOM.w),0.,1.);
 family=fract(dot(root.xz,vec2(.1761,.5339)));
 float phase=root.x*.45+root.z*.82;
 float sway=sin(2.2*TIME-phase+height*.25);
 VERTEX.xz+=vec2(.092,.04)*wind*sway*height*height;
 site=VERTEX;
}
void fragment(){
 vec4 surface=texture(atlas,UV);
 bool leaf=UV.x<.5;
 if(surface.a<.353)discard;
 if(!IN_SHADOW_PASS){
   if(!follow && threshold(FRAGCOORD.xy)>smoothstep(.98,leaf?3.15:1.45,-VERTEX.z))discard;
   if(follow && site.y>walker.y+.54){
     vec3 gap=mat3(VIEW_MATRIX)*(site-walker);
     vec3 spine=mat3(VIEW_MATRIX)*vec3(0.,1.72,0.);
     gap-=spine*clamp(dot(gap.xy,spine.xy)/max(.001,dot(spine.xy,spine.xy)),.06,.97);
     float fade=smoothstep(-.04,.64,gap.z)*(1.-smoothstep(.68,2.34,length(gap.xy*vec2(.92,1.))));
     if(fade>threshold(FRAGCOORD.xy))discard;
   }
 }
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float rise=smoothstep(.22,.89,height);
 if(leaf){
   vec3 cast=mix(vec3(.58,1.34,1.63),vec3(1.6,2.36,1.32),rise);
   vec3 sunward=mix(vec3(.82,.98,1.13),vec3(1.19,1.02,.83),family);
   ALBEDO=(surface.rgb+.007)*cast*sky_gain*sunward*(.88+.28*max(0.,n.y));
   NORMAL=normalize(mat3(VIEW_MATRIX)*(n+vec3(0.,.32,0.)));
 }else{
   ALBEDO=surface.rgb*vec3(1.23,1.08,.94)*(.65+.72*smoothstep(0.,.22,height));
 }
 ROUGHNESS=1.;
}