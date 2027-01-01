extends Node
## Bridge for WorldMap's own phase finish. Only scalar samples cross the
## scene boundary. The lamp, feet, depth texture and mist belong to Jade.
const LOCAL_EXPOSURE_STRENGTH=preload("res://scripts/world_map_showcase.gd").LOCAL_EXPOSURE_STRENGTH
const Clock=preload("forest_clock.gd")
const Track=Clock.Track
const SkyRecipe=preload("res://scripts/world_map_ambient_recipe.gd")
const Volume=preload("res://scripts/world_map_atmosphere_volume.gd")
const Phase=preload("res://scripts/world_map_phase_finish.gd")
const Bloom=preload("res://scripts/world_map_bloom_source.gd")
const Palette=preload("res://assets/graphics/meadow_daylight_v5/day_balanced.res")
var _biome_profile=preload("res://assets/graphics/biomes/forest_reference.tres")
var _exposure_effect
var _exposure_compositor:Compositor
var level
var _player_light
var mist
var air_filter:Callable
var phase
var forest_sky
var horizon:MeshInstance3D
var gameplay_atlas=false
var can_depth16=false
const Preset=preload("res://assets/graphics/meadow_daylight_v5/preset.tres")

# Both source labs enter with a 4096 / full-depth atlas. Restore it for
# Studio, flight and the legacy appearance. Preset controls the F5 atlas.
func atlas_for_walk(on:bool):
	if gameplay_atlas==on:return
	gameplay_atlas=on
	RenderingServer.directional_shadow_atlas_set_size(Preset.shadow_atlas_size if on else 4096,on and (Preset.shadow_16bit or can_depth16))

var soles

# Reuse gameplay's pose sampler, sole falloff, late render priority and
# release path. Only the actor, orbit and supporting terrain live elsewhere.
class ValleySoles extends "res://scripts/world_map_player_contact.gd":
	var fill_gain=0.
	var last_support:=Vector3(0.,-INF,0.)
	var support_normal:=Vector3.UP
	func attach(world):
		var jade=world.street.player
		if not jade or not jade.primary_ready or not is_instance_valid(jade.render_presenter):return
		if _owner and _owner.get_ref():return
		for side in 2:
			for item in jade.direction_adapter._sole_points[side]:
				_soles[side].append([item.bone,Transform3D(item.bind)*Vector3(item.point)])
			if _soles[side].is_empty():return
		_level=world
		_camera=world.camera
		_presenter=jade.render_presenter
		_owner=weakref(self)
		process_priority=92
		set_process(true)

	func _floor_height(center:Vector2,bottom:float)->float:
		var ground=_level.valley.visible_ground(center.x,center.y)
		var study=_level.look.study_light
		if study and study.contact and _level.compact:
			# Height of the rendered boards, not the creek bed underneath.
			var t=_level.valley
			if not is_nan(t.deck[t.index(center.x,center.y)]):
				ground=_level.step_surface(center.x,center.y)
		var paving=_level.street.plan.paving_contact
		var surface:float=paving.height(center,bottom,ground) if paving else ground
		# The terrain atlas cannot represent a second walkable surface.
		# Use grounded physics support above it, never a jumping actor's Y.
		var actor=_level.street.player
		if actor.is_on_floor():
			last_support=actor.global_position
			support_normal=actor.get_floor_normal()
		# The collision ramp spans the entire staircase, including the first
		# riser. Project each shoe onto its slope while keeping the support
		# close to the animated sole plane (the rig has no stair IK).
		var delta:=center-Vector2(last_support.x,last_support.z)
		if delta.length_squared()<.81:
			if support_normal.y>.5 and support_normal.y<.995 and last_support.y>surface:
				var rise:float=-delta.dot(Vector2(support_normal.x,support_normal.z))/support_normal.y
				return maxf(surface,last_support.y+clampf(rise,-.08,.08))
			# Keep the takeoff plane briefly so _support can fade each lifted shoe.
			if last_support.y>surface+.75:return last_support.y
		return surface

	func _strength()->float:
		if not _level or not _camera.is_current() or _level.lens_id!=0:return 0.
		var look=_level.look
		if not look.active or not look.row.signals.has("foot_contact"):return 0.
		var gain=STRENGTH*Phase.phase_weight(look.hour)*look.row.signals.foot_contact
		return maxf(gain,fill_gain)

var _forest_expected={}
var unavailable_reason=""
var atmosphere_review="combined"
var coupled_bloom=true
var _balanced_preview=false
var requested=false
var active=false
var wide=false
var grade_review:
	get:return self
var rows=[]
var baseline={}
var slice=[]
var block=-1

func sample(minute:int):
	var slot=int(minute/Clock.STEP)
	if slot!=block:
		slice=Clock.unpack(rows,minute)
		block=slot
	if slice.is_empty():return {}
	return slice[minute%Clock.STEP]

var row={}
var clock_shadow_blur:=1.
var hour=12.
var enabled=true
var original_hdr=false
var receivers={}
var last_window=Vector3.INF
var facing=Vector3.ZERO
var size_seen=Vector2.ZERO
var seen_lots={}
var compiled={}
var cached_sun=[]
var cached_lamp=0.
var cached_shadow=[]
var original_plants={}
const BLADE=["grass_blade_gain","study_grass_shadow_height","study_grass_shadow_tip_taper","study_grass_shadow_footprint","study_grass_shadow_wind","study_grass_sunlight_stability","study_grass_direct_light","study_grass_night_albedo"]
const ROOTS=["rooted_sky","study_ground_sky_scale","study_ground_sky_mix","study_grass_shade_color","turf_ambient_color","study_grass_root_tone","study_grass_ground_tone","study_grass_sky_height","study_grass_root_palette","grass_step_coverage","study_twilight_ground_ambient"]
# Only the active guide lamp should lift the upper blades near the player.
var grass_lamp_fill:=0.
var last_grass_lamp:=Vector4.ZERO

func refresh_grass_lamp():
	if not level.valley:return
	var viewer=level.valley.flora.viewer
	if not viewer or viewer.shade_receivers.is_empty():return
	var state:=Vector4.ZERO
	if active and not wide and grass_lamp_fill>0. and _player_light.enabled and _player_light.visible and _player_light.light_energy>0.:
		var p:Vector3=_player_light.global_position
		state=Vector4(p.x,p.y,p.z,grass_lamp_fill)
	if state==last_grass_lamp:return
	last_grass_lamp=state
	for blade in viewer.shade_receivers:
		blade.set_shader_parameter("meadow_lamp",state)

# Geometry-independent daylight response, disabled in legacy lighting.
func refresh_grass_shade():
	if not level.valley:return
	var viewer=level.valley.flora.viewer
	if not viewer or viewer.shade_receivers.is_empty():return
	var sun=level.lighting.sun
	var amount=0.
	if active and sun.visible and sun.light_energy>0. and level.grass_shade_enabled:
		amount=level.grass_shade*smoothstep(6.,10.5,hour)*(1.-smoothstep(14.,18.5,hour))
	var axis=sun.global_basis.z
	var key=Vector4(axis.x,axis.y,axis.z,amount) if amount>0. else Vector4.ZERO
	for blade in viewer.shade_receivers:
		blade.set_shader_parameter("grass_self_shade",key)
		blade.set_shader_parameter("blade_tip_sun",level.valley.cover_profile.blade_tip_sun if level.valley.cover_profile else 0.)
		blade.set_shader_parameter("blade_sky_gain",1.+1.35*level.understory_sky*smoothstep(.24,.74,axis.y) if amount>0. else 1.)
	# One projected footprint per light update. Fade at grazing incidence
	# instead of letting the shadow run into a neighbouring step.
	var profile=level.valley.get(&"cover_profile")
	var cast_offset:=Vector3.ZERO
	if profile and profile.block_planting and amount>0.:
		var drift:=Vector2(axis.x,axis.z)*(.28/maxf(.65,axis.y))
		cast_offset=Vector3(drift.x,drift.y,profile.grass_cast*amount)
	for mat in [level.valley.mat,level.valley.park]:
		mat.set_shader_parameter("grass_bed_shade",amount)
		mat.set_shader_parameter("grass_cast_offset",cast_offset)

func apply_roots(plant):
	if not row.has("roots") or row.roots.is_empty() or not plant.get_shader_parameter("pasture") or "flat_roots" in level.args:return
	var r=row.roots
	var state=r[0]
	var values=[true,Vector3(state.x,state.y,state.z),state.w,r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8]]
	for i in ROOTS.size():plant.set_shader_parameter(ROOTS[i],values[i])
var elapsed=0.
var last_y=INF
var sky_key=Vector3.ZERO
var fog_on=true
var follow_sky=false
var walker=preload("walker_sky.gd").new()
var drift=preload("sky_drift.gd").new()
var sun_air=preload("sunlit_air.gd").new()
var pockets=preload("forest_banks.gd").new()

func set_requested(value):requested=value
func forest_active():return active
func day_finish_active():return active
func local_exposure_active():return active
func player_position():return level.street.player.global_position
var study_light
func _lighting_scale(key):
	if study_light and not study_light.bloom and key==&"bloom_diffusion":return 0.
	return row.signals[key]
func zoom_exposure_blur_scale(size):
	if not row.signals.has("zoom_kernel") or "fixed_kernel" in level.args:return row.signals.zoom
	return Clock.zoom_response(row.signals.zoom_kernel,size)
func reference_hour():return row.signals.reference_hour
func local_exposure_mix_scale():return 0. if study_light and not study_light.exposure else row.signals.local_exposure_mix_scale
func local_exposure_shadow_lift():return row.signals.local_exposure_shadow_lift
func green_shadow_exposure_trim():return row.signals.green_shadow_exposure_trim
func reference_finish_mix_scale():return 0. if study_light and not study_light.grade else row.signals.reference_finish_mix_scale
func daylight_exposure_neighborhood_weight():return row.signals.daylight_exposure_neighborhood_weight
func lantern_exposure_amount():return 0. if wide else row.signals.lantern_exposure_amount
func shadow_color_detail_weight():return row.signals.shadow_color_detail_weight
func daylight_shadow_grade_weight():return row.signals.daylight_shadow_grade_weight
func daylight_green_grade_weight():return row.signals.daylight_green_grade_weight
func daylight_shadow_luminance():return row.signals.daylight_shadow_luminance
func daylight_shadow_edge_contrast():return row.signals.daylight_shadow_edge_contrast
func night_soft_bloom_weight():return 0. if study_light and not study_light.bloom else row.signals.night_soft_bloom_weight
func twilight_soft_bloom_weight():return 0. if study_light and not study_light.bloom else row.signals.twilight_soft_bloom_weight
func daylight_bloom_diffusion_weight():return 0. if study_light and not study_light.bloom else row.signals.daylight_bloom_diffusion_weight
func daylight_air_chroma():return row.signals.daylight_air_chroma
func daylight_shade_retention():return row.signals.daylight_shade_retention

var prior_stack:Compositor

func setup(w):
	level=w
	if not w.lighting.active:return
	if w.valley and (not w.meter.effect or not w.meter.halo):return
	prior_stack=w.camera.compositor
	rows=Clock.local(baseline)
	if not baseline.get("current",false):
		push_warning("Creek · Gameplay cache missing or outdated. Refresh from game_mobile_3d with --audio-driver Dummy --rendering-method mobile --script res://scenes/dev/world/check_worldmap.gd -- sample")
	if rows.is_empty():return
	row=sample(720)
	if not Clock.valid(row):return
	if w.valley and w.meter.cutting and "old_window" not in w.args:
		canopy_filter=preload("forest_edges.gd").new()
	_exposure_effect=canopy_filter if canopy_filter else Bloom.new()
	_exposure_compositor=Compositor.new()
	_exposure_compositor.compositor_effects=[_exposure_effect]
	_player_light=w.street.trail_light
	if w.valley and w.valley.cover_profile:grass_lamp_fill=w.valley.cover_profile.lantern_fill
	phase=Phase.new()
	phase.setup(self)
	if not phase.available():
		phase.free()
		phase=null
		return
	add_child(phase)
	var device=RenderingServer.get_rendering_device()
	var usage=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT|RenderingDevice.TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT
	can_depth16=device!=null and device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_D16_UNORM,usage)
	original_hdr=w.get_viewport().use_hdr_2d
	forest_sky=SkyRecipe.create_sky()
	mist=Volume.new()
	w.camera.add_child(mist)
	mist.setup()
	if w.valley and w.valley.sky_air:mist.set_sky_field(w.valley.sky_air,canopy_live)
	if w.valley and not w.valley.sky_plane.is_empty() and "flat_beam" not in w.args:
		sun_air.attach(mist.effect)
	mist.lantern_light=_player_light
	if w.valley:
		if "bare_boots" not in w.args:
			soles=ValleySoles.new()
			add_child(soles)
			soles.set_process(false)
			soles.attach(w)
		pockets.setup(w.valley,w.args)
		mist.path_light_provider=road_light
		mist.lantern_blockers=pockets.blockers
	cached_shadow=Track.read_values(_player_light,Clock.TORCH+["shadow_opacity"])
	fog_on="dry_walk" not in w.args
	mist.compositor_owned=owns
	mist.medium_state=air_ready
	cached_sun=Track.read_values(w.lighting.sun,Clock.SHADOW)
	cached_lamp=_player_light.omni_attenuation
	enabled="creek_air" not in w.args
	print("FOREST clock ",rows.size()*Clock.STEP," original HDR ",original_hdr)

# WorldMap has one stationary light slot in the fog volume. Each pair
# of town lights is more than 40 m apart. Fade out before changing poles.
func road_light()->PackedFloat32Array:
	if not row.has("road_air") or row.road_air.is_empty() or not active or wide or not fog_on:return PackedFloat32Array()
	var here=player_position()
	for lamp in level.street.plan.streetlamps:
		var at=lamp.global_position
		var r2=(at.x-here.x)**2+(at.z-here.z)**2
		if r2>=400. or not lamp.is_visible_in_tree() or lamp.light_energy<=0.:continue
		var result=PackedFloat32Array([at.x,at.y,at.z])
		result.append_array(row.road_air)
		result[7]*=1.-smoothstep(14.,20.,sqrt(r2))
		return result
	return PackedFloat32Array()

func canopy_live():return level.valley!=null and level.valley.nature_layer!=2

func owns(c):return c==_exposure_compositor

func mist_shader(shader):
	if compiled.has(shader):return compiled[shader]
	var code:String=shader.code
	# Runtime shader variants have no res:// path to resolve relative includes.
	if not shader.resource_path.is_empty():
		for line in code.split("\n"):
			if not line.begins_with('#include "') or line.contains("res://"):continue
			var rel=line.get_slice('"',1)
			code=code.replace(line,line.replace(rel,shader.resource_path.get_base_dir().path_join(rel)))
	if code.contains("GAF_SHARED_MIST"):
		compiled[shader]=mist.material_variant(shader)
		return compiled[shader]
	var at=code.find("void fragment(")
	if at<0:at=code.find("void fragment (")
	var brace=code.find("{",at) if at>=0 else -1
	if brace<0 or not code.contains("shader_type spatial;") or code.contains("fog_disabled"):return null
	var hook="\nFOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));\n"
	var wrapped=Shader.new()
	wrapped.code=code.insert(brace+1,hook).replace("shader_type spatial;","shader_type spatial;\n#include \"res://materials/world_map_mist.gdshaderinc\"")
	compiled[shader]=wrapped
	return wrapped

func air_ready(ready,error):
	if not active:return
	var env=level.camera.environment
	env.fog_density=0. if ready else row.mist.fog_opacity
	if not ready:
		restore_materials()
		if error!="":push_warning(error)
		return
	if not receivers.is_empty():
		nearby_windows()
		return
	var v=level.valley
	var p=level.street.plan
	var mats=[p.clay]+walker.surfaces
	if v:
		mats.append_array([v.mat,v.park])
		for seat in p.park_seats:mats.append(seat.mat)
		if "clear_branches" not in level.args:
			mats.append_array(v.flora.leaf_materials()+[v.flora.deadwood])
	elif p.country:
		var land=p.country
		mats.append_array([land.mat,land.props.clay,land.wear.clay,land.field.material,land.gear.mat])
	var viewer=v.flora.viewer if v else null
	if viewer:
		if viewer.pine_ok:mats.append(viewer.forest.canopy)
		if viewer.oak_ok:mats.append(viewer.oaks.canopy)
		if viewer.blades:mats.append_array(viewer._plants)
	for house in [p.market,p.station]+p.homes:
		append_house(mats,house)
	receive(mats)
	nearby_windows()
	if "air_check" in level.args:print("FOREST mist ",receivers.size()," materials ",compiled.size()," programs")

# Avoid changing 100+ material RIDs on distant properties when returning
# from flight. Keep every admitted house until leaving the Jade camera.
func nearby_windows():
	if not level.valley:return
	var c:Camera3D=level.camera
	var fixed=level.lens_id==0 and level.street.fixed_jade
	if not fixed and c.projection!=Camera3D.PROJECTION_ORTHOGONAL:return
	var view=c.global_transform
	var half=c.get_camera_projection().get_viewport_half_extents()
	if fixed:half*=level.street.FIXED_ARM/c.near
	if last_window.distance_squared_to(view.origin)<25. and facing.distance_squared_to(view.basis.z)<.0016 and size_seen.is_equal_approx(half):return
	last_window=view.origin
	facing=view.basis.z
	size_seen=half
	var local=view.affine_inverse()
	# Include yards up to 30m from the anchor and another 15m of motion
	# (5m translation + .04 rad over the complete 180m depth range).
	var mats=[]
	for house in level.street.plan.pool:
		if seen_lots.has(house):continue
		var offset=local*house.global_position
		if absf(offset.x)>half.x+45. or absf(offset.y)>half.y+45.:continue
		if -offset.z>c.far+45. or -offset.z<c.near-45.:continue
		seen_lots[house]=true
		append_house(mats,house)
	receive(mats)

func append_house(mats,house):
	if house.get("mat"):mats.append(house.mat)
	if house.get("glass_mat"):mats.append(house.glass_mat)
	if house.get("upper") is ShaderMaterial:mats.append(house.upper)

func receive(mats):
	for mat in mats:
		if not mat is ShaderMaterial or not mat.shader or receivers.has(mat):continue
		var variant=mist_shader(mat.shader)
		if variant:
			receivers[mat]=mat.shader
			mat.shader=variant

func restore_materials():
	last_window=Vector3.INF
	seen_lots.clear()
	for mat in receivers:mat.shader=receivers[mat]
	receivers.clear()

func direction_weight()->float:
	return smoothstep(0.,.18,level.lighting.sun.light_energy)

func crown_sky(amount:float):
	if not level.valley:return
	var v=level.valley.flora.viewer
	var a=level.args
	var return_gain=amount*(.66 if "root_glow" in a else 0. if "old_shade" in a else .29)
	# Keep the trunk response separate. The ground shader already weights
	# by woodland density, so no extra canopy lookup is needed.
	var high_sun:=smoothstep(.24,.74,level.lighting.sun.global_basis.z.y)
	var ground_gain=return_gain
	if "root_glow" not in a:
		ground_gain*=1.+.65*level.understory_sky*high_sun*amount
	for mat in [level.valley.mat,level.valley.park]:
		mat.set_shader_parameter("floor_return",ground_gain)
	var tint=.47
	var shade=.243
	var peak=.1
	if "deep_pine" in a:
		tint=.71
		shade=.415
		peak=.17
	if "pine_return" in a:
		tint=0.
		shade=.3
		peak=0.
	level.valley.flora.canopy_mat.set_shader_parameter("low_return",return_gain)
	if not v:return
	# At the sun/moon handoff the shadow direction reverses and the
	# renderer can omit the light entirely. Fade only shadow-derived sky
	# return while that visibility signal is unreliable.
	var visibility_weight:=direction_weight()
	# Low sun already gets cool scatter from the air pass. Reserve the
	# stronger blue sky return for high sun, independent of map or clock.
	var sky_tint:=Vector3(.71,.96,1.44).lerp(Vector3(.40,.87,2.54),high_sun)
	for stand in [v.forest if v.pine_ok else null,v.oaks if v.oak_ok else null]:
		if not stand:continue
		var scale=amount*(.48 if stand==v.oaks else 1.)
		stand.canopy.set_shader_parameter("cloud_daylight",amount*visibility_weight)
		stand.canopy.set_shader_parameter("shadow_gate",level.canopy_sun_gaps*amount*visibility_weight*high_sun)
		stand.canopy.set_shader_parameter("return_sky",sky_tint*shade*scale*visibility_weight)
		stand.canopy.set_shader_parameter("low_return",return_gain)
		stand.canopy.set_shader_parameter("needles",Vector2(tint,peak)*scale)

var canopy_filter
func crown_window(weight:float,lantern:=0.,feather:=0.):
	if not level.valley:return
	if canopy_filter:canopy_filter.lantern=lantern>0.
	var plants=level.valley.flora.leaf_materials()
	var viewer=level.valley.flora.viewer
	if viewer and viewer.pine_ok:plants.append(viewer.forest.canopy)
	if viewer and viewer.oak_ok:plants.append(viewer.oaks.canopy)
	for plant in plants:
		if canopy_filter:plant.set_shader_parameter("brush_rim",weight)
		plant.set_shader_parameter("dusk_feather",feather)
		plant.set_shader_parameter("lantern_rim",lantern)

func leave():
	crown_window(0.)
	atlas_for_walk(false)
	if horizon:horizon.hide()
	crown_sky(0.)
	if level.valley:
		for ground in [level.valley.mat,level.valley.park,level.valley.flora.mat]:
			ground.set_shader_parameter("ground_direction_weight",1.)
	walker.restore()
	drift.stop()
	street_haze(0.)
	if not active:return
	paving(0.)
	phase.release()
	active=false
	refresh_grass_lamp()
	refresh_grass_shade()
	mist.suspend()
	restore_materials()
	level.camera.compositor=prior_stack
	level.get_viewport().use_hdr_2d=original_hdr
	Track.write_values(level.lighting.sun,Clock.SHADOW,cached_sun)
	_player_light.omni_attenuation=cached_lamp
	Track.write_values(_player_light,Clock.TORCH+["shadow_opacity"],cached_shadow)
	for plant in original_plants:
		for key in original_plants[plant]:
			plant.set_shader_parameter(key,original_plants[plant][key])
	original_plants.clear()
	level.get_node("WorldEnvironment").environment=level.lighting.env

func close():
	atlas_for_walk(false)
	walker.restore()
	drift.stop()
	if active:level.get_viewport().use_hdr_2d=original_hdr
	if not _exposure_effect:return
	var effect=_exposure_effect
	effect.enabled=false
	RenderingServer.call_on_render_thread(func():effect.release_on_render_thread())

func reset_plot():
	# A rebuilt street replaces the complete set of actor lighting proxies.
	walker.restore()
	walker=preload("walker_sky.gd").new()
	compiled.clear()

func street_haze(gain:float):
	if not level.valley:return
	var batch=level.street.plan.lamps
	if batch:batch.halo.set_shader_parameter("vapor",gain)

func prepare():
	if not active:return
	phase.restore_environment()
	if not wanted():
		leave()
	elif not wide and level.lens_id!=0:
		# These cameras share the same viewport, HDR and grade. Switch
		# receivers, without discarding the exposure graph between lenses.
		mist.suspend()
		restore_materials()

func wanted():
	return phase and enabled and level.lens_id<3 and (not level.valley or level.street.creek_light) and level.lighting.lit

# A single depth term replaces the close-range volume on the long lens.
# Scale the horizon illumination from the sampled in-scatter before display.
func sky_depth(env,sky):
	var src=row.mist
	var rgb:Vector3=src.get("linear_scatter_rgb",src.fog_color)*src.get("scatter_energy",.25)
	var night=smoothstep(18.45,19.65,hour)+1.-smoothstep(4.8,6.55,hour)
	var aim=Vector3(1.36,1.07,.68)
	var veil=rgb*Vector3.ONE.lerp(aim,night)
	# A stronger dusk transfer keeps warm windows separated from cool hills.
	var dusk=preload("blue_hour.gd").phase(hour*60.)
	# Reduce the long-range transfer before the twilight fill falls off.
	# Mixing the full daytime return in between the two causes a second sunset.
	var moon=smoothstep(1128.,1215.,hour*60.)+1.-smoothstep(277.,394.,hour*60.)
	var tint=0.
	var trim=0.
	if pockets.stronger:
		var scatter=Vector3(.004,.006,.005)
		# The temporary blue-hour sky and the gameplay moon both contribute
		# between 19:20 and 21:00. Ease only the wide sky and its scatter,
		# leaving all direct lights, emissive surfaces and exposure alone.
		var minute=hour*60.
		if "late_pool" not in level.args:
			trim=.42*smoothstep(1160.,1220.,minute)*(1.-smoothstep(1220.,1260.,minute))
		var wood=smoothstep(1110.,1168.,minute)*(1.-smoothstep(1198.,1260.,minute))
		var reach=0. if "plain_ridge" in level.args else .64
		# Hold the near road and windows clear. Concentrate the return
		# beyond the last lots as the direct light leaves the valley.
		tint=wood*reach
		veil=(veil*(1.-.895*moon)).lerp(scatter,dusk)
		veil=veil.lerp(Vector3(.0059,.0107,.0111),tint)*(1.-trim*.79)
		env.fog_depth_end*=1.+.25*dusk-.136*tint
		# Below the floodplain, the river carries more moisture. Leave the
		# close orthographic volume and the distant ridgeline independent.
		env.fog_height=1.85
		env.fog_height_density=(.067+.044*dusk)*night
		sky.set_shader_parameter("basin",night)
	env.fog_sun_scatter=0.
	env.fog_density=1.
	if pockets.stronger:env.fog_density-=.131*night
	# Keep the original night banks and the orthographic volume unmodified.
	var clear=smoothstep(5.16,7.4,hour)*(1.-smoothstep(17.2,19.55,hour))
	# Leave the long lens a thin wash of actual distant detail. Adding
	# darker silhouettes to the sky exposed the far terrain's hard outline.
	if "distant_old" not in level.args:env.fog_density-=.105*clear
	if level.valley:level.street.valley_density=env.fog_density
	var c=Color(veil.x,veil.y,veil.z).linear_to_srgb()
	var air=env.fog_light_color.lerp(c,.56+.44*night)
	var dome=Color("29292a")
	env.fog_light_color=air
	env.fog_depth_begin=lerpf(env.fog_depth_begin,9.,night)
	env.fog_depth_end*=1.-night*.26
	env.fog_depth_curve=lerpf(env.fog_depth_curve,.92,night)
	env.fog_depth_curve+=tint*.69
	# Keep the near plane clear. Bring distant layers closer in perspective.
	if level.mode=="World":
		env.fog_depth_end=lerpf(env.fog_depth_begin,env.fog_depth_end,1./(1.+.55*level.mist_lift))
		env.fog_depth_curve*=1.-.19*level.mist_lift
	var light=air.srgb_to_linear()
	sky.set_shader_parameter("valley_air",Vector3(light.r,light.g,light.b)*env.fog_light_energy)
	sky.set_shader_parameter("haze",Color(sky.get_shader_parameter("haze")).lerp(air,night))
	if pockets.stronger:
		var bounce=Vector3(.034,.028,.028)
		var fill=(row.sky_rgb*(1.-.78*moon)).lerp(bounce,dusk*.94)*(1.-trim)
		sky.set_shader_parameter("center",fill)
		sky.set_shader_parameter("vertical",fill*SkyRecipe.VERTICAL)
		sky.set_shader_parameter("horizontal",fill*SkyRecipe.HORIZONTAL)
	sky.set_shader_parameter("zenith",Color(sky.get_shader_parameter("zenith")).lerp(dome,night))
	if not level.valley:return
	level.street.valley_start=env.fog_depth_begin
	level.street.valley_end=env.fog_depth_end
	for ground in [level.valley.mat,level.valley.park]:
		if not ground.shader:continue
		for key in ["sun_axis","haze","zenith"]:
			ground.set_shader_parameter(key,sky.get_shader_parameter(key))

func paving(gain):
	var p=level.street.plan
	for surface in [p.clay,p.market.mat,p.station.mat]:
		surface.set_shader_parameter("stone_sky",gain)

var lamp_factor=1.
var fuel=0.
var dim=1.
func adjust_pool(dt):
	# In the optional night study only, let the practicals take over
	# gradually as Jade steps inside. The same atlas controls her fill.
	if not pockets.stronger or not _player_light.visible:return
	var lit=level.street.plan.market.ambient.previous.g
	var target=.91-.44*smoothstep(.035,.32,lit)
	if absf(target-dim)<.0005:return
	dim=lerpf(dim,target,1.-exp(-dt*9.))
	_player_light.light_energy=fuel*dim
	_player_light.bounce=.19*_player_light.light_energy

# Only the enhanced walking profile. Keep the captured WorldMap torch
# and day transfer intact when switching camera, preset or the Y key.
func pool_shadow(enabled:bool):
	var edge=row.get("torch",cached_shadow)[2]
	var day=smoothstep(5.25,7.25,hour)*(1.-smoothstep(17.63,19.15,hour))
	var lit=enabled and pockets.stronger and not wide and _player_light.visible and _player_light.shadow_enabled
	var blend=1.-day if lit else 0.
	_player_light.shadow_blur=lerpf(edge,2.9,blend)
	if soles:
		var study=pockets.stronger and "game_boots" not in level.args
		soles.fill_gain=lerpf(.16,.37,day)+.36*blend if study else 0.

func light_guide():
	var l=row.light
	Track.write_values(_player_light,Track.LAMP,l[2])
	var shadow=row.get("torch",cached_shadow)
	Track.write_values(_player_light,Clock.TORCH+["shadow_opacity"],shadow)
	_player_light.strength=l[2][0] if l[2][4] else 0.
	if not _player_light.enabled or level.lens_id==2:
		_player_light.hide()
		_player_light.light_energy=0.
	if not _player_light.visible:_player_light.bounce=0.
	for mesh in _player_light.skin_masks:
		mesh.layers=2 if _player_light.visible else _player_light.skin_masks[mesh]
	lamp_factor=1.
	if pockets.stronger and _player_light.visible:
		_player_light.omni_attenuation=.13
		_player_light.light_color=Color("ffb879")
		lamp_factor=.74 if "porch_short" in level.args else .89 if "porch_wide" in level.args else .803
		_player_light.omni_range*=lamp_factor
		fuel=_player_light.light_energy
		dim=.91-.44*smoothstep(.035,.32,level.street.plan.market.ambient.previous.g)
		_player_light.light_energy*=dim
		_player_light.bounce=.19*_player_light.light_energy
	pool_shadow("hard_pool" not in level.args)
	last_y=INF

func sync():
	if not wanted():return
	if not Clock.valid(sample(level.lighting.minutes%1440)):
		enabled=false
		leave()
		push_warning("Invalid gameplay clock block, keeping valley lighting")
		return
	active=true
	wide=level.lens_id!=0
	atlas_for_walk(not wide and not pockets.stronger and "hi_atlas" not in level.args)
	var lamp=level.lighting
	var sun=lamp.sun
	var camera=level.camera
	var env=camera.environment
	level.get_node("WorldEnvironment").environment=env
	level.get_viewport().use_hdr_2d=true
	camera.compositor=_exposure_compositor
	hour=(lamp.minutes%1440)/60.
	var feather:=0.
	if not wide and level.valley and level.valley.get(&"cover_profile") and "old_window" not in level.args:
		feather=level.valley.cover_profile.dusk_crown_feather*(1.-smoothstep(5.,7.5,hour)+smoothstep(17.,20.,hour))
	var rim=smoothstep(0.,.75,Phase.phase_weight(hour)) if not wide else 0.
	var night_window=0.
	if not wide and not pockets.stronger and "round_lens" not in level.args:
		night_window=1.-smoothstep(5.,6.5,hour)+smoothstep(17.5,19.75,hour)
	crown_window(rim if pockets.stronger else 0.,night_window,feather)
	row=sample(lamp.minutes%1440)
	var l=row.light
	Track.write_values(sun,Track.LIGHT,l[0])
	clock_shadow_blur=sun.shadow_blur
	if lamp.east_west:
		var azimuth=(12.-hour)*TAU/24.
		var axis=sun.basis.z
		var radius=Vector2(axis.x,axis.z).length()
		sun.basis=Basis.looking_at(-Vector3(sin(azimuth)*radius,axis.y,cos(azimuth)*radius),Vector3.UP)
	Track.write_values(sun,Clock.SHADOW,row.sun)
	# Preserve the valley depth range and horizon in perspective. Its
	# vanishing point is hundreds of metres beyond the gameplay orbit.
	var keys=Track.SKY+Clock.MORE
	for k in keys.size():
		if wide and keys[k].begins_with("fog_"):continue
		env.set(keys[k],row.sky[k])
	env.adjustment_color_correction=Palette
	if wide:
		sun.directional_shadow_max_distance=level.flight_shadow_distance if level.lens_id==2 else 73.
		var sky=env.sky.sky_material
		sky.set_shader_parameter("sun_axis",sun.global_basis.z)
		sky.set_shader_parameter("forest_irradiance",true)
		sky.set_shader_parameter("center",row.sky_rgb)
		sky.set_shader_parameter("vertical",row.poles[0])
		sky.set_shader_parameter("horizontal",row.poles[1])
		env.sky.process_mode=SkyRecipe.PROCESS_MODE
		sky_depth(env,sky)
	else:
		env.sky=forest_sky
		env.background_mode=Environment.BG_COLOR
	var center=row.sky_rgb
	var vert=row.poles[0]
	var horiz=row.poles[1]
	if pockets.stronger and not wide:
		var t=preload("blue_hour.gd").phase(lamp.minutes)
		var weight=.44 if "ember" in level.args else .94 if "starlit" in level.args else .71
		var fill=Vector3(.061,.049,.052)
		center=center.lerp(fill,t*weight)
		vert=vert.lerp(fill*SkyRecipe.VERTICAL,t*weight)
		horiz=horiz.lerp(fill*SkyRecipe.HORIZONTAL,t*weight)
	if center!=sky_key:
		sky_key=center
		for pair in [["center",center],["vertical",vert],["horizontal",horiz]]:
			forest_sky.sky_material.set_shader_parameter(pair[0],pair[1])
	light_guide()
	if level.valley:
		var cover=level.valley.get(&"cover_profile")
		var contact:float=cover.daylight_sole_contact if cover else 0.
		var enhance=(pockets.stronger or contact>0.) and "game_boots" not in level.args
		var daylight=smoothstep(5.25,7.25,hour)*(1.-smoothstep(17.63,19.15,hour))
		var gain:float=lerpf(.16,.37,daylight) if pockets.stronger else contact*daylight
		if soles:soles.fill_gain=gain if enhance else 0.
		level.valley.mat.set_shader_parameter("casting_boots",daylight if enhance and "round_sole" not in level.args else 0.)
		for ground in [level.valley.mat,level.valley.park,level.valley.flora.mat]:
			ground.set_shader_parameter("sun_axis",sun.global_basis.z)
			ground.set_shader_parameter("ground_direction_weight",direction_weight())
	if "plain_jade" not in level.args:walker.sync(level)
	drift.apply(level,row)
	if level.valley and "pine_old" not in level.args:crown_sky(level.valley.mat.get_shader_parameter("day"))
	var fx=row.fx
	var effect=_exposure_effect
	effect.set_review_strength(fx[0])
	effect.set_air_bloom(fx[1])
	effect.set_air_bloom_response(fx[2])
	effect.set_air_bloom_spread(fx[3])
	effect.set_bloom_shadow_support(fx[4])
	effect.set_bloom_local_response(fx[5])
	effect.set_bloom_prefilter(fx[6])
	effect.set_coherent_bloom_source(fx[7])
	effect.set_scene_edges(fx[8].x,fx[8].y)
	var viewer=level.valley.flora.viewer if level.valley else null
	if viewer and viewer.blades:
		for plant in viewer._plants:
			if not plant.get_shader_parameter("tinted_grass"):continue
			if not original_plants.has(plant):
				original_plants[plant]={}
				for key in BLADE+ROOTS:original_plants[plant][key]=plant.get_shader_parameter(key)
			for i in BLADE.size():plant.set_shader_parameter(BLADE[i],l[3+i])
			apply_roots(plant)
	refresh_grass_shade()
	var vapor=0.
	if pockets.stronger and fog_on and row.has("road_air") and not row.road_air.is_empty() and "dry_post" not in level.args:
		var dusk=preload("blue_hour.gd").phase(hour*60.)
		vapor=clampf(row.road_air[4]/.0855,0.,1.)*(1.-dusk)
		if "hot_post" in level.args:vapor*=4.
	street_haze(vapor)
	var cool=0.
	if pockets.stronger:
		cool=1.-smoothstep(290.,404.,lamp.minutes)+smoothstep(1120.,1235.,lamp.minutes)
	paving(cool*(.33 if "coal" in level.args else 1. if "quarry" in level.args else .67))
	mist.screen_tile_pixels=row.tile
	mist.noise_strength=row.noise
	mist.recovered_point_kernel=row.kernel
	mist.visible=fog_on and not wide
	last_y=INF
	update_fog()
	phase.source_order=row.order
	phase.refresh()

# At shallow walk angles, gaps between peaks at the far clip plane
# used to expose the solid clear colour behind the fog volume. End
# these rays in the same final slice as the most distant solids.
func far_bank():
	var cam=level.camera
	var draw_edge=active and not wide and level.valley and fog_on and not receivers.is_empty() and "clear_sky_edge" not in level.args
	if draw_edge:
		var dip=cam.global_basis.z.y
		# Only shallow angles need the ridge sheet. A fitted shadow
		# range can also be short while looking straight down at land.
		draw_edge=(180.-25.)*dip-.5*cam.size<62.
	if not draw_edge:
		if horizon:horizon.hide()
		return
	if not horizon:
		var sheet=QuadMesh.new()
		var mat=ShaderMaterial.new()
		mat.shader=Shader.new()
		mat.shader.code="""shader_type spatial;
render_mode unshaded,fog_disabled,depth_draw_never;
#include "res://materials/world_map_mist.gdshaderinc"
void fragment(){
	vec4 mist=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
	ALBEDO=mix(vec3(.035,.061,.072),mist.rgb,mist.a);
}"""
		sheet.material=mat
		horizon=MeshInstance3D.new()
		horizon.name="FarBank"
		horizon.mesh=sheet
		horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cam.add_child(horizon)
	horizon.position.z=.02-cam.far
	horizon.scale=Vector3(cam.size*cam.get_viewport().get_visible_rect().size.aspect(),cam.size,1.)*1.002
	horizon.show()

func update_fog(dt:=0.):
	far_bank()
	if active:
		if dt>0.:adjust_pool(dt)
		drift.tick(dt,level.camera.global_position)
		if not wide:walker.tick(level)
		refresh_grass_lamp()
	if not active or wide:return
	elapsed+=dt
	mist._clock=elapsed
	var foot=player_position()
	var plane=level.street.cam_y
	var refresh=absf(last_y-plane)>.002
	if refresh:
		last_y=plane
		var settings=row.mist.duplicate()
		if settings.has("ground_haze") and settings.ground_haze.size()>=4:
			var ground=settings.ground_haze.duplicate()
			if ground[3]>ground[2]:
				ground[2]+=plane-row.spawn_y
				ground[3]+=plane-row.spawn_y
			settings.ground_haze=ground
		# Fill the gap between the two low-sun envelopes behind the
		# orthographic focus. Only the ambient source changes, never extinction.
		if level.mode=="World" and level.mist_lift>0.:
			var band=preload("res://assets/graphics/biomes/creek_high_sun_haze.tres")
			var fill=band.sample(hour,level.street.ARM.length(),plane,minf(1.,level.mist_lift/.46))
			if not fill.is_empty():
				# Clock samples may carry rear tint alone. Retain it and the entry gain.
				var prior=settings.get("ground_haze",PackedFloat32Array())
				if prior.size()==8:
					for i in range(5,8):fill[i]=prior[i]
					# Complement the low-sun ramp with one continuous band.
					# Interpolate its bounds by contribution, never stack volumes.
					var total:float=prior[4]+fill[4]
					if prior[4]>0.:
						for i in 4:fill[i]=lerpf(prior[i],fill[i],fill[4]/total)
						fill[4]=minf(total,maxf(prior[4],band.max_gain))
				settings.ground_haze=fill
		if settings.has("near_layer"):settings.near_layer.z+=plane-row.spawn_y
		if not _player_light.enabled:settings.player_light_weight=0.
		elif pockets.stronger and _player_light.visible:
			var hue=_player_light.light_color
			settings.player_light_color=Vector3(hue.r,hue.g,hue.b)
		if pockets.stronger and settings.has("linear_scatter_rgb"):
			var n=1.-smoothstep(4.9,6.2,hour)+smoothstep(18.35,19.8,hour)
			var green=Vector3(.158,.198,.204)
			if n>0. and settings.has("near_layer") and settings.near_layer.y>0.:
				var weight=1. if "heavy_fog" in level.args else .58
				settings.near_layer.x-=5.1*n*weight
				settings.near_layer.y*=1.+1.65*n*weight
				settings.scatter_energy*=1.+.36*n*weight
			settings.linear_scatter_rgb=settings.linear_scatter_rgb.lerp(green,n*.74)
			if settings.has("depth_scatter_color"):settings.depth_scatter_color*=1.-.48*n
		# Rebuild from the clock sample, never the previous frame. Keep
		# the main depth start. A small optical floor keeps the weaker
		# midday layer visible without boosting lamp or sun energy.
		if level.mode=="World" and level.mist_lift>0.:
			# The wide valley profile adds more air than the reference map.
			# Balance only ambient scatter, leaving lamp, optical depth and LUT alone.
			var dusk:=smoothstep(18.,19.5,hour)*(1.-smoothstep(19.5,21.,hour))
			if dusk>0. and settings.has("linear_scatter_rgb") and not pockets.stronger:
				var balance:float=dusk*level.dusk_sky_balance*minf(level.mist_lift/.46,1.)
				var tint:=Vector3.ONE.lerp(Vector3(.48,1.18,1.10),balance)
				settings.linear_scatter_rgb*=tint
				if settings.has("depth_scatter_color"):settings.depth_scatter_color*=tint
			settings.volume_density*=1.+level.mist_lift
			if settings.has("near_layer") and settings.near_layer.y>0.:
				settings.near_layer.x=maxf(1.,settings.near_layer.x-3.3*level.mist_lift)
				settings.near_layer.y+=level.mist_lift*(.0031+.76*settings.near_layer.y)
		if air_filter.is_valid():air_filter.call(settings)
		follow_sky=(sun_air.texture and row.has("sunlight") and row.sunlight[3]>0.) or settings.get("sky_scatter_source",Vector4.ZERO).w>0. or settings.get("canopy_scatter_occlusion",Vector2.ZERO).x>0.
		mist.publish(settings,foot,row.base+plane-row.spawn_y,elapsed,true,row.radius*lamp_factor)
	var live=canopy_live() and fog_on
	var beam=live and sun_air.texture and row.has("sunlight") and row.sunlight[3]>0. and level.lighting.sun.shadow_enabled
	if follow_sky and live:level.valley.follow_cover(foot)
	if beam or sun_air.parameters[3]>0.:
		sun_air.bind(level.valley,row,level.lighting.sun.global_basis.z,beam)
	if level.valley:pockets.follow(Vector2(foot.x,foot.z),mist,row,refresh)
	if _player_light.visible:mist.set_warm_emitter(_player_light.global_position)
	else:mist._actor=foot
