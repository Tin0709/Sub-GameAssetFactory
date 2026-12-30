extends RefCounted
## Scene adapter. A native portable rig also works with the optional local
## WorldMap transfer. Only the transfer owns its volumetric compositor.
const Rig = preload("res://scripts/landscape_light/light_rig.gd")
var rig: Rig
var review
var enabled := true
var bound := false
var _room := 0.
var _volume := false
var _last_frame := Vector4.ZERO
var _last_position := Vector3.INF
var _inside := 0.
var _axis := Vector3.ZERO

func _init(preset: Rig.Profile):
	rig = Rig.new(preset)

func clear():
	if is_instance_valid(review):review.reset_light()
	if bound:rig.release()
	bound = false
	_last_frame = Vector4.ZERO

func apply(world):
	if world.compact and not review and DisplayServer.get_name()!="headless":
		review=preload("cp16/art_review.gd").new()
		review.setup(world)
	_bind(world)
	if review:review.refresh()

func _bind(world):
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
	_axis = sun.basis.z if world.lighting.east_west else Vector3.ZERO
	rig.light(world.lighting.minutes, street.target, 0. if _volume else _room, _axis)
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
	var jumped := false
	if not _last_position.is_finite() or target.distance_squared_to(_last_position) > .01:
		jumped = target.distance_squared_to(_last_position) > 36.
		_last_position = target
		_inside = 0.
		var home = world.street.actor_house(target)
		if home:
			var local: Vector3 = home.to_local(target)
			_inside = smoothstep(-.3,1.1,minf(home.width-absf(local.x),home.depth-absf(local.z)))
		else:
			# Read the actual store bounds without advancing roof hysteresis.
			for shop in [world.street.plan.market,world.street.plan.station]:
				var at: Vector3 = shop.to_local(target)
				var bounds: Rect2 = shop.cover.footprint
				var margin := bounds.size*.5 - (Vector2(at.x,at.z)-bounds.get_center()).abs()
				_inside = maxf(_inside,smoothstep(-.3,1.1,minf(margin.x,margin.y)))
	var indoor := _inside
	if _room != indoor:
		var blend := lerpf(_room,indoor,1.-exp(-dt*9.))
		_room = indoor if jumped or absf(indoor-blend)<.015 else blend
		if _volume:world.look.last_y = INF
		else:rig.light(world.lighting.minutes,target,_room,_axis)

func shape_air(settings):
	if bound and _volume:rig.shape_air(settings,_room)
	if review and review.active:review.light.air(settings,_room)
