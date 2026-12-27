extends RefCounted
## Pike rear yard. Local origin is the centre of the pad at paving height.
## The open side faces +Z. All pieces use the existing street sectors.
const Rack=preload("pike_rack.gd")
const TIMBER=["897055","9e815c","91765c","79644e","a38a68"]
const STEEL="464b49"
const RUST="895037"

static func build(p):
	var saved:Transform3D=p.frame
	# Leave the bare strip in front of the drums accessible up to the lip.
	p.wall(0,.937,-.295,4.32,1.874,1.37)
	p.wall(-2.04,.72,.685,.24,1.44,.59)
	p.shade(0,-.24,4.1,1.28,.54,.38)
	screen_wall(p)
	# Five worn casings, with their weight resting on the high sidewalls.
	for row in [[-1.491,-.042,0,.03],[-1.462,-.081,1,.27],[-1.501,-.024,2,-.12],
			[-.724,-.291,0,-.15],[-.695,-.254,1,.19]]:
		flat_tire(p,row[0],row[1],row[2],row[3])
	p.frame=saved.translated_local(Vector3(.036,0,.173)).rotated_local(Vector3.UP,-.145)
	p.shade(0,0,.53,.226,.19,.93)
	for side in [-1,1]:p.box(.26*side,.039,0,.09,.078,.226,"90734e")
	# The rack's sample sits on a 200 mm shelf. Lower it onto this pad.
	p.frame=p.frame.translated_local(Vector3.DOWN*.2)
	Rack.tire(p,0.,true)
	p.frame=saved
	oil_tray(p)
	p.frame=saved

static func screen_wall(p):
	# The shorter side return shelters the stack but leaves the top open.
	for x in [-2.076,0.,2.076]:
		post(p,x,-.887,2.038)
	post(p,-2.076,.887,1.514)
	for i in 8:
		var y=.236+i*.224
		for j in 2:
			var x=-1.055 if j==0 else 1.055
			p.box(x,y,-.770,2.094,.186,.072,TIMBER[(i*3+j)%5])
		if i<6:p.box(-1.959,y,.097,.072,.186,1.662,TIMBER[(i+1)%5])
	# Two remnants of the old blue stripe and exposed fibres at the break.
	p.box(-1.31,1.580,-.727,1.584,.138,.014,"547171")
	p.box(-.396,1.563,-.727,.244,.104,.014,"547171")
	p.box(-.204,1.536,-.727,.14,.05,.014,"b79a71")
	p.box(.861,1.58,-.727,1.706,.138,.014,"4b686a")
	for x in [-2.04,2.04]:
		for y in [.236,1.804]:p.box(x,y,-.723,.053,.054,.022,STEEL)

static func post(p,x,z,height):
	p.shade(x,z,.174,.174,.24,.94)
	p.box(x,.085,z,.183,.17,.183,RUST)
	p.box(x,(height+.17)*.5,z,.162,height-.17,.162,Rack.MARINE)
	p.box(x,height+.022,z,.208,.044,.208,"73807a")

static func flat_tire(p,x,z,level,angle):
	if level==0:p.shade(x,z,.52,.52,.22,.97)
	var saved:Transform3D=p.frame
	var hub=saved.translated_local(Vector3(x,.109+.218*level,z))
	# Eight sections keep the bead open. Alternate sidewall heights to
	# separate adjacent faces, leaving only a worn central tread ridge.
	for i in 8:
		p.frame=hub.rotated_local(Vector3.UP,angle+i*PI*.25)
		p.box(0,0,.244,.26,.208 if i%2 else .218,.14,Rack.RUBBER if i%2 else "313437")
		if i%2==0:p.box(0,0,.322,.235,.064,.016,"3b3c3c")
	p.frame=saved

static func oil_tray(p):
	# Folded catch tray. The drums stand on the pan, inside all four hems.
	p.shade(1.236,-.147,1.49,1.02,.27,.94)
	p.box(1.236,.037,-.147,1.51,.074,1.04,STEEL)
	for side in [-1,1]:
		p.box(1.236+.728*side,.115,-.147,.054,.082,1.04,RUST)
		p.box(1.236,.115,-.147+.493*side,1.402,.082,.054,"855b43")
	var saved:Transform3D=p.frame
	p.frame=saved.translated_local(Vector3(.879,.074,-.257)).rotated_local(Vector3.UP,.12)
	drum(p,"8d4838",false)
	p.frame=saved.translated_local(Vector3(1.589,.074,-.043)).rotated_local(Vector3.UP,-.19)
	drum(p,"39616a",true)

static func drum(p,paint,pump):
	# Four diametral bars tile the silhouette of a sealed octagonal drum.
	# Inset alternate pairs at the ends so the top faces never coincide.
	for part in [[.446,.855,.574,paint],[.020,.040,.602,STEEL],
			[.301,.037,.599,"61635b"],[.598,.037,.599,"767469"],[.874,.044,.602,STEEL]]:
		for i in 4:
			p.box(0,part[0],0,part[2]*.41421356,part[1]-.006*(i%2)-.003*(i/2),part[2],part[3],i*PI*.25)
	# A faded oil-drop transfer between the two rolling hoops.
	p.box(0,.45,.294,.197,.194,.014,"ddcba2")
	p.box(0,.429,.309,.091,.071,.016,"383533")
	p.box(.008,.478,.309,.049,.027,.016,"383533")
	p.box(.019,.505,.309,.027,.027,.016,"383533")
	p.box(-.114,.909,-.072,.077,.026,.077,RUST)
	p.box(.108,.918,.076,.117,.044,.117,"909184")
	if pump:
		p.box(.108,1.119,.076,.069,.358,.069,STEEL)
		p.box(.108,1.308,.076,.154,.141,.127,Rack.OXIDE)
		p.box(.108,1.303,.233,.055,.056,.187,"9f9d8e")
		p.box(.108,1.241,.298,.055,.068,.057,"706f64")
		p.box(-.032,1.401,.076,.409,.045,.067,"969789")
		p.box(-.206,1.401,.076,.162,.073,.092,Rack.RUBBER)
