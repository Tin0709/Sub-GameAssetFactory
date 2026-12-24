extends "res://scenes/dev/art_direction/blockwork.gd"
## Staging only, in the windmill's local block coordinate system.

func build(hay:Mesh)->Node3D:
	world=Node3D.new()
	world.name="Yard"
	var body:=StaticBody3D.new()
	body.name="Solids"
	world.add_child(body)
	var stone:=ShaderMaterial.new()
	stone.shader=preload("res://scenes/dev/wilderness/hearth.gdshader")
	mat=stone
	batch("Bank")
	var heights:=[1.,2.,3.,4.,4.,5.,5.,4.,4.,3.,2.,1.]
	for i in heights.size():
		var x:=i-6.5
		var h:float=heights[i]
		var z:float=-5.+[.5,0.,-.5,0.][i%4]
		box(x,-1.,z,1.,h+.94,2.,"536884" if i%3 else "556581")
		box(x,h-.06,z,1.,.13,2.,"74834a")
		hit(x,-1.,z,1.,h+1.07,2.)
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
