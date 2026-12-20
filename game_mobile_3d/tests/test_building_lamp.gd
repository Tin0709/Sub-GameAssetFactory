extends SceneTree
## Place a synthetic floor beyond the imported terrain. Two small blockers
## intercept the lamp and receiver paths separately, with no private assets.
const Map = preload("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn")
const Building = preload("res://scripts/building_reveal.gd")
const Region = preload("res://scripts/roof_reveal_region.gd")
const Bounce = preload("res://scripts/world_map_actor_ground_light.gd")
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)


func box(parent: Node3D, point: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.position = point
	body.add_child(collider)
	parent.add_child(body)
	return body


func settle() -> void:
	for i in 3:
		await physics_frame


func run() -> void:
	var w = Map.instantiate()
	var house := Building.new()
	house.position = Vector3(200, 5, 100)
	house.rotation.y = PI / 2.
	var room := Region.new()
	room.interior = AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4))
	room.cover = AABB(Vector3(-3, 3, -3), Vector3(6, 1, 6))
	room.reveal_whole_section = true
	room.interior_reflectance = Color(.97, .75, .4)
	var upper := room.duplicate() as Region
	upper.interior.position.y += 4.
	upper.cover.position.y += 4.
	upper.interior_reflectance = Color(.5, .8, 1.)
	house.floors = [room, upper]
	w.add_child(house)
	box(house, Vector3(0, -.25, 0), Vector3(8, .5, 6))
	box(house, Vector3(0, 3.75, 0), Vector3(6, .5, 6))
	box(w, house.position + Vector3(7, -.25, 0), Vector3.ONE)
	root.add_child(w)
	current_scene = w
	w.player.set_physics_process(false)
	w.player.global_position = house.global_position
	await settle()
	var sole := house.global_position
	var p := house.to_global(Vector3(1.5, 0, 0))
	check(w.terrain_contact_at(p).is_empty(), "ordinary terrain contact unchanged")
	check(w.terrain_contact_at(sole + Vector3.RIGHT * 7., .3, .08, true).is_empty(), "unrelated collision")
	var target: Dictionary = w.terrain_contact_at(p, .3, .08, true)
	var loft: Dictionary = w.terrain_contact_at(p + Vector3.UP * 4., .3, .08, true)
	var outside: Dictionary = w.terrain_contact_at(house.to_global(Vector3(3, 0, 0)), .3, .08, true)
	check(target.has("lamp_tint") and target.lamp_tint.x > target.lamp_tint.z, "warm ground floor")
	check(loft.has("lamp_tint") and loft.lamp_tint.z > loft.lamp_tint.x, "cool upper floor")
	check(outside.has("lamp_tint") and outside.get("lamp_tint") != target.get("lamp_tint"), "porch")
	house.reflect_player_lamp = false
	check(w.terrain_contact_at(p, .3, .08, true).is_empty(), "disabled house")
	house.reflect_player_lamp = true
	room.interior_reflectance = Color.BLACK
	check(w.terrain_contact_at(p, .3, .08, true).is_empty(), "disabled floor")
	room.interior_reflectance = Color(.97, .75, .4)
	var bounce := Bounce.new()
	bounce._world = w
	var lamp := OmniLight3D.new()
	lamp.omni_range = 5.
	lamp.light_energy = 2.
	house.add_child(lamp)
	lamp.position = Vector3.UP * 2.7
	bounce.set_player_pool(lamp, 1.)
	var clear := bounce._sample_light_return(target, lamp, 1.)
	check(clear.x > clear.z and clear.z > 0., "reflected lamp reaches player")
	check(bounce._sample_light_return(target, lamp, 0.) == Vector3.ZERO, "slider off")
	var wall := box(house, Vector3(.75, 1.36, 0), Vector3(.12, .2, .6))
	await settle()
	check(bounce._sample_light_return(target, lamp, 1.) == Vector3.ZERO, "lamp path blocked")
	wall.position.y = .51
	await settle()
	check(bounce._sample_light_return(target, lamp, 1.) == Vector3.ZERO, "return path blocked")
	wall.position.y = 2.
	await settle()
	check(bounce._sample_light_return(target, lamp, 1.).is_equal_approx(clear), "restored")
	var fixture := Vector3(.03, .02, .01)
	bounce._fixture_return[0] = clear + fixture
	bounce._pool_return[0] = clear
	bounce._skin_pool = clear
	bounce.set_player_pool(null, 0.)
	check(bounce._fixture_return[0].is_equal_approx(fixture), "preserve nearby light")
	check(bounce._pool_return[0] == Vector3.ZERO and bounce._skin_pool == Vector3.ZERO, "release on switch off")
	check(bounce._sample_light_return(target, lamp, 1.) == Vector3.ZERO, "not the player lamp")
	bounce.free()
	w.free()
	print("BUILDING_LAMP checks=", checks, " failures=", failures)
	quit(int(not failures.is_empty()))
