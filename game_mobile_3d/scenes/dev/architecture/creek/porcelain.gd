extends RefCounted
## One indexed profile. Same footprint at both sides of each joint, including the inner return.
var points=PackedVector3Array()
var normals=PackedVector3Array()
var uv=PackedVector2Array()
var indices=PackedInt32Array()
const PLAN=[[-.63,-1],[.63,-1],[1,-.64],[1,.55],[.56,1],[-.56,1],[-1,.55],[-1,-.64]]

func face(p,section):
	var offset=points.size()
	var normal=(p[2]-p[0]).cross(p[1]-p[0]).normalized()
	for pt in p:
		points.append(pt)
		normals.append(normal)
		uv.append(Vector2(0,section))
	for i in range(1,p.size()-1):indices.append_array([offset,offset+i,offset+i+1])

func build():
	var last=[]
	# y, width, depth, z, surface arriving at this ring
	for row in [[0,.446,.59,-.044,0],[.067,.446,.59,-.044,0],[.105,.352,.462,-.06,0],
			[.204,.352,.462,-.06,0],[.362,.595,.696,.012,0],[.48,.595,.696,.012,0],
			[.48,.561,.658,.012,0],[.555,.561,.658,.012,1],[.555,.381,.473,.012,2],
			[.475,.381,.473,.012,1],[.324,.235,.285,-.026,3]]:
		var ring=[]
		for pair in PLAN:
			ring.append(Vector3(pair[0]*row[1]*.5/.595,row[0]/.555-.5,(pair[1]*row[2]*.5+row[3]-.012)/.696))
		if last.is_empty():
			var bottom=ring.duplicate()
			bottom.reverse()
			face(bottom,0)
		else:
			for j in 8:face([last[j-1],last[j],ring[j],ring[j-1]],row[4])
		last=ring
	face(last,4)
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=points
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=indices
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return result
