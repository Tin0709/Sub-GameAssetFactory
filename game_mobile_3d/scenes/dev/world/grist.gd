extends "../architecture/creek/kit.gd"
## Abandoned mill seat. The downhill side of each footing extends into
## the river terrace. Leave the original ford, channel and bed untouched.
const SHALE=["776d60","857d70","948578","807669","70695e","988f79","766e66"]
const DAMP=["475049","545044","5a5747","4e5248"]
const TOP=["758042","68703f","828849","56603a"]
const BEARING=-1.08
const Z=-4.5
var site

func install(plan):
	name="Mercer mill ruins"
	plan.add_child(self)
	position=Vector3(550.5,0.,-96.)
	site=plan.terrain
	joint_span=12
	joint_origin=Vector3(6,5,6.75)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3.ONE/12.)
	layer="walls"
	# The wheel pit sits between an outboard bearing and the old gear room.
	at(0,BEARING,Z)
	preload("grist_wheel.gd").build(self)
	box(0,0,.927,.255,.255,5.758,"573e2f",WOOD,.026)
	hit(0,-.25,0,4.23,3.9,1.34)
	for z in [-5.94,-3.05]:
		run(0,z,0.,1.27,1.03,-5.02,-1.5)
		at(0,0,z)
		box(0,-1.394,0,1.46,.223,.979,"686251",STONE,.022)
		box(0,-1.263,0,1.14,.156,.71,"503b2c",WOOD,.012)
		for side in [-1,1]:
			box(.206*side,BEARING,0,.12,.237,.45,"423a31",METAL,.012)
			box(.481*side,-1.229,0,.086,.195,.09,"65442e",METAL,.006)
		box(0,BEARING+.15,0,.543,.082,.46,"765441",METAL,.008)
	# Rubble masonry: two banks of the bearing slot, a broken east
	# return, a surviving west window and a gap in the uphill wall.
	run(-2.16,-2.39,0.,3.12,.78,-4.19,.74)
	run(1.06,-2.39,0.,.92,.78,-4.19,-.77)
	run(2.62,-2.39,0.,2.20,.78,-4.19,-.31)
	run(-4.08,-1.06,90.,3.44,.77,-4.15,2.87)
	run(-4.08,1.48,90.,1.64,.77,-2.75,.13)
	run(-4.08,2.89,90.,1.18,.77,-2.15,2.51)
	run(-4.08,3.84,90.,.72,.77,-2.15,1.94)
	run(-4.08,4.57,90.,.74,.77,-2.15,1.39)
	at(-4.08,1.48,90.)
	box(0,2.256,0,1.653,.493,.747,"83735f",STONE,.026)
	box(0,1.925,0,1.702,.164,.833,"61513b",WOOD,.016)
	hit(0,2.16,0,1.64,.66,.74)
	run(-2.66,4.58,0.,2.04,.712,-1.82,1.37)
	run(2.61,4.58,0.,2.13,.712,-1.75,.08)
	run(4.08,-1.3,90.,2.96,.746,-4.17,.42)
	run(4.08,.88,90.,1.4,.746,-2.67,-.64)
	# Mortises and the remaining charred sill define the lost floor.
	at(-4.08,0.,-1.14,90.)
	box(0,3.,0,3.24,.28,.444,"57422e",WOOD,.017)
	for j in [-1.,.32,1.41]:
		box(j,3.21,0,.204,.205,.32,"4c392d",WOOD,.01,0.,true)
	for i in 4:
		at(-3.673,0,-2.+i*.71)
		box(0,.475,0,.125,.21,.24,"473932",WOOD,.008)
	gear_room()
	rubble()
	ivy()
	rescue()
	finish()
	plan.outbreak.visibility_changed.connect(change.bind(plan.outbreak))
	change(plan.outbreak)
	for key in layers:
		for node in layers[key].get_children():
			node.visibility_range_end=165. if key=="walls" else 67.

func run(x,z,yaw,length,depth,bottom,top):
	at(x,0,z,yaw)
	var courses=ceili((top-bottom)/.419)
	var rise=(top-bottom)/courses
	hit(0,(top+bottom)*.5,0,length,top-bottom,depth)
	# Recessed core keeps light from leaking through mortar.
	box(0,(top+bottom)*.5,0,length-.04,top-bottom-.068,depth-.12,"564f45",STONE)
	for j in courses:
		var left=-length*.5
		var mid=bottom+rise*(j+.5)
		while left<length*.5-.01:
			var width=rng.randf_range(.67,1.22)
			if j%2 and left==-length*.5:width=.48
			if left+width>length*.5-.44:width=length*.5-left
			var shade=DAMP if mid< -2.55 else SHALE
			var px=left+width*.5
			box(px,mid,0,width-.009,rise-.012,depth+rng.randf_range(-.037,.052),shade[rng.randi()%shade.size()],STONE,.019 if j==courses-1 or (mid>-.9 and left==-length*.5) else 0.)
			if j==courses-1 and top>-.8 and rng.randf()<.76:
				box(px,top+.014,0,width-.027,.061,depth*.92,TOP[rng.randi()%4],STONE)
			left+=width

func rubble():
	layer="reserve"
	for pair in [[3.96,2.05],[4.57,2.38],[3.78,2.8],[4.25,3.43],[3.17,3.77],[2.64,3.18],[-2.98,3.26],[-2.57,3.54],[-4.96,3.86],[-5.1,3.21],[-3.4,-3.65],[2.57,-3.55],[3.4,-3.84]]:
		var x=pair[0]
		var z=pair[1]
		var y=site.ground(position.x+x,position.z+z)
		at(x,y,z,rng.randf_range(-31.,31.))
		box(0,-.182,0,rng.randf_range(.425,.78),.792,.49,SHALE[rng.randi()%7],STONE,.033)

func gear_room():
	# Wooden cog wheel keyed to the old axle, with missing teeth.
	at(0,BEARING,-1.23)
	var pivot=frame
	hit(0,0,0,1.97,2.,.52)
	box(0,0,0,.48,.48,.451,"563626",WOOD,.014)
	for j in 16:
		frame=pivot.rotated_local(Vector3.BACK,j*TAU/16.)
		if j%4==0:box(.493,0,0,.858,.141,.252,"794f31",WOOD,.009)
		box(.87,0,0,.206,.383,.302+.009*(j%2),"765133" if j%2 else "866344",WOOD,.011)
		if j not in [1,2,5,13]:box(1.026,0,0,.161,.126,.177,"aa8453",WOOD,.01)
	frame=pivot
	box(0,0,.338,.321,.321,.089,"433933",METAL,.01)
	# Fractured floor joists end at different lengths over the old drive.
	for i in 3:
		at(-3.68,.488,-1.95+i*.712)
		var reach=[2.63,1.76,1.11][i]
		box(reach*.5,0,0,reach,.231,.232,"60442e",WOOD,.016)
		box(reach+.08,-.05,.037,.21,.087,.091,"957553",WOOD)
		hit(reach*.5,0,0,reach,.24,.232)
	for j in 3:
		at(-3.46+j*.337,.656,-1.22)
		box(0,0,0,.324,.108,1.9-.21*j,"896444" if j%2 else "746045",WOOD,.008)
	# Runner stone resting on edge against a fragment of the sill.
	at(-2.52,-.72,1.485,24.)
	var bed=frame.rotated_local(Vector3.RIGHT,-.21)
	frame=bed
	hit(0,0,0,1.63,1.64,.412)
	for i in 12:
		frame=bed.rotated_local(Vector3.BACK,i*TAU/12.)
		# Wider outer chords meet at the rim. Stagger the front surfaces
		# slightly so adjacent sectors can overlap without flickering.
		var depth=.328+.009*(i%2)
		box(.721,0,0,.328,.467,depth,"b6a488" if i%3 else "aa9a83",STONE,.009)
		box(.47,0,0,.309,.325,depth-.019,"ad9c7e",STONE)
		box(.26,0,0,.209,.19,depth-.036,"a28f76",STONE)
		box(.593,.039,.171,.48,.026,.021,"786e5d",STONE)
		if i%3==1:box(.348,.0,.177,.286,.089,.047,"50473e",METAL)
	# Stone packing beneath the lower rim.
	at(-2.52,-1.87,1.485,24.)
	box(0,0,0,1.17,.65,.826,"756f63",STONE,.027)
	hit(0,0,0,1.17,.65,.826)

func ivy():
	layer="reserve"
	for patch in [[-4.505,2.85,-1.98,-90.,6],[-4.505,2.36,2.92,-90.,4],[-3.21,.74,-2.832,180.,6],[-2.94,1.37,4.986,0.,4],[4.493,.42,-1.796,90.,6],[-3.656,2.72,-.11,90.,3]]:
		at(patch[0],patch[1],patch[2],patch[3])
		for j in patch[4]:
			var x=.091*sin(1.74*j)
			box(x,-j*.213,.023,.314 if j<3 else .201,.242,.141,TOP[(j+2)%4],WOOD)
			if j<patch[4]-1:box(x-.215,-j*.195+.017,.085,.206,.135,.126,"526532" if j%2 else "707e3b",WOOD)
			if j<3:box(x+.264,-j*.173-.153,.101,.279,.197,.168,"56662f",WOOD)

func rescue():
	# A cache left on the last dry boards, visible from inside only.
	layer="story"
	at(-3.092,.716,-1.23,9.)
	box(0,.153,0,.521,.3,.334,"626943",METAL,.019)
	box(0,.316,0,.545,.057,.352,"818253",METAL,.009)
	for s in [-1,1]:
		box(s*.186,.27,.18,.058,.147,.027,"393b31",METAL)
		box(s*.093,.374,0,.022,.061,.03,"413d30",METAL)
	box(0,.407,0,.206,.022,.032,"504e3e",METAL)
	box(0,.158,.17,.124,.041,.009,"e3d3af",METAL)
	box(0,.158,.171,.04,.123,.01,"e3d3af",METAL)

func change(outbreak):
	layers.story.visible=outbreak.visible

static func approach(v):
	for row in [[-93,550,551],[-92,549,551],[-91,549,551],[-90,550,551],[-89,550,552],[-88,551,552],[-87,552,552],[-86,552,552]]:
		for x in range(row[1],row[2]+1):
			var i=v.index(x,row[0])*3
			if v.land[i]>2:continue
			v.land[i]=9
			v.land[i+1]=0
			v.land[i+2]=0
