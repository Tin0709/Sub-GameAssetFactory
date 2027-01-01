extends RefCounted
## WorldMap provides both the moving procedural field and the optional
## projection. One shared sky clock across every streaming cell and lens.
const SunProjector=preload("res://scripts/world_map_projected_sun.gd")
const Look=preload("res://scripts/world_map_look.gd")
var projector
var field
var recipients=[]
var beam_receivers:Array[ShaderMaterial]=[]
var harvest:Array[ShaderMaterial]=[]
var exteriors:Array[ShaderMaterial]=[]
var exterior_key:=Vector4.ZERO
var exterior_shape:=Vector4.INF
var running=false
var frozen=false
var elapsed=0.
var eye=Vector3.INF

func bind_exteriors(surfaces):
	# One clock instead of dirtying every house material on every frame.
	exteriors.assign(surfaces)
	for surface in exteriors:
		surface.set_shader_parameter("cloud_field",field)
		surface.set_shader_parameter("clouds_enabled",true)
	if not exteriors.is_empty():
		RenderingServer.global_shader_parameter_set("gaf_district_cloud_time",elapsed)

func exterior_response(w):
	if exteriors.is_empty() and harvest.is_empty():return
	var axis=w.lighting.sun.global_basis.z
	var day=w.valley.mat.get_shader_parameter("day")
	var strength=w.street.plan.clay.get_shader_parameter("paving_clouds")
	var gain=day*strength
	var sun=Vector4(axis.x,axis.y,axis.z,gain*w.valley.cover_profile.field_clouds)
	for surface in harvest:surface.set_shader_parameter("field_sun",sun)
	sun.w=gain*w.valley.cover_profile.exterior_clouds
	if sun==exterior_key:return
	exterior_key=sun
	for surface in exteriors:surface.set_shader_parameter("exterior_sun",sun)

static func shade_surfaces(w)->bool:
	# CP14 comparison switch for terrain, paving and building exteriors.
	return not w.compact or "--ground-clouds" in w.args

func setup(w):
	var look=Look.new()
	look.build_cloud_field()
	field=look.cloud_texture
	look.free()
	projector=SunProjector.new()
	projector.setup()
	frozen="frozen_clouds" in w.args
	var valley=w.valley
	# Keep the shared clock and projection for vegetation and Jade.
	var surfaces_enabled=shade_surfaces(w)
	if valley and surfaces_enabled:
		if valley.backdrop and valley.backdrop.ground_material.get_shader_parameter("printed"):
			recipients.append(valley.backdrop.ground_material)
		for surface in [valley.mat,valley.park]:
			if surface.shader:recipients.append(surface)
	if w.street.plan.street_daylight:
		if surfaces_enabled:recipients.append(w.street.plan.clay)
		if surfaces_enabled and valley and valley.cover_profile and valley.cover_profile.exterior_clouds>0. and "plain_exteriors" not in w.args:
			bind_exteriors(w.lots.surfaces)
		if valley and valley.cover_profile and valley.cover_profile.field_clouds>0.:
			valley.flora.mat.set_shader_parameter("rock_clouds",valley.cover_profile.rock_clouds)
			var plants=[valley.flora.mat,valley.flora.harvest.straw,valley.flora.corn_mat,valley.flora.wheat_mat]
			if valley.cover_profile.crown_clouds:
				plants.append_array([valley.flora.canopy_mat,valley.flora.deadwood,valley.flora.skyline])
				if valley.backdrop:plants.append(valley.backdrop.firs)
			for surface in plants:
				if surface and surface.shader:
					harvest.append(surface)
					recipients.append(surface)
	beam_receivers.assign(w.look.walker.surfaces)
	var v=valley.flora.viewer if valley else null
	if v:
		if v.pine_ok:recipients.append(v.forest.canopy)
		if v.oak_ok:recipients.append(v.oaks.canopy)
		if v.blades:beam_receivers.append_array(v._plants)
	recipients.append_array(beam_receivers)
	for mat in recipients:
		mat.set_shader_parameter("cloud_field",field)
		mat.set_shader_parameter("cloud_time",elapsed)

func apply(w,record):
	if not record.has("clouds") or not record.clouds[0] or "clear_county" in w.args:
		stop()
		return
	if not projector:setup(w)
	var c=record.clouds
	projector.set_weight(c[2] if "moving_only" not in w.args else 0.)
	projector.set_shift(c[3])
	projector.set_softness(c[4])
	projector.set_weather_mip_bias(c[5])
	# Opening is the *final* response read back from the GPU controller.
	# Undo its internal phase ramp so the dusk curve isn't multiplied twice.
	projector.set_opening_recovery(c[6]/clampf(c[2]/.20,.00001,1.),1.)
	projector.set_contrast(w.lighting.sun.global_basis.z,c[7].w)
	for mat in recipients:
		mat.set_shader_parameter("cloud_shape",c[1])
		if not running:mat.set_shader_parameter("clouds_enabled",true)
	if not exteriors.is_empty() and exterior_shape!=c[1]:
		exterior_shape=c[1]
		for surface in exteriors:surface.set_shader_parameter("cloud_shape",exterior_shape)
	# The character and grass light functions also run for moonlight.
	if w.valley:
		var soil=w.valley.mat
		var beam=soil.get_shader_parameter("day")*soil.get_shader_parameter("ground_direction_weight")
		for mat in beam_receivers:mat.set_shader_parameter("cloud_beam_share",beam)
	if w.valley and w.valley.backdrop:
		var ground=w.valley.mat
		var axis=ground.get_shader_parameter("sun_axis")
		var weight=.87*ground.get_shader_parameter("day")*ground.get_shader_parameter("ground_direction_weight")
		w.valley.backdrop.ground_material.set_shader_parameter("border_sun",Vector4(axis.x,axis.y,axis.z,weight))
	exterior_response(w)
	running=true

func tick(dt,position):
	if not running:return
	if eye!=position:
		eye=position
		RenderingServer.global_shader_parameter_set("gaf_point_kernel_camera",position)
	if dt<=0. or frozen:return
	elapsed+=dt
	if not exteriors.is_empty():
		RenderingServer.global_shader_parameter_set("gaf_district_cloud_time",elapsed)
	for mat in recipients:mat.set_shader_parameter("cloud_time",elapsed)

func stop():
	if not projector:return
	projector.release()
	projector=null
	RenderingServer.global_shader_parameter_set("gaf_point_kernel_camera",Vector3.ZERO)
	eye=Vector3.INF
	for mat in recipients:
		mat.set_shader_parameter("clouds_enabled",false)
		mat.set_shader_parameter("cloud_field",null)
	recipients.clear()
	for mat in beam_receivers:mat.set_shader_parameter("cloud_beam_share",1.)
	beam_receivers.clear()
	for surface in harvest:surface.set_shader_parameter("field_sun",Vector4.ZERO)
	harvest.clear()
	for surface in exteriors:
		surface.set_shader_parameter("clouds_enabled",false)
		surface.set_shader_parameter("cloud_field",null)
		surface.set_shader_parameter("exterior_sun",Vector4.ZERO)
	if not exteriors.is_empty():
		RenderingServer.global_shader_parameter_set("gaf_district_cloud_time",0.)
	exteriors.clear()
	exterior_key=Vector4.ZERO
	exterior_shape=Vector4.INF
	field=null
	running=false
