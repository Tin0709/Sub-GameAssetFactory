extends "res://scenes/dev/first_morning/valley.gd"
## Inherit the block mesher, collision and field encoding used by First Morning.
const Layout = preload("layout.gd")
const Hollow=preload("hollow_layout.gd")
const HALF := 144
var include_town:=false
var east:int:
	get:return 336 if include_town else HALF
var width:int:
	get:return HALF+east
const N := HALF*2
const CLIFF := 6.0
const HALF_BLOCK := B * 0.5
const RIM_HEIGHT := 3.0 * HALF_BLOCK
var distances := PackedFloat32Array()
var turf_verified := false

func _distance_field() -> void:
	# Two chamfer sweeps out from the continuous flat floor. This avoids testing
	# every mountain column against every segment of the spline.
	var edge := Layout.perimeter()
	var town:=Layout._smooth(Hollow.RIM,true) if include_town else PackedVector2Array()
	distances.resize(width*N)
	distances.fill(500.)
	for z in N:
		for x in width:
			var p:=(Vector2(x,z)+Vector2.ONE*(.5-HALF))*B
			if (p.x<82. and Geometry2D.is_point_in_polygon(p,edge)) or (include_town and p.x>97. and Geometry2D.is_point_in_polygon(p,town)):
				distances[x+width*z]=0.
	# Cut two distinct passes through the ridge, retaining the spur between them.
	for route in ([Hollow.HIGHWAY,Hollow.TRAIL] if include_town else []):
		var span:=8. if route==Hollow.HIGHWAY else 4.8
		for j in range(1,5):
			var a:Vector2=route[j-1]
			var b:Vector2=route[j]
			var bounds:=Rect2(a,Vector2.ZERO).expand(b).grow(span+B)
			for z in range(floori(bounds.position.y/B),ceili(bounds.end.y/B)):
				for x in range(floori(bounds.position.x/B),ceili(bounds.end.x/B)):
					var p:=(Vector2(x,z)+Vector2.ONE*.5)*B
					if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<span*span:
						distances[x+HALF+width*(z+HALF)]=0.
	for step in [1,-1]:
		for j in range(1,N-1):
			var z:int = j if step>0 else N-1-j
			for i in range(1,width-1):
				var x:int = i if step>0 else width-1-i
				var k := x+z*width
				var prev:int = k-step*width
				var straight := minf(distances[k-step],distances[prev])+B
				var diag := minf(distances[prev+1],distances[prev-1])+B*sqrt(2.)
				distances[k]=minf(distances[k],minf(straight,diag))

func outside(p: Vector2) -> float:
	var x := floori(p.x/B)+HALF
	var z := floori(p.y/B)+HALF
	return distances[x+z*width] if x>=0 and x<width and z>=0 and z<N else INF

func on_paving(p:Vector2)->bool:
	return include_town and p.x>60. and Hollow.on_paving(p)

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
		for x in range(-HALF,east):
			var p := Vector2(x+.5,z+.5)*B
			var d := outside(p)
			var a := hills.get_noise_2d(p.x,p.y)
			var b := patches.get_noise_2d(p.x,p.y)
			var h := 0.
			if d>0.:
				# Three half-block terraces with roughly two blocks of tread each.
				h=minf(RIM_HEIGHT, floorf((d+B)/(2.*B))*HALF_BLOCK)
				if d>=CLIFF:
					var rise := smoothstep(CLIFF,Layout.RIDGE,d)
					h=4.15+rise*(14.+a*7.+b*2.)
					h-=smoothstep(Layout.RIDGE,Layout.RIDGE+10.+4.*a,d)*29.
					h=roundf(h/B)*B
				if d>39.:h=-15.
			var k := offset(x,z)
			# Shared mesher and shaders store four units per block. Only write
			# even values, including the far side of the mountains below zero.
			field[k]=80+2*clampi(roundi(h/HALF_BLOCK),-40,87)
			field[k+2]=clampi(roundi(136.+a*95.+b*46.-minf(d*12.,98.)),0,255)
			field[k+3]=clampi(roundi(140.+a*55.+b*52.),0,255)
	var routes:=Layout.trails()
	if include_town:
		routes.append(Layout._smooth(Hollow.TRAIL.slice(0,5),false))
		routes.append(Layout._smooth(Hollow.HIGHWAY.slice(0,3),false))
	for path in routes:
		for i in range(1,path.size()):
			var n := ceili(path[i].distance_to(path[i-1])/.43)
			for j in n:
				var p := path[i-1].lerp(path[i],float(j)/n)
				var path_width := 1.20+patches.get_noise_2d(p.x,p.y)*.72
				if path==routes[0]:path_width*=smoothstep(-1.,6.,minf(p.distance_to(path[0]),p.distance_to(path[-1])))
				for z in range(floori(p.y/B)-3,floori(p.y/B)+4):
					for x in range(floori(p.x/B)-3,floori(p.x/B)+4):
						var k := offset(x,z)+1
						var dist := p.distance_to(Vector2(x+.5,z+.5)*B)
						field[k]=maxi(field[k],roundi(255.*(1.-smoothstep(path_width-.76,path_width+.79,dist))))

func build(root_path:String) -> void:
	_survey()
	var path := root_path.path_join(Terrain.ROOT).path_join(Terrain.ATLAS_PATH)
	surface.shader=preload("basin.gdshader")
	surface.set_shader_parameter("rim_height",RIM_HEIGHT)
	if OS.has_feature("editor") and FileAccess.file_exists(path) and FileAccess.get_sha256(path)==Terrain.ATLAS_SHA:
		var tile := Image.load_from_file(path).get_region(Rect2i(832,656,16,16))
		tile.generate_mipmaps()
		surface.set_shader_parameter("turf",ImageTexture.create_from_image(tile))
		turf_verified=true
	surface.set_shader_parameter("basin_grid",Vector4(START.x,START.y,SIDE,B))
	surface.set_shader_parameter("data_map",ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,field)))
	for z in range(-HALF,HALF,TILE):
		for x in range(-HALF,east,TILE):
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
			# PineSteps handles vertical risers. Collision matches the rendered faces.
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
