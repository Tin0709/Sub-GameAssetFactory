extends RefCounted
# Shared normalized profiles, +Z faces player. Heights measured from supporting surface.
enum {BOWL=6,PLATE,POT,ROLL,SACK,HANDLE,FISH,ROD,BOOT,HEAD,SAW,SPADE,WRENCH,AXE,CLOTHES,CUP,DRUM,LEAF,HOOK,CAP,FIN,COAT,SPOUT,SPINDLE}
static var cache={}
var points=PackedVector3Array()
var normals=PackedVector3Array()
var indices=PackedInt32Array()

static func mesh(id:int)->Mesh:
	if not cache.has(id):cache[id]=new().build(id)
	return cache[id]

func face(v,normal):
	var first=points.size()
	var flip=(v[1]-v[0]).cross(v[2]-v[0]).dot(normal)>0.
	for a in v:
		points.append(a)
		normals.append(normal.normalized())
	for i in range(1,v.size()-1):
		indices.append_array([first,first+i+int(flip),first+i+1-int(flip)])

# Polygon coordinates in hundredths, origin lower left.
func cut(coords):
	var poly=PackedVector2Array()
	for i in range(0,coords.size(),2):poly.append(Vector2(coords[i],coords[i+1])*.01-Vector2.ONE*.5)
	var tris=Geometry2D.triangulate_polygon(poly)
	assert(tris.size()==3*(poly.size()-2))
	for side in [-1,1]:
		var first=points.size()
		for a in poly:
			points.append(Vector3(a.x,a.y,.5*side))
			normals.append(Vector3.BACK*side)
		for i in range(0,tris.size(),3):
			indices.append_array([first+tris[i],first+tris[i+1+int(side>0)],first+tris[i+2-int(side>0)]])
	for i in poly.size():
		var a=Vector3(poly[i-1].x,poly[i-1].y,.5)
		var b=Vector3(poly[i].x,poly[i].y,.5)
		var n=Vector3(b.y-a.y,a.x-b.x,0)
		face([a,b,b+Vector3.FORWARD,a+Vector3.FORWARD],-n if Geometry2D.is_polygon_clockwise(poly) else n)

# March from underside up the outer wall and back down the inside. No hidden cap across the lip.
func turn(rows,count=8):
	var previous=[]
	for row in rows:
		var ring=[]
		for i in count:
			var a=(i+.5)*TAU/count
			var rad=.5/cos(PI/count)
			ring.append(Vector3(cos(a)*row[1]*rad,row[0]-.5,sin(a)*(row[2] if row.size()>2 else row[1])*rad))
		if previous.is_empty():face(ring,Vector3.DOWN)
		else:
			for i in count:
				var a=previous[i-1]
				var b=previous[i]
				var c=ring[i]
				face([a,b,c,ring[i-1]],(c-b).cross(b-a))
		previous=ring
	face(previous,Vector3.UP)

func build(id):
	match id:
		BOWL:turn([[0,.44],[.14,.44],[.57,.82],[1.,1.],[1.,.894],[.57,.714],[.205,.39]],8)
		PLATE:turn([[0,.68],[.87,1.],[1.,1.],[1.,.88],[.48,.67]],8)
		POT:turn([[0,.69],[.78,.92],[.78,1.],[1.,1.],[1.,.815],[.14,.58]],8)
		ROLL:turn([[0.,1.],[1.,1.]],8)
		SACK:turn([[0,.89,.8],[.22,1.,1.],[.69,.97,.94],[.94,.77,.24],[1.,.82,.27]])
		HANDLE:cut([0,0,17,0,21,64,79,64,83,0,100,0,100,83,89,100,11,100,0,83])
		FISH:cut([0,54,8,69,23,76,33,97,51,100,57,77,78,58,100,86,94,48,100,12,78,37,57,23,62,6,46,18,32,17,24,0,20,21,7,32])
		ROD:turn([[0,1.],[1.,.32]],4)
		BOOT:cut([0,0,100,0,100,21,87,30,59,34,49,48,54,100,0,100])
		HEAD:cut([0,0,100,0,100,72,69,100,31,100,0,72])
		SAW:cut([0,0,48,0,100,100,0,100])
		SPADE:cut([0,100,100,100,94,31,50,0,6,31])
		WRENCH:cut([0,0,23,0,28,26,72,26,77,0,100,0,100,27,67,37,67,67,92,75,92,100,72,100,68,82,32,82,28,100,8,100,8,75,33,67,33,37,0,27])
		AXE:cut([0,33,46,33,94,0,100,56,94,100,0,89])
		CLOTHES:
			for i in 3:
				var a=Vector3(i/3.-.5,-.5,-.5 if i%2 else .5)
				var b=Vector3((i+1)/3.-.5,-.5,.5 if i%2 else -.5)
				var n=Vector3(-signf(b.z-a.z)*.14,0,1)
				for s in [-1,1]:face([a,b,b+Vector3.UP,a+Vector3.UP],n*s)
		CUP:turn([[0,.9],[1.,1.],[1.,.82],[.15,.72]],4)
		DRUM:turn([[0,1.],[1.,1.],[1.,.875],[.12,.875]])
		LEAF:cut([48,0,0,42,7,76,50,100,93,76,100,42])
		HOOK:cut([0,4,39,52,100,52,100,100,27,95])
		CAP:turn([[0,1.],[.34,1.],[1.,.5]])
		FIN:turn([[0,.72],[1.,1.]],4)
		COAT:cut([0,19,7,85,39,100,50,90,61,100,93,85,100,19,84,16,76,58,80,0,20,0,24,58,16,16])
		SPOUT:cut([0,0,19,0,20,67,80,67,80,44,100,44,100,85,91,100,10,100,0,87])
		SPINDLE:turn([[0.,1.],[.12,1.],[.12,.78],[.88,.78],[.88,1.],[1.,1.]],6)
		_:assert(false)
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=points
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_INDEX]=indices
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return result

# No surface breaks between static profiles sharing a cell. Keep unmodified
# instances available to Inspector without attaching invisible draw nodes.
class Slice:
	var multimesh:MultiMesh
	var joined:MeshInstance3D
	var material_override:Material:
		get:return joined.material_override
	func _init(source:MultiMesh,draw:MeshInstance3D):
		multimesh=source
		joined=draw

static func join(list:Array)->Mesh:
	var xyz=PackedVector3Array()
	var nrm=PackedVector3Array()
	var idx=PackedInt32Array()
	var uv=PackedVector2Array()
	var col=PackedColorArray()
	var src=PackedFloat32Array()
	var face_data=PackedFloat32Array()
	for mm in list:
		var arrays=mm.mesh.surface_get_arrays(0)
		var verts=arrays[Mesh.ARRAY_VERTEX]
		var ns=arrays[Mesh.ARRAY_NORMAL]
		for i in mm.instance_count:
			var xf=mm.get_instance_transform(i)
			var size=xf.basis.get_scale()
			var rot=xf.basis.orthonormalized()
			var ink=mm.get_instance_custom_data(i)
			var tint=mm.get_instance_color(i)
			assert(ink.r==0. and ink.b==0.)
			var start=xyz.size()
			for j in verts.size():
				var v=verts[j]
				var n=ns[j]
				xyz.append(xf*v)
				nrm.append(rot*n)
				col.append(tint)
				src.append_array([v.x,v.y,v.z,ink.g])
				face_data.append_array([n.x,n.y,n.z,ink.a])
				var p=v*size
				uv.append(Vector2(16.+(p.z if absf(n.x)>.75 else p.x),p.z if absf(n.y)>.75 else p.y))
			for k in arrays[Mesh.ARRAY_INDEX]:idx.append(k+start)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=xyz
	data[Mesh.ARRAY_NORMAL]=nrm
	data[Mesh.ARRAY_INDEX]=idx
	data[Mesh.ARRAY_COLOR]=col
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_CUSTOM0]=src
	data[Mesh.ARRAY_CUSTOM1]=face_data
	var flags=(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
	return mesh
