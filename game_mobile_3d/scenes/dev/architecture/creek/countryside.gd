extends Node3D
const Survey=preload("valley.gd")
const Sector=preload("../street_kit.gd")
const Acre=preload("acre.gd")
const LOOKS={
	"rural":["Toàn vùng",40.,-7.,7.23,.96,.096],
	"orchard":["Holloway và đồng", -20.,-32.,4.9,.75,-.48],
	"wheat":["Lúa mì",34.,-8.,1.64,.456,-.72],
	"corn":["Ruộng ngô",116.,-10.,1.33,.694,.582],
	"stubble":["Sau thu hoạch", -47.,-84.,1.48,.594,-.522],
	"mead":["Đồi hoa dại",97.,95.,1.32,.665,.384],
	"gravel":["Đường thung lũng",28.,24.,1.48,.421,-1.41],
	"brook":["Bờ suối",56.,78.,1.37,.68,.568],
	"grove":["Bìa rừng",160.,108.,1.32,.68,2.48],
	"terrace":["So địa hình",73.,85.,1.06,.77,.93],
	"blades":["So cây trồng",94.,-16.,.571,.691,.176]}
var v
var field
var gear
var terrain
var props
var wear
var aged=false
var mat=ShaderMaterial.new()

func build(seed_id=1926,plots=Survey.PLOTS,lanes=[]):
	name="Holloway Dale"
	v=Survey.new(seed_id,plots,lanes)
	mat.shader=preload("sward.gdshader")
	mat.set_shader_parameter("land_offset",-v.LO)
	mat.set_shader_parameter("mask",ImageTexture.create_from_image(v.land))
	rebuild(2)

func rebuild(kind):
	var prefs=[2,2,1.]
	var grasses=aged
	var neglected=aged
	if is_instance_valid(field):
		grasses=wear.visible
		neglected=mat.get_shader_parameter("fallow")==true
		prefs=[field.quality,field.technique,field.gust]
		for node in [field,terrain,props,wear,gear]:node.free()
	v.configure(kind)
	terrain=StaticBody3D.new()
	add_child(terrain)
	for j in range(0,v.NZ-1,20):
		for i in range(0,v.NX-1,20):
			var mesh=v.ground_mesh(Rect2i(i,j,mini(20,v.NX-1-i),mini(20,v.NZ-1-j)))
			if not mesh:continue
			var node=MeshInstance3D.new()
			node.mesh=mesh
			node.material_override=mat
			terrain.add_child(node)
			var hit=CollisionShape3D.new()
			hit.shape=mesh.create_trimesh_shape()
			hit.shape.backface_collision=true
			terrain.add_child(hit)
	field=Acre.new()
	add_child(field)
	field.quality=prefs[0]
	field.technique=prefs[1]
	field.gust=prefs[2]
	field.plant(v)
	props=Sector.new()
	wear=Sector.new()
	for sector in [props,wear]:
		add_child(sector)
		sector.add_child(sector.solid)
		sector.rng.seed=v.seed_value
	preload("verges.gd").new().fill(v,props,wear)
	for sector in [props,wear]:
		sector.contacts=Image.create_empty(1,1,false,Image.FORMAT_R8)
		sector.finish()
		sector.clay.set_shader_parameter("rural_finish",true)
	gear=preload("farm_kit.gd").new()
	add_child(gear)
	gear.position=Vector3(-47,v.elevation(-47,-86),-86)
	gear.joint_span=24
	gear.joint_origin=Vector3(12,1,12)
	gear.add_child(gear.glass_above)
	gear.begin()
	preload("fieldmaster.gd").new().build(gear)
	gear.finish()
	gear.mat.set_shader_parameter("tenant",6)
	encroach(grasses)
	damage(neglected)
	print("COUNTRY ",kind," clumps ",field.volume," batches ",field.get_child_count())

func state(value):
	aged=value
	encroach(value)
	damage(value)
func damage(value):
	gear.rotation.y=.592 if value else .112
	mat.set_shader_parameter("fallow",value)
func encroach(value):
	wear.visible=value
	field.material.set_shader_parameter("fallow",value)
func point(key):
	var a=LOOKS[key]
	var x=a[1]
	var z=a[2]
	if key=="rural":return Vector3(1.,0.,24.)
	if key=="orchard":return Vector3(-41.,0.,4.)
	if key=="gravel":z=v.main_z(x)
	if key=="stubble":z=-80.
	return Vector3(x,v.elevation(x,z),z)
func settings():
	return [v.kind,field.technique,field.quality,field.gust]
func change(values):
	if v.kind!=values[0]:rebuild(values[0])
	field.technique=values[1]
	field.quality=values[2]
	field.gust=values[3]
	field.apply()

func frame(s,key):
	var a=LOOKS[key]
	var stand=to_global(point(key))
	s.cam_y=stand.y
	s.orbit=a[5]
	s.target=stand
	if s.lens==3 or s.lens==2:
		s.zoom=.766 if s.lens==3 else 1.
		if key=="corn":s.orbit=0.
		if key=="blades":s.orbit=-PI*.5
		if key=="brook":s.orbit=0.
		s.pitch=.79 if s.lens==3 else .058
		if s.player:s.player._reset_map_actor_at(stand+Vector3.UP*.04,PI)
		if s.lens==2:s.target.y+=1.58
	else:
		s.wide_area=true
		s.target=to_global(Vector3(a[1],v.elevation(a[1],a[2])+1.59,a[2]))
		s.zoom=a[3]
		s.pitch=a[4]
		if s.lens==0:
			s.orbit=0.
			s.zoom=a[3]*.142
			s.pitch=PI*.5
	if s.actor:s.actor.visible=s.lens==3 and not s.eyes
