extends RefCounted
## The open entry of a lit ground-floor room. Never add a bulb to the
## building or modify its room, lantern or power controls.
const Houses=preload("res://scenes/dev/world/homestead.gd")
const REACH:=10.2
const PORCHES:=["Pond-F","Camp-H","Camp-A","Camp-L","Mill-D"]
var _doors:=[]
var _spot:SpotLight3D
var _gap:=PhysicsRayQueryParameters3D.new()
var _owner
var _full:=false

func bind(w):
	if is_instance_valid(_spot) or not w.compact or w.mode!="World":return
	for row in w.street.plan.yards:
		if row[0] not in Houses.LOTS and row[0] not in PORCHES:continue
		var unit=row[2]
		var sill:Vector3=unit.to_global(Vector3(unit.entrance,0.,unit.depth))
		_doors.append([unit,sill,unit.global_basis.z.normalized()])
	_gap.exclude=[w.street.player.get_rid()]
	_gap.collision_mask=1
	_spot=SpotLight3D.new()
	_spot.name="PorchSpill"
	_spot.hide()
	_spot.light_color=Color("ff9d39")
	_spot.light_cull_mask=1
	_spot.light_specular=.12
	_spot.shadow_bias=.022
	_spot.shadow_normal_bias=.13
	w.add_child(_spot)

func _off():
	if _owner!=null:
		_spot.hide()
		_owner=null

func _lit(unit)->bool:
	if not unit.active or unit.aged or not unit.is_visible_in_tree():return false
	if unit.lamps_at[0].is_empty() or not unit.interior_shown:return false
	var mat:ShaderMaterial=unit.mat
	return (mat.get_shader_parameter("power")==true
		and mat.get_shader_parameter("circuit") in [0,1]
		and mat.get_shader_parameter("use_spill")==true
		and mat.get_shader_parameter("use_zones")==true)

## Call from physics so a blocked door stops the spill even without shadows.
func frame(w):
	if not is_instance_valid(_spot):return
	var review=w.daylight.review
	var phase:float=review.light.night
	if (not review.active or not review.light.night_light or phase<=0. or review.quality<2
		or w.lens_id!=0 or w.street.plan.market.aged or w.street.circuit not in [0,1]):
		_off()
		return
	# Only one short throw close to the player. Cross over at the dim
	# periphery; keep the current doorway in a tie between neighbours.
	var player:Vector3=w.street.player.global_position
	var limit:=REACH*REACH
	var pick:=[]
	var strength:=0.
	for entry in _doors:
		var d2:=player.distance_squared_to(entry[1])
		var unit=entry[0]
		var score:=d2*(.99 if unit==_owner else 1.)
		if d2>=REACH*REACH or score>=limit or not _lit(unit):continue
		var night=unit.mat.get_shader_parameter("night")
		if night==null or night<=0.:continue
		limit=score
		pick=entry
		strength=minf(phase,night)*(1.-smoothstep(7.25,REACH,sqrt(d2)))
	if pick.is_empty():
		_off()
		return
	var sill:Vector3=pick[1]
	var front:Vector3=pick[2]
	_gap.from=sill+Vector3.UP*1.24-front*.72
	_gap.to=sill+Vector3.UP*1.24+front*.64
	if not w.get_world_3d().direct_space_state.intersect_ray(_gap).is_empty():
		_off()
		return
	var full:bool=review.quality==2 and review.light.shadows
	if _owner!=pick[0] or full!=_full:
		_owner=pick[0]
		_full=full
		# Full reaches through the opening, so the jambs shape the beam.
		# Mobile starts just beyond the jamb, with the cone entirely outside the wall.
		_spot.shadow_enabled=full
		_spot.spot_range=5.84 if full else 4.85
		_spot.spot_angle=34. if full else 37.
		_spot.spot_angle_attenuation=.49 if full else .41
		_spot.spot_attenuation=1.11 if full else 1.17
		_spot.global_position=sill+Vector3.UP*2.25+front*(-.7 if full else .12)
		_spot.global_basis=Basis.looking_at(front*(1.4 if full else .92)-Vector3.UP,Vector3.UP)
		_spot.show()
	_spot.light_energy=strength*(13.65 if full else 9.15)

func clear():
	if is_instance_valid(_spot):
		_off()
		_spot.queue_free()
	_spot=null
	_doors.clear()
