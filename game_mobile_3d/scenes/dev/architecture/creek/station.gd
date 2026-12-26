extends "res://scenes/dev/architecture/creek/forecourt.gd"
## Sycamore Fork • Red Finch #06. Independent shop and forecourt.
var canopy:=preload("res://scenes/dev/architecture/creek/cover.gd").new()
var canopy_open:=false
static var field:Image
static var irradiance:ImageTexture

func _process(dt:float)->void:
	super._process(dt)
	canopy.advance(canopy_open,dt)

static func sample_light(x:float,z:float)->Color:
	var room:=smoothstep(-.15,.21,minf(7.91-absf(x),4.-absf(z)))
	var aperture:=1.-smoothstep(5.4,7.15,absf(x))
	var sky:=.069+.86*aperture*exp(-maxf(4.-z,0.)*.41)
	var lamp:=.79+.121*cos(x*PI*.55)+.063*cos((z+2.05)*1.62)
	var glass:=aperture*(.7+.3*exp(-x*x))*(1.-smoothstep(4.,10.6,z))*smoothstep(3.81,4.54,z)
	var pool:=0.
	for px in ISLANDS:
		for dz in [14.43,19.56]:
			pool+=.57*exp(-Vector2((x-px)*.344,(z-dz)*.339).length_squared())
	return Color(sky,lamp,glass+pool,room)

func build()->void:
	name="RedFinch"
	begin()
	paving()
	store()
	equipment()
	inside()
	stamp=false
	remnants()
	finish()
	plants.planting=plant_beds
	plants.setup(self)
	if not field:
		field=ambient.bake(sample_light)
		irradiance=ImageTexture.create_from_image(field)
	mat.set_shader_parameter("irradiance",irradiance)
	mat.set_shader_parameter("use_zones",true)
	mat.set_shader_parameter("use_spill",true)
	mat.set_shader_parameter("spill_start",3.81)
	cover.footprint=Rect2(-8.68,-4.76,17.36,11.47)
	cover.setup(mat,[layers.roof,layers.crown,layers.ceiling,layers.sign])
	canopy.channel="canopy_reveal"
	canopy.footprint=Rect2(-10.,11.5,20.,11.1)
	canopy.setup(mat,[layers.canopy])
	condition(false)
	print("FINCH modules=",count," batches=",find_children("*","MultiMeshInstance3D",true,false).size()," colliders=",solid.get_child_count())

func plant_beds(f,stage:int)->void:
	for s in [-1,1]:
		if stage==0:
			for i in 7:
				for j in [-1,1]:
					var x:float=9*s+(i-3)*.548
					f.shrub(Vector3(x,.163,24.3+j*.527),.39+.18*sin(i*.86+3*j),i%3==0)
		else:
			for i in 13:
				f.shrub(Vector3(7.72*s+.22*cos(i*2.),.03,6.19+i*.343),.36+.25*sin(i*1.23),false)
			for i in 5:f.shrub(Vector3(s*6.6+.54,.189,16.+i*.358),.47+.12*sin(i),false)

func store()->void:
	layer="shell"
	at(0,0,0)
	box(0,-.057,0,16.01,.181,8.11,"e2d4b7",TILE)
	base(0,1.92,-3.87,15.49,3.84,.301,"c5b799",BLOCK)
	for s in [-1,1]:
		at(s*7.87,0,0,s*90.)
		base(0,1.92,0,8.05,3.84,.299,"deccaa",BLOCK)
		box(0,1.857,.21,8.08,3.742,.169,"a14a39",BRICK)
		box(0,.399,.304,8.111,.798,.057,"774034",BRICK)
		box(0,.845,.299,8.147,.114,.117,WHITE,STONE,.012)
		for x in [-3.83,3.83]:box(x,1.843,.294,.396,3.747,.279,"914330",BRICK,.018)
		box(0,2.38,.319,4.606,1.22,.157,NAVY,METAL,.029)
		word("RED FINCH",0,2.48,.429,.071,WHITE,.2)
		box(0,1.967,.411,4.59,.119,.047,GOLD,METAL)
	at(0,0,4.)
	for s in [-1,1]:
		base(s*7.025,1.695,0,1.873,3.318,.366,CLAY,BRICK,.023)
		box(s*6.98,.302,.207,1.927,.559,.138,"884434",BRICK)
		at(s*7.84,0,5.586)
		base(0,1.754,0,.351,3.51,.358,NAVY,METAL,.022)
		box(0,.457,0,.595,.943,.599,CLAY,BRICK,.026)
		box(0,.95,0,.672,.134,.652,WHITE,STONE,.021)
		at(0,0,4.)
	store_window(-6.13,-1.49)
	store_window(1.49,6.13)
	sliding_entry(0.)
	for s in [-1,1]:
		box(s*1.37,1.32,.196,.258,2.521,.087,NAVY,METAL,.011)
		for i in range(2):bollard(s*(1.88+i*3.98),1.739)
	layer="crown"
	box(0,3.411,0,15.531,.645,.386,CLAY,BRICK)
	box(0,2.834,.253,2.879,.531,.127,NAVY,METAL,.019)
	word("WELCOME",0,2.85,.332,.045,BULB,.57)
	layer="ceiling"
	at(0,0,0)
	box(0,3.37,.907,16.8,.205,10.15,WHITE,RIB,.022)
	for x in [-6.,-3.,0.,3.,6.]:
		for z in [-2.26,1.489,5.12]:
			box(x,3.244,z,1.71,.094,.422,IRON,METAL,.017)
			box(x,3.177,z,1.612,.068,.349,BULB,0,.016,1.12)
	for x in [-4.,3.9]:light(x,2.94,1.,4.2,.45)
	layer="roof"
	for i in 6:
		var w:=17.266-i*.582
		var d:=10.942-i*.608
		box(0,3.559+i*.213,.847,w,.239,d,NAVY if i%2==0 else "254a58",RIB,.022)
		box(0,3.64+i*.213,.847,w+.053,.057,d+.05,"426270",METAL,.012)
	box(0,4.761,.848,14.133,.092,7.69,"70695f",TAR,.019)
	at(-3.324,4.799,.41,180.)
	condenser()
	for x in [1.26,4.89]:
		at(x,4.782,-1.74)
		box(0,.316,0,.862,.682,.782,SILVER,RIB,.02)
		box(0,.704,0,1.102,.127,1.037,IRON,METAL,.024)
		for j in 4:box(0,.249+j*.095,.412,.61,.038,.06,INK)
	layer="sign"
	at(0,4.024,6.352)
	box(0,0,0,8.74,1.413,.228,WHITE,METAL,.058,.234)
	box(0,0,.115,8.489,1.22,.052,BIRD,METAL,.019,.166)
	word("FINCH MART",0,.054,.189,.124,WHITE,.92)
	box(0,-.517,.156,8.294,.079,.047,GOLD,0,0.,.54)
	for x in [-3.38,3.38]:box(x,.09,-.477,.163,.881,.985,IRON,METAL,.016)
