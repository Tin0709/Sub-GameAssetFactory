extends "res://scenes/dev/greyford_v2/cover.gd"

const Plains=preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/plains_ground_planting.gd")
const Pasture=preload("res://scenes/dev/wilderness/meadow.gd")
const CENTRE:=Pasture.BRUSH
const BUSHES:=[
	["SM_PlainsBush_02",Vector2(-2.01,.69),0],
	["SM_PlainsBush_03",Vector2(1.44,-1.39),3],
	["SM_PlainsBush_03",Vector2(1.57,1.98),2],
]
var shrubs:Array[MultiMeshInstance3D]=[]

func _plant_local_species(bundle:Bundle)->void:
	var names:=Plains.load_species(bundle,PackedStringArray(["SM_PlainsBush_02","SM_PlainsBush_03","SM_Plains_Strawgrass_M","SM_Plains_Strawgrass_S_D"]))
	if not names.has("SM_PlainsBush_02") or not names.has("SM_PlainsBush_03"):
		push_warning("PlainsA1 shrub sources unavailable or changed")
		return
	for row in BUSHES:
		var mesh:Mesh=bundle.meshes[names[row[0]]]
		var bounds:=mesh.get_aabb()
		var base:=CENTRE+Vector3(row[1].x,0.,row[1].y)*Pasture.BLOCK
		# Stiffer than grass. The lower vertices are pinned by the shared plant shader.
		mesh.surface_get_material(0).set_shader_parameter("interaction_strength",.48)
		base.y=town.rise(base.x,base.z)-.025
		var data:=PackedFloat32Array()
		var size:=Vector2(maxf(bounds.size.x,bounds.size.z),bounds.size.y)*Pasture.BLOCK
		_layout._add_patch(data,bounds,base,row[2]*PI*.5,size,shrubs.size()*2.4,0.)
		var patch:=_batch(mesh,data,true)
		patch.name="Shrub_%d"%shrubs.size()
		add_child(patch)
		shrubs.append(patch)
	var rng:=RandomNumberGenerator.new()
	rng.seed=6627
	for id in ["SM_Plains_Strawgrass_M","SM_Plains_Strawgrass_S_D"]:
		if not names.has(id):continue
		var mesh:Mesh=bundle.meshes[names[id]]
		var bounds:=mesh.get_aabb()
		var data:=PackedFloat32Array()
		for i in 32:
			var root:=Vector2(CENTRE.x,CENTRE.z)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.55,5.35)
			for k in 2:
				var at:=root+Vector2(rng.randfn(0.,.24),rng.randfn(0.,.24))
				if not town.vacant(at,.2):continue
				var size:=Vector2(maxf(bounds.size.x,bounds.size.z),bounds.size.y)*Pasture.BLOCK
				_layout._add_patch(data,bounds,Vector3(at.x,town.rise(at.x,at.y)-.02,at.y),rng.randf()*TAU,size,rng.randf()*TAU,.05)
		if town.has_mill:
			var grain:=RandomNumberGenerator.new()
			grain.seed=821+id.length()
			for i in 104:
				var offset:=Vector2(grain.randf_range(-6.,6.),grain.randf_range(-3.4,7.))
				var at:=Vector2(Pasture.MILL.x,Pasture.MILL.z)+offset*Pasture.BLOCK
				if not town.vacant(at,.2):continue
				var size:=Vector2(maxf(bounds.size.x,bounds.size.z),bounds.size.y)*Pasture.BLOCK
				_layout._add_patch(data,bounds,Vector3(at.x,town.rise(at.x,at.y)-.02,at.y),grain.randf()*TAU,size,grain.randf()*TAU,.05)
		add_child(_batch(mesh,data,false))
	# Fill the verge with the same wind-reactive ground cover as the meadow.
	for i in 2:
		var data:=PackedFloat32Array()
		for j in 178:
			var at:=Vector2(CENTRE.x,CENTRE.z)+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*5.1
			if not town.vacant(at,.1) or at.distance_to(Vector2(CENTRE.x,CENTRE.z))<.64:continue
			var h:=rng.randf_range(.28,.54)
			_layout._add_patch(data,_bounds[i],Vector3(at.x,town.rise(at.x,at.y)-.01,at.y),rng.randf()*TAU,Vector2(h*1.7,h),rng.randf()*TAU,.15)
		add_child(_batch(_meshes[i],data,true))

# Use the original building's planting points with Wilderness' shared wind/interaction field.
func plant_yard(path:String,site:Transform3D)->void:
	if not FileAccess.file_exists(path):return
	var layout:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not layout is Dictionary or layout.get("schema")!=1:return
	_batches.clear()
	for i in _meshes.size():_batches.append(PackedFloat32Array())
	_random.seed=404
	for row in layout.get("roots",[]):
		var at:=site*Vector3(row[0],row[1],row[2])
		var size:=Vector2(.87,.43) if row[3]=="lawn" else (Vector2(1.23,.90) if row[3]=="tall" else Vector2(1.18,.66))
		var yaw:=_random.randf_range(0.,TAU)
		for k in 2:
			var kind:=2 if row[3]=="tall" else (3 if _meshes.size()>3 else k)
			_layout._add_patch(_batches[kind],_bounds[kind],at,yaw+k*1.57,size*site.basis.y.length(),_random.randf_range(0.,TAU),.0)
	for i in _meshes.size():
		if not _batches[i].is_empty():add_child(_batch(_meshes[i],_batches[i],true))
	_batches.clear()

## ForestA1 cards, wind and the Evergreen reaction field remain shared.
## Lower the tall shoots near the path for the eye-level camera.
func _scatter(x:float,z:float,h:float,tall:bool)->void:
	var verge:=smoothstep(.85,3.45,town.track(x,z))
	var drift:=sin(.43*x+.8*sin(z*.52))*cos(.54*z)
	var blade:=clampf(h*.89+.053*drift,.153,.371)
	var keep_tall:=tall and drift>.24 and verge>.95 and Vector2(x,z).length()>17.
	if town.summer_house and z>22. and z<35. and minf(absf(x),absf(x-30.))<4.:
		keep_tall=false
		blade*=.68
	super._scatter(x,z,blade*(.65+.35*verge),keep_tall)
