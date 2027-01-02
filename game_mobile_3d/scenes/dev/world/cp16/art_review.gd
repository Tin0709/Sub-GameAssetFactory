extends Node
## Architecture Lab's optional comparison layer. Settings are per World.
## Source preset, weather samples, Jade controller and clock remain owned by
## the host. A/B/C/D compare the same survey across a graphics and art switch.
const Study=preload("res://scripts/landscape_light/light_study.gd")
const Ground=preload("res://scripts/landscape_light/ground_light.gd")
const Stands=preload("ground_studies.gd")
const Crowds=preload("planting.gd")
const Surface=preload("water_response.gd")
var w
var light:=Study.new()
var shelter=preload("sky_cover.gd").new()
var soil:=Ground.new()
var alley=preload("alley.gd").new()
var verge=preload("verge_study.gd").new()
var sidewalk=preload("sidewalk.gd").new()
var walkway=preload("walkway_study.gd").new()
var crops=preload("crop_light.gd").new()
var farm=preload("farm_edge.gd").new()
var oak=preload("oak_beds.gd").new()
var stands:=Stands.new()
var cover:=Crowds.new()
var water:=Surface.new()
var quarry=preload("quarry.gd").new()
var margin=preload("field_margin.gd").new()
var slate=preload("slate_rocks.gd").new()
var bench=preload("bench_flora.gd").new()
var orchard=preload("orchard.gd").new()
var campground=preload("camp_edges.gd").new()
var glasshouse=preload("greenhouse_yard.gd").new()
var apron=preload("bank_apron.gd").new()
var site_edges=preload("site_edges.gd").new()
var bank=preload("pond_bank.gd").new()
var crown=preload("crown_light.gd").new()
var shops=preload("shop_light.gd").new()
var doors=preload("entry_view.gd").new()
var stairs=preload("occlusion.gd").new()
var paving_mode:=3
var lawn:=3
var contours:=2
var bank_light:=8
var bed:=2
var silt:=0
var sward:=11
var grass_stage:=0
var _grass_base:Dictionary={}
var _grass_variants:Dictionary={}

# Decorative stumps on walkable terrain. Use the original atlas and
# batches. Swap only the two stump meshes, including streamed pages.
class RottedWood extends "res://scenes/dev/world/deadfall.gd":
	func low(mossy:bool):
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		piece(0.,.012,0.,.49,.21,.486,BARK,"fff6dd",true)
		piece(-.195,.013,.132,.206,.142,.255,BARK,"d2ad88",true)
		piece(.213,-.002,-.098,.168,.131,.267,BARK,"967e62",true)
		for side in 4:spur(side,.046,.094,.412,.164)
		if mossy:
			piece(-.13,.11,-.135,.276,.067,.196,LICHEN,"c0c988")
			piece(-.216,.11,.038,.154,.044,.154,LICHEN,"9fa66e")
			piece(.15,.096,.142,.22,.048,.23,LICHEN,"aaae7a")
		else:
			piece(.016,.117,-.014,.265,.024,.25,BARK,"836b53",true)
			piece(.204,.098,.004,.081,.126,.298,BARK,"dbbea1",true)
			piece(-.133,.087,-.18,.227,.098,.129,LICHEN)
			piece(-.208,.109,-.072,.095,.128,.11,BARK,"dfc799",true)
			piece(.111,.095,.221,.256,.081,.093,LICHEN,"adb072")
		st.index()
		var arr=st.commit_to_arrays()
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.039:arr[Mesh.ARRAY_INDEX].slice(0,108)})
		mesh.surface_set_material(0,mat)
		return mesh

var _upright:Array=[]
var _fallen:Array=[]
var _low_enabled:=false
func refresh_wood():
	_low_wood(active and landscape and light.vegetation and effects.low_wood)

func _low_wood(on:bool):
	if on==_low_enabled:return
	var flora=w.valley.flora
	if not flora.deadwood or not flora.fallen.has(16):return
	if _upright.is_empty():
		_upright=flora.fallen[16]
		var kit=RottedWood.new()
		kit.mat=flora.deadwood
		_fallen=[kit.low(false),kit.low(true)]
	var before=_upright if on else _fallen
	var after=_fallen if on else _upright
	flora.fallen[16]=after
	# Only scan when the reviewer flips this option, never per frame.
	for node in w.find_children("*","MultiMeshInstance3D",true,false):
		var mm=node.multimesh
		if mm:
			var index=before.find(mm.mesh)
			if index>=0:mm.mesh=after[index]
	_low_enabled=on

# Only compile after the first explicit selection. Keep the actual startup
# shader (including any command-line study) for a lossless return to A.
func _grass_variant(plant:ShaderMaterial,stage:int):
	if not _grass_base.has(plant):
		if stage==0 or not plant.shader.code.contains("#define GAF_MEADOW_SUPPORT"):return
		_grass_base[plant]=plant.shader
	var base:Shader=_grass_base[plant]
	var target:=base
	if stage>0:
		if not _grass_variants.has(base):_grass_variants[base]={}
		var variants:Dictionary=_grass_variants[base]
		if not variants.has(stage):
			var src:=base.code
			var flags:=["GAF_MEADOW_SKY","GAF_MEADOW_WRAP","GAF_TUFT_DAPPLE","GAF_TUFT_FAN","GAF_TUFT_LAYERS"]
			var count:int=[0,2,3,4,5][stage]
			for i in flags.size():
				var line:="\n#define "+str(flags[i])
				src=src.replace(line,"")
				if i<count:src=src.replace("#define GAF_MEADOW_SUPPORT","#define GAF_MEADOW_SUPPORT"+line)
			var shader:=Shader.new()
			shader.code=src
			variants[stage]=shader
		target=variants[stage]
	if plant.shader==target:return
	var kept:Dictionary={}
	for u in plant.shader.get_shader_uniform_list():
		var value=plant.get_shader_parameter(u.name)
		if value!=null:kept[u.name]=value
	plant.shader=target
	for key in kept:plant.set_shader_parameter(key,kept[key])

var pigment:=4
var oak_group:=7
var strand:=9
var outcrop:=9
var border:=2
var sky_return:=3
var active:=false
var quality:=2
var landscape:=false
var track:=3
var blade:=-1
var slope:=2
var stone_view:=3
var tread:=1
var paths=preload("trail_finish.gd").new()
var veil=preload("tree_veil.gd").new()
var effects:={"ao":true,"contact":true,"ground":true,"water":true,"bank_moss":false,"low_wood":false}
var debug:=0
var _built:=false
var _quality_request:=2
var prefer_terraces:=0
const TerrainProof=preload("terrain_proof.gd")
var _hud
var _survey
var entries=preload("entry_light.gd").new()
func setup(world):
	w=world
	name="GraphicsReview"
	process_priority=106
	w.add_child(self)
	if "cp16-ember" in w.args:light.lantern=1
	if "soft_study" in w.args:light.idea=2
	light.balance=9
	light.plane=2
	for i in 5:
		if "cp16-stone-%d"%i in w.args:stone_view=i
		if "cp16-blade-%d"%i in w.args:blade=i
	for i in 3:
		if "cp16-slope-%d"%i in w.args:slope=i
		if "cp16-tread-%d"%i in w.args:tread=i
		if "cp16-depth-%d"%i in w.args:light.plane=i
	for i in 10:
		if "cp16-sky-%d"%i in w.args:light.balance=i
	if "--cp16-mobile" in w.args or "--cp16-ref" in w.args:
		quality=2 if "--cp16-ref" in w.args else 3
		landscape=true
	else:quality=1 if w.daylight.enabled else 0
	if "cp16-land" in w.args:landscape=true
	if "cp16-bare" in w.args:landscape=false
	if quality>=2:_quality_request=quality
	prefer_terraces=TerrainProof.selected(w.valley)
	if w.get_tree().has_meta(TerrainProof.RESTORE):TerrainProof.restore.call_deferred(self)
func _ensure():
	if _built:return
	soil.bind([w.valley.mat,w.valley.park],w.valley.span,w.valley.top)
	stands.build(w)
	oak.build(w)
	farm.build(w)
	alley.bind(w)
	sidewalk.bind(w)
	walkway.bind(w)
	verge.bind(w)
	crops.bind(w)
	cover.footprints=stands.footprints+farm.footprints
	var visitor=w.valley.flora.viewer
	if visitor:visitor.planting_review=cover
	bank.bind(w)
	apron.bind(w)
	site_edges.bind(w)
	glasshouse.variant=4
	for i in [0,1,2,3]:
		if "cp16-glass-%d"%i in w.args:glasshouse.variant=i
	glasshouse.bind(w)
	campground.variant=3
	for i in [0,1,2,3]:
		if "cp16-camp-%d"%i in w.args:campground.variant=i
	campground.bind(w)
	orchard.bind(w)
	paths.bind(w)
	quarry.bind(w)
	margin.bind(w)
	slate.bind(w)
	bench.bind(w)
	water.bind(w)
	stairs.bind(w)
	doors.bind(w)
	shops.bind(w)
	entries.bind(w)
	for i in 4:
		if "cp16-track-%d"%i in w.args:track=i
	crown.bind(w)
	veil.bind(w,crown._materials)
	shelter.bind(w,stands.stems)
	light.shadow_edge=.65 if "cp16-soft-edge" not in w.args else 1.
	for i in [0,74,85,92,97,98,99,106,107,129,130,137,140,149,168,189,205,219]:
		if "cp16-window-%d"%i in w.args:crown.variant=i
	for choice in [3,4,5,6,7,8,9]:
		if "cp16-sand-%d"%choice in w.args:strand=choice
	for i in 3:
		if "cp16-border-%d"%i in w.args:border=i
		if "cp16-lawn-%d"%i in w.args:lawn=i
	if "cp16-lawn-3" in w.args:lawn=3
	for i in 17:
		if "cp16-pigment-%d"%i in w.args:pigment=i
		if "cp16-oaks-%d"%i in w.args:oak_group=i
		if "cp16-sward-%d"%i in w.args:sward=i
	for i in [0,1,2,3,4,5,6,7,8,9,16,17]:
		if "cp16-slate-%d"%i in w.args:outcrop=i
	for i in 5:
		if "cp16-bed-%d"%i in w.args:bed=i
	for i in 3:
		if "cp16-contours-%d"%i in w.args:contours=i
		if "cp16-cut-%d"%i in w.args:bank_light=i
		if "cp16-silt-%d"%i in w.args:silt=i
		if "cp16-sand-%d"%i in w.args:strand=i
		if "cp16-return-%d"%i in w.args:sky_return=i
		if "cp16-pave-%d"%i in w.args:paving_mode=i
	for i in [8,9]:
		if "cp16-cut-%d"%i in w.args:bank_light=i
	if "cp16-return-3" in w.args:sky_return=3
	_built=true

func pick(slot:int):
	prefer_terraces=clampi(slot/2-1,0,8)
	var preset:=slot-2*prefer_terraces
	if preset>=2:_quality_request=preset
	if prefer_terraces!=TerrainProof.selected(w.valley):
		TerrainProof.queue_switch(self,prefer_terraces,preset,preset>=2)
		return
	choose(preset,preset>=2)

func choose(preset:int,scenery:bool):
	if not scenery and TerrainProof.selected(w.valley)!=0:
		TerrainProof.queue_switch(self,0,preset,false)
		return
	quality=clampi(preset,0,3)
	if quality>=2:_quality_request=quality
	landscape=scenery
	w.daylight.enabled=quality>0
	w.set_hour(w.lighting.minutes)
	if w.dock:w.dock.refresh()
	if _hud:_hud.refresh()

# Save only the five controls touched by this comparison. Camera, time,
# terrain source and the other effect switches stay under user control.
var before_trial:Dictionary={}
# A night comparison can sit on top of trial 341. Restore it first,
# since both comparisons own the lamp profile.
var before_night:Dictionary={}
func toggle_night():
	if before_night.is_empty():
		if quality<2 or not light.direct or not light.night_light:return
		before_night={"sky":light.night_fill,"lamp":light.lamp_profile}
		light.night_fill=Study.NIGHT_COOL
		light.lamp_profile=Study.MEADOW_LAMP
	else:
		light.night_fill=before_night.sky
		light.lamp_profile=before_night.lamp
		before_night.clear()
	choose(quality,landscape)

func toggle_trial():
	if not before_night.is_empty():return
	if before_trial.is_empty():
		if not active or not landscape:return
		before_trial={"bed":bed,"slate":outcrop,"tree":crown.variant,
			"moss":effects.bank_moss,"lamp":light.lamp_profile}
		bed=3
		outcrop=16
		crown.variant=189
		effects.bank_moss=true
		light.lamp_profile=Study.MEADOW_LAMP
	else:
		bed=before_trial.bed
		outcrop=before_trial.slate
		crown.variant=before_trial.tree
		effects.bank_moss=before_trial.moss
		light.lamp_profile=before_trial.lamp
		before_trial.clear()
	choose(quality,landscape)

func open_survey():
	if not _survey:
		_survey=preload("quality_map.gd").new()
		_survey.setup(self)
	_hud.hide()
	_survey.toggle()

func toggle_panel():
	if _survey and _survey.visible:
		_survey.hide()
		return
	if not _hud:
		_hud=preload("review_panel.gd").new()
		_hud.setup(self)
	else:_hud.visible=not _hud.visible
	if _hud.visible:
		_hud.refresh()
		_hud.move_to_front()
func matrix(which:int):
	var wanted:=_quality_request if which%2 else 1
	var trial:=prefer_terraces if which>=2 else 0
	if trial!=TerrainProof.selected(w.valley):
		TerrainProof.queue_switch(self,trial,wanted,which>=2)
		return
	choose(wanted,which>=2)

var _grass_source:=Vector4.ZERO
func _grass_light(value:Vector4):
	if value==_grass_source:return
	_grass_source=value
	w.valley.mat.set_shader_parameter(&"cp16_moss_lamp",value)
	if w.valley.flora.viewer:
		for mat in w.valley.flora.viewer.shade_receivers:
			mat.set_shader_parameter(&"cp16_moss_lamp",value)

var _bank_source:=Vector4.ZERO
func _bank_light(value:Vector4):
	if value==_bank_source:return
	_bank_source=value
	w.valley.mat.set_shader_parameter(&"cp16_bank_lamp",value)
	w.valley.park.set_shader_parameter(&"cp16_bank_lamp",value)

func reset_light():
	_bank_light(Vector4.ZERO)
	_grass_light(Vector4.ZERO)
	veil.clear()
	shelter.light(false)
	crown.set_enabled(false)
	crown.window(false)
	light.release()
	if active and w.look:
		w.look.study_light=null
		if w.look.walker:
			for mat in w.look.walker.surfaces:
				mat.set_shader_parameter("cp16_jade_night",0.)
				mat.set_shader_parameter("cp16_jade_return",0.)
	if active and w.valley.flora.viewer:
		for mat in w.valley.flora.viewer.shade_receivers:
			mat.set_shader_parameter("valley_leaf",0.)
	active=false

func refresh():
	if not _built and quality<2 and not landscape:return
	_ensure()
	var on:=landscape and quality>0
	if not on:walkway.set_enabled(false)
	sidewalk.apply(on)
	if on:walkway.set_enabled(true)
	crops.apply(on)
	bank.set_enabled(on)
	apron.set_enabled(on)
	site_edges.set_enabled(on)
	glasshouse.set_enabled(on)
	campground.set_enabled(on)
	orchard.set_enabled(on)
	paths.set_enabled(on)
	quarry.set_bedding(outcrop in [16,17],outcrop==17)
	quarry.set_enabled(on)
	margin.set_enabled(on)
	slate.set_enabled(on)
	bench.set_enabled(on)
	alley.set_enabled(on)
	if cover.enabled!=on:
		stands.set_enabled(on)
		oak.set_enabled(on)
		farm.set_enabled(on)
		cover.set_enabled(on,w.valley)
		soil.pads=(stands.footprints+oak.footprints+farm.footprints) if on else PackedVector4Array()
		soil.invalidate()
	active=quality>=2 and w.daylight.bound
	verge.set_enabled(active and effects.ground and on)
	crown.window(active and light.vegetation)
	refresh_wood()
	if not active or quality!=2 or not light.vegetation:veil.clear()
	w.street.plan.clay.set_shader_parameter(&"cp16_track",track if active and on and effects.ground else 0)
	for mat in [w.valley.mat,w.valley.park,w.street.plan.clay]:
		if mat!=w.street.plan.clay:
			mat.set_shader_parameter(&"cp16_border",border if active and effects.ground else 0)
			mat.set_shader_parameter(&"cp16_lawn",lawn if active and on and effects.ground else 0)
			mat.set_shader_parameter(&"cp16_bank_cast",bed if active and effects.ground else 0)
			mat.set_shader_parameter(&"cp16_bank_moss",active and effects.ground and effects.bank_moss)
			mat.set_shader_parameter(&"cp16_bank_light",bank_light if active and effects.ground else 0)
			mat.set_shader_parameter(&"cp16_silt_edge",silt if active and effects.ground and effects.water else 0)
			mat.set_shader_parameter(&"cp16_contours",contours if active and effects.ground else 0)
			mat.set_shader_parameter(&"cp16_tread",tread if active and on and effects.ground and (w.valley.get("trail_finish") or "cp16-camber" in w.args) else 0)
			mat.set_shader_parameter(&"cp16_slope",slope if active and on and quality==2 and effects.ground else 0)
			mat.set_shader_parameter(&"cp16_turf_ink",pigment if active and effects.ground else 0)
			mat.set_shader_parameter(&"cp16_sward",sward if on else 0)
			mat.set_shader_parameter(&"cp16_veins",(16 if outcrop==17 else outcrop) if on else 0)
			mat.set_shader_parameter(&"cp16_shingle",strand if active and effects.ground else 0)
		mat.set_shader_parameter(&"cp16_paving",paving_mode if active and effects.ground else 0)
	if w.valley.flora.viewer:
		w.valley.flora.viewer.keep_oak_profile(oak_group if on else 0)
		w.valley.flora.viewer.shrub_review=active and light.vegetation
		w.valley.flora.viewer.boots_review=on and sward>=3
		for plant in w.valley.flora.viewer.shade_receivers:
			_grass_variant(plant,grass_stage if active and on and light.vegetation else 0)
			plant.set_shader_parameter(&"cp16_turf_ink",pigment if active and light.vegetation else 0)
			plant.set_shader_parameter(&"cp16_sward",sward if on else 0)
			var profile:=blade if blade>=0 else (3 if quality==2 else 4)
			var response:=profile if active and on and light.vegetation else 0
			plant.set_shader_parameter(&"cp16_blade",response)
			plant.set_shader_parameter(&"cp16_blade_survey",w.valley.mat.get_shader_parameter(&"survey") if response in [2,3] else null)
			plant.set_shader_parameter(&"cp16_blade_tiles",w.valley.mat.get_shader_parameter(&"soil_tiles") if response in [2,3] else null)
	w.valley.flora.mat.set_shader_parameter(&"cp16_stone_view",stone_view if active else 0)
	water.set_landscape(on)
	water.set_enabled(active and effects.water,quality==2)
	stairs.set_enabled(active)
	doors.set_enabled(active)
	light.contact=effects.contact
	w.street.plan.clay.set_shader_parameter("cp16_anchor",active and effects.contact)
	shops.configure(active and light.night_light,active and effects.contact,soil)
	var hour:float=w.lighting.minutes/60.
	stands.small_shadows(hour>=5.8 and hour<19.25)
	if not active:
		crown.set_enabled(false)
		shelter.light(false)
		soil.configure(Vector4.ZERO,0.,0)
		return
	var full:=quality==2
	var gain:=Vector4(.53 if effects.ao else 0.,.56 if effects.contact else 0.,1. if effects.ground else 0.,.82 if light.direct else 0.)
	soil.configure(gain,1. if full else 0.,debug)
	var host=w.look if w.look and w.look.active else null
	light.focus_depth=w.camera.global_basis.z.dot(w.camera.global_position-w.street.target)
	light.perspective=w.camera.projection==Camera3D.PROJECTION_PERSPECTIVE
	light.apply(w.lighting.minutes,w.lighting.sun,host.forest_sky.sky_material if host else null,w.street.trail_light,host!=null)
	w.daylight.rig.shadow_edge_scale=lerpf(1.,light.shadow_edge,light.daylight) if light.shadows else 1.
	crown.set_enabled(active and light.shadows,light.daylight)
	shelter.light(light.shadows and light.vegetation and full,light.daylight,on,w.lighting.sun.global_basis.z)
	if w.valley.flora.viewer:
		for mat in w.valley.flora.viewer.shade_receivers:
			mat.set_shader_parameter("valley_leaf",light.daylight if light.vegetation else 0.)
	if host:
		if host.walker:
			for mat in host.walker.surfaces:
				mat.set_shader_parameter("cp16_jade_night",.68*light.night if light.night_light else 0.)
				var fill:=1.-light.night if light.shadows else 0.
				mat.set_shader_parameter("cp16_jade_return",-fill if sky_return==2 else fill*1.78 if sky_return==3 else fill*sky_return)
		host.last_y=INF
		host.study_light=light
		host._exposure_effect.set_air_bloom(host.row.fx[1] and light.bloom)
		if not light.exposure:host._exposure_effect.set_review_strength(0.)
		if not light.grade:light.remember(w.camera.environment,"adjustment_color_correction",null)
		host.phase.refresh()

func _physics_process(_dt):
	if _built:entries.frame(w)
	if active and w.lens_id==0:
		crown.trail(w.valley,w.street.player.global_position)
		soil.update(w.get_world_3d().direct_space_state,w.street.player.global_position,w.valley.visible_ground)
		shops.update(soil)
func _process(_dt):
	if active:
		shops.follow_span(w.lens_id==0 and w.street.fixed_jade,w.street.player.global_position)
	var source:=Vector4.ZERO
	var grass:bool=light.lamp_profile in [Study.MEADOW_LAMP,Study.PATH_LAMP]
	var banks:bool=bed>=3 and effects.ground
	if active and light.night_light and (grass or banks) and light.night>0. and debug==0:
		var lamp:OmniLight3D=w.street.trail_light
		if lamp.is_visible_in_tree() and lamp.light_energy>0.:
			var pos:=lamp.global_position
			source=Vector4(pos.x,pos.y,pos.z,light.night*smoothstep(0.,.62,lamp.light_energy))
	_bank_light(source if banks else Vector4.ZERO)
	source.w*=.83
	_grass_light(source if grass else Vector4.ZERO)
	bank.frame(w)
	apron.frame(w)
	site_edges.frame(w)
	glasshouse.frame(w)
	campground.frame(w)
	orchard.frame(w)
	quarry.frame(w)
	margin.frame(w)
	slate.frame(w)
	bench.frame(w)
	verge.frame(w)
	if _built:
		water.frame(w)
		veil.frame(w,active and light.vegetation and quality==2,light.daylight,crown._sent)
	if not active:return
	stairs.frame(w)
	doors.frame(w)
	light.focus_depth=w.camera.global_basis.z.dot(w.camera.global_position-w.street.target)
func _exit_tree():
	# reset_light also runs on clock changes. Keep the shader cache for
	# this review session and release it only when leaving the scene.
	for plant in _grass_base:_grass_variant(plant,0)
	_grass_base.clear()
	_grass_variants.clear()
	reset_light()
	if _built:
		water.clear()
		doors.clear()
		stairs.clear()
		entries.clear()
		shops.clear()
		crown.clear()
		shelter.clear()
		soil.release()
		alley.clear()
		verge.clear()
		walkway.clear()
		sidewalk.clear()
		crops.clear()
		bank.clear()
		apron.clear()
		site_edges.clear()
		glasshouse.clear()
		campground.clear()
		orchard.clear()
		paths.clear()
		quarry.clear()
		margin.clear()
		slate.clear()
		bench.clear()
		cover.pages.clear()
