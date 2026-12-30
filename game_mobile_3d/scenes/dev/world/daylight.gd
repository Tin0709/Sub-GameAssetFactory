extends RefCounted
## Scene adapter. A native portable rig also works with the optional local
## WorldMap transfer. Only the transfer owns its volumetric compositor.
const Rig = preload("res://scripts/landscape_light/light_rig.gd")
const Day = preload("res://assets/graphics/biomes/sycamore_day.tres")
var rig := Rig.new(Day)
var enabled := true
var bound := false
var _room := 0.
var _volume := false
var _last_frame := Vector4.ZERO
var _last_position := Vector3.INF
var _inside := 0.

func clear():
	if bound:rig.release()
	bound = false
	_last_frame = Vector4.ZERO

func apply(world):
	if not enabled or world.lens_id != 0 or not world.lighting.lit:return
	var host = world.look
	_volume = host and host.active
	# Explicit older valley presets are still available without any overlay.
	if host and host.phase and not _volume:return
	var street = world.street
	var cam: Camera3D = world.camera
	var sun: DirectionalLight3D = world.lighting.sun
	var guide = street.trail_light if street.trail_light.enabled else null
	rig.bind(cam, sun, guide, _volume)
	bound = true
	rig.light(world.lighting.minutes, street.target, 0. if _volume else _room)
	if _volume:
		if host.soles:host.soles.fill_gain=maxf(host.soles.fill_gain,rig.contact)
		host.last_y = INF
	else:
		for mat in [world.valley.mat,world.valley.park,world.valley.flora.mat]:
			if mat.shader:mat.set_shader_parameter("sun_axis",sun.global_basis.z)

func frame(world, dt):
	if not bound:return
	var cam: Camera3D = world.camera
	var target: Vector3 = world.street.target
	var signature := Vector4(cam.size if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else -cam.fov,
		cam.global_basis.z.y, snappedf(cam.global_basis.z.dot(cam.global_position-target), .01), snappedf(target.y,.05))
	if _last_frame != signature:
		_last_frame = signature
		rig.frame(target)
	if not _last_position.is_finite() or target.distance_squared_to(_last_position) > .01:
		var jumped := target.distance_squared_to(_last_position) > 36.
		_last_position = target
		_inside = 0.
		var home = world.street.actor_house(target)
		if home:
			var local: Vector3 = home.to_local(target)
			_inside = smoothstep(-.3,1.1,minf(home.width-absf(local.x),home.depth-absf(local.z)))
		if jumped:_room = _inside
	var indoor := _inside
	var blend := lerpf(_room,indoor,1.-exp(-dt*9.))
	if absf(blend-_room) > .005 or (blend != _room and absf(indoor-_room)<.04):
		_room = indoor if absf(indoor-_room)<.04 else blend
		if _volume:world.look.last_y = INF
		else:rig.light(world.lighting.minutes, target,_room)

func shape_air(settings):
	if bound and _volume:rig.shape_air(settings,_room)
