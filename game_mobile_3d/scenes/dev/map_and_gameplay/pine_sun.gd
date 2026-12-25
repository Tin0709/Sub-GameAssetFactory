extends "res://scripts/world_map_afternoon_lighting.gd"
## The angular spline is global. Only WorldMap itself can consume the baked shadow grids.
func use_forest_course(world:Node3D)->void:
	var root:String=preload("res://scenes/dev/wilderness/windmill.gd").private_source().root
	var path:=_under_root(root,world.afternoon_lighting_profile)
	if path.is_empty() or not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=world.afternoon_lighting_sha256:return
	var profile:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not profile is Dictionary or profile.get("schema")!="gaf_afternoon_lighting/1":return
	var noon:=_vector(profile.noon)
	_noon_axis=Vector3(noon.x,0.,noon.z).normalized()
	_right=Vector3.UP.cross(_noon_axis).normalized()
	_sunset=_vector(profile.sunset)
	_knots=profile.knots
	_review=world.showcase
	ready=true

func air_slots(_hour:float,_direction:Vector3,_gain:float)->Vector4:return Vector4.ZERO
func terrain_sample(_hour:float,_direction:Vector3)->Vector2:return Vector2.ZERO
var _no_bake:=ActorBounce.new()
func actor_field(_point:Vector3)->ActorBounce:return _no_bake
