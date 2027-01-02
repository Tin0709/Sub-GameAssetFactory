extends "../map_and_gameplay/grass.gd"
## Local study: use the existing project's private viewer in memory. Never
## serialize references, textures or meshes into the world or its cell cache.
const Pines=preload("../first_morning/forest.gd")
var forest=Pines.new()
var batches_by_tree={}
var last_eye=Vector2.INF
var last_height:=0.
var height_lod="two_axis" not in OS.get_cmdline_user_args()
var pine_ok=false
var oaks
var oak_ok=false
var stands_in_flight={}
var gradual=not "instant_pines" in OS.get_cmdline_user_args()
enum Bloom { SPARSE, RIBBON, POCKETS, SWATHS }
var bloom_style=Bloom.SWATHS
var blades=false
var mixed="plain_stand" not in OS.get_cmdline_user_args()
var short_fern:=-1
var broad_fern:=-1
var orange_tulip:=-1
const ORANGE="SM_TulipOrange_A"

func extra_blooms()->PackedStringArray:
	return PackedStringArray([ORANGE]) if cover_profile and cover_profile.mixed_understory else PackedStringArray()

func extend_planting(bundle,species,flowers):
	if not cover_profile or not cover_profile.mixed_understory:return
	if flowers.has(ORANGE):
		orange_tulip=species.size()
		species.append(flowers[ORANGE])
	var ferns=Cover.load_fern_variants(bundle)
	if ferns.has(0):
		short_fern=species.size()
		species.append(ferns[0])
	if ferns.has(1):
		broad_fern=species.size()
		species.append(ferns[1])
	var args:=OS.get_cmdline_user_args()
	if shrub_start>=0 and "old_bush" not in args and (can_grow_laurel or ("cp16-underleaf" in args and "cp16-leaf-shape" in args)):
		_underleaf=preload("cp16/underleaf.gd").new()
		_underleaf.shapes=preload("cp16/leaf_shape.gd").grow(bundle,species,shrub_start)

func is_fern(kind:int)->bool:
	return kind>=0 and (kind==fern_index or kind==short_fern or kind==broad_fern)

func flower_stamp(kind:int)->int:
	if kind>=0 and kind==orange_tulip:return 0
	return kind-FIRST_FLOWER if kind>=FIRST_FLOWER and kind<FIRST_FLOWER+FlowerPrint.KINDS else -1

var conifer_depth=.78
var hardwood_depth=.47

func open(body):
	add_child(forest)
	var source=preload("../wilderness/windmill.gd").private_source().root
	if source.is_empty():return false
	var args=OS.get_cmdline_user_args()
	if "plain_petals" in args:petals=Petals.PLAIN
	elif "shade_petals" in args:petals=Petals.SHADE
	elif "full_petals" in args:petals=Petals.DAY
	if "thin_bloom" in args:bloom_style=Bloom.SPARSE
	elif "ribbon_bloom" in args:bloom_style=Bloom.RIBBON
	elif "pocket_bloom" in args:bloom_style=Bloom.POCKETS
	if "noherb" not in args and FileAccess.file_exists(source.path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")):
		blades=grow(body)
	if "nopine" not in args:
		var loader=Pines.Grove.new()
		pine_ok=forest._read(source,loader) and forest.meshes.size()==5
		loader.free()
	if pine_ok:
		var atlas=forest.canopy.get_shader_parameter("atlas")
		forest.canopy.shader=preload("field_spruce.gdshader")
		forest.canopy.set_shader_parameter("atlas",atlas)
		forest.canopy.set_shader_parameter("sunlit_needles",mixed and "mixed_stand" not in args)
	if "nooak" not in args:
		oaks=preload("field_oaks.gd").new()
		add_child(oaks)
		oak_ok=oaks.open()
	if "closed_leaves" in args or "flat_leaf" in args:
		conifer_depth=0.
		hardwood_depth=0.
	elif "edge_leaf" in args or "wash_leaf" in args:
		conifer_depth=1. if "edge_leaf" in args else .58
		hardwood_depth=conifer_depth
	for stand in [forest if pine_ok else null,oaks if oak_ok else null]:
		if not stand:continue
		stand.canopy.set_shader_parameter("leaf_pass",.48 if "warm_leaves" in args else .0 if "closed_leaves" in args else .2652)
		stand.canopy.set_shader_parameter("soft_bole","hard_bole" not in args)
		if "still_leaf" in args:stand.canopy.set_shader_parameter("wind",0.)
		stand.canopy.set_shader_parameter("clear_lens","fly_grid" not in args)
	print("Creek local viewer · ground ",blades," · spruce ",pine_ok," · oak ",oak_ok)
	return blades or pine_ok or oak_ok

# Only the local viewer's tinted fans receive the terrain wash. Preserve
# the wind field, interaction data, textures and original flower colours.
var printed_roots="atlas_foot" not in OS.get_cmdline_user_args()
var blade_shadows=false
var carpet_grade:=2
var drifts=true
var bushes=false
var fringe=0
# Two woodland cards sometimes differ only in their V offset. Verify
# every channel of the installed bundle before sharing the draw. The
# spare motion lane is available only for free-standing woodland grass.
var twin_v:=0.
func woodland_pair()->float:
	if _meshes.size()<2:return 0.
	var m:Mesh=_meshes[0]
	var n:Mesh=_meshes[1]
	if m.get_surface_count()!=1 or n.get_surface_count()!=1:return 0.
	var mat=m.surface_get_material(0)
	if mat!=n.surface_get_material(0) or mat.get_shader_parameter("cell_limited_motion")==true:return 0.
	var a=m.surface_get_arrays(0)
	var b=n.surface_get_arrays(0)
	for i in a.size():
		if i!=Mesh.ARRAY_TEX_UV and a[i]!=b[i]:return 0.
	var u:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var v:PackedVector2Array=b[Mesh.ARRAY_TEX_UV]
	if u.is_empty() or u.size()!=v.size():return 0.
	for i in u.size():
		if u[i].x!=v[i].x or absf(u[i].y-v[i].y-.5)>.00001:return 0.
	return .5

const CoverProfile=preload("res://scripts/meadow_cover_profile.gd")
var cover_profile:CoverProfile
var shade_receivers:Array[ShaderMaterial]=[]

func link_ground(wash,reach=0):
	shade_receivers.clear()
	_last_step=Vector4.INF
	grass_reach=reach
	var args=OS.get_cmdline_user_args()
	twin_v=woodland_pair() if grass_reach and "split_tufts" not in args else 0.
	if not _meshes[0].surface_get_material(0).shader.code.contains("void vertex(){"):twin_v=0.
	blade_shadows="blade_shadows" in args
	carpet_grade=1 if "fans_f5" in args else 0 if "fans_old" in args else 3 if "fans_drift" in args else 2
	drifts="thin_cover" not in args
	if drifts and "flat_blades" not in args:
		fringe=2 if "bank_tall" in args else 1 if "bank_loose" in args else 0 if "bank_grid" in args else 3
	bushes=shrub_start>=0 and "old_bush" not in args
	if bushes and "cp16-underleaf" in args and not _underleaf:
		_underleaf=preload("cp16/underleaf.gd").new()
	var variants={}
	var untinted={}
	for mat in _plants:
		var base=mat.shader
		if "flat_blades" in args or mat.get_shader_parameter("tinted_grass")!=true:
			if cover_profile and cover_profile.shrub_wrap>0. and mat.has_meta("plains_shrub") and base.code.contains("#define GAF_REFERENCE_GRASS_LIGHTING"):
				var shrub_shader=Shader.new()
				shrub_shader.code=cover_variant(base.code).replace("shader_type spatial;","shader_type spatial;\n#define GAF_SHRUB_DIFFUSE")
				use_variant(mat,shrub_shader)
				mat.set_shader_parameter("shrub_wrap",cover_profile.shrub_wrap)
			elif grass_reach:
				if not untinted.has(base):
					var plain=Shader.new()
					plain.code=cover_variant(base.code)
					untinted[base]=plain
				use_variant(mat,untinted[base])
			continue
		if not variants.has(base):
			var src:String=cover_variant(base.code)
			if cover_profile and cover_profile.grass_grazing>0. and src.contains("#define GAF_GRASS_COVERAGE_MIPS"):
				src=src.replace("shader_type spatial;","shader_type spatial;\n#define GAF_GRASS_GRAZING")
			if src.contains("#define GAF_REFERENCE_GRASS_LIGHTING"):
				src=src.replace("shader_type spatial;","shader_type spatial;\n#define GAF_GRASS_SELF_SHADE\n#define GAF_MEADOW_SUPPORT")
				if "cp16-leaf-wrap" in args:
					src=src.replace("#define GAF_MEADOW_SUPPORT","#define GAF_MEADOW_SUPPORT\n#define GAF_MEADOW_WRAP")
				if "cp16-leaf-sky" in args:
					src=src.replace("#define GAF_MEADOW_SUPPORT","#define GAF_MEADOW_SUPPORT\n#define GAF_MEADOW_SKY")
				if "cp16-fan" in args:
					src=src.replace("#define GAF_MEADOW_SUPPORT","#define GAF_MEADOW_SUPPORT\n#define GAF_TUFT_FAN")
				if "cp16-dapple" in args:
					src=src.replace("#define GAF_MEADOW_SUPPORT","#define GAF_MEADOW_SUPPORT\n#define GAF_TUFT_DAPPLE")
			var albedo="ALBEDO=color;"
			if not src.contains("varying vec3 foliage_world;") or not src.contains(albedo):continue
			var shade=Shader.new()
			# Alpha is unused by these free standing fans. Scale the bent
			# silhouette and its shadow around the same stationary pivot.
			var anchor="foliage_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;"
			src=src.replace(anchor,"""if(!cell_limited_motion){
		VERTEX*=meadow_fan_scale(INSTANCE_CUSTOM.a,floor(MODEL_MATRIX[3].xz));
#ifdef GAF_MEADOW_SUPPORT
		if(cp16_sward>0 && (grass_support_cell.w==1. || grass_support_cell.w==3.)){
			vec2 tuft=cp16_grass_shape(creek_wash,grass_support_cell.xy);
			VERTEX*=tuft.xyx;
#ifdef GAF_TUFT_FAN
			// Local plant and card seeds survive streaming and camera motion.
			// Spread the tips only, after the tier clamp and before the boots.
			if(cp16_sward==11){
				float seed=fract(dot(fract(MODEL_MATRIX[3].xz),vec2(13.27,7.41)));
				float grazed=1.-smoothstep(.56,.94,tuft.x);
				float leaf=fract(dot(NORMAL.xz,vec2(7.13,2.79))+seed);
				float flare=u*(.23+.28*grazed);
				VERTEX.xz*=1.+flare*(.56+.68*leaf);
				VERTEX.y*=.62+.42*seed+.18*leaf;
#ifdef GAF_TUFT_LAYERS
				float low=(1.-smoothstep(.12,.62,seed))*(1.-.75*grazed);
				VERTEX.y*=1.-.35*low;
				VERTEX.xz*=1.-.20*low*u;
#endif
			}
#endif
			if(cp16_sward>=3 && creek_stride.w>.5){
				vec3 offset=MODEL_MATRIX[3].xyz-creek_stride.xyz;
				float brush=1.-smoothstep(.16,.87,length(offset.xz));
				if(cp16_sward>=5){
					// Forecast the tips that would hide the boots. Deform
					// above the root, using the same eye even on the light pass.
					vec2 sight=MAIN_CAM_INV_VIEW_MATRIX[2].xz;
					vec2 foot=offset.xz-sight*.42;
					brush=1.-smoothstep(.27,1.09,length(foot));
				}
				brush*=1.-smoothstep(.23,.78,abs(offset.y));
				VERTEX.y*=1.-(cp16_sward>=5?.88:.77)*brush;
				VERTEX.xz*=1.-.43*brush*u;
			}
		}
#endif
	}
	"""+anchor)
			if drifts:
				# Ease the fan open at the tip along its own normal. This remains
				# rigid at ground level and doesn't rotate to chase a moving eye.
				src=src.replace("if(splayed_rest_motion){", """// Creek fan contact. The otherwise unused green channel stores a safe
	// local radius on steep tiers. Only the foot must fit on the block.
	#ifdef GAF_MEADOW_SUPPORT
	if(cp16_sward>=7 && splayed_rest_motion && !native_grass_albedo &&
			(grass_support_cell.w==1. || grass_support_cell.w==3.)){
		// Grass cards intersect along a wide strip at y=0. Let their
		// roots converge below the leafy crown, before the socket clamp.
		if(cp16_sward<10){
			float stem=cp16_sward==7?.46:cp16_sward==8?.18:.61;
			VERTEX.xz*=mix(stem,1.,u);
		}else{
			vec2 n=NORMAL.xz;
			vec2 flare=n*(dot(VERTEX.xz-UV2.xy,n)/max(dot(n,n),.0001));
			float root_span=cp16_sward==12?.62:.44;
			VERTEX.xz=(VERTEX.xz-flare)*mix(root_span,.952,u)+flare*(1.-.21*u);
		}
	}
#endif
	if(INSTANCE_CUSTOM.g>0. && u<.5){
		VERTEX.xz*=min(1.,INSTANCE_CUSTOM.g/max(.001,length(VERTEX.xz)));
	}
	if(!IN_SHADOW_PASS){
		// At gameplay elevation a broad fan exposes a dark central socket.
		// Match the upright field while keeping the comb on the close lens.
		if(creek_upright && PROJECTION_MATRIX[3][3]>.5){
			float fold=creek_tuck;
#ifdef GAF_MEADOW_SUPPORT
			if(cp16_sward>=5 && (grass_support_cell.w==1. || grass_support_cell.w==3.)){
				float short_blade=1.-smoothstep(.35,.8,h*MODEL_MATRIX[1].y);
				if(cp16_sward>=10)fold=0.;
				else fold+=(cp16_sward>=7?.09:cp16_sward==5?.23:.45)*short_blade;
			}
#endif
			VERTEX.xz=mix(VERTEX.xz,UV2.xy,fold*u);
		}else{
		vec2 slope=NORMAL.xz;
		VERTEX.xz+=slope*(u*u*h*(.23+.16*fract(INSTANCE_CUSTOM.r)));
		float lift=creek_tips?1.-smoothstep(2.7,6.2,length(MODELVIEW_MATRIX[3].xyz)):0.;
		VERTEX.xz=mix(VERTEX.xz,UV2.xy,(.118+.146*lift)*u*u);
		VERTEX.y+=u*h*.055*lift;
		if(creek_part>0. && PROJECTION_MATRIX[3][3]<.5){
			// A close perspective lens would slice through the flared tips.
			// Lower the whole tuft around its own foot, leaving a narrow
			// foreground fringe. Never move the upright gameplay silhouette.
			vec3 eye=INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz;
			float open=1.-smoothstep(.22,2.55,length(eye.xz));
			float step_up=1.-smoothstep(1.18,2.12,abs(eye.y));
			float bow=creek_part*open*step_up;
			VERTEX.y*=1.-bow;
			float tip=fract(dot(slope,vec2(5.47,7.19))+INSTANCE_CUSTOM.r);
			float tuck=creek_stems*lift;
			VERTEX.xz*=1.-.23*bow-tuck*mix(.32,.064,u);
			VERTEX.xz+=tuck*h*u*slope*(tip*.21-.24);
			VERTEX.y-=tuck*h*(1.-u)*(.023+.069*tip);
		}
		}
	}
	if(splayed_rest_motion){""")
			if drifts and "straight_fans" not in args:
				# Keep both the colour and the notches in blade coordinates.
				# Sampling the world position would crawl as the fan bends.
				src=src.replace("VERTEX.xz+=slope*", """float grain=fract(dot(NORMAL.xz,vec2(2.19,3.53))+INSTANCE_CUSTOM.r*1.32+UV2.x*.53);
		VERTEX.y*=1.+u*creek_comb.x*(grain-.55);
		VERTEX.xz+=vec2(-slope.y,slope.x)*((grain-.5)*creek_comb.x*u*u*h);
		VERTEX.xz+=slope*""")
				var tips="""	if(!IN_SHADOW_PASS && creek_tips && height_fraction>.18 && -VERTEX.z<7.2){
		// Source fans are 16–23 texels per card. Split into groups of
		// three and fade the actual cut before the colour folds.
		float h=clamp(height_fraction,0.,1.);
		float near_cover=(1.-smoothstep(.14,.43,creek_width))*(1.-smoothstep(1.55,4.1,-VERTEX.z));
		float lane=UV.x*float(textureSize(atlas,0).x)/3.;
		float mid=fract(floor(lane)*.495+.213);
		float lip=smoothstep(.69+.26*mid,.76+.26*mid,h);
		float slit=smoothstep(.48,.64,h)*smoothstep(.76,.98,fract(lane));
		float fade=1.-smoothstep(1.14,2.75,-VERTEX.z);
		ALPHA*=1.-near_cover*fade*max(lip,slit);
		float ink=.29*(mid-.5)+.109*step(.78,h)-.05;
		ALBEDO*=vec3(1.)+near_cover*smoothstep(.18,.54,h)*ink*vec3(1.13,.86,.46);
	}"""
				if "round_tips" not in args:
					tips="""if(!IN_SHADOW_PASS && creek_tips && height_fraction>.18 && -VERTEX.z<7.2){
		// These cuts stay in card space as the fan moves. Fade the outline
		// sooner than the larger colour steps to keep distant tufts still.
		float h=clamp(height_fraction,0.,1.);
		float row=h*15.;
		float lane=UV.x*float(textureSize(atlas,0).x)/2.45;
		float pen=fract(floor(lane)*.613+.17);
		float width=abs(fract(lane)-.49);
		float end=10.+floor(pen*6.);
		float split=4.+floor(fract(pen*3.7)*5.);
		float edge=.056+.31*min(.6,creek_width);
		float cut=smoothstep(end-.54,end+.21,row);
		cut=max(cut,smoothstep(split,split+1.9,row)*smoothstep(.392-edge,.392+edge,width));
		cut=max(cut,smoothstep(end-2.6,end-1.8,row)*smoothstep(.249-edge,.249+edge,width));
		float near_cover=(1.-smoothstep(.14,.46,creek_width))*(1.-smoothstep(1.62,4.1,-VERTEX.z));
		ALPHA*=1.-near_cover*cut*(1.-smoothstep(.79,2.31,-VERTEX.z));
		float fold=.42*(pen-.5)-.107+.14*step(split,row)+.125*step(end-3.,row);
		float value=near_cover*fold;
		if(creek_plane>0.){
			// Mid-distance ridges just beyond the cut. Keep both facets in
			// card space so an edge doesn't flip with the camera heading.
			float far_wash=smoothstep(.82,1.92,-VERTEX.z)*(1.-smoothstep(3.25,7.2,-VERTEX.z));
			far_wash*=1.-smoothstep(.33,.73,creek_width);
			float seam=smoothstep(.28-edge,.28+edge,fract(lane));
			float cap=smoothstep(end-3.2,end-2.5,row);
			float light=pen*.33-.309+.189*seam+.14*cap-.077*(1.-step(split,row));
			// Feather the *paint* across the split. Hard jumps in luminance
			// here would give every moving leaflet a second, crawling edge.
			float fold_lip=smoothstep(.36-edge,.51,width);
			light=mix(light,-.092,fold_lip);
			value=mix(value,light*creek_plane,far_wash);
		}
		ALBEDO*=vec3(1.)+smoothstep(.2,.46,h)*value*vec3(1.21,.91,.52);
	}"""
				if "long_boom" not in args and "round_tips" not in args:
					tips+="""
	if(!IN_SHADOW_PASS && creek_tips && height_fraction>.16 && (PROJECTION_MATRIX[3][3]>.5 || (-VERTEX.z>3.25 && -VERTEX.z<23.))){
		// Jade uses a fixed-length orthographic boom. Resolve the outline
		// from the projected scale and footprint, not camera distance.
		float pixels=.5*VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]);
		float reach=1.;
		if(PROJECTION_MATRIX[3][3]<.5){
			pixels/=max(-VERTEX.z,1.);
			reach=smoothstep(3.25,6.9,-VERTEX.z)*(1.-smoothstep(17.,23.,-VERTEX.z));
		}
		float fade=reach*smoothstep(29.,82.,pixels)*(1.-smoothstep(.51,1.13,creek_width));
		float lane=UV.x*float(textureSize(atlas,0).x)/4.35;
		float width=abs(fract(lane)-.5);
		float pen=fract(floor(lane)*.613+.17);
		float row=height_fraction*15.;
		float edge=.076+.19*min(.74,creek_width);
		float end=9.8+floor(pen*5.7);
		float split=5.+floor(fract(pen*3.7)*4.);
		float rim=smoothstep(.315-edge,.315+edge,width);
		float cut=max(smoothstep(end-1.,end+.33,row),rim*smoothstep(split,split+2.,row));
		float worn=smoothstep(.05,.95,1.-pen)*smoothstep(end-1.,end+1.,row);
		ALPHA*=1.-worn*fade*.57;
		float crease=.198*(pen-.5)-.076+.12*smoothstep(split-1.,split+.5,row)+.084*smoothstep(end-3.,end-2.,row);
		ALBEDO*=vec3(1.)+fade*smoothstep(.16,.41,height_fraction)*mix(crease+.037,-.158,cut)*vec3(1.17,.94,.56);
	}"""
				var rake="" if "flat_cross" in args or not grass_reach else """	// At grazing angles several paper-thin planes may project to a single
	// straight line. Taper only the unresolved portion in close perspective.
	float sliver=fwidth(height_fraction);
	if(!IN_SHADOW_PASS && -VERTEX.z<5.2 && PROJECTION_MATRIX[3][3]<.5){
		float width=sliver*VIEWPORT_SIZE.y;
		float z=max(.01,-VERTEX.z);
		float rake=smoothstep(16.*z,42.*z,width)*(1.-smoothstep(2.35,5.2,z));
		ALPHA*=1.-rake;
		ALBEDO*=1.-rake*.31;
		if(creek_tips && creek_stems>0. && height_fraction<.61){
			// Continue the cut of the upper blades down to the sward.
			// Vary each notch in texture space, never from the wind position.
			float lane=UV.x*float(textureSize(atlas,0).x)/2.45;
			float pen=fract(floor(lane)*.613+.17);
			float row=height_fraction*15.;
			float foot=2.+floor(3.*fract(pen*3.73));
			float split=abs(fract(lane)-.49);
			float edge=.054+.24*min(.65,creek_width);
			float base=(1.-smoothstep(.16,.53,creek_width))*(1.-smoothstep(1.55,3.72,z));
			float nick=smoothstep(.375-edge,.375+edge,split)*(1.-smoothstep(foot,foot+3.,row));
			ALPHA*=1.-base*nick*creek_stems*(.3+.65*pen);
			float fold=(.36*(pen-.5)-.13)*(.84+.16*step(.32,fract(lane)));
			ALBEDO*=1.+creek_stems*base*(1.-smoothstep(.22,.6,height_fraction))*fold*vec3(1.24,.98,.44);
		}
	}"""
				src=src.replace("if(ground_mask_enabled){","""float creek_width=fwidth(UV.x)*float(textureSize(atlas,0).x);
	"""+rake+"""
	"""+tips+"""
	if(!IN_SHADOW_PASS && !creek_tips && height_fraction>.19 && -VERTEX.z<(creek_comb.y<.999?7.4:22.)){
		float column=floor(UV.x*float(textureSize(atlas,0).x));
		float family=fract(column*.381966+.237);
		float near_cover=1.-smoothstep(9.,22.,-VERTEX.z);
		if(creek_comb.y<.999){
			near_cover=(1.-smoothstep(.21,.69,creek_width))*(1.-smoothstep(2.6,7.4,-VERTEX.z));
		}
		if(creek_comb.y<.6){
			near_cover=(1.-smoothstep(.16,.47,creek_width))*(1.-smoothstep(1.55,4.8,-VERTEX.z));
		}
		float split=step(.824,family)*step(.27+fract(column*.713)*.42,height_fraction);
		float end=step(.77+family*.38,height_fraction);
		ALPHA*=1.-near_cover*creek_comb.y*max(split,end);
		ALBEDO*=vec3(1.)+near_cover*creek_comb.y*(family-.49)*vec3(.259,.198,.046);
	}
	if(ground_mask_enabled){""")
			src=src.replace("varying vec3 foliage_world;", """uniform sampler2D creek_wash : filter_linear_mipmap,repeat_enable;
uniform vec2 creek_comb=vec2(.4,.57);
uniform bool creek_tips=false;
uniform float creek_plane=0.;
uniform float creek_part=0.;
uniform float creek_hollow=0.;
uniform float valley_leaf=0.;
uniform float creek_stems=0.;
uniform float sole_grade=0.;
uniform float margin_fill=0.;
uniform bool creek_upright=false;
uniform float creek_tuck=0.;
#include "res://materials/meadow_cover.gdshaderinc"
#include "res://scenes/dev/world/cp16/sward.gdshaderinc"
#include "res://materials/meadow_base.gdshaderinc"
uniform vec4 creek_stride;
uniform vec3 crest_gain=vec3(0.);
uniform vec3 sole_green;
uniform vec3 sole_hay;
uniform vec3 dry_shoot=vec3(.69,-.045,-.19);
uniform vec3 dry_turf=vec3(.78,.636,.248);
uniform vec3 sole_shade;
uniform sampler2D pasture : filter_linear,repeat_disable;
uniform vec4 county;
uniform float catchment=0.;
#include "res://scenes/dev/world/night_return.gdshaderinc"
uniform float sky_block=0.;
#ifdef GAF_MEADOW_SUPPORT
#include "res://scenes/dev/world/cp16/blade_light.gdshaderinc"
#endif
varying vec3 foliage_world;""")
			# The Mobile lighting variant already uses all 32 varyings.
			src=src.replace("study_cloud=world_cloud_shade(study_cloud_position);","""study_cloud=world_cloud_shade(study_cloud_position);
#ifdef GAF_MEADOW_SUPPORT
	if(cp16_crest>=0.){
#ifdef GAF_TUFT_DAPPLE
		// The projected field already gates several light lobes. Reduce its
		// contrast on short grass, keeping geometric shadow visibility intact.
		study_cloud=mix(study_cloud,1.,.48);
#endif
		// Keep the sky return shared by earth and grass below this
		// correction. Only the grass-specific ambient fill recedes.
		float dusk=4.*sole_grade*(1.-sole_grade);
		float cover=cp16_blade==2?1.:(cp16_blade==1?0.:1.-smoothstep(.57,.95,sole_grade));
		float shelter=mix(.22,.39,cover)*dusk+.13*(1.-sole_grade);
		EMISSION*=1.-shelter*(1.-cp16_crest);
		study_tip_weight=cp16_crest;
	}
#endif
	EMISSION+=sky_return(ALBEDO)*sole;
#ifdef GAF_MEADOW_SUPPORT
	if(grass_support_cell.w==4. && margin_fill>0.){
		vec3 sky=study_ground_sky_at_root.rgb*study_ground_sky_scale*study_canopy_sky_at_root;
		EMISSION+=sky*sole*margin_fill*(.12+.88*study_tip_weight)*vec3(.076,.157,.014);
	}
#endif""")
			src=src.replace("AO *= sole * study_twilight_ground_ambient;","""AO *= sole * study_twilight_ground_ambient * open_sky;""")
			shade.code=src.replace(albedo,"""float open_sky=1.;
#ifdef GAF_MEADOW_SUPPORT
	float cp16_crest=-1.;
#endif
	if(!IN_SHADOW_PASS){
		float cool=textureLod(creek_wash,foliage_world.xz*(.104/128.),0.).r-.5;
		float warm=textureLod(creek_wash,foliage_world.xz*(.55/128.),0.).r-.5;
		float tone=clamp(.92*cool+.64*warm,-.59,.59);
		vec3 field_tint=vec3(0.);
		float blend_climate=0.;
		float stand=0.;
		bool painted=meadow_tint>0. && height_fraction<.59 && catchment>0.;
		bool match_ground=false;
#ifdef GAF_MEADOW_SUPPORT
		match_ground=grass_support_cell.w>0. && blade_match>0. && catchment>0.;
#endif
		if(catchment>0.){
			vec3 mask=textureLod(pasture,(foliage_world.xz+.5-county.xy)/county.zw,0.).rgb;
			open_sky=1.-sky_block*mask.b*(1.-.22*smoothstep(.13,.91,height_fraction));
			float raw=(mask.g-.502)*2.01;
			vec2 season=catchment*smoothstep(vec2(.055),vec2(.91),vec2(raw,-raw))*(1.-mask.r);
			color*=vec3(1.)+season.x*dry_shoot+season.y*vec3(-.44,-.12,.36);
			// Anchor the foot in the same pigments as earth.gdshader. Preserve
			// the darkest crease and release the lift below the blade tips.
			if((sole_grade>0. && height_fraction<.397) || painted || match_ground){
				stand=smoothstep(.14,.81,mask.r);
				float light_patch=smoothstep(-.29,.41,tone);
				float dry=smoothstep(.08,.95,raw);
				vec3 moss=mix(sole_green,sole_hay,mix(dry,light_patch,.45));
				moss=mix(moss,dry_turf,season.x*(.49+.32*light_patch));
				moss=mix(moss,vec3(.235,.472,.255),season.y*(.89-.32*light_patch));
				moss=mix(moss,sole_shade,stand);
				moss+=tone*vec3(.107,.065,-.046);
				field_tint=moss;
				blend_climate=season.x-season.y;
				float bed=(1.-smoothstep(.052,.397,height_fraction))*(.59+.41*smoothstep(.013,.146,height_fraction));
				color=mix(color,moss*moss*mix(vec3(1.075,.933,.751),vec3(1.045,.681,.531),stand),bed*sole_grade*.947);
			}
		}
		// Give the bases a cool occlusion ramp in the foreground. A tuft
		// that bends under the lens stays shaded below the neighbouring tips.
		if(PROJECTION_MATRIX[3][3]<.5 && creek_hollow>0. && -VERTEX.z<6.8){
			float near=1.-smoothstep(1.32,6.8,-VERTEX.z);
			float sunlit=smoothstep(.29,.99,height_fraction);
			float shade=near*creek_hollow*(1.-.88*sunlit);
			color*=1.-shade*vec3(.77,.645,.31);
		}
		if(creek_upright && crest_gain.g>0.){
			float shoot=smoothstep(.09,.81,height_fraction);
			color*=vec3(1.)+sole_grade*(shoot*crest_gain-vec3(.12,.094,.09));
		}
		float tip=floor(clamp(height_fraction,0.,1.)*4.)*.25;
		color*=vec3(.91,.977,1.02)+tone*vec3(.52,.29,-.27)+(tip-.5)*vec3(.208,.151,.04);
		if(painted)color=meadow_base_color(color,field_tint,foliage_world.xz,cool,warm,blend_climate,stand,height_fraction);
#ifdef GAF_MEADOW_SUPPORT
		if(match_ground)color=meadow_blade(color,field_tint,grass_support_cell.w,tone,height_fraction,sole_grade);
		if(cp16_sward>=3 && match_ground && (grass_support_cell.w==1. || grass_support_cell.w==3.)){
			float teal=smoothstep(.02,.12,color.b-color.r);
			if(cp16_sward>=5){
				teal=smoothstep(.06,.33,(color.b-.38*color.r)/max(.035,color.g));
				float lift=(cp16_sward==5 || cp16_sward>=7)?.38:.69;
				color=mix(color,vec3(.59*color.g,color.g,.31*color.g),lift*teal);
				if(cp16_sward>=11){
					vec3 turf=field_tint*field_tint;
					float up=smoothstep(.04,.198,foliage_world.y-grass_support_cell.z);
					float amount=(cp16_sward!=12?.32:.51)*(1.-up)*sole_grade;
					color=mix(color,min(turf*.88,color*1.84+.022),amount);
				}
			}else color=mix(color,vec3(.69*color.g,color.g,.34*color.g),.54*teal);
		}
		// Bare straw beneath shelter trees. Retain the crease at the root.
		if(grass_support_cell.w==4. && margin_fill>0.){
			float tip=smoothstep(.1,.86,height_fraction);
			vec3 dry_leaf=vec3(.363,.478,.099)*(.87+.33*tone)+color*.22;
			color=mix(color,max(color,dry_leaf),margin_fill*(.15+.53*tip));
		}
#endif
		if(valley_leaf>0.){
			float fan=smoothstep(.065,.88,height_fraction);
			float spot=smoothstep(-.17,.27,warm+.55*cool);
			vec3 tint=mix(vec3(.47,.63,.92),vec3(.88,.94,.94),fan);
			tint*=mix(vec3(.72,.91,1.13),vec3(1.13,1.01,.895),spot);
			color*=mix(vec3(1.),tint,valley_leaf);
		}
		if(cp16_turf_ink>=2){
			float lift=smoothstep(.11,.83,height_fraction);
			vec2 ratio=mix(vec2(.55,.355),vec2(.705,.266),lift);
			if(cp16_turf_ink>=5){
				// Root and tip share the same hue family. Suppress only
				// the extra blue in the underside socket, not deep shadow.
				float cold=smoothstep(.04,.26,(color.b-.39*color.r)/max(color.g,.01));
				float weight=cp16_turf_ink==5?.36:.58;
				color=cp16_leaf_stock(color,ratio,weight*mix(.43,1.,cold));
			}else color=cp16_leaf_stock(color,ratio,cp16_turf_ink==3?.73:.46);
		}
#ifdef GAF_MEADOW_SUPPORT
		if(cp16_blade>0 && match_ground && (grass_support_cell.w==1. || grass_support_cell.w==3.)){
			float flatten=0.;
			float column=UV.x*float(textureSize(atlas,0).x);
			color=cp16_blade_paint(color,field_tint,grass_support_cell,
					foliage_world.y-grass_support_cell.z,height_fraction,column,cp16_crest,flatten);
			if(flatten>0.)NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,flatten));
#ifdef GAF_MEADOW_WRAP
			cp16_root_tint(color,cp16_crest,height_fraction,column);
#ifdef GAF_TUFT_LAYERS
			float layer=1.-smoothstep(.11,.78,height_fraction);
			color*=1.-sole_grade*layer*vec3(.34,.28,.16);
#endif
#endif
		}
#endif
	}
	if(cp16_moss_lamp.w>0. && !IN_SHADOW_PASS)color=cp16_lit_grass(color,foliage_world);
	if(cp16_shelter_gain.x>0. && !IN_SHADOW_PASS)color*=cp16_woodlight(foliage_world.xz);
	ALBEDO=color;""")
			if "flat_roots" not in args and shade.code.contains("#define GAF_REFERENCE_GRASS_LIGHTING"):
				shade.code=local_sky(shade.code)
			if "mark_margin" in args:
				shade.code=shade.code.replace("EMISSION+=sky_return(ALBEDO)*sole;", """EMISSION+=sky_return(ALBEDO)*sole;
#ifdef GAF_MEADOW_SUPPORT
	if(grass_support_cell.w==4.)EMISSION=vec3(1.,0.,.25);
#endif""")
			variants[base]=shade
		use_variant(mat,variants[base])
		if mat.shader.code.contains("#define GAF_GRASS_GRAZING"):
			mat.set_shader_parameter("grass_grazing",cover_profile.grass_grazing)
			if is_inside_tree() and "raw_coverage" not in args:
				mat.set_shader_parameter("grass_samples",float(1<<get_viewport().msaa_3d))
		if mat.shader.code.contains("#define GAF_GRASS_SELF_SHADE"):
			shade_receivers.append(mat)
			mat.set_shader_parameter("blade_match",cover_profile.blade_match if cover_profile else 0.)
		var upright=carpet_grade>0 and drifts and "straight_fans" not in args
		mat.set_shader_parameter("creek_upright",upright)
		mat.set_shader_parameter("creek_tuck",.21 if carpet_grade>1 else 0.)
		if "tall_grass" not in args:
			mat.set_shader_parameter("creek_part",.39)
			mat.set_shader_parameter("creek_stems",.49)
			mat.set_shader_parameter("creek_hollow",.55)
		var gain=Vector3(.56,.56,.63) if "cool_tips" in args else Vector3(.61,.71,.48)
		mat.set_shader_parameter("crest_gain",gain if carpet_grade>1 and "raw_tips" not in args else Vector3.ZERO)
		mat.set_shader_parameter("creek_wash",wash)
		mat.set_shader_parameter("creek_plane",0. if "flat_fold" in args or "round_tips" in args else .84)
		if drifts and mat.get_shader_parameter("native_grass_albedo")!=true:
			var legacy=["old_fans","straight_fans","open_fans","deep_fans","tilt_fans","carve_fans"]
			mat.set_shader_parameter("creek_tips",not legacy.any(func(arg):return arg in args))
		if "open_fans" in args:mat.set_shader_parameter("creek_comb",Vector2(.31,1.))
		elif "deep_fans" in args:mat.set_shader_parameter("creek_comb",Vector2(.38,.71))
		elif "tilt_fans" in args:mat.set_shader_parameter("creek_comb",Vector2(.52,0.))
		elif "carve_fans" in args:mat.set_shader_parameter("creek_comb",Vector2(.09,1.))

# A 50 m tile may be visible from a corner long before its centre.
# Ease individual plants out before the engine drops their entire batch.
# The F5 ground receiver expects one texel per square metre. The county
# already carries filtered cover at the root. Use the measured clear and
# sheltered sky endpoints without copying a spatial bake from another site.
func local_sky(src:String)->String:
	var read="study_ground_sky_at_root = study_ground_sky_mix > 0.0 ? grass_ground_sky(MODEL_MATRIX[3].xz) : vec4(0.0);"
	var top="vec3 top_color = textureLod(study_grass_root_tiles, vec3(root_uv, 5.0), 0.0).rgb;"
	assert(src.contains(read) and src.contains(top))
	src=src.replace("varying vec3 foliage_world;", "uniform bool rooted_sky=false;\nvarying vec3 foliage_world;")
	src=src.replace(read,"""vec3 creek_root=vec3(0.);
	if(rooted_sky && !IN_SHADOW_PASS){
		creek_root=textureLod(pasture,(MODEL_MATRIX[3].xz+.5-county.xy)/county.zw,0.).rgb;
	}
	float shelter=smoothstep(.16,.77,creek_root.r)*.32+.68*creek_root.b;
	study_ground_sky_at_root=vec4(mix(vec3(.1028,.1917,.3030),vec3(.0541,.0978,.1436),shelter),float(rooted_sky));""")
	var canopy="study_canopy_sky_at_root = gaf_ground_canopy_sky(study_raw_canopy_sky);"
	src=src.replace(canopy,canopy+"""
	if(rooted_sky)study_canopy_sky_at_root*=1.-sky_block*creek_root.b*.87;""")
	src=src.replace(" * open_sky;"," * (rooted_sky?1.:open_sky);")
	# Match the current meadow's own base, harvest and forest pigments.
	# The palette amount follows F5 even though its terrain array is absent.
	return src.replace(top,"""float dry=smoothstep(.08,.95,(creek_root.g-.502)*2.01);
		vec3 cap=mix(mix(sole_green,sole_hay,dry),sole_shade,smoothstep(.14,.81,creek_root.r));
		vec3 top_color=cap*cap;""")

var grass_reach=0
# Reuse the yard atlas on both the tinted fans and the flower cards.
# The ceiling on Mobile varyings rules out a second world coordinate.
var sill_plants=[]
func link_sills(ground):
	sill_plants.clear()
	var strip=ground.get_shader_parameter("park_back")
	var page=ground.get_shader_parameter("plot_contact")
	if not page or strip==null or strip.z<0.:return
	for mat in _plants:
		if not mat.shader.code.contains("uniform vec4 sill_edge"):continue
		mat.set_shader_parameter("sill_page",page)
		mat.set_shader_parameter("sill_edge",strip)
		sill_plants.append(mat)

var _underleaf
var can_grow_laurel:=false
var shrub_review:=false:
	set(value):
		shrub_review=value
		# The panel refreshes this after setting both switches. Understory
		# layout follows the landscape switch, independently of lighting.
		if _underleaf:_underleaf.set_enabled(self,print_shrubs and planting_review!=null and planting_review.enabled)
var full_silhouette:=0
func keep_oak_profile(group:int):
	if group==full_silhouette:return
	full_silhouette=group
	if last_eye.is_finite():trees(last_eye,true,last_height+48.)

var _shrubs:Array[ShaderMaterial]=[]

func cover_variant(src:String)->String:
	if twin_v>0.:
		# Reuse the compiled cover variant. Other patches have zero in
		# this lane. A restricted planting uses both lanes for its pivot.
		src=src.replace("void vertex(){","void vertex(){\n	if(!cell_limited_motion)UV.y-=fract(INSTANCE_CUSTOM.b);")
	var after="study_cloud=world_cloud_shade(study_cloud_position);"
	if src.contains(after) and "dry_stalks" not in OS.get_cmdline_user_args():
		src=src.replace("varying vec3 foliage_world;", """uniform sampler2D sill_page : filter_linear,repeat_disable;
uniform vec4 sill_edge;
uniform float sill_power=0.;
varying vec3 foliage_world;""")
		src=src.replace(after,after+"""
	if(sill_power>0. && !IN_SHADOW_PASS && abs(foliage_world.x)<96. && abs(foliage_world.z)<113.){
		// Same ordered strips as plot_shade.street_lawns. Six runs
		// perpendicular to the two east-west streets.
		vec2 q=foliage_world.xz-sill_edge.xy;
		float slot=sill_edge.z;
		bool on_strip=q.x>=0. && q.x<112.;
		if(foliage_world.z<0.){
			bool six=foliage_world.x< -45.;
			q=foliage_world.xz+(six?vec2(78.,92.):vec2(45.,82.));
			slot-=six?3.:8.;
			on_strip=q.x>=0. && q.x<(six?28.:140.) && q.y>=0. && q.y<(six?84.:28.);
			if(six){slot+=floor(q.y/28.);q.y=mod(q.y,28.);}
		}
		slot+=floor(q.x/28.);
		q.x=mod(q.x,28.);
		if(on_strip && q.y>=0. && q.y<28.){
			vec2 tile=vec2(mod(slot,8.),floor(slot/8.))*32.+2.+q;
			float light=textureLod(sill_page,tile/256.,0.).g*sill_power;
			float lit_tip=smoothstep(.23,.92,height_fraction);
			EMISSION+=light*sole*vec3(1.,.585,.154)*(.033+1.18*ALBEDO)*(.41+1.45*lit_tip);
		}
	}""")
	if not grass_reach:return src
	var anchor="foliage_world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;"
	if not src.contains(anchor):
		push_warning("No local cover anchor")
		return src
	# Each local blade and flower mesh has its foot at y=0. Use the
	# transformed origin so the whole plant fades together. Keep more
	# coverage in near-vertical views where the footprint stays centred.
	var curve=[
		"", "44.,77.,reach", "53.,89.,reach",
		"47.,73.,reach+fract(INSTANCE_CUSTOM.r)*5.",
		"51.+lift,76.+lift,reach+fract(INSTANCE_CUSTOM.r)*4."
	]
	# Retire whole distant plants in staggered batches. Avoid a long
	# stretch of miniature shrubs near the end of the stream ring.
	if cover_profile and cover_profile.block_planting and grass_reach==4:
		curve[4]="-1.5,1.5,reach-lift-52.-21.*fract(dot(floor(MODEL_MATRIX[3].xz),vec2(.7548777,.5698403)))"
	var blend="""if(!IN_SHADOW_PASS){
		float reach=length(MODELVIEW_MATRIX[3].xyz);
		float lift=14.*smoothstep(32.,81.,abs(MODEL_MATRIX[3].y-INV_VIEW_MATRIX[3].y));
		float keep=1.-smoothstep(%s);
		VERTEX*=keep;
	}
	"""%curve[grass_reach]
	return src.replace(anchor,blend+anchor)

# The broad fern can reach a walker's chest. Its two variants share a
# material, while the smaller forest fern and the shrubs have their own.
# Resolve these once at setup, leaving grass and flowers on the base shader.
func _walker_cover(mat: Material) -> bool:
	if _underleaf and mat.has_meta("plains_shrub"):return true
	for kind in _meshes.size():
		var shrub := shrub_start >= 0 and (kind == shrub_start or kind == shrub_start + 1)
		if (shrub or is_fern(kind)) and _meshes[kind].surface_get_material(0) == mat:
			return true
	return false

func use_variant(mat,shader):
	if _walker_cover(mat) and shader.code.contains("varying vec3 foliage_world;"):
		var separate:=Shader.new()
		separate.code=shader.code.replace("void fragment(){","""uniform vec4 cp16_near=vec4(0.);
void fragment(){
	if(!IN_SHADOW_PASS && cp16_near.w>0.){
		vec3 gap=mat3(VIEW_MATRIX)*(foliage_world-cp16_near.xyz);
		vec3 spine=VIEW_MATRIX[1].xyz*1.6;
		gap-=spine*clamp(dot(gap.xy,spine.xy)/max(.01,dot(spine.xy,spine.xy)),.06,.94);
		if(gap.z>.04 && length(gap.xy)<.44 && foliage_world.y>cp16_near.y+.16)discard;
	}""")
		shader=separate
		if mat not in _shrubs:_shrubs.append(mat)
	var kept={}
	for u in mat.shader.get_shader_uniform_list():
		var value=mat.get_shader_parameter(u.name)
		if value!=null:kept[u.name]=value
	mat.shader=shader
	for key in kept:mat.set_shader_parameter(key,kept[key])

var shade_strength=0.
# The same print strength drives ground and rooted grass. A missing
# local print (or a viewer without a profile) keeps authored blade colour.
func set_root_pigment(intensity:float):
	for blade in shade_receivers:
		var linked=cover_profile and blade.get_shader_parameter("meadow_pigment")
		blade.set_shader_parameter("meadow_tint",intensity*cover_profile.root_pigment if linked else 0.)

func link_pasture(ground):
	link_sills(ground)
	var print_page=ground.get_shader_parameter("ground_motifs")
	var mass=ground.get_shader_parameter("thicket")
	var domain=ground.get_shader_parameter("domain")
	var strength=ground.get_shader_parameter("catchment")
	shade_strength=ground.get_shader_parameter("sky_block")
	var linked=0
	for mat in _plants:
		if mat.get_shader_parameter("creek_wash")==null:continue
		mat.set_shader_parameter("sole_green",ground.get_shader_parameter("lawn"))
		mat.set_shader_parameter("sole_hay",ground.get_shader_parameter("seed_head"))
		mat.set_shader_parameter("sole_shade",ground.get_shader_parameter("shade"))
		mat.set_shader_parameter("pasture",mass)
		if mat in shade_receivers:
			mat.set_shader_parameter("meadow_pigment",print_page)
			mat.set_shader_parameter("broad_shoots",ground.get_shader_parameter("broad_shoots")==true)
		mat.set_shader_parameter("county",domain)
		mat.set_shader_parameter("catchment",strength)
		linked+=1
	set_root_pigment(float(ground.get_shader_parameter("painted_ground")) if print_page else 0.)
	print("Pasture linked ",linked," strength ",strength)

var boots_review:=false
var _last_step:=Vector4.INF

func sync_camera(pos,follow,lead):
	if boots_review:
		var motion:=Vector4(pos.x,pos.y,pos.z,1.) if follow else Vector4.ZERO
		if not motion.is_equal_approx(_last_step):
			for blade in shade_receivers:blade.set_shader_parameter("creek_stride",motion)
			_last_step=motion
	for shrub in _shrubs:
		shrub.set_shader_parameter("cp16_near",Vector4(pos.x,pos.y,pos.z,1. if follow and shrub_review else 0.))
	for source in [forest if pine_ok else null,oaks if oak_ok else null]:
		if not source:continue
		source.canopy.set_shader_parameter("sight_lead",lead)
		source.canopy.set_shader_parameter("walker",pos)
		source.canopy.set_shader_parameter("follow",follow)

func night_at(energy,inside=0.):
	for plant in sill_plants:plant.set_shader_parameter("sill_power",inside)
	for layer in [forest if pine_ok else null,oaks if oak_ok else null]:
		if layer:layer.canopy.set_shader_parameter("night_return",energy)
	for plant in _plants:
		if plant.get_shader_parameter("creek_wash")!=null:plant.set_shader_parameter("night_return",energy)

# Adapt the standalone WorldMap flower lighting to the Creek clock and
# directional light. Material targets remain owned by the private viewer.
enum Petals { PLAIN, SHADE, DAY, SOFT }
var petals=Petals.SOFT
var petal_phase:=0.
var petal_axis:=Vector3.ZERO

func sync_petals(light,sunlight,sky_center:=Vector3.ZERO):
	var h:float=light.minutes/60.
	petal_phase=smoothstep(8.,11.,h)*(1.-smoothstep(14.,17.5,h))
	if petals==Petals.PLAIN or sunlight<=0. or not light.sun.is_visible_in_tree() or light.sun.light_energy<=0.:
		petal_phase=0.
	petal_axis=light.sun.global_basis.z.normalized()
	var tint:=Vector4.ZERO
	if petal_phase>0. and cover_profile and sky_center!=Vector3.ZERO and sky_center.is_finite():
		var weight=cover_profile.flower_sky_return*Forest.flower_petal_sky_tint.x
		if weight>0.:tint=Vector4(sky_center.x,sky_center.y,sky_center.z,weight)
	_lighting.sync_flowers(self,Forest,tint)

func flower_sun_response(profile):
	if petal_phase<=0.:return Vector4.ZERO
	var soft=profile.flower_sun_softness*petal_phase
	if petals==Petals.SHADE:soft=0.
	elif petals==Petals.SOFT:soft*=.52
	return Vector4(petal_axis.x,petal_axis.y,petal_axis.z,soft)

func flower_shadow_return_strength(profile):
	return profile.flower_shadow_return*petal_phase

func flower_open_return_strength(profile):
	return profile.flower_open_return

func flower_overcast_weight():
	# Local cloud shadows are already projected separately.
	return 0.

var margin_response="dark_margin" not in OS.get_cmdline_user_args()

func light_at(light,sunlight,finished:=false,leaf_gain:=Vector3.ONE):
	var hour=light.minutes/60.
	var day=smoothstep(5.25,7.6,hour)*(1.-smoothstep(16.85,20.4,hour))
	if pine_ok:
		forest.canopy.set_shader_parameter("crown_depth",conifer_depth*day)
		var tint=Forest.canopy_tint(hour,.32*day)
		forest.canopy.set_shader_parameter("sky_gain",leaf_gain*Vector3.ONE.lerp(tint,.74))
	if oak_ok:
		oaks.canopy.set_shader_parameter("crown_depth",hardwood_depth*day)
		oaks.canopy.set_shader_parameter("sky_gain",leaf_gain*Forest.canopy_tint(hour,.32*day))
	if blades:
		var margin=1.-smoothstep(4.9,6.5,hour)+smoothstep(17.5,19.65,hour) if finished and margin_response else 0.
		var tip=Forest.grass_blade_gain(hour,.46*day)
		for plant in _plants:
			if plant.get_shader_parameter("tinted_grass")==true:
				plant.set_shader_parameter("grass_blade_gain",tip*Vector3(1.+.45*day,1.+.48*day,.91+.12*day))
				plant.set_shader_parameter("sky_block",shade_strength*sunlight)
				plant.set_shader_parameter("margin_fill",margin)
				plant.set_shader_parameter("sole_grade",day if printed_roots else 0.)
				plant.set_shader_parameter("study_grass_root_palette",Vector2(0.,.34*day))

# Keep the survey and collisions untouched. The two canopy shapes formerly
# tracked contour bands exactly, producing rows of identical profiles.
func mix_stand(original):
	var total=original.get(0,[]).size()+original.get(1,[]).size()
	if not mixed or total<6:return original
	var groups=original.duplicate()
	groups.erase(0)
	groups.erase(1)
	for kind in 2:
		for t:Transform3D in original.get(kind,[]):
			var bits=hash(Vector2i(floori(t.origin.x),floori(t.origin.z)))
			var bucket=kind^(1 if (bits&15)<6 else 0)
			if not groups.has(bucket):groups[bucket]=[]
			groups[bucket].append(t)
	return groups

# Use the same number of stable transform buckets as the distant trees.
func track(batch,points,key,id):
	var species=posmod(hash(key)+id*3,5) if id<2 else 5+posmod(hash(key),4)
	batches_by_tree[batch]=[batch.multimesh,points,Vector2(key)+Vector2(25,25),species]
	batch.tree_exiting.connect(forget_stand.bind(batch),CONNECT_ONE_SHOT)

func forget_stand(batch):
	stands_in_flight.erase(batch)
	batches_by_tree.erase(batch)

func finish_stand(batch):
	var old=stands_in_flight[batch][0]
	batch.set_instance_shader_parameter("stand_mix",1.)
	old.free()
	stands_in_flight.erase(batch)

func change_stand(batch,mesh,material,force):
	if stands_in_flight.has(batch):finish_stand(batch)
	if gradual and not force:
		var old=MultiMeshInstance3D.new()
		old.multimesh=batch.multimesh
		old.material_override=batch.material_override
		old.extra_cull_margin=batch.extra_cull_margin
		old.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.add_child(old)
		if old.material_override:
			old.set_instance_shader_parameter("core_ratio",batch.get_instance_shader_parameter("core_ratio"))
		old.set_instance_shader_parameter("stand_mix",-1.)
		batch.set_instance_shader_parameter("stand_mix",0.)
		stands_in_flight[batch]=[old,0.]
	batch.multimesh=mesh
	batch.material_override=material

func advance_stands(dt:float):
	if stands_in_flight.is_empty():return
	for batch in stands_in_flight.keys():
		var change=stands_in_flight[batch]
		change[1]+=dt
		var weight=smoothstep(0.,.31,change[1])
		if weight>=.997:
			finish_stand(batch)
		else:
			batch.set_instance_shader_parameter("stand_mix",weight)
			change[0].set_instance_shader_parameter("stand_mix",weight-1.)

func _process(dt:float):
	super._process(dt)
	advance_stands(dt)

static func tree_pose(point:Transform3D,span:float,size:float,shift:Transform3D)->Transform3D:
	var basis=point.basis.scaled(Vector3(span,size,span))
	return Transform3D(basis,point.origin)*shift

func trees(eye,force,altitude:=0.):
	if not (pine_ok or oak_ok):return
	var height=maxf(0.,altitude-48.) if height_lod else 0.
	if not force and last_eye.distance_squared_to(eye)<36. and absf(height-last_height)<4.:return
	last_eye=eye
	last_height=height
	if force:
		for batch in stands_in_flight.keys():finish_stand(batch)
	for batch in batches_by_tree:
		var entry=batches_by_tree[batch]
		# The private crowns are local detail, not a second tree layer.
		# Retire before the 213 m distant silhouette can replace the mesh.
		var distance=eye.distance_squared_to(entry[2])+height*height*.36
		# On high-angle cameras a pair of broad flat fans shows a
		# cross. Keep the authored closed crown for those varieties.
		if full_silhouette>0 and entry[3]>=full_silhouette:
			if batch.material_override:change_stand(batch,entry[0],null,force)
			continue
		if batch.material_override:
			# Keep hysteresis while moving. Forced bookmarks and teleports must
			# reproduce a cold arrival, independent of the previous camera.
			if distance>(67.*67. if force else 79.*79.):
				change_stand(batch,entry[0],null,force)
			continue
		if distance>67.*67.:continue
		var oak=entry[3]>=5
		var source=oaks if oak else forest
		var idx=entry[3]-5 if oak else entry[3]
		if full_silhouette==9 and entry[3]>=7:idx-=2
		var mesh=source.meshes[idx]
		var shift=source.offsets[idx]
		var bounds=shift*mesh.get_aabb()
		var size=(11.11 if oak else 12.1)/bounds.size.y
		var span=6.84/maxf(bounds.size.x,bounds.size.z) if oak else size
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=mesh
		mm.instance_count=entry[1].size()
		for i in mm.instance_count:
			var point=entry[1][i]
			var root=point.origin
			mm.set_instance_transform(i,tree_pose(point,span,size,shift))
			# For broadleaf, store height at the real lot scale. Transform X/Z
			# only to the existing crown envelope, leaving porch clearance.
			mm.set_instance_custom_data(i,Color(root.x,root.y,root.z,point.basis.y.length()*size*bounds.size.y))
		change_stand(batch,mm,source.canopy,force)
		var ratio=span/11.11 if oak else (forest.widths[idx]/bounds.size.y if mixed else 0.)
		batch.set_instance_shader_parameter("core_ratio",ratio)

# Preserve the CP12 root sites and RNG stream. Flowers form colonies across
# cell edges. Native fans use their asymmetric ground pivots.
# Use the lower fans on walkable shoulders. Taller drifts only occur
# beside wet sand, creeks and reeds and never grow on forest paths.
func bank_profile(ground:PackedByteArray,idx:int,stride:int,k:int)->int:
	if fringe!=3:return fringe
	if k==1:return 0
	if idx<stride*3 or idx>=ground.size()/3-stride*3:return 1
	if idx%stride<3 or idx%stride>=stride-3:return 1
	for offset:int in [-3,3,-stride*3,stride*3]:
		var cover:int=ground[(idx+offset)*3]
		if cover>=3 and cover<=5:return 2
	return 1

# Eastern Meadows. On the low shoulder of the hay road there is a broad
# margin of daisies. Further up the slope, pockets of blue and pink
# follow the seep. The western pastures keep the original flower recipe.
func wild_margin(groups:Dictionary,p:Vector3,yaw:float,phase:float,wave:float,bits:int,rim:bool,scale:float):
	var x:=p.x-600.
	var z:=p.z-474.-.534*x
	var t:=drift.get_noise_2d(p.x,p.z)
	var end:=1.-smoothstep(66.,95.,absf(x+4.))
	var lane:=absf(z+9.+sin(x*.087)*4.+t*4.)
	var spring:=absf(z+56.-9.*sin(.107*x+1.74)+wave*5.)
	var white:=lane<spring*.59
	var off:=lane if white else spring
	var a:=(1.-smoothstep(1.,9. if white else 18.,off))*end
	var reach:=a
	if bloom_style==Bloom.POCKETS:
		var pocket:=sin(.167*x+.064*z+1.8*t)+1.82*wave
		reach*=smoothstep(-.6,1.,pocket)
	elif bloom_style==Bloom.SWATHS:
		# Narrow breaks in the two hay swaths. Deliberately different spacing,
		# widths and grouping on the gravel verge and on the hollow above it.
		var tongue:=sin(.132*x+1.19+t*1.17) if white else sin(x*.206-.85+wave*1.53)
		var patch:=smoothstep(-.75,1.,tongue*.75+wave*1.59)
		var core:=1.-smoothstep(1.,7.,absf(z+60.+3.*t-.21*x))
		var blue:=core*(1.-smoothstep(4.,13.,absf(x-13.)))
		reach=maxf(blue,a*(.093+.907*patch))*end
	var amount:=lerpf(smoothstep(.13,.38,wave)*189.,171.5 if bloom_style==Bloom.SWATHS else 197.12,reach)
	if float(bits&255)>=amount:return
	var tone:=t+float((bits>>9)&31)*.007-.11
	var id:=1 if tone<-.12 else 2 if tone>.25 else 3 if tone>.08 else 0
	if reach>.13:
		if white:id=3 if tone<-.23 else 2
		else:id=0 if tone>.09 else 1
	var bloom:=FIRST_FLOWER+id
	var b:AABB=_bounds[bloom]
	var wide:=maxf(b.size.x,b.size.z)/b.size.y
	var h:=(.72 if id<2 else .59)*lerpf(scale,1.11+.16*float((bits>>5)&7)/7.,reach)
	if not groups.has(bloom):groups[bloom]=PackedFloat32Array()
	if cover_profile and cover_profile.block_planting:
		h=.72 if id<2 else .59
	elif bloom_style==Bloom.SWATHS and reach>0.:
		# Break the grid without shifting a root across a step.
		var angle:=yaw+phase
		var p1:=p+Vector3(.22*cos(angle),0.,.22*sin(angle))*minf(1.,4.*reach)
		p1.x=clampf(p1.x,floorf(p.x)+.16,floorf(p.x)+.84)
		p1.z=clampf(p1.z,floorf(p.z)+.16,floorf(p.z)+.84)
		p=p1
	_layout._add_patch(groups[bloom],b,p,yaw,Vector2(h*wide,h),phase,0.)
	if bloom_style==Bloom.POCKETS and reach>.32 and (bits&4096)==0 and not (cover_profile and cover_profile.block_planting):
		# A smaller companion on the same square, towards the open side.
		var dx:=.354 if p.x-floorf(p.x)<.5 else -.354
		var dz:=.276 if p.z-floorf(p.z)<.5 else -.276
		var other:=p+Vector3(dx,0,dz)
		var height:=h*(.79 if rim else .886)
		_layout._add_patch(groups[bloom],b,other,yaw+1.13,Vector2(height*wide,height),phase+.42,0.)

# Clumps cut across successive banks in world space. Keep flower placement
# independent of each patch and never consume the cell placement stream.
var hummocks:=false
# For each axis the survey encodes 2 balanced step markers in base 3.
# Collapse each pair into up/down bits, ignoring the height phase.
const STEP_SIDES=[0,1,2,1,1,3,2,3,2]
static func on_shelf(code:int)->bool:
	return code>=243 or (STEP_SIDES[code%9]|STEP_SIDES[code/9%9])==3

func bank_offset(x:float,z:float,seed:int)->Vector2:
	# Allow a tuft to reach over its lip while the foot still fits
	# within the original square. Choose the side independently per fan.
	var u:=float((seed>>11)&255)/255.-.5
	var v:=float((seed>>20)&255)/255.-.5
	return Vector2(clampf(u*.45+.61*(x-floorf(x)-.5),-.31,.31),clampf(v*.45+.61*(z-floorf(z)-.5),-.31,.31))

func stand_height(x:float,z:float,bits:int)->float:
	var tuft:=drift.get_noise_2d(x+.21*z+119.,z-.18*x-30.)
	var seed:=float((bits>>7)&255)/255.
	var toe:=smoothstep(-.36,.24,tuft+.47*(seed-.48))
	return .61+toe*(.58+.34*seed)

static func grass_family(support:int)->float:
	if (support>=0 and support<=2) or support==13:return 1.
	if support==16:return 2.
	if support==18:return 3.
	if support==19:return 4.
	return 0.

# A fixed-size transform row shared by the two serial planting paths.
# append_array copies its values, so no mutable scratch escapes to a cell.
var reuse_row="fresh_rows" not in OS.get_cmdline_user_args()
var fan_row=PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.])

func tuft(groups:Dictionary,k:int,p:Vector3,s:float,yaw:float,rim:bool,profile:int,kept:=1.,grade:=0,cohort:=0,support:=-1):
	var bits:=hash(Vector2i(floori(p.x),floori(p.z)))
	var kind:=3+posmod(bits,6)
	var scale:=clampf(s,.75,1.14)
	if k==1:
		if fern_index>=0 and bits%13==0:kind=fern_index
		elif (bits&15)<5:kind=(bits>>8)&1
		scale*=.81
	elif k==4:scale*=.81
	elif k==14:scale*=.97
	var aligned:=cover_profile!=null and cover_profile.block_planting
	if aligned:scale=1.
	if support==1 and kind==fern_index and short_fern>=0 and (bits&96)!=0:
		var large:=broad_fern>=0 and not rim and (bits&16)!=0 and belt.get_noise_2d(p.x,p.z)>.04
		var site:=Vector3(floorf(p.x)+.5,p.y,floorf(p.z)+.5)
		plant_fern(groups,broad_fern if large else short_fern,site,yaw,(2.22 if large else 1.27)*scale)
		return
	if cohort!=0:
		# Keep a short and a medium fan with one woodland accent.
		if kind!=fern_index:kind=3+absi(cohort)%3+3*((bits>>5)&1)
	var extent:Vector3=_bounds[kind].size
	var width:=maxf(extent.x,extent.z)*.96
	var h:float=extent.y*scale
	var phase:=float((bits>>12)&255)*.02454
	var spread:=1.038 if drifts else .97
	var socket:=0.
	if aligned and support>=0:
		p.x=floorf(p.x)+.5
		p.z=floorf(p.z)+.5
	elif rim and profile>0 and kind>=3 and kind<=8:
		var offset:=Vector2(p.x-floorf(p.x)-.5,p.z-floorf(p.z)-.5)*(.69 if profile==2 else .54)
		p.x=floorf(p.x)+.5+offset.x
		p.z=floorf(p.z)+.5+offset.y
		spread=(1.01 if profile==2 else .87)+.005*float((bits>>18)&31)
		socket=(.45-maxf(absf(offset.x),absf(offset.y)))/spread
	elif rim:
		# Only slopes encoded with a neighbouring terrace need a narrower
		# footprint. Keep the card roots inside this block even at 45 degrees.
		p.x=floorf(p.x)+.5+(p.x-floorf(p.x)-.5)*.22
		p.z=floorf(p.z)+.5+(p.z-floorf(p.z)-.5)*.22
		spread=.73
		width*=.74
	var root:=p-Vector3.UP*(.034 if rim else .012)
	var pair:=kind==1 and twin_v>0.
	if pair:kind=0
	if not groups.has(kind):groups[kind]=PackedFloat32Array()
	var meadow:=kept>.63 and (k==4 or k==0 or k==2 or k==14)
	var wave:=belt.get_noise_2d(p.x,p.z) if meadow else 0.
	if kind>=3 and kind<=8:
		# Fan pivots are already at soil height. Upload the rigid transform
		# directly in MultiMesh row order, without two basis multiplies per tuft.
		var leaf_height:=1.
		if aligned:
			# A few percent of natural variation per species. Mowing
			# changes coverage instead of multiplying scale factors.
			spread=1.
			leaf_height=.98+.04*float((bits>>7)&255)/255.
			if rim:
				socket=.45
				if hummocks and profile>0 and kept>=.99 and on_shelf(grade):
					leaf_height=clampf(stand_height(p.x,p.z,bits),.96,1.04)
		else:
			if drifts:
				var strength:=(.915 if profile==2 else .87 if profile==1 else .76) if rim else 1.
				scale=(scale*.74+.303)*strength
			scale*=kept
			spread*=.4+.6*kept
			leaf_height=scale
			if hummocks and rim and profile>0 and kept>=.99 and on_shelf(grade):
				var fullness:=stand_height(p.x,p.z,bits)
				leaf_height*=fullness
				var move:=bank_offset(p.x,p.z,bits)
				root.x=floorf(p.x)+.5+move.x
				root.z=floorf(p.z)+.5+move.y
				spread*=.94+.23*fullness
				socket=(.45-maxf(absf(move.x),absf(move.y)))/spread
			if carpet_grade and kept>=.99:
				var x=floorf(p.x)+.5
				var z=floorf(p.z)+.5
				var anchor=.34 if carpet_grade==1 else .57
				root.x=x+(p.x-x)*anchor
				root.z=z+(p.z-z)*anchor
				spread=1. if carpet_grade==1 else 1.21 if carpet_grade==2 else 1.16
				leaf_height=1. if carpet_grade==1 else .56+.61*leaf_height if carpet_grade==2 else .37+.79*leaf_height
				if rim:socket=(.45-maxf(absf(root.x-x),absf(root.z-z)))/spread
		var c:=cos(yaw)*spread
		var d:=sin(yaw)*spread
		# Use the flower belt and a second scale of noise. A positive belt
		# opens space around flowers. Short, already trimmed verges stay put.
		var cover:=1.
		if meadow and kept>=.99 and drifts and cover_profile:
			cover=cover_profile.fan_cover(drift.get_noise_2d(root.x,root.z),wave,bits)
		if aligned:cover=minf(cover,kept)
		# Blue integer bits are the support family. The fractional half
		# remains reserved for the second atlas row. Never infer from k,
		# which is a randomized plant role by this point.
		var family:=grass_family(support)
		if reuse_row:
			fan_row[0]=c
			fan_row[2]=d
			fan_row[3]=root.x
			fan_row[5]=leaf_height
			fan_row[7]=root.y
			fan_row[8]=-d
			fan_row[10]=c
			fan_row[11]=root.z
			fan_row[12]=phase
			fan_row[13]=socket
			fan_row[14]=family
			fan_row[15]=cover
			groups[kind].append_array(fan_row)
		else:
			groups[kind].append_array(PackedFloat32Array([c,0.,d,root.x,0.,leaf_height,0.,root.y,-d,0.,c,root.z,phase,socket,family,cover]))
	else:
		if aligned:
			width=maxf(extent.x,extent.z)*.96
			h=extent.y*.97
		_layout._add_patch(groups[kind],_bounds[kind],root,yaw,Vector2(width,h),phase,0.)
		if kind<3:groups[kind][-2]=grass_family(support)+(twin_v if pair else 0.)
	if meadow:
		if bloom_style!=Bloom.SPARSE and p.x>501. and p.x<691. and p.z>310. and p.z<546. and kept>=.99:
			wild_margin(groups,p,yaw,phase,wave,bits,rim,scale)
			return
		if wave>.13 and (bits&255)<smoothstep(.13,.38,wave)*189.:
			var tone:=drift.get_noise_2d(p.x,p.z)+float((bits>>9)&31)*.007-.11
			var bloom:=FIRST_FLOWER+(1 if tone<-.12 else 2 if tone>.25 else 3 if tone>.08 else 0)
			if cohort>0:bloom=FIRST_FLOWER+((bloom-FIRST_FLOWER)&1)+2*(cohort&1)
			if orange_tulip>=0 and bloom==FIRST_FLOWER and support in [0,2,16,18,19] and tone>.025:
				bloom=orange_tulip
			var b:AABB=_bounds[bloom]
			h=(.72 if bloom<FIRST_FLOWER+2 or bloom==orange_tulip else .59)*(1. if aligned else scale)
			if not groups.has(bloom):groups[bloom]=PackedFloat32Array()
			_layout._add_patch(groups[bloom],b,p,yaw,Vector2(h*maxf(b.size.x,b.size.z)/b.size.y,h),phase,0.)

# Fill sheltered gaps with short fans. Hash only, never consume the shared
# placement stream that controls other plants, trees and harvested fields.
func understory(groups:Dictionary,x:int,z:int,y:float,rim:bool,grade:=0):
	var seed:=hash(Vector2i(x,z))&0x7fffffff
	var kind:=3+((seed>>10)%6)
	var turn:=.01227*(seed&255)
	var socket:=0.
	var width:=.75 if rim else 1.09
	var c:=cos(turn)*width
	var d:=sin(turn)*width
	var h:=.66+.24*((seed>>21)&63)/63.
	var rx:=x+.5 if rim else x+.23+.017*((seed>>15)&31)
	var rz:=z+.5 if rim else z+.23+.017*((seed>>23)&31)
	var aligned:=cover_profile!=null and cover_profile.block_planting
	if aligned:
		rx=x+.5
		rz=z+.5
		c=cos(turn)
		d=sin(turn)
		h=.96
		if rim:socket=.45
	elif rim and fringe>0:
		var fraction:=.015 if fringe==2 else .01
		var dx:=fraction*float(((seed>>15)&31)-16)
		var dz:=fraction*float(((seed>>23)&31)-16)
		rx+=dx
		rz+=dz
		width=1.09 if fringe==2 else .94
		if hummocks and on_shelf(grade):
			var fullness:=stand_height(rx,rz,seed)
			h*=fullness
			var move:=bank_offset(rx,rz,seed)
			dx=move.x
			dz=move.y
			rx=x+.5+dx
			rz=z+.5+dz
			width*=.92+.23*fullness
		c=cos(turn)*width
		d=sin(turn)*width
		socket=(.45-maxf(absf(dx),absf(dz)))/width
	if carpet_grade and not aligned:
		var amount=.32 if carpet_grade==1 else .60
		rx=x+.5+amount*(rx-x-.5)
		rz=z+.5+amount*(rz-z-.5)
		width=1. if carpet_grade==1 else 1.22 if carpet_grade==2 else 1.12
		h=1. if carpet_grade==1 else .52+.67*h if carpet_grade==2 else .34+.78*h
		c=cos(turn)*width
		d=sin(turn)*width
		if rim:socket=(.45-maxf(absf(rx-x-.5),absf(rz-z-.5)))/width
	if not groups.has(kind):groups[kind]=PackedFloat32Array()
	# Short infill used to close the same gaps the tall fans opened.
	# Sample the shared fields at the root, independent of streaming order.
	var cover:=1.
	if drifts and cover_profile and cover_profile.understory_response>0.:
		var local_cover:=cover_profile.fan_cover(drift.get_noise_2d(rx,rz),belt.get_noise_2d(rx,rz),seed)
		cover=lerpf(1.,local_cover,cover_profile.understory_response)
	if reuse_row:
		fan_row[0]=c
		fan_row[2]=d
		fan_row[3]=rx
		fan_row[5]=h
		fan_row[7]=y-.03
		fan_row[8]=-d
		fan_row[10]=c
		fan_row[11]=rz
		fan_row[12]=turn
		fan_row[13]=socket
		fan_row[14]=1.
		fan_row[15]=cover
		groups[kind].append_array(fan_row)
	else:
		groups[kind].append_array(PackedFloat32Array([c,0.,d,rx,0.,h,0.,y-.03,-d,0.,c,rz,turn,socket,1.,cover]))

# A leaf block is a unit in both verified Plains shrubs. Reserve the
# entire 3x3 footprint, including across streaming boundaries.
func shrub_site(terrain,x:int,z:int)->bool:
	var i:int=terrain.index(x,z)
	var stride:int=terrain.span.x
	if i%stride==0 or i%stride==stride-1 or i<stride or i>=terrain.top.size()-stride:return false
	var bed:float=terrain.top[i]
	for dz in range(-1,2):
		var row:int=i+stride*dz
		for j in range(row-1,row+2):
			var soil:int=terrain.land[3*j]
			if (soil>2 and soil!=16 and soil!=18 and soil!=19) or terrain.top[j]!=bed:return false
			if soil<=2 and terrain.land[3*j+2]>=240:return false
	return true

func plant_fern(groups:Dictionary,kind:int,p:Vector3,yaw:float,width:float):
	if kind<0:return
	var box:AABB=_bounds[kind]
	var size:=Vector2(width,width*box.size.y/maxf(box.size.x,box.size.z))
	if not groups.has(kind):groups[kind]=PackedFloat32Array()
	_layout._add_patch(groups[kind],box,p-Vector3.UP*.018,yaw,size,yaw,0.)

func shrub(groups:Dictionary,p:Vector3,s:float,yaw:float,rim:bool,terrain=null):
	var seed=hash(Vector2i(floori(p.x),floori(p.z)))
	var kind=shrub_start+(seed&1)
	var box: AABB=_bounds[kind]
	if terrain and cover_profile and cover_profile.shrub_block>0.:
		var x:=floori(p.x)
		var z:=floori(p.z)
		p.x=x+.5
		p.z=z+.5
		# Keep breaks in the hedgerows on narrow terraces. Never shrink
		# an entire three-block crown to fit one square.
		if not shrub_site(terrain,x,z):
			var small:=short_fern if short_fern>=0 and (seed&4)!=0 else fern_index
			plant_fern(groups,small,p,yaw,1.13 if small==short_fern else .61)
			return
		var size:=Vector2(maxf(box.size.x,box.size.z),box.size.y)*cover_profile.shrub_block
		if not groups.has(kind):groups[kind]=PackedFloat32Array()
		_layout._add_patch(groups[kind],box,p-Vector3.UP*.025,roundf(yaw*2./PI)*PI*.5,size,yaw,0.)
		return
	var width=.82 if rim else minf(1.48,.92+s*.44)
	var height=clampf(width*box.size.y/maxf(box.size.x,box.size.z),.51,.98)
	if rim:
		p.x=floor(p.x)+.5
		p.z=floor(p.z)+.5
	p.y-=.04
	if not groups.has(kind):groups[kind]=PackedFloat32Array()
	_layout._add_patch(groups[kind],box,p,roundf(yaw*2./PI)*PI*.5,Vector2(width,height),yaw,0.)

# The low fronds fit between raised edges. Full pasture fans would cross
# a narrow bed and take the lawn pigment from underneath the planter.
func bed_plant(groups:Dictionary,pos:Vector3,role:int,yaw:float):
	if role==-1:
		if short_fern>=0 or fern_index>=0:
			plant_fern(groups,short_fern if short_fern>=0 else fern_index,pos,yaw,.82 if short_fern>=0 else .43)
		else:
			garden(groups,[[pos,role,.82,yaw]])
		return
	var kind:=FIRST_FLOWER+role
	var box:AABB=_bounds[kind]
	var h:=.72 if role in [0,1] else .59
	var size:=Vector2(h*maxf(box.size.x,box.size.z)/box.size.y,h)
	if not groups.has(kind):groups[kind]=PackedFloat32Array()
	_layout._add_patch(groups[kind],box,pos-Vector3.UP*.018,yaw,size,yaw,0.)

# Single-species borders use the same resident batches as nearby
# pastures. No bloom lottery in a hand-planted garden.
func garden(groups,points):
	for point in points:
		var pos=point[0]
		var role=point[1]
		var size=point[2]
		var yaw=point[3]
		if role==-2 and bushes and cover_profile and cover_profile.shrub_block>0.:
			# Authored porch beds have less than a block of clearance.
			plant_fern(groups,short_fern if short_fern>=0 else fern_index,pos,yaw,size)
			continue
		var kind=FIRST_FLOWER+role if role>=0 else shrub_start if role==-2 and bushes else 5
		var box=_bounds[kind]
		if kind==5 and cover_profile and cover_profile.block_planting:
			# Plant a full fan in the same survey square. Its root pivot
			# is local zero, unlike the centre-pivot flower assemblies.
			if not groups.has(kind):groups[kind]=PackedFloat32Array()
			var c:=cos(yaw)
			var d:=sin(yaw)
			groups[kind].append_array(PackedFloat32Array([c,0.,d,pos.x,0.,.96,0.,pos.y-.018,-d,0.,c,pos.z,yaw,.45,0.,1.]))
			continue
		var measure=Vector2(size,size*box.size.y/maxf(box.size.x,box.size.z))
		if point.size()>4:measure.y=point[4]
		if role>=0:measure=Vector2(size*maxf(box.size.x,box.size.z)/box.size.y,size)
		if not groups.has(kind):groups[kind]=PackedFloat32Array()
		_layout._add_patch(groups[kind],box,pos-Vector3.UP*.018,yaw,measure,yaw,0.)

# The active near ring is < 328 m wide. Reuse 7x7 texture slices instead
# of tracking every blade in the county. Each pixel holds one planted
# foot in its metre (4 bits per axis) and its survey tile's ownership tag.
var tuft_map:Texture2DArray
var contact_depth=0.
var empty_bed:Image
const FlowerPrint=preload("res://scripts/meadow_flower_print.gd")
var print_flowers:=false
var print_shrubs:=false
func enable_contacts(depth:float):
	print_shrubs=cover_profile!=null and cover_profile.block_planting and cover_profile.shrub_contact>0. and cover_profile.shrub_block>0. and bushes
	print_flowers=cover_profile!=null and cover_profile.flower_contact>0. and _meshes.size()>=FIRST_FLOWER+FlowerPrint.KINDS
	var blank=Image.create_empty(50,50,false,Image.FORMAT_RGBA8 if print_flowers else Image.FORMAT_RG8)
	blank.fill(Color(0,0,0,0))
	var pages:Array[Image]=[]
	pages.resize(49)
	pages.fill(blank)
	if print_flowers:
		for id in FlowerPrint.KINDS:pages.append(FlowerPrint.stamp(_meshes[FIRST_FLOWER+id]))
	empty_bed=blank
	var atlas=Texture2DArray.new()
	if atlas.create_from_images(pages)!=OK:
		push_warning("Grass contact array unavailable")
		return
	tuft_map=atlas
	contact_depth=depth

var planting_review
func clear_imprint(key:Vector2i):
	if planting_review:planting_review.pages.erase(key)
	if _underleaf:_underleaf.pages.erase(key)
	tuft_map.update_layer(empty_bed,posmod(key.x/50,7)+7*posmod(key.y/50,7))

# Block planting already reserves nine empty cells on a single page.
# Their green bytes 50..58 cannot be confused with a normal owner (1..49
# plus two opening bits). Red carries the page ID and the oriented base.
func imprint_shrub(pixels:PackedByteArray,stride:int,key:Vector2i,buf:PackedFloat32Array,kind:int,label:int):
	var pivot:Vector3=_bounds[kind].get_center()
	for i in range(0,buf.size(),16):
		var x:=floori(buf[i+3]+buf[i]*pivot.x+buf[i+2]*pivot.z)-key.x
		var z:=floori(buf[i+11]+buf[i+8]*pivot.x+buf[i+10]*pivot.z)-key.y
		if x<1 or x>48 or z<1 or z>48:continue
		var shape:=0
		if kind!=shrub_start:
			shape=1+(roundi(atan2(buf[i+2],buf[i])*2./PI)&3)
		for row in 3:
			var slot:=stride*(x-1+50*(z-1+row))
			for col in 3:
				pixels[slot]=label+50*shape
				pixels[slot+1]=50+row*3+col
				slot+=stride

# Reuse the two contact bytes on water only, after the final landing
# and density filters. Dry reeds must leave meadow/flower stamps alone.
func imprint_shore(pixels:PackedByteArray,stride:int,key:Vector2i,props:Dictionary,label:int,terrain):
	for kind in [17,18]:
		if not props.has(kind):continue
		for t:Transform3D in props[kind]:
			var p=t.origin
			var x=floori(16.*(p.x-key.x))
			var z=floori(16.*(p.z-key.y))
			if x<0 or z<0 or x>=800 or z>=800 or terrain.kind(p.x,p.z)!=4:continue
			var at=((x>>4)+50*(z>>4))*stride
			pixels[at]=(x&15)|((z&15)<<4)
			pixels[at+1]=label|(64 if kind==17 else 128)

func imprint(key:Vector2i,cards:Dictionary,props:Dictionary={},terrain=null):
	if planting_review:cards=planting_review.register(self,key,cards,props,terrain)
	var pixels:=PackedByteArray()
	var stride:=4 if print_flowers else 2
	pixels.resize(2500*stride)
	var col:=posmod(key.x/50,7)
	var row:=posmod(key.y/50,7)
	var label:=1+posmod(floori(key.x/350.),7)+7*posmod(floori(key.y/350.),7)
	for kind:int in cards:
		if print_shrubs and (kind==shrub_start or kind==shrub_start+1):
			imprint_shrub(pixels,stride,key,cards[kind],kind,label)
			continue
		if print_flowers and flower_stamp(kind)>=0:
			FlowerPrint.write(pixels,key,cards[kind],_bounds[kind],flower_stamp(kind),label if cover_profile.block_planting else 0)
			continue
		if kind>=FIRST_FLOWER and not is_fern(kind):continue
		var buf:PackedFloat32Array=cards[kind]
		var pivot:=Vector3.ZERO
		if kind<3 or is_fern(kind):pivot=_bounds[kind].get_center()
		for i in range(3,buf.size(),16):
			var px:=buf[i]
			var pz:=buf[i+8]
			if kind<3 or is_fern(kind):
				px+=buf[i-3]*pivot.x+buf[i-1]*pivot.z
				pz+=buf[i+5]*pivot.x+buf[i+7]*pivot.z
			var x:=floori(16.*(px-key.x))
			var z:=floori(16.*(pz-key.y))
			if x<0 or z<0 or x>=800 or z>=800:continue
			var at:=((x>>4)+50*(z>>4))*stride
			pixels[at]=(x&15)|((z&15)<<4)
			# Low six bits keep the 49 slot owners. The high two describe
			# the footprint for the matching fan, without another atlas.
			var opening:=roundi(3.*(1.-buf[i+12])) if kind>=3 and kind<=8 else 0
			pixels[at+1]=label|(opening<<6)
	if terrain:
		imprint_shore(pixels,stride,key,props,label,terrain)
		for kind in [17,3]:
			if props.has(kind):stamp_rushes(props[kind],terrain,key,pixels,stride,label)
	if _underleaf and print_shrubs:
		pixels=_underleaf.register(self,key,cards,terrain,pixels,stride,label)
	tuft_map.update_layer(Image.create_from_data(50,50,false,empty_bed.get_format(),pixels),col+7*row)

func stamp_rushes(group:Array,terrain,key:Vector2i,pixels:PackedByteArray,stride:int,label:int):
	for rush:Transform3D in group:
		var soil=terrain.kind(rush.origin.x,rush.origin.z)
		if soil not in [3,5]:continue
		var x:=floori(16.*(rush.origin.x-key.x))
		var z:=floori(16.*(rush.origin.z-key.y))
		if x<0 or z<0 or x>=800 or z>=800:continue
		var at:=((x>>4)+50*(z>>4))*stride
		if pixels[at+1]!=0:continue
		pixels[at]=(x&15)|((z&15)<<4)
		pixels[at+1]=192+label

func attach_cover(cell,buf,extra=null,cuts=null):
	var groups:Dictionary=buf
	if extra:
		groups=buf.duplicate()
		for kind in extra:
			if not groups.has(kind):groups[kind]=extra[kind]
			else:
				var joined:PackedFloat32Array=groups[kind].duplicate()
				joined.append_array(extra[kind])
				groups[kind]=joined
	for kind in groups:
		var node=_batch(_meshes[kind],groups[kind],blade_shadows and kind<FIRST_FLOWER)
		if extra and extra.has(kind):
			cuts.append([node.multimesh,buf[kind].size()/16 if buf.has(kind) else 0])
		node.visibility_range_end=99. if grass_reach else 95.
		node.visibility_range_end_margin=1.5 if grass_reach else 10.
		cell.add_child(node)
