extends "res://scenes/dev/art_direction/blockwork.gd"
## Staging only, in the windmill's local block coordinate system.

func build_bank()->void:
	batch("Bank")
	var heights:=[.5,1.,2.,2.,3.,3.,3.,3.,2.,1.,1.,.5]
	for i in heights.size():
		var x:=i-6.5
		var h:float=heights[i]
		var z:float=-5.+[.5,0.,-.5,0.][i%4]
		for row in 3:
			var level:=h
			if row==1:level+=minf(2.,h)
			if row==2:level=minf(2.,h)
			var depth:=2. if row==0 else 1.5
			var mid:=z if row==0 else z-1.75-1.5*(row-1)
			box(x,-.1,mid,1.,level+.03,depth,"465970" if (i+row)%3 else "46556d")
			box(x,level-.07,mid,1.,.13,depth,"688444")
			hit(x,-.1,mid,1.,level+.16,depth)
			for j in 3:
				var w:=.075+.012*j
				var tuft:=.12+.06*((i+j*2+row)%4)
				box(x-.28+.23*j,level+.06,mid+.24*sin(i+j*4.),w,tuft,w,"92ad4b" if j==1 else "6d953b")

func build(hay:Mesh,with_bank:=true)->Node3D:
	world=Node3D.new()
	world.name="Yard"
	var body:=StaticBody3D.new()
	body.name="Solids"
	world.add_child(body)
	var stone:=ShaderMaterial.new()
	stone.shader=preload("res://scenes/dev/wilderness/hearth.gdshader")
	mat=stone
	if with_bank:build_bank()
	batch("GrainBins")
	for c in [Vector2(-2.49,1.69),Vector2(-3.2,1.72),Vector2(-2.91,2.44)]:
		box(c.x,-.04,c.y,.61,.72,.61,"b57a35")
		box(c.x,.58,c.y,.625,.054,.625,"704626")
		box(c.x,.68,c.y,.61,.035,.61,"58311d")
		for s in [-1.,1.]:
			box(c.x+s*.246,.68,c.y,.118,.096,.61,"d19948")
			box(c.x,.68,c.y+s*.246,.374,.096,.118,"c38b3a")
		hit(c.x,0.,c.y,.61,.776,.61)
	flush()
	if hay:
		var straw:=hay.surface_get_material(0) as BaseMaterial3D
		if straw:straw.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		for c in [Vector3(2.15,0.,1.10),Vector3(1.05,0.,4.85)]:
			var bale:=MeshInstance3D.new()
			bale.mesh=hay
			bale.position=c
			world.add_child(bale)
			hit(c.x+.5,0.,c.z+.5,1.,1.,1.)
	return world
