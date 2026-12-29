extends "../architecture/creek/kit.gd"
## The old Willow pasture road still carries visitors to this family plot.
const ROWS=[[-3.,-1.,90],[-3.,.35,90],[-3.,2.37,84],[-3.,-2.84,93],[2.,1.94,90]]
var ground_map
func install(plan):
	name="Hale family plot"
	plan.add_child(self)
	position=Vector3(-696.5,12.5,719.5)
	ground_map=plan.terrain
	joint_span=10
	joint_origin=Vector3(5.,1.,5.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.1,1./12.,.1))
	layer="reserve"
	for i in ROWS.size():
		var row=ROWS[i]
		seat(row[0],row[1],row[2])
		preload("willow_stones.gd").place(self,i)
	for x in [-4.,4.]:
		for z in [-4.,-2.,0.,2.,4.]:
			post(x,z,false)
			if z<4.:rail(x,z+1.,90.,2.)
	for z in [-4.,4.]:
		for x in [-2.,2.]:
			post(x,z,false)
			rail(x*1.5,z,0.,2.)
	rail(0,4.,0.,4.)
	for side in [-1,1]:
		post(side,-4.,false)
		post(side,-6.,true)
		rail(side*1.5,-4.,0.,1.)
		rail(side,-5.,90.,2.)
	at(0,0,-6.,180.)
	box(0,2.67,0,2.37,.114,.183,"573e30",WOOD,.013)
	box(0,2.743,0,2.46,.044,.24,"73726a",METAL)
	box(0,2.427,0,1.778,.382,.112,"635444",WOOD,.011)
	layer="text"
	word("HALE",0,2.426,.065,.031,"e4cb95",0.)
	for side in [-1,1]:
		box(.665*side,2.42,.067,.226,.031,.015,"bb9b66",METAL)
	layer="reserve"
	# Limestone treads up to the gateway.
	for j in 5:
		seat([-.08,.11,.023,-.09,.06][j],-8.+j,[-3,4,0,-5,2][j])
		box(0,.009,0,[.77,.96,.89,1.07,.83][j],.065,.615,"857d66" if j%2 else "716e5d",STONE,.016)
	seat(-2.46,-1.36,0.)
	bouquet()
	layer="story"
	seat(2.51,2.31,0.)
	bouquet()
	finish()
	for node in layers.reserve.get_children():
		if node.multimesh.mesh==chamfer:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for key in ["text","story"]:
		for node in layers[key].get_children():node.visibility_range_end=45.
	plan.outbreak.visibility_changed.connect(sync_phase.bind(plan.outbreak))
	sync_phase(plan.outbreak)

func sync_phase(outbreak):
	layers.story.visible=not outbreak.visible

func seat(x,z,a):
	at(x,ground_map.ground(position.x+x,position.z+z)-position.y,z,a)

func post(x,z,tall):
	seat(x,z,0.)
	var height=(2.69 if tall else 1.52)-frame.origin.y
	var r=.194 if tall else .132
	box(0,height*.5-.04,0,r,height+.08,r,"6c5040",WOOD,.009,0.,true)
	box(0,.089,0,r+.065,.221,r+.065,"776f61",STONE,.011)
	if not tall:box(0,height,0,.171,.055,.174,"958165",WOOD,.007)
	hit(0,.66,0,r,1.37,r)

func rail(x,z,a,length):
	at(x,0,z,a)
	for y in [.897,1.361]:
		box(0,y,0,length-.126,.105,.076,"584734" if y<1. else "84684a",WOOD,.006)
	hit(0,.73,0,length-.11,1.25,.09)

func bouquet():
	box(0,.121,0,.184,.26,.178,"697877",METAL,.018)
	box(0,.251,0,.202,.032,.196,"bbb29a",METAL)
	for j in 5:
		var x=cos(j*2.4)*.081
		var z=sin(j*2.4)*.079
		var y=.395+(j%3)*.063
		box(x,(y+.26)*.5,z,.021,y-.25,.02,"405739",WOOD)
		box(x,y,z,.099,.069,.097,"eedfb5" if j%2 else "cc7742",CLOTH)
		box(x,y+.041,z,.046,.025,.044,"dca337",WOOD)
