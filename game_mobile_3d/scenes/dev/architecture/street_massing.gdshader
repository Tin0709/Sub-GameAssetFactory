shader_type spatial;
render_mode specular_disabled;
uniform sampler2D contacts : filter_linear, repeat_disable;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
#include "res://scenes/dev/architecture/creek/lamplight.gdshaderinc"
uniform float lamp_power=0.;
#include "res://scenes/dev/architecture/creek/paving_light.gdshaderinc"
uniform bool following=false;
uniform bool rural_finish=false;
// Only the county line builder tags spans. The Lab and countryside retain
// their own alpha channels and the original sightline.
uniform float wire_open=-1.;
uniform bool preserve_shadows=false;
varying vec3 world;
varying vec3 n;
varying vec3 local;
varying vec3 extent;
varying flat float cluster;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	local=VERTEX;
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	cluster=0.;
	if(COLOR.a<.62 && following && preserve_shadows && !IN_SHADOW_PASS){
		vec3 c=MODELVIEW_MATRIX[3].xyz;
		float r=.48*length(extent);
		float near_axis=length(c.xy-vec2(0.,.62));
		cluster=(1.-smoothstep(.84*r,r+2.19,near_axis))*smoothstep(.12,1.54,c.z+eye_distance);
	}
}
void fragment(){
	// Clear only an obstruction between the gameplay camera and Jade.
	if(following && preserve_shadows && !IN_SHADOW_PASS && world.y>.18){
		if(COLOR.a<.62){
			// Fade whole foreground leaf clumps together. Correlated coverage
			// prevents overlapping leaves from filling the opening back in.
			vec2 q=VERTEX.xy-vec2(0.,.61);
			float d=length(q*vec2(1.,.79));
			float fade=max(smoothstep(.24,.79,cluster),1.-smoothstep(1.1,2.39,d));
			if(threshold(FRAGCOORD.xy)<fade*smoothstep(.07,.88,VERTEX.z+eye_distance))discard;
		}else if(wire_open>=0. && COLOR.a>.928 && COLOR.a<.959){
			// A wire crossing a furnished room can be wider than Jade's eyes.
			// Match both sides of the wire, taper outwards, retain the shadow.
			vec2 delta=(VERTEX.xy-vec2(0.,.55))*vec2(.82,1.);
			float nearby=1.-smoothstep(1.06+1.47*wire_open,3.24+2.24*wire_open,length(delta));
			if(threshold(FRAGCOORD.xy)<nearby*smoothstep(.16,1.25,VERTEX.z+eye_distance))discard;
		}else if(obstructs(VERTEX,FRAGCOORD.xy))discard;
	}
	if(following && !preserve_shadows && VERTEX.z > -23.45 && min(extent.x,min(extent.y,extent.z))>.06 && length((VERTEX.xy-vec2(0.,.68))*vec2(1.,.74)) < 1.2){
		discard;
	}
	// Single clay material, no production surface maps. Keep the foot of a mass grounded.
	float visibility=1.;
	if(world.y<0.12){
		visibility-=texture(contacts,world.xz/224.+.5).r*.53;
	}
	float side=1.-abs(n.y);
	visibility*=1.-side*.33*(1.-smoothstep(0.,1.45,world.y));
	float edge=extent.y*(.5-local.y);
	visibility+=side*.105*(1.-smoothstep(.01,.062,edge));
	if(rural_finish){
		// Match leaf plates and exposed sawn timber to the field's grouped pixel scale.
		vec3 grain=floor(world*(COLOR.a<.62?vec3(3.5):vec3(8.,4.,8.)));
		float key=fract(dot(grain,vec3(.31821,.75478,.51947)));
		float tint=fract(key*(key+25.31));
		float amount=1.-smoothstep(.13,.43,length(fwidth(world)));
		visibility*=1.+amount*(tint-.47)*(COLOR.a<.62?.218:.157);
		visibility*=1.-.21*side*smoothstep(.23,.5,-local.y);
	}
	ALBEDO=COLOR.rgb*visibility;
	if(lamp_power>0.){
		if(world.y<.12){
			float pool=texture(contacts,world.xz/224.+.5).g;
			EMISSION=COLOR.rgb*vec3(.96,.533,.203)*visibility*pool*lamp_power;
		}else if(COLOR.a>.68 && COLOR.a<.90)EMISSION=vec3(2.7,1.68,.64)*lamp_power;
	}
	if(grid_energy>0. && world.y<.12)EMISSION+=road_spill(world,CAMERA_POSITION_WORLD,ALBEDO);
	// Return indirect warmth on neutral paving. Preserve green yards,
	// painted markings and the direct pools from windows and lamp arms.
	if(stone_sky>0. && world.y<.12 && n.y>.5){
		EMISSION+=reflected_paving(ALBEDO);
	}
	ROUGHNESS=1.;
}
