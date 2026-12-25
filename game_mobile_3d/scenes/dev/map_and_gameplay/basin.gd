extends "res://scenes/dev/first_morning/valley.gd"
## Inherit the block mesher, collision and field encoding used by First Morning.
const Layout = preload("layout.gd")
const HALF := 144
const N := HALF*2
const CLIFF := 6.0
var distances := PackedFloat32Array()
var turf_verified := false

func _distance_field() -> void:
	# Two chamfer sweeps out from the continuous flat floor. This avoids testing
	# every mountain column against every segment of the spline.
	var edge := Layout.perimeter()
	distances.resize(N*N)
	distances.fill(500.)
	for z in N:
		for x in N:
			if Geometry2D.is_point_in_polygon((Vector2(x,z)+Vector2.ONE*(.5-HALF))*B,edge):
				distances[x+N*z]=0.
	for step in [1,-1]:
		for j in range(1,N-1):
			var z:int = j if step>0 else N-1-j
			for i in range(1,N-1):
				var x:int = i if step>0 else N-1-i
				var k := x+z*N
				var prev:int = k-step*N
				var straight := minf(distances[k-step],distances[prev])+B
				var diag := minf(distances[prev+1],distances[prev-1])+B*sqrt(2.)
				distances[k]=minf(distances[k],minf(straight,diag))

func outside(p: Vector2) -> float:
	var x := floori(p.x/B)+HALF
	var z := floori(p.y/B)+HALF
	return distances[x+z*N] if x>=0 and x<N and z>=0 and z<N else INF

func _survey() -> void:
	_distance_field()
	var hills := FastNoiseLite.new()
	hills.seed=713
	hills.frequency=.051
	hills.fractal_octaves=3
	var patches := FastNoiseLite.new()
	patches.seed=88
	patches.frequency=.13
	patches.fractal_octaves=2
	field.resize(SIDE*SIDE*4)
	for z in range(-HALF,HALF):
		for x in range(-HALF,HALF):
			var p := Vector2(x+.5,z+.5)*B
			var d := outside(p)
			var a := hills.get_noise_2d(p.x,p.y)
			var b := patches.get_noise_2d(p.x,p.y)
			var h := 0.
			if d>0.:
				# A continuous unjumpable rock seam behind the gentle lower steps.
				h=roundf(d*.2/(.25*B))*.25*B
				if d>=CLIFF:
					var rise := smoothstep(CLIFF,Layout.RIDGE,d)
					h=4.15+rise*(14.+a*7.+b*2.)
					h-=smoothstep(Layout.RIDGE,Layout.RIDGE+10.+4.*a,d)*29.
					h=roundf(h/B)*B
				if d>39.:h=-15.
			var k := offset(x,z)
			field[k]=clampi(80+roundi(h*4./B),0,255)
			field[k+2]=clampi(roundi(136.+a*95.+b*46.-minf(d*12.,98.)),0,255)
			field[k+3]=clampi(roundi(140.+a*55.+b*52.),0,255)
	var routes:=Layout.trails()
	for path in routes:
		for i in range(1,path.size()):
			var n := ceili(path[i].distance_to(path[i-1])/.43)
			for j in n:
				var p := path[i-1].lerp(path[i],float(j)/n)
				var width := 1.20+patches.get_noise_2d(p.x,p.y)*.72
				if path==routes[0]:width*=smoothstep(-1.,6.,minf(p.distance_to(path[0]),p.distance_to(path[-1])))
				for z in range(floori(p.y/B)-3,floori(p.y/B)+4):
					for x in range(floori(p.x/B)-3,floori(p.x/B)+4):
						var k := offset(x,z)+1
						var dist := p.distance_to(Vector2(x+.5,z+.5)*B)
						field[k]=maxi(field[k],roundi(255.*(1.-smoothstep(width-.76,width+.79,dist))))

func build(root_path:String) -> void:
	_survey()
	var path := root_path.path_join(Terrain.ROOT).path_join(Terrain.ATLAS_PATH)
	surface.shader=preload("basin.gdshader")
	if OS.has_feature("editor") and FileAccess.file_exists(path) and FileAccess.get_sha256(path)==Terrain.ATLAS_SHA:
		var tile := Image.load_from_file(path).get_region(Rect2i(832,656,16,16))
		tile.generate_mipmaps()
		surface.set_shader_parameter("turf",ImageTexture.create_from_image(tile))
		turf_verified=true
	surface.set_shader_parameter("grid",Vector4(START.x,START.y,SIDE,B))
	surface.set_shader_parameter("data_map",ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,field)))
	for z in range(-HALF,HALF,TILE):
		for x in range(-HALF,HALF,TILE):
			_chunk(x-START.x,z-START.y)

# The inherited combat floor handles the entire level plain. Keep only
# risers and elevated faces in chunk collision so a shot or footstep has
# a single ground receiver even across chunk seams.
func _chunk(cx:int, cz:int) -> void:
	super._chunk(cx,cz)
	var tile := get_child(-1) as MeshInstance3D
	var body := tile.get_child(0) as StaticBody3D
	tile.layers |= preload("res://scripts/mechanic_lab_impact_marks.gd").TERRAIN_LAYER
	var faces := PackedVector3Array()
	for i in range(0,indices.size(),3):
		var a := verts[indices[i]]
		var b := verts[indices[i+1]]
		var c := verts[indices[i+2]]
		var top := maxf(a.y,maxf(b.y,c.y))
		if top > 0.0:
			# Give the capsule continuous support on quarter-block treads.
			# Only the collision face slopes. Keep the visible blocks and
			# the high cliff barrier vertical, with no custom player physics.
			var bottom := minf(a.y,minf(b.y,c.y))
			if is_equal_approx(top-bottom,B*.25):
				var toe := normals[indices[i]] * (B*.4)
				if a.y==bottom:a+=toe
				if b.y==bottom:b+=toe
				if c.y==bottom:c+=toe
			faces.append(a)
			faces.append(b)
			faces.append(c)
	if faces.is_empty():
		body.free()
	else:
		var hull := body.get_child(0).shape as ConcavePolygonShape3D
		hull.set_faces(faces)
		# Match the lab's receiver paths for raised ground slams and decals.
		body.get_child(0).name = "Collision"
		body.reparent(self)
		tile.reparent(body)
		tile.name = "Mesh"
		tile.layers |= 1 << preload("res://scripts/mechanic_lab_arena_fixtures.gd").FIRST_CAP_DECAL_BIT
