shader_type spatial;
render_mode specular_disabled;
#include "res://materials/harvest_light.gdshaderinc"
uniform sampler2D coil:filter_nearest_mipmap,repeat_disable;
uniform sampler2D fibre:filter_nearest_mipmap,repeat_enable;
varying vec2 weave;
varying vec3 tint;
varying float cap;
varying float height;
void vertex(){
	// The CP09 drum's local Y axis runs through both end faces.
	cap=abs(NORMAL.y);
	weave=cap>.5 ? VERTEX.xz+.5 : vec2(VERTEX.y*.225,UV.x*.69);
	float salt=fract(dot(MODEL_MATRIX[3].xz,vec2(.173,.519)));
	tint=COLOR.rgb*(.86+.21*salt);
	height=(mat3(MODEL_MATRIX)*VERTEX).y;
}
void fragment(){
	float strand=texture(fibre,weave*vec2(.82,.24)).r;
	float glint=texture(fibre,weave*vec2(.45,1.)).r;
	float stem=texture(coil,weave).r;
	vec3 dry=tint*(.72+.32*strand+.29*glint);
	vec3 core=tint*mix(vec3(.34,.26,.18),vec3(1.42,1.59,1.67),stem);
	ALBEDO=mix(dry,core,cap)*mix(.58,1.,smoothstep(-.69,-.19,height));
	if(!IN_SHADOW_PASS && clouds_enabled && field_sun.w>0.){
		vec3 pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		ALBEDO*=harvest_light(pos,mat3(INV_VIEW_MATRIX)*NORMAL);
	}
	ROUGHNESS=.96;
}
