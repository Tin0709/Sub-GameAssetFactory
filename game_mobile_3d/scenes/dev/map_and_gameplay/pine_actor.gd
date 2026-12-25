extends "res://scripts/world_map_player_transport.gd"
## WorldMap's actor shader expects six directional samples at ankles, chest and head.
## Evaluate those samples from the live valley rather than its unrelated baked cells.
class Probe:
	const Recipe=preload("res://scripts/world_map_ambient_recipe.gd")
	const AXES:=[Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
	var map:Node3D
	var shade:Image
	func available()->bool:return is_instance_valid(map) and shade!=null
	func sample(p:Vector3,hour:=12.,mean:=Vector3.ONE)->Dictionary:
		var sky:=PackedVector3Array()
		var sun:=PackedVector3Array()
		var floor_level:float=map.surface_height(p.x,p.z)
		var basin=map.land
		var k:int=basin.offset(floori(p.x/basin.B),floori(p.z/basin.B))
		var path:=float(basin.field[k+1])/255.
		var turf:=Vector3(.098,.16,.049).lerp(Vector3(.225,.131,.062),path)
		if p.x>60. and basin.Hollow.on_paving(Vector2(p.x,p.z)):turf=Vector3(.15,.148,.14)
		var distance_to_ground:=maxf(.0,p.y-floor_level)
		var direction:=Vector3(.616,0.,-.788)
		var variation:=1.-smoothstep(0.,6.,absf(12.-hour))
		var sky_mean:=Vector3(.1026,.1913,.3022)
		var shift:=mean/ maxf(mean.dot(Vector3.ONE)/3.,.0001)-Vector3.ONE
		for axis:Vector3 in AXES:
			var probe:=p+axis*1.25
			var x:=clampi(floori(probe.x/basin.B)-basin.START.x,0,shade.get_width()-1)
			var z:=clampi(floori(probe.z/basin.B)-basin.START.y,0,shade.get_height()-1)
			var canopy:=shade.get_pixel(x,z).r if map.forest.visible else 0.
			var ledge:=smoothstep(-.7,.85,map.surface_height(probe.x,probe.z)-p.y)
			var openness:float=(1.-.52*canopy)*(1.-.51*ledge)
			var horizon:=axis.dot(direction)
			var irradiance:=Vector3.ONE+(Recipe.VERTICAL*axis.y+Vector3.ONE*Recipe.HORIZONTAL*horizon)*.6667
			irradiance+=shift*.22*(1.-variation)*(axis.y+canopy-horizon)
			sky.append(sky_mean*irradiance*openness)
			sun.append(turf*(.09-.078*axis.y)*openness/(1.+distance_to_ground*.28))
		return {"valid":true,"sky":sky,"sun":sun}

func setup(world:Node3D)->void:
	level=world
	var probe:=Probe.new()
	probe.map=level
	probe.shade=world.land.surface.get_shader_parameter("tree_cover").get_image()
	field=probe
	source_field=probe
	cache=Resource.new()
	cache.set_meta("ambient_srgb",[.55,.71,.83])
	cache.set_meta("ambient_energy",.36)
	var noon:Vector3=world.get_node("Sun").global_basis.z.normalized()
	cache.set_meta("sun_direction",[noon.x,noon.y,noon.z])
	cache_ready=true
	refresh(true)

func available()->bool:
	return cache_ready and level.look.stage==2 and level.look.player_adapter_enabled and level.look.player_material_review=="combined" and (phase_sky or level.showcase.is_day_anchor())
