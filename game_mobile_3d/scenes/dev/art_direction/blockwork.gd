extends RefCounted
## Append local geometry directly into one buffer per visibility group.
## Distances in metres. Box coordinates are the centre of the bottom face.
var geo := SurfaceTool.new()
var count := 0
var style := 1
var rng := RandomNumberGenerator.new()
var mat: Material
var group: Node3D
var world: Node3D
const UP := Vector3.UP

func batch(label: String, parent: Node3D = null) -> Node3D:
	flush()
	group = Node3D.new()
	group.name = label
	(parent if parent else world).add_child(group)
	geo = SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	return group

func flush() -> void:
	if count:
		var m := MeshInstance3D.new()
		m.mesh = geo.commit()
		m.material_override = mat
		group.add_child(m)
		count = 0

func pt(p: Vector3,n: Vector3,c: Color) -> void:
	geo.set_color(c)
	geo.set_normal(n)
	geo.add_vertex(p)

func tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	pt(a,n,col)
	pt(c,n,col)
	pt(b,n,col)
	count += 1

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	tri(a,b,c,col)
	tri(a,c,d,col)

func shade(col: Color,k: float) -> Color:
	return Color(col.r*k,col.g*k,col.b*k,1.)

func block(p: Vector3,s: Vector3,col: Color,rot := Basis.IDENTITY,edge := 0.) -> void:
	var x := rot.x*s.x*.5
	var y := rot.y*s.y*.5
	var z := rot.z*s.z*.5
	var a := p-x-y-z
	var b := p+x-y-z
	var c := p+x-y+z
	var d := p-x-y+z
	var h := y*2
	if edge > 0. and style > 0:
		var e := minf(edge * (.65 if style == 1 else 1.),minf(s.x,minf(s.y,s.z))*.31)
		var ring := [a+rot.x*e,b-rot.x*e,b+rot.z*e,c-rot.z*e,c-rot.x*e,d+rot.x*e,d-rot.z*e,a+rot.z*e]
		var top := [a+rot.x*e+rot.z*e,b-rot.x*e+rot.z*e,c-rot.x*e-rot.z*e,d+rot.x*e-rot.z*e]
		var g := h-rot.y*e
		for i in 8:
			var u: Vector3 = ring[i]
			var v: Vector3 = ring[(i+1)%8]
			quad(u,u+g,v+g,v,col)
			var t: Vector3 = top[(i>>1)+i%2 if i<7 else 0]+h
			if i%2 == 0:
				quad(u+g,t,top[((i>>1)+1)%4]+h,v+g,shade(col,1.05))
			else:
				tri(u+g,t,v+g,shade(col,1.05))
			tri(u,v,p-y,col)
		quad(top[0]+h,top[3]+h,top[2]+h,top[1]+h,col)
		return
	quad(a,b,c,d,col)
	quad(a+h,d+h,c+h,b+h,col)
	quad(a,a+h,b+h,b,col)
	quad(b,b+h,c+h,c,col)
	quad(c,c+h,d+h,d,col)
	quad(d,d+h,a+h,a,col)

func box(x,y,z,w,h,d,c,edge := 0.) -> void:
	block(Vector3(x,y+h*.5,z),Vector3(w,h,d),Color(c),Basis.IDENTITY,edge)

func rod(a: Vector3,b: Vector3,w: float,c: Color,depth := 0.) -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.99 else UP).normalized()
	block((a+b)*.5,Vector3(w,a.distance_to(b),depth if depth>0. else w),c,Basis(x,y,x.cross(y)))

func tube(a: Vector3,b: Vector3,r: float,c: Color,r2 := -1.,sides := 0) -> void:
	var y := (b-a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z)<.99 else UP).normalized()
	var n: int = sides if sides else [4,8,14][style]
	for i in n:
		var u := x.rotated(y,TAU*(i+.5)/n)
		var v := x.rotated(y,TAU*(i+1.5)/n)
		var k := r2 if r2 >= 0 else r
		quad(a+u*r,a+v*r,b+v*k,b+u*k,c)
		tri(a,a+v*r,a+u*r,c)
		tri(b,b+u*k,b+v*k,c)

func post(x,y,z,r,h,c,r2 := -1.) -> void:
	tube(Vector3(x,y,z),Vector3(x,y+h,z),r,Color(c),r2)

func hit(x,y,z,w,h,d,slope := 0.) -> void:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w,h,d)
	node.shape = shape
	node.position = Vector3(x,y+h*.5,z)
	node.rotation.x = slope
	world.get_node("Solids").add_child(node)

