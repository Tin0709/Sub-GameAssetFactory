extends MultiMeshInstance3D
## Preserve lit asphalt beyond the dynamic light budget and add a local mist core.
var receivers=[]
var halo=ShaderMaterial.new()

func build(plan):
	var grid=Image.create(128,64,false,Image.FORMAT_RG8)
	grid.fill(Color.BLACK)
	var points=[]
	for lamp in plan.streetlamps:
		var at=lamp.position
		points.append(at+Vector3.UP*.19)
		var center=Vector2(at.x+352.,at.z+64.)*.25
		var base=Vector2i(center)
		for z in range(base.y-3,base.y+4):
			for x in range(base.x-3,base.x+4):
				var offset=(Vector2(x+.5,z+.5)-center)*32.
				grid.set_pixel(x,z,Color((128.+roundf(offset.x))/255.,(128.+roundf(offset.y))/255.,0.))
	var texture=ImageTexture.create_from_image(grid)
	receivers=[plan.clay,plan.terrain.mat,plan.terrain.park]
	for material in receivers:material.set_shader_parameter("fixture_grid",texture)
	# Downtown arms already bake their pools in street_kit. Add only a mist core.
	for pole:Vector2 in plan.pole_positions:
		if pole.x< -40. or pole.x>63. or pole.y< -22.:continue
		var along:=Vector2(0,-1) if pole.y>25. else Vector2(.52,.854)
		var point=pole+along*2.51
		points.append(Vector3(point.x,5.875,point.y))
	halo.shader=preload("halo.gdshader")
	var mesh=QuadMesh.new()
	mesh.size=Vector2(5.1,4.72)
	mesh.material=halo
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=points.size()
	for i in points.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
	multimesh=mm
	extra_cull_margin=3.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func dim(power:float,evening:=0.):
	visible=power>.001
	halo.set_shader_parameter("energy",power)
	halo.set_shader_parameter("evening",evening)
	for material in receivers:material.set_shader_parameter("grid_energy",power*(1.+evening*2.1))
