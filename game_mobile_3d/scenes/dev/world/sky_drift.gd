extends RefCounted
## WorldMap provides both the moving procedural field and the optional
## projection. One shared sky clock across every streaming cell and lens.
const SunProjector=preload("res://scripts/world_map_projected_sun.gd")
const Look=preload("res://scripts/world_map_look.gd")
var projector
var field
var recipients=[]
var running=false
var frozen=false
var elapsed=0.
var eye=Vector3.INF

func setup(w):
	var look=Look.new()
	look.build_cloud_field()
	field=look.cloud_texture
	look.free()
	projector=SunProjector.new()
	projector.setup()
	frozen="frozen_clouds" in w.args
	var valley=w.valley
	if valley:
		for surface in [valley.mat,valley.park]:
			if surface.shader:recipients.append(surface)
	if w.street.plan.street_daylight:
		recipients.append(w.street.plan.clay)
	recipients.append_array(w.look.walker.surfaces)
	var v=valley.flora.viewer if valley else null
	if v:
		if v.pine_ok:recipients.append(v.forest.canopy)
		if v.oak_ok:recipients.append(v.oaks.canopy)
		if v.blades:recipients.append_array(v._plants)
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
	running=true

func tick(dt,position):
	if not running:return
	if eye!=position:
		eye=position
		RenderingServer.global_shader_parameter_set("gaf_point_kernel_camera",position)
	if dt<=0. or frozen:return
	elapsed+=dt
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
	field=null
	running=false
