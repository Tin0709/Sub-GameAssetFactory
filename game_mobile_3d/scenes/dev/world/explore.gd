extends "res://scenes/dev/architecture/main_street.gd"
var terrain

# Only when the private skin is absent. This is a camera target for measuring
# light, never a replacement player or a claim that the actor was tested.
class SurveyPoint extends Hero:
	func _ready()->void:
		name="LightingSurvey"
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		run_speed=4.35
		walk_speed=1.55
		var body=CollisionShape3D.new()
		var capsule=CapsuleShape3D.new()
		capsule.radius=.29
		capsule.height=1.70
		body.shape=capsule
		body.position.y=.85
		add_child(body)
	func _reset_map_actor_at(at:Vector3,_yaw:=0.)->void:
		global_position=at
		velocity=Vector3.ZERO
		reset_physics_interpolation()
	func _physics_process(dt:float)->void:
		var camera=get_viewport().get_camera_3d()
		if not camera:return
		var input=Input.get_vector("move_left","move_right","move_forward","move_backward") if _live_movement_input_enabled() else Vector2.ZERO
		var move=Vector3(input.x,0,input.y).rotated(Vector3.UP,camera.rotation.y)
		velocity=move*(run_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed)+Vector3.UP*(minf(0.,velocity.y)-dt*24.)
		move_and_slide()

# CP14 only. PIX ViewCB event 2031 and Forest 35/38/39 agree on the
# vertical FOV at different aspect ratios. The arm is the Day study's
# separate-session estimate. The target height is tuned for Jade's soles.
const FIXED_FOV := 26.231283
const FIXED_ARM := 36.07
const FIXED_ANGLE := PI / 4.
const JADE_ANCHOR := .35
var fixed_jade := false

func frame_view()->void:
	if not fixed_jade or lens!=3 or eyes:
		super.frame_view()
		return
	orbit=FIXED_ANGLE
	pitch=FIXED_ANGLE
	var axes:=Basis(Vector3.UP,orbit)*Basis(Vector3.RIGHT,-pitch)
	view.set_perspective(FIXED_FOV,.1,180.)
	view.transform=Transform3D(axes,target+Vector3.UP*JADE_ANCHOR+axes.z*FIXED_ARM)
	update_cover()

var film
var creek_light:=not "--cp11-light" in OS.get_cmdline_user_args()
const Atmosphere=preload("creek_atmosphere.gd")
func show_layout(index:int,_review_pad:=false,_campus:=false)->void:
	plan=load("res://scenes/dev/world/cp14/compact_district.gd").new() if terrain.compact_world else preload("district.gd").new()
	trail_light.enabled=not "--no-lamp" in OS.get_cmdline_user_args()
	plan.terrain=terrain
	plan.trial=terrain.mode!="World"
	layout=index
	add_child(plan)
	plan.build(index)
	practicals=Pool.new()
	plan.add_child(practicals)
	practicals.register([plan.market,plan.station]+plan.homes+plan.pool)
	plan.clay.set_shader_parameter("preserve_shadows",true)
	if actor:plan.market.ambient.attach(actor)
	if not player:
		player=SurveyPoint.new()
		actors.add_child(player)
		lab.lighting.active=false
		push_warning("Thiếu dữ liệu Jade. Chỉ xem ánh sáng bằng camera khảo sát.")
	player.floor_snap_length=.46
	player.floor_max_angle=deg_to_rad(48.)
	lens=3
	command("fresh")
	print("JADE ",player.primary_ready," sites ",plan.homes.size()+2)
func actor_house(loc:Vector3):
	# Render and shade the same building. Streamed lots aren't in plan.homes.
	# Keep the original Lab fallback at the market, station and civic sites.
	var spot=Vector2(loc.x,loc.z)
	for row in plan.yards:
		if spot.distance_squared_to(row[1])>400.:continue
		var b=row[2]
		if not b.active:continue
		var foot=b.to_local(loc)
		if absf(foot.x)<=b.width+1. and absf(foot.z)<=b.depth+4.:return b
		if b.spec[7]=="car" and foot.x>b.width and foot.x<b.width+3.58 and foot.z>b.depth-6.51 and foot.z<b.depth:return b
	return super.actor_house(loc)

func walk_lighting()->bool:
	return lens==3 and creek_light

func use_valley_sky()->bool:
	# World owns the pass below, including the CP11 baseline.
	return false
# Keep the original hourly transfer for every lens. An aerial look-down
# crosses the valley air once, rather than through the full camera altitude.
var valley_start:float
var valley_end:float
var last_shift=-1.
var last_drop=-1.
var lift_air:=not "--deep-air" in OS.get_cmdline_user_args()
var valley_density:float
var lift_horizon:=not "low_flight" in OS.get_cmdline_user_args()

func flight_air(altitude:float)->float:
	if not creek_light or not lift_air:return 0.
	var drop=maxf(0.,altitude-48.)
	var shift=.83*drop*smoothstep(.13,.86,sin(pitch))
	var reach=.76
	if lift_horizon and terrain.mode=="World":
		# The lower frustum sees land even at shallow pitch. Keep this one
		# fog ramp, with the original valley response up to ridge height.
		var view_down=smoothstep(-.52,.15,sin(pitch))
		var lift=smoothstep(0.,112.,drop)*view_down
		shift=maxf(shift,.958*drop*lift)
		reach=1.43
		if absf(drop-last_drop)>.6 or (drop==0. and last_drop!=0.):
			var sky=view.environment.sky.sky_material
			# Bound the lowest distant tree line by the high camera's
			# far plane, including the foreshortening at the sides.
			var dip=drop/sqrt(1370.*1370.+drop*drop)
			if lab.look and lab.look.wanted():dip=drop*.66/(710.+1.43*drop)
			sky.set_shader_parameter("horizon_dip",dip)
			view.environment.fog_density=lerpf(valley_density,1.,smoothstep(0.,200.,drop))
			last_drop=drop
	if absf(shift-last_shift)>.12 or (shift==0. and last_shift!=0.):
		view.environment.fog_depth_begin=valley_start+shift
		# Let the seen ground approach the rim before reaching full
		# extinction. Keep the cutoff inside the perspective far plane.
		var span=valley_end
		if lift_horizon and terrain.mode=="World" and lab.look and lab.look.wanted():
			span=lerpf(valley_end,maxf(valley_end,654.),smoothstep(0.,159.,shift))
		view.environment.fog_depth_end=span+reach*shift
		last_shift=shift
	return shift

func lighting()->void:
	if lab.daylight:lab.daylight.clear()
	if lab.look:lab.look.prepare()
	super.lighting()
	var mins=lab.lighting.minutes
	var power=0. if plan.market.aged or circuit not in [0,3] else 1.-smoothstep(345.,422.,mins)+smoothstep(1060.,1140.,mins)
	var evening=0.
	if lab.look and lab.look.wanted() and lab.look.pockets.stronger:
		evening=preload("blue_hour.gd").phase(mins)
	var inside=0. if plan.market.aged or circuit not in [0,1] else float(plan.market.mat.get_shader_parameter("night"))
	for house in plan.pool:
		if house.mat.get_shader_parameter("circuit")!=circuit:
			house.param("circuit",circuit)
			house.light_windows()
	var street_lumens=1.
	if plan.lamps:
		street_lumens=plan.lamps.spectrum(plan.streetlamps,lab.look and lab.look.wanted() and lab.look.pockets.stronger,lab.args)
		plan.lamps.dim(power,evening)
		plan.clay.set_shader_parameter("lamp_power",power)
		if "dark_counter" not in lab.args:
			plan.clay.set_shader_parameter("counter_watts",inside*(2.1 if "bright_shop" in lab.args else 1.))
	for l in plan.streetlamps:
		l.visible=power>.001
		l.light_energy=power*2.2*(1.+evening*1.55)*street_lumens
	var balance:=0.
	if terrain.cover_profile and creek_light and lab.lighting.lit:
		balance=terrain.cover_profile.meadow_noon_balance*terrain.cover_profile.midday_weight(mins/60.)
	var turf:=Vector3(.78,.636,.248).lerp(Vector3(.56,.603,.32),balance)
	for ground in [terrain.mat,terrain.park]:
		ground.set_shader_parameter("dry_turf",turf)
	if terrain.flora.viewer:
		var shoot:=Vector3(.69,-.045,-.19).lerp(Vector3(.28,-.08,.035),balance)
		for blade in terrain.flora.viewer.shade_receivers:
			blade.set_shader_parameter("dry_turf",turf)
			blade.set_shader_parameter("dry_shoot",shoot)
	var leaf_gain:=Vector3.ONE
	if terrain.cover_profile and creek_light and lab.lighting.lit and "neutral_leaves" not in lab.args:
		leaf_gain=terrain.cover_profile.leaf_gain(mins/60.)
	# The chart uses flat species colours. Match the living crowns only on
	# the distant tree cards, including the strip beyond the survey.
	terrain.flora.skyline.set_shader_parameter("leaf_gain",leaf_gain)
	if terrain.backdrop:terrain.backdrop.firs.set_shader_parameter("leaf_gain",leaf_gain)
	for material in terrain.flora.leaf_materials():
		Atmosphere.foliage(lab.lighting,material,creek_light,leaf_gain)
	var env=view.environment
	var arm=FIXED_ARM if fixed_jade else ARM.length()
	var horizon=Atmosphere.landscape(lab.lighting,env,creek_light,arm if lens==3 and not eyes else 0.)
	var exposure=env.sky.sky_material.get_shader_parameter("day") if creek_light and lab.lighting.lit else 0.
	if plan.street_daylight:plan.clay.set_shader_parameter("street_day",exposure)
	if terrain.flora.viewer:terrain.flora.viewer.light_at(lab.lighting,exposure,lab.look and lab.look.wanted(),leaf_gain)
	var cast=Vector3.ZERO
	if terrain.mode=="World" and creek_light and lab.lighting.lit:
		var args=OS.get_cmdline_user_args()
		if lab.lens_id!=4 and "raw" not in args and "albedo" not in args:
			if film==null:film=preload("county_print.gd").new(args)
			if film.cube:env.adjustment_color_correction=film.cube
			# Localized sky fill preserves the original lamp, Jade and interior white point.
			if "old_moon" not in args and "--flat-air" not in args:
				var night=1.-smoothstep(290.,405.,mins)+smoothstep(1100.,1220.,mins)
				cast=Vector3(.017,.029,.093)*night
				cast=preload("blue_hour.gd").tint(env,mins,args,cast)
		if "--flat-air" not in args and "old_ridges" not in args:
			env.sky.sky_material.set_shader_parameter("hollows",2. if "long_ridges" in args else 1. if "ridge_haze" in args else 3.)
	if lab.look and lab.look.wanted():
		cast=Vector3.ZERO
		if lab.look.pockets.stronger:
			cast=Vector3(.010,.018,.020)*(1.-smoothstep(288.,408.,mins)+smoothstep(1100.,1205.,mins))
			var wet=Vector3(.022,.009,.003) if lab.lens_id!=0 else Vector3(.041,.016,.006)
			cast=cast.lerp(wet,evening)
	for receiver in [terrain.mat,terrain.park,terrain.flora.skyline]+terrain.flora.leaf_materials():
		receiver.set_shader_parameter("night_return",cast)
	if terrain.flora.viewer:terrain.flora.viewer.night_at(cast,inside)
	# Compensate only the vertical cut faces hidden from the noon key.
	# This is a material response, independent of the gameplay transfer.
	var soil=0.
	var forest=lab.look and lab.look.wanted()
	if forest and "black_bank" not in lab.args:
		var midday=1.-preload("res://scripts/world_map_phase_finish.gd").phase_weight(mins/60.)
		soil=(.055+.724*midday)*exposure
	# A freestanding rock sees less returning light than a recessed ledge.
	var gain=0. if "dark_slabs" in lab.args else 1.36 if "sun_slabs" in lab.args else 1. if "bank_slabs" in lab.args else .72
	terrain.flora.mat.set_shader_parameter("soil_bounce",soil*gain)
	var grounds=[terrain.mat,terrain.park]
	if terrain.backdrop:
		grounds.append(terrain.backdrop.ground_material)
		terrain.backdrop.ground_material.set_shader_parameter("night_return",cast)
	for ground in grounds:
		if not ground.shader:continue
		var sheen=creek_light and lab.lighting.lit and terrain.mode=="World" and not "--flat-water" in OS.get_cmdline_user_args()
		ground.set_shader_parameter("sky_sheen",sheen)
		var study=terrain.mode=="World" and not "water=A" in lab.args
		ground.set_shader_parameter("clear_reach",study)
		var quiet=study and "water=B" not in lab.args
		var plunge=quiet and "water=C" not in lab.args
		ground.set_shader_parameter("quiet_water",quiet)
		ground.set_shader_parameter("travelling_ripples",plunge and "loop_river" not in lab.args)
		ground.set_shader_parameter("plunge_water",plunge)
		ground.set_shader_parameter("wet_banks",plunge and "dry_banks" not in lab.args)
		if ground==terrain.mat or ground==terrain.park:
			ground.set_shader_parameter("filter_crest",plunge and "point_crest" not in lab.args)
			ground.set_shader_parameter("ford_glaze",1. if plunge and "dry_ford" not in lab.args else 0.)
		var bank=forest and lab.look.pockets.stronger
		var night_water=(1.-smoothstep(303.,410.,mins)+smoothstep(1085.,1184.,mins)) if sheen else 0.
		var mist=night_water if bank else 0.
		ground.set_shader_parameter("stream_mist",mist*(.86-evening*.32))
		ground.set_shader_parameter("pool_night",night_water if plunge and "cobalt" not in lab.args else 0.)
		var moon=env.sky.sky_material.get_shader_parameter("moon") if bank and sheen and lab.lens_id>0 else 0.
		ground.set_shader_parameter("moon_return",moon)
		var wind=bank and sheen and lab.lens_id in [1,2] and "smooth_pool" not in lab.args
		ground.set_shader_parameter("wave_angle",.14 if wind else 0.)
		ground.set_shader_parameter("house_power",inside)
		ground.set_shader_parameter("day",exposure)
		if ground==terrain.mat or ground==terrain.park:ground.set_shader_parameter("soil_bounce",soil)
		if sheen:
			for key in ["sun_axis","zenith","haze","low_sun"]:
				ground.set_shader_parameter(key,env.sky.sky_material.get_shader_parameter(key))
	if not creek_light:
		lab.lighting.sun.shadow_blur=1.45
		lab.lighting.sun.shadow_opacity=1.
		env.fog_depth_begin=42.
		env.fog_depth_end=470.
		env.fog_density=.96
		env.fog_sky_affect=.26
		env.fog_depth_curve=1.24
		env.fog_light_color=horizon.darkened(.139)
	lab.meter.apply(creek_light and lab.lighting.lit and lab.lens_id!=4)
	valley_density=env.fog_density
	valley_start=env.fog_depth_begin
	valley_end=env.fog_depth_end
	last_shift=-1.
	last_drop=-1.
	lab.lighting.sun.directional_shadow_max_distance=lab.flight_shadow_distance if lens==2 else 58.
	if lab.look:lab.look.sync()
	if lab.daylight:lab.daylight.apply(lab)
	# The finish can rotate the key light. Read its final axis only now.
	var viewer=terrain.flora.viewer
	if viewer and viewer.blades:
		var sky_center=Vector3.ZERO
		if forest and lab.look.active and env.sky==lab.look.forest_sky \
				and env.ambient_light_source==Environment.AMBIENT_SOURCE_SKY \
				and is_equal_approx(env.ambient_light_sky_contribution,1.):
			sky_center=lab.look.sky_key
		viewer.sync_petals(lab.lighting,exposure,sky_center)
func _process(_dt):pass
