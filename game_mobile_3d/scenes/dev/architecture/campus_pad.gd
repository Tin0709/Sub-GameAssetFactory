extends RefCounted
## The old county strip is only 34 m wide. Use a wider bay on the far
## side of its barrier for civic and industrial review, still in MainStreet.
const CENTER=Vector3(-162.,0.,61.)
const Lawn=preload("../world/plot_shade.gd")

static func applies(lot:String)->bool:
	return lot=="Mill-M" or lot.begins_with("SV-")

static func deck(p):
	p.wall(CENTER.x,-.5,CENTER.z,96.,1.,106.)
	for s in [-1,1]:
		p.wall(CENTER.x+s*47.75,3.,CENTER.z,.5,7.,106.)
		p.wall(CENTER.x,3.,CENTER.z+s*52.75,96.,7.,.5)
	# The skirting visually continues beyond the walkable floor.
	p.box(-162.,-.654,61.,110.,1.,154.,"71804e")

static func landscape(p,b):
	# Keep the contact chart in the standard 96 × 96 page and fit the
	# isolated apron around the actual shell, including loading doors.
	var shade=Lawn.new()
	shade.review_floor(b)
	var lawn=b.get_node("ReviewLawn")
	lawn.scale=Vector3(3.,1.,3.)
	# Continue below the county terrain beyond the edges of the test bay.
	# Keep plot-space texels the same size as on the instrumented lawn.
	lawn.mesh.size=Vector3(164.,.19,164.)
	shade.page.fill(Color.BLACK)
	shade.rect(Vector2.ZERO,Vector2(b.width,b.depth)/3.,0.,.72,.85)
	lawn.material_override.set_shader_parameter("contact",ImageTexture.create_from_image(shade.page))
	var old=p.sectors
	var save=p.frame
	p.sectors={}
	p.frame=Transform3D.IDENTITY
	var w=b.width
	var d=b.depth
	var clinic=b.address=="Mill-M"
	var front=8.6 if clinic else 12.5
	var left=w+2.4
	var right=w+(8.6 if clinic else 5.01)
	var rear=d+5.61
	var apron="b0a798" if clinic else "9b9688"
	p.patch((right-left)*.5,(d-rear)*.5,left+right,d+rear,apron,-.017)
	p.patch((right-left)*.5,d+front*.5,left+right,front,apron,-.017)
	p.patch((right-left)*.5,d+front+4.,left+right,8.,"67696a",-.015)
	var x=-left+4.
	while x<right:
		p.box(x,-.014,d+front*.5,.034,.008,front,"7f7a6f")
		x+=4.
	for z in [1.95,5.41]:
		if z<front:p.box((right-left)*.5,-.012,d+z,left+right,.014,.042,"776e60")
	if clinic:
		for j in 6:p.box(0,-.009,d+front+.97+j*1.22,3.72,.024,.446,"ebdcb9")
		for dx in [-1.,1.]:
			p.box(dx*2.23,-.011,d+front*.53,.132,.016,front*.94,"8b5448")
			p.box(w+4.3,-.011,5.25+dx*1.764,8.4,.016,.156,"9f5443")
	else:
		for s in [-1.,1.]:
			p.box(b.entrance+s*2.12,-.009,d+front*.5,.127,.024,front-.41,"dfb25c")
		if b.address=="SV-W":
			for x0 in [1.2,6.8]:p.box(x0,-.009,d+front*.5,.143,.024,front-.41,"dfb25c")
	var pieces=[]
	for batch in p.sectors.values():pieces.append_array(batch)
	p.sectors=old
	p.frame=save
	var mm=MultiMesh.new()
	mm.mesh=BoxMesh.new()
	mm.mesh.material=p.clay
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.instance_count=pieces.size()/2
	for i in mm.instance_count:
		mm.set_instance_transform(i,pieces[i*2])
		mm.set_instance_color(i,pieces[i*2+1])
	var surface=MultiMeshInstance3D.new()
	surface.name="ReviewApron"
	surface.multimesh=mm
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(surface)
