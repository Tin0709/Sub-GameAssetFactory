extends "res://scenes/dev/eastgate/anchors.gd"

func build(k:int) -> Node3D:
	style=k
	world=Node3D.new()
	world.name="Eastgate"
	var body:=StaticBody3D.new()
	body.name="Solids"
	world.add_child(body)
	mat=ShaderMaterial.new()
	mat.shader=Weathered
	glazing_mat=StandardMaterial3D.new()
	glazing_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing_mat.albedo_color=Color("8db5be33")
	glazing_mat.roughness=.23
	glazing_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	rng.seed=22577
	structure()
	outer_shell()
	shops_along_gallery()
	back_rooms()
	north_anchor()
	department_store()
	gallery()
	var interior_material:=mat
	outdoors()
	flush()
	mat=interior_material
	occlusion(body)
	print("EASTGATE shops=",shop_count," lights=",bulbs.size()," parts=",chunks.size()," solids=",body.get_child_count())
	return world

func occlusion(body:Node) -> void:
	# Two local contact maps, selected by world elevation. Material batches
	# remain shared, also on shelves with repeated geometry.
	var im:=Image.create(1560,1440,false,Image.FORMAT_R8)
	im.fill(Color.BLACK)
	for sh:CollisionShape3D in body.get_children():
		var size:Vector3=sh.shape.size
		var base:=sh.position.y-size.y*.5
		if size.y<.12 or absf(base-roundf(base/H)*H)>.4 or base<-.35 or base>6.:continue
		if maxf(size.x,size.z)>14. and minf(size.x,size.z)>1.:continue
		for i in range(4,0,-1):
			var extent:=Vector2(size.x,size.z)*2.+Vector2.ONE*i*.68
			var p:=Vector2(sh.position.x+15,sh.position.z+18+180*roundf(base/H))*4
			var r:=Rect2i(Vector2i(p-extent),Vector2i(extent*2)).intersection(Rect2i(0,0,1560,1440))
			if r.has_area():im.fill_rect(r,Color(.49-.107*i,0,0))
	var code:String=Weathered.code
	code=code.replace("if(p.y<.51 && contact_field.z!=0.)","float foot_h=p.y-(p.y>5.28?5.4:0.); if(foot_h>-.06 && foot_h<.54)")
	code=code.replace("(p.xz-contact_field.xy)*contact_field.z+.5","(p.xz+vec2(15.,p.y>5.28?198.:18.))/vec2(390.,360.)")
	code=code.replace("smoothstep(.035,.51,p.y)","smoothstep(.035,.51,foot_h)")
	code=code.replace("axis.y>.98 && p.y>=0. && p.y<.04","false")
	code=code.replace("moss*.79","moss*.28").replace("patina*.66","patina*.26").replace("base*=1.-mask*mix(.44,1.,axis.y);","base*=1.-mask*mix(.57,1.55,axis.y);")
	var local_shader:=Shader.new()
	local_shader.code=code
	mat.shader=local_shader
	mat.set_shader_parameter("contact",ImageTexture.create_from_image(im))

func outdoors() -> void:
	level=0
	origin()
	part("grounds")
	finish=FinishType.ASPHALT
	box(180,-.22,110,480,.219,340,"666067")
	finish=FinishType.WALK
	box(180,-.1,149,83,.105,10,"bdb2a4")
	for x in [75,285]:box(x,-.1,139,145,.105,12,"bdb2a4")
	for x in [-4,364]:box(x,-.1,72,8,.105,126,"bdb2a4")
	finish=FinishType.PLAIN
	for x in [-60,420]:hit(x,0,110,.5,12,340)
	for z in [-60,280]:hit(180,0,z,480,12,.5)
	for x in [32.5,180.,327.5]:
		var z:=0. if x==180 else 12.
		part("outside")
		for s in [-1.,1.]:
			freight_box(x+6*s,z-5,1.76,2)
			for j in 4:freight_box(x+9*s,z-3-j*2,1.5,1+j%2)
			barrier(x+3.8*s,0,z-1.,.26,1.2,.26,BRONZE)
			for i in 4:box(x+5*s,.01,z-7.-4*i,.15,.02,3.,GOLD)
		scatter(x,z-7.,24,4.)
		bulb(x,3.,z-1.4)
	part("facade")
	box(180,8.17,144.48,26.,.55,.84,TEAL)
	logo("EASTGATE",180,7.64,145.4,.57,IVORY)
	box(180,7.12,145.,29.,3.94,.65,TEAL)
	for y in [7.24,10.83]:box(180,y,145.36,29.1,.12,.17,BRONZE)
	for x in [158.,202.]:
		for i in 6:
			var px:float=x-10.+4*i
			box(px,0,144.31,.56,10.95,.61,STONEWORK)
			for j in 4:box(px,1.3+j*2.,144.66,.6,.12,.14,TRIM)
			if i%2:ivy(Vector3(px,10.,144.91),15,1.3)
		for y in [.28,6.,10.7]:box(x,y,144.32,26.,.44,.73,TRIM)
	part("canopy")
	box(180,4.64,147,31.,.48,6.,TEAL)
	box(180,4.82,150,31.1,.115,.14,BRONZE)
	for x in [166,171,189,194]:
		arcade_column(x,149)
		ivy(Vector3(x-.3,4.59,149.55),8)
	part("canopy")
	for i in 8:
		var x:=169.5+i*3
		box(x,4.55,148,1.34,.14,.36,GLOW)
		bulb(x,4.,148,"ffd79b",3.,6.)
	for s in [-1,1]:
		var x:float=180+s*22
		part("outside")
		island(x,148,1.54)
		bench_row(x+3*s,148,3.,PINE)
		soda(x,145.6)
		for j in 4:barrier(180+s*(5.+j*2),0,153,.26,.97,.26,"cf8a3d")
		trolley(x-s*5,149)
		scatter(x,151,19)
	part("outside")
	for j in 12:box(175.6+.8*j,.005,162,.49,.012,15.4,IVORY)
	for row in 4:
		for section in 4:
			var x0:float=-6.+section*96
			var z:float=195+19*row
			part("outside")
			for i in 29:
				var x:float=x0+3*i
				finish=FinishType.PAINT
				box(x,.002,z,.09,.01,11.,IVORY)
				finish=FinishType.PLAIN
				if i==28:continue
				for side in [-1.,1.]:
					box(x+1.5,0,z+side*.64,1.8,.145,.2,"b6a99a")
					if rng.randf()<.047:automobile(x+1.5,z+side*3.1,FINISHES[(i+row)%8])
			for dx in [-3.,87.]:
				box(x0+dx,0,z,5.,.12,12.,"717843")
				for j in 8:grass_patch(x0+dx+rng.randf_range(-1.8,1.8),z+rng.randf_range(-5.,5.),.83,false)
			for px in [-3.,87.]:
				for j in 3:
					var x:float=x0+px
					var zz:float=z+j*3.3-3.4
					for k in 7:
						var h:=rng.randf_range(.39,1.13)
						box(x+rng.randf_range(-1.5,1.5),.12,zz+rng.randf_range(-1.3,1.3),.81,h,.74,LEAF[k%4],.095)
			post(x0+42,0,z,.16,6.8,DARK)
			box(x0+42,6.8,z,2.82,.3,.57,STEEL)
			hit(x0+42,0,z,.44,6.8,.44)
			if row==0:
				box(x0+42,4.,z+.18,1.22,1.4,.18,TEAL)
				logo(["A","B","C","D"][section],x0+42,4.27,z+.29,.16,TRIM)
	for z in [195,233]:
		for x in [81.,177.,273.]:
			part("plant")
			oak(x,z,.86,x+z)
			part("outside")
			trolley(x+4,z+6.7)
			scatter(x+4,z+6.7,26,3.6)
	for i in 16:
		var x:=8.+i*23.
		part("outside")
		island(x,177,2.)
		if absf(x-180.)>10:oak(x,180,1.1,i*.532)
	for x in [-45,405]:
		for i in 12:oak(x,-14+i*24,.98,i*1.72)
	part("outside")
	for i in 24:
		var x:=13+i*14
		for z in [133.,145.]:
			if absf(x-180.)>38:grass_patch(x,z,.95,true)
	for i in 5:
		freight_box(198.+i,151,.86,1,i%2==0)
