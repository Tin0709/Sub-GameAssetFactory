extends RefCounted
## A broad mountain laurel and a lower, spreading companion. Mesh dimensions
## use leaf pixels, 16 per block. The original centre and feet stay fixed.
const Cover = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/forest_cover_grass.gd")
const Plains = preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/plains_ground_planting.gd")
const SPRIG := [
	".........233....","........2443....","...23...2332....","..3432.222...23.",
	".24332222..23443",".22332212224332.","...22211233322..",".....2112222....",
	"..233211..233...","23443211234432..","2333221123332...","..2221112222....",
	".....21122......",".....2112.......","......112.......","......112......."
]
const DRAPE := [
	"0111111111111110","1111111111111111","1111111111111111","1111111111111111",
	"1111111111111110","0111111111111110","0111111111111111","1111111111111111",
	"1111101111111110","1111100111111110","0111000111101110","0111000011100111",
	"0011000011000111","0011000011000011","0001000010000000","0001000000000000"
]
const PALETTE := [
	[0x49683e,0x5b7c45,0x698947,0x7d994e,0x91a950],
	[0x49643a,0x5d783e,0x738d45,0x879d4e,0xa2b65e],
	[0x40663d,0x547949,0x62854d,0x76974f,0x90aa5b],
	[0x42623c,0x557646,0x69894e,0x7a9951,0x95b05d]
]
const ATLAS_SIZE := Vector2(160,128)
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uv := PackedVector2Array()
var _motion := PackedFloat32Array()
var _triangles := PackedInt32Array()
var _origin: Vector3
var _variant: int

static func grow(bundle, species, first: int) -> Dictionary:
	# Register one dedicated plant material before the viewer binds wind,
	# cloud lighting, edge coverage, lanterns and the near-player cutout.
	var atlas := _atlas()
	var mat := Cover.plant_material(bundle,atlas)
	mat.set_shader_parameter("tinted_grass",false)
	mat.set_meta("plains_shrub",true)
	mat.set_meta("plains_foliage_transmission",.06)
	mat.set_meta("plains_foliage_color_mips",Plains._foliage_color_mips(atlas))
	bundle.materials.append(mat)
	var result := {}
	for index in 2:
		var source: Mesh = bundle.meshes[species[first+index]]
		var form := new()
		var mesh := form._make(source.get_aabb(),index,mat)
		var asset := "Creek | Mountain laurel %d"%index
		bundle.meshes[asset]=mesh
		species.append(asset)
		result[first+index]=[source,mesh]
	return result

static func _atlas() -> Image:
	# Shoulders, skirts and new growth use the same palette. Four pixels
	# of padding keep dark fringe texels out of the adjacent top surfaces.
	var atlas := Image.create_empty(160,128,false,Image.FORMAT_RGBA8)
	for row in 4:
		for col in 5:
			var side := 16 if col>=3 else 24
			var tile := Image.create_empty(side,side,false,Image.FORMAT_RGBA8)
			if col==4:
				for y in 16:
					for x in 16:
						var mark: String = SPRIG[y][x]
						if mark!=".":tile.set_pixel(x,y,Color.hex((PALETTE[row][int(mark)]<<8)|255))
			else:
				_leaf_tile(tile,row,col,side)
			for y in range(-4,28):
				for x in range(-4,28):
					atlas.set_pixel(32*col+x+4,32*row+y+4,tile.get_pixel(clampi(x,0,side-1),clampi(y,0,side-1)))
	atlas.fix_alpha_edges()
	return atlas

static func _leaf_tile(tile: Image, row: int, col: int, side: int) -> void:
	var colors := PackedColorArray()
	for rgb: int in PALETTE[row]:colors.append(Color.hex((rgb<<8)|255))
	tile.fill(colors[1])
	# A dark vein under each overlapping blade. Keep the points of light
	# grouped in pairs so the canopy reads in clumps as the camera moves.
	var cells := side/4
	for i in cells*cells:
		var bits := hash(Vector3i(row,col,i+39))
		var x := (i%cells)*4+((bits>>3)&3)
		var y := (i/cells)*4+((bits>>7)&3)
		var dx := 1 if bits&1 else -1
		var shade := 1+((bits>>10)%3)
		var width := 4+((bits>>14)&1)
		for j in width:
			var u := posmod(x+j*dx,side)
			var v := posmod(y-int(j>=width-2),side)
			tile.set_pixel(u,v,colors[shade])
			if j<width-1:tile.set_pixel(u,(v+1)%side,colors[shade-1])
			if j==1 or j==2:tile.set_pixel(u,posmod(v-1,side),colors[shade+1])
	# Keep solid corners where shoulders meet. A few recessed veins on the
	# cap and short cuts in the bottom pixels break up the outside edge.
	for i in side/3:
		var bits := hash(Vector3i(i+8,col,row))
		var x := 2+bits%(side-5)
		var y := 2+(bits>>5)%(side-4)
		tile.set_pixel(x,y,colors[0])
		tile.set_pixel(x+1,y,colors[1])
	for y in side:
		var gain := 1. if row%2==1 else 1.06-.24*smoothstep(.27,.98,float(y)/side)
		for x in side:
			var value := tile.get_pixel(x,y)
			if col==3:
				if DRAPE[y][x if row==0 else 15-x]=="0":value.a=0.
			elif row%2==0 and y>=side-3:
				var fringe := hash(Vector3i((x+col)/3,col,row))&7
				if y>=side-maxi(0,fringe-4):value.a=0.
			tile.set_pixel(x,y,value*Color(gain,gain,gain,1.))

func _make(bounds: AABB, index: int, mat: ShaderMaterial) -> ArrayMesh:
	_variant=index
	_origin=bounds.get_center()
	_origin.y=bounds.position.y
	# Interlock the shoulders by several pixels all the way to the skirt.
	# Keep the centre and each of the two side roots inside the footprint.
	if index==0:
		_mound(Vector2(-5,-4),Vector2(23,22),21,Vector2(-1,-1),0,0b1001)
		_mound(Vector2(7,-2),Vector2(19,19),15,Vector2(1,0),1,0b0011)
		_mound(Vector2(-1,8),Vector2(22,18),11,Vector2(1,1),2,0b1110)
		_shoot(Vector3(-8,17,-9),Vector3(-7,11,2))
		_shoot(Vector3(-3,18,-3),Vector3(5,8,5))
		_shoot(Vector3(11,12,-3),Vector3(8,9,-4))
		_shoot(Vector3(-5,8,12),Vector3(-8,7,4))
	else:
		_mound(Vector2(1,2),Vector2(20,21),15,Vector2(-1,1),0,0b1101)
		_mound(Vector2(11,-3),Vector2(16,16),10,Vector2(1,-1),2,0b0111)
		_shoot(Vector3(-3,11,4),Vector3(-7,9,-3))
		_shoot(Vector3(3,12,5),Vector3(3,9,7))
		_shoot(Vector3(13,7,-5),Vector3(7,7,-3))
	var roots := PackedVector2Array()
	roots.resize(_points.size())
	roots.fill(Vector2(_origin.x,_origin.z))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_points
	arrays[Mesh.ARRAY_NORMAL]=_normals
	arrays[Mesh.ARRAY_TEX_UV]=_uv
	arrays[Mesh.ARRAY_TEX_UV2]=roots
	arrays[Mesh.ARRAY_CUSTOM0]=_motion
	arrays[Mesh.ARRAY_INDEX]=_triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(0,mat)
	return mesh

func _mound(center: Vector2, size: Vector2, h: float, lean: Vector2, tile: int, exposed: int) -> void:
	var foot := PackedVector3Array()
	var rim := PackedVector3Array()
	var top := PackedVector3Array()
	for dir: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var a := center+dir*(size*.5-Vector2(3,3))
		var b := center+lean+dir*size*.5
		var c := b-dir*Vector2(3,3)
		foot.append(Vector3(a.x,0.,a.y))
		rim.append(Vector3(b.x,h-4.,b.y))
		top.append(Vector3(c.x,h,c.y))
	_face(top[0],top[1],top[2],top[3],tile,1)
	for i in 4:
		var j := (i+1)%4
		var pattern := (tile+i)%3
		_face(top[j],top[i],rim[i],rim[j],pattern,1)
		_face(rim[j],rim[i],foot[i],foot[j],pattern,0)
		if (exposed&(1<<i))==0:continue
		# A cape starts behind the shoulder. Even its shortest lobe
		# intersects the crown before bending out over the side.
		var along := (top[i]-top[j]).normalized()
		var away := Vector3.DOWN.cross(along)
		var bits := hash(Vector3i(i,tile,_variant))
		var a := (top[i]+top[j])*.5-away+Vector3.DOWN*.35+along*float((bits&3)-1)
		var b := a+away*(8.+float((bits>>3)&1))+Vector3.DOWN*minf(h-1.,10.+float((bits>>7)&3))
		var spread := along*minf(8.,(top[i]-top[j]).length()*.66)
		var tip := b+along*float(((bits>>9)&3)-1)
		_face(a-spread,a+spread,tip+spread*.88,tip-spread*.93,3,0)

func _shoot(foot: Vector3, rise: Vector3) -> void:
	var step := rise.cross(Vector3.UP).normalized()*7.
	var tip := foot+rise
	_face(tip-step,tip+step,foot+step,foot-step,4,1)

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: int, lit: int) -> void:
	var offset := _points.size()
	# Side leaves face partly up into the sky. Keep the sheltered foot
	# dark in the atlas while redirecting light into the outer sprays.
	var normal := ((d-a).cross(b-a)).normalized()
	if normal.y<.75:
		normal=Vector3(normal.x,maxf(.87,normal.y),normal.z).normalized()
	var pixel := Vector2(4+32*col,4+32*(_variant*2+lit))
	var extent := Vector2(16,16) if col>=3 else Vector2((b-a).length(),(d-a).length()).round().clamp(Vector2.ONE,Vector2(24,24))
	if lit==0 and col!=3:pixel.y+=24.-extent.y
	var height := 1.85 if _variant==0 else 1.55
	var points := [a,b,c,d]
	var corners := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
	for i in 4:
		var point: Vector3 = points[i]/16.
		_points.append(_origin+point)
		_normals.append(normal)
		_uv.append((pixel+extent*corners[i])/ATLAS_SIZE)
		_motion.append_array(PackedFloat32Array([minf(1.,point.y/height),height,0.,.66]))
	_triangles.append_array(PackedInt32Array([offset,offset+1,offset+2,offset,offset+2,offset+3]))
