extends Node3D
## One discrete column field for collision, terrain, planting and navigation.
const B:=1.68/1.875
const SIDE:=768
const START:=Vector2i(-288,-480)
const TILE:=48
const Terrain=preload("res://scripts/world_map_distant_terrain.gd")
var field:=PackedByteArray()
var surface:=ShaderMaterial.new()
var verts:=PackedVector3Array()
var normals:=PackedVector3Array()
var indices:=PackedInt32Array()

static func trail(t:float)->float:
	return .42*t+7.6*sin(.091*t)+3.6*sin(.17*t)

static func inside(x:float,z:float)->bool:
	return x>=START.x and z>=START.y and x<START.x+SIDE and z<START.y+SIDE

static func offset(x:float,z:float)->int:
	return (clampi(floori(x)-START.x,0,SIDE-1)+SIDE*clampi(floori(z)-START.y,0,SIDE-1))*4

func height(x:float,z:float)->float:
	return (field[offset(x,z)]-80)*.25*B

func point(x:float,z:float)->Vector3:
	return Vector3(x*B,height(x,z),z*B)

func _survey()->void:
	var hills:=FastNoiseLite.new()
	hills.seed=5301
	hills.frequency=.011
	hills.fractal_octaves=3
	hills.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var detail:=FastNoiseLite.new()
	detail.seed=151
	detail.frequency=.064
	detail.fractal_octaves=2
	field.resize(SIDE*SIDE*4)
	var i:=0
	for row in SIDE:
		var t:=-(START.y+row+.5)
		var axis:=trail(t)
		var width:=sqrt(1.+pow((trail(t+1)-trail(t-1))*.5,2.))
		var centre:=4.*smoothstep(7.,54.,t)+4.*smoothstep(92.,156.,t)+1.35*sin(t*.059)*smoothstep(7.,28.,t)
		for col in SIDE:
			var x:=START.x+col+.5
			var a:=hills.get_noise_2d(x,t)
			var c:=detail.get_noise_2d(x,t)
			var radial:=sqrt(x*x+t*t)
			var border:=t+.35*x+15.*sin(x*.038)+a*24.
			var prairie:=smoothstep(161.,201.,border)
			var d:=absf(x-axis)/width
			var near_path:=maxf(d,maxf(-t,t-191.))
			var wear:=minf(near_path-(1.48+.26*sin(t*.41)+.6*c)* (1.-smoothstep(152.,194.,t)),radial-5.55-c*1.5)
			var local:=minf(d+maxf(-t,t-196.),radial-5.)
			var ridge:=smoothstep(0.,38.,35.-minf(mini(row,SIDE-1-row),mini(col,SIDE-1-col)))
			var wave:=sin(x*.031+t*.018)*2.+sin(.055*t-.013*x)*1.2
			var y:=centre+(wave+9.*a+.82*c)*smoothstep(3.,38.,local)
			y+=(1.4+c)*smoothstep(2.,8.,local)+ridge*(19.+a*11.)
			y*=smoothstep(7.,15.,radial)
			field[i]=clampi(roundi(y*4)+80,0,255)
			field[i+1]=clampi(roundi(128.-wear*73.),0,255)
			field[i+2]=roundi(prairie*255.)
			field[i+3]=clampi(roundi(132.+a*94.+c*66.+wave*6.),0,255)
			i+=4

func build(root_path:String)->void:
	_survey()
	var path:=root_path.path_join(Terrain.ROOT).path_join(Terrain.ATLAS_PATH)
	surface.shader=preload("ground.gdshader")
	if OS.has_feature("editor") and FileAccess.file_exists(path) and FileAccess.get_sha256(path)==Terrain.ATLAS_SHA:
		var tiles:=Image.load_from_file(path)
		var tile:=tiles.get_region(Rect2i(832,656,16,16))
		tile.generate_mipmaps()
		surface.set_shader_parameter("turf",ImageTexture.create_from_image(tile))
	surface.set_shader_parameter("data_map",ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,field)))
	surface.set_shader_parameter("grid",Vector4(START.x,START.y,SIDE,B))
	for j in range(0,SIDE,TILE):
		for i in range(0,SIDE,TILE):
			_chunk(i,j)
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		for signum in [-1.,1.]:
			var body:=StaticBody3D.new()
			body.position=(Vector3(START.x,0,START.y)+Vector3(.5,0,.5)*SIDE+axis*signum*(SIDE*.5+.5))*B
			var shape:=BoxShape3D.new()
			shape.size=Vector3(1.,160.,SIDE*B) if axis.x else Vector3(SIDE*B,160.,1.)
			var box:=CollisionShape3D.new()
			box.shape=shape
			body.add_child(box)
			add_child(body)

func _quad(o:Vector3,u:Vector3,v:Vector3,n:Vector3)->void:
	var k:=verts.size()
	verts.push_back(o*B)
	verts.push_back((o+u)*B)
	verts.push_back((o+u+v)*B)
	verts.push_back((o+v)*B)
	for j in 4:normals.push_back(n)
	indices.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))

func _chunk(cx:int,cz:int)->void:
	# Merge equal-height top faces. Emit only exposed risers.
	verts.clear()
	normals.clear()
	indices.clear()
	for j in range(cz,cz+TILE):
		var start:=cx
		for i in range(cx,cx+TILE):
			var k:=(i+j*SIDE)*4
			var h:=field[k]
			var o:=Vector3(i+START.x,(h-80)*.25,j+START.y)
			if i==cx+TILE-1 or h!=field[k+4]:
				_quad(o+Vector3.LEFT*(i-start),Vector3.RIGHT*(i-start+1),Vector3.BACK,Vector3.UP)
				start=i+1
			if i>0 and field[k-4]<h:_quad(o,Vector3.BACK,Vector3.DOWN*((h-field[k-4])*.25),Vector3.LEFT)
			if i<SIDE-1 and field[k+4]<h:_quad(o+Vector3.RIGHT,Vector3.DOWN*((h-field[k+4])*.25),Vector3.BACK,Vector3.RIGHT)
			if j>0 and field[k-4*SIDE]<h:_quad(o,Vector3.DOWN*((h-field[k-4*SIDE])*.25),Vector3.RIGHT,Vector3.FORWARD)
			if j<SIDE-1 and field[k+4*SIDE]<h:_quad(o+Vector3.BACK,Vector3.RIGHT,Vector3.DOWN*((h-field[k+4*SIDE])*.25),Vector3.BACK)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var terrain:=MeshInstance3D.new()
	var shape:=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	terrain.mesh=shape
	terrain.material_override=surface
	add_child(terrain)
	terrain.create_trimesh_collision()
	terrain.get_child(0).add_to_group(&"morning_ground")
