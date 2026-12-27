extends RefCounted
## Miller & Sons cutaway van. Local +Z is the short bonnet. The fixed
## geometry joins the district's street sectors and their contact field.
const CAB="b44330"
const SHADE="79352c"
const IVORY="f2e2bd"
const GOLD="efa639"
const RUBBER="252630"
const STEEL="697579"
const CHROME="c1c6b9"
const WINDOW="365162"
const DECK=-.037

static func build(p):
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	# Pull clear of both the z=50 through lane and the tree at -34.65,55.08.
	p.patch(-36.5,53.275,11.,2.85,"958f84",DECK)
	for x in [-41.88,-31.12]:
		p.box(x,DECK+.004,53.31,.11,.008,2.57,"dfb459")
	p.box(-36.5,DECK+.004,54.54,10.65,.008,.11,"dfb459")
	p.place(-36.4,53.12,90.)
	p.frame=p.frame.translated_local(Vector3(0,DECK,0))
	chassis(p)
	cab(p)
	freight_box(p)
	interruption(p)
	p.place(-41.17,53.77,0.)
	p.frame=p.frame.translated_local(Vector3(0,DECK,0))
	pallet(p)
	p.place(-40.75,52.49,113.)
	p.frame=p.frame.translated_local(Vector3(0,DECK,0))
	hand_truck(p)
	p.frame=saved

static func chassis(p):
	p.shade(0,0,1.96,5.76,.71,.95)
	p.box(0,.574,-.035,1.48,.382,5.59,RUBBER)
	for side in [-1,1]:
		for axle in [-1.66,2.12]:
			var x=side*.851
			p.shade(x,axle,.343,.481,.446,1.)
			# Three courses in the tyre leave a flat tread touching the apron.
			p.box(x,.41,axle,.354,.42,.82,RUBBER)
			for h in [.1,.72]:p.box(x,h,axle,.354,.20,.54,RUBBER)
			p.box(side*1.036,.41,axle,.042,.406,.406,CHROME)
			p.box(side*1.064,.41,axle,.031,.27,.27,STEEL)
			p.box(side*1.098,.41,axle,.047,.157,.157,CHROME)
			p.box(x,.234,axle-.463,.337,.366,.053,"393638")
		p.box(side*.89,.5,.15,.273,.31,1.43,STEEL)
		p.box(side*.936,.438,1.116,.226,.123,.82,CHROME)

static func cab(p):
	var home=p.frame
	p.wall(0,1.05,1.353,1.928,2.1,1.327)
	p.wall(0,.654,2.56,1.96,1.308,1.094)
	p.box(0,.888,1.171,1.934,.704,.943,CAB)
	p.box(0,.748,2.725,1.934,.386,.327,CAB)
	p.box(0,1.05,1.797,1.938,.406,2.192,CAB)
	p.box(0,1.268,2.444,1.84,.084,.929,"c55035")
	p.box(0,1.608,1.296,1.833,.72,1.176,WINDOW)
	p.frame=home.translated_local(Vector3(0,1.628,1.925)).rotated_local(Vector3.RIGHT,-.32)
	p.box(0,0,0,1.812,.71,.14,WINDOW)
	p.box(0,.229,.072,1.698,.103,.025,"537185")
	for side in [-1,1]:
		p.box(side*.903,0,0,.106,.743,.186,CAB)
		p.box(side*.434,-.283,.081,.675,.046,.04,RUBBER)
	p.frame=home
	p.box(0,2.019,1.31,1.955,.161,1.286,IVORY)
	for side in [-1,1]:
		p.box(side*.885,1.638,.822,.159,.704,.228,CAB)
		p.box(side*.906,1.623,1.758,.077,.692,.063,RUBBER)
		p.box(side*.961,1.277,1.361,.064,.091,1.304,GOLD)
		p.box(side*.991,1.117,.946,.075,.071,.217,CHROME)
		p.box(side*.974,.913,2.12,.097,.101,1.08,SHADE)
		p.box(side*1.067,1.367,1.827,.297,.064,.068,STEEL)
		p.box(side*1.173,1.524,1.819,.109,.304,.168,RUBBER)
		p.box(side*1.173,1.537,1.729,.091,.228,.038,CHROME)
		p.box(side*.739,1.025,2.899,.449,.343,.072,RUBBER)
		p.box(side*.702,1.066,2.945,.304,.167,.043,"ffebbf")
		p.box(side*.739,.925,2.946,.358,.064,.043,GOLD)
		p.box(side*.94,1.045,2.798,.079,.106,.135,GOLD)
	p.box(0,1.018,2.904,.969,.391,.072,RUBBER)
	for y in [.871,1.017,1.163]:p.box(0,y,2.957,.944,.041,.045,CHROME)
	p.box(0,1.017,2.992,.201,.098,.043,SHADE)
	p.box(0,.654,2.929,2.029,.25,.238,CHROME)
	p.box(0,.664,3.052,1.948,.089,.045,RUBBER)
	p.box(0,.612,3.087,.35,.162,.036,"deb965")

static func freight_box(p):
	var home=p.frame
	p.wall(0,1.51,-1.096,2.113,3.02,3.614)
	p.box(0,.883,-1.097,2.124,.116,3.624,STEEL)
	p.box(0,.952,-1.097,1.983,.054,3.528,"987451")
	p.box(0,1.941,.633,2.037,2.067,.113,IVORY)
	p.box(0,1.926,-1.219,1.934,1.923,.102,"443837")
	p.box(0,2.991,-1.097,2.158,.123,3.662,CHROME)
	p.box(0,3.069,-1.097,1.983,.045,3.513,"dad3bd")
	for side in [-1,1]:
		p.box(side*.988,1.925,-1.097,.121,2.016,3.596,IVORY)
		for z in [-2.842,.644]:
			p.box(side*.992,1.954,z,.156,2.092,.126,CHROME)
			p.box(side*1.074,1.089,z,.039,.081,.103,GOLD)
		p.frame=home.rotated_local(Vector3.UP,side*PI*.5)
		livery(p,side*1.097)
		p.frame=home
		p.box(side*.918,2.99,.752,.173,.083,.069,GOLD)
		p.box(side*.926,2.99,-2.948,.173,.083,.069,CAB)
		p.box(side*.889,.652,-2.817,.291,.361,.152,RUBBER)
		p.box(side*.889,.714,-2.91,.212,.151,.063,"cf3924")
		p.box(side*.889,.566,-2.91,.212,.089,.063,IVORY)
		p.box(side*.624,.446,-2.784,.114,.357,.23,STEEL)
		p.box(side*.916,1.914,-2.807,.077,1.942,.093,STEEL)
	p.box(0,.358,-2.959,2.091,.128,.356,CHROME)
	p.box(0,.437,-2.947,1.782,.038,.317,STEEL)
	p.box(0,.715,-2.765,1.532,.222,.125,RUBBER)
	p.box(0,.716,-2.834,.387,.181,.049,"e6d9ac")
	# A partly raised roll-up door, with a recessed load behind the sill.
	p.box(0,2.604,-2.823,1.796,.675,.094,"c1bca8")
	for y in [2.292,2.503,2.714]:p.box(0,y,-2.881,1.793,.047,.053,STEEL)
	p.box(0,2.371,-2.91,.357,.063,.092,RUBBER)
	for side in [-1,1]:
		p.box(side*.442,1.481,-1.652,.847,1.004,.746,"97734e")
		p.box(side*.442,1.481,-2.033,.107,1.004,.033,"bb9c6e")
	p.frame=home.rotated_local(Vector3.UP,PI)
	carton(p,-.45,.979,2.376,"bc824a")
	carton(p,-.45,1.363,2.376,"dfae6e")
	carton(p,.403,.979,2.321,"c49968")
	p.frame=home

static func livery(p,x):
	# Hand-lettered trade panel. Each stroke spans whole pixels.
	p.box(x,1.99,1.056,3.356,.87,.035,SHADE)
	p.box(x,1.441,1.056,3.356,.111,.035,GOLD)
	p.box(x-1.141,1.99,1.079,.722,.72,.027,CAB)
	var saved=p.frame
	p.frame=saved.translated_local(Vector3(x-1.192,1.974,1.103)).rotated_local(Vector3.BACK,-.58)
	p.box(0,-.061,0,.105,.445,.034,GOLD)
	p.box(0,.172,0,.427,.136,.034,IVORY)
	p.frame=saved
	# MILLER, five pixels high.
	for stroke in [[0,0,1,5],[1,1,1,1],[2,2,1,1],[3,1,1,1],[4,0,1,5],
			[6,0,3,1],[7,1,1,3],[6,4,3,1],[10,0,1,5],[11,4,2,1],
			[14,0,1,5],[15,4,2,1],[18,0,1,5],[19,0,2,1],[19,2,2,1],[19,4,2,1],
			[22,0,1,5],[23,0,2,1],[25,1,1,1],[23,2,2,1],[24,3,1,1],[25,4,1,1]]:
		var u=(stroke[0]+stroke[2]*.5-13.)*.084
		var v=(2.5-stroke[1]-stroke[3]*.5)*.094
		p.box(x+.436+u,1.99+v,1.084,stroke[2]*.084,stroke[3]*.094,.037,IVORY)

static func carton(p,x,y,z,tone):
	p.box(x,y+.192,z,.562,.384,.475,tone)
	p.box(x,y+.385,z,.085,.011,.478,"efc78b")
	p.box(x,y+.342,z+.24,.085,.091,.018,"efc78b")
	p.box(x+.142,y+.185,z+.24,.192,.109,.016,IVORY)
	p.box(x+.132,y+.207,z+.251,.106,.021,.013,STEEL)

static func pallet(p):
	p.wall(0,.456,0,1.18,.912,1.)
	p.shade(0,0,1.23,1.06,.467,.99)
	for x in [-.519,0.,.519]:p.box(x,.054,0,.152,.108,1.069,"8c5b3d")
	for z in [-.423,-.141,.141,.423]:p.box(0,.134,z,1.231,.052,.224,"b78650")
	for side in [-1,1]:
		var saved=p.frame
		if side<0:p.frame=saved.rotated_local(Vector3.UP,PI)
		carton(p,-.294,.16,.249,"ba8e58")
		carton(p,.294,.16,.249,"dba463")
		carton(p,-.294,.544,.249,"dcb67e")
		p.frame=saved

static func hand_truck(p):
	p.wall(0,.574,-.063,.603,1.148,.658)
	p.shade(0,-.067,.626,.64,.38,1.)
	p.box(0,.036,0,.589,.072,.501,STEEL)
	p.box(0,.114,-.316,.596,.064,.061,STEEL)
	for side in [-1,1]:
		p.box(side*.264,.111,-.316,.106,.222,.222,RUBBER)
		p.box(side*.318,.111,-.316,.044,.106,.106,CHROME)
		p.box(side*.185,.623,-.287,.064,1.209,.064,CAB)
		p.box(side*.185,1.209,-.384,.086,.092,.242,RUBBER)
	for y in [.35,.733,1.06]:p.box(0,y,-.282,.367,.062,.053,CAB)
	carton(p,0,.072,0,"d7a76f")
	carton(p,0,.456,0,"bf874c")

static func interruption(p):
	# One outbreak-only batch. Low scattered goods leave the apron walkable.
	var spill=MultiMeshInstance3D.new()
	spill.name="Miller interrupted delivery"
	spill.transform=p.frame
	var parts=[
		[.27,.104,-3.572,.574,.208,.427,"be894f",.37],
		[.27,.21,-3.572,.49,.018,.354,"654332",.37],
		[.365,.215,-3.325,.565,.026,.121,"dca965",.37],
		[.175,.215,-3.82,.565,.026,.121,"cb945d",.37],
		[.741,.021,-3.67,.181,.042,.119,CAB,-.47],
		[.64,.018,-3.987,.13,.036,.189,STEEL,.16],
		[-.127,.016,-3.923,.141,.032,.245,GOLD,-.29],
		[-.623,.008,-3.513,.224,.016,.309,"ede1c1",-.64],
		[-.912,.009,-3.927,.193,.018,.269,"d6c89d",.57],
		# Lost parcel at the trolley, well clear of the through lane.
		[.893,.172,-4.978,.57,.344,.496,"ad7843",-.24],
		[.893,.353,-4.978,.482,.018,.411,"57432f",-.24],
		[.607,.368,-5.048,.226,.034,.46,"d29e62",-.24],
		[1.15,.367,-4.915,.16,.03,.412,"bb8c53",-.24],
		[.927,.397,-4.984,.139,.074,.282,"a23c2c",.12],
		[.804,.373,-4.916,.104,.028,.267,STEEL,-.26],
		[1.064,.041,-2.02,.23,.082,.324,"62703c",-.19],
		[1.104,.136,-2.081,.061,.241,.087,"828546",.12],
		[.996,.14,-2.203,.127,.279,.106,"70863c",-.28],
		[1.133,.073,-2.272,.07,.146,.087,"9d9c51",-.13],
		[.574,.009,-4.99,.263,.018,.196,"e0d9bc",-.46]]
	# A short, branching crack on the raked windshield.
	var glass=Transform3D(Basis(Vector3.RIGHT,-.32),Vector3(0,1.628,1.925))
	var cracks=[[.51,.046,.082,.073,.0],[.424,.096,.198,.023,-.53],
		[.342,.169,.031,.086,.15],[.615,.027,.18,.027,-.189],
		[.737,-.031,.121,.024,-.76],[.482,-.075,.022,.182,-.218]]
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=BoxMesh.new()
	batch.mesh.material=p.clay
	batch.instance_count=parts.size()+cracks.size()
	for i in parts.size():
		var a=parts[i]
		var basis=Basis(Vector3.UP,a[7]).scaled_local(Vector3(a[3],a[4],a[5]))
		batch.set_instance_transform(i,Transform3D(basis,Vector3(a[0],a[1],a[2])))
		batch.set_instance_color(i,Color(a[6]).srgb_to_linear())
	for i in cracks.size():
		var a=cracks[i]
		var mark=glass.translated_local(Vector3(a[0],a[1],.081)).rotated_local(Vector3.BACK,a[4])
		mark.basis=mark.basis.scaled_local(Vector3(a[2],a[3],.028))
		batch.set_instance_transform(i+parts.size(),mark)
		batch.set_instance_color(i+parts.size(),Color("9aafb2").srgb_to_linear())
	spill.multimesh=batch
	# Direct children of outbreak are road gates on the minimap.
	p.add_child(spill)
	spill.visible=p.outbreak.visible
	p.outbreak.visibility_changed.connect(func():spill.visible=p.outbreak.visible)
