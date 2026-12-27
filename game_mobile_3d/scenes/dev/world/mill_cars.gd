extends RefCounted
## Mill Road, 1996. The shared floor pan, sills and wheel arches are
## built into existing street sectors. Local +Z points to the grille.
const RUBBER="24242b"
const GASKET="30343a"
const GLASS="374f60"
const BRIGHT="bfc2b6"
const SLOTS=[
	[-63.50,37.39,90.,-.032,"792e38",0],
	[-63.48,43.14,89.,-.032,"b69b70",1],
	[-64.20,15.03,180.,-.065,"397277",2],
	[-55.64,14.95,1.,-.065,"d2c9ae",0]]
# Alder yard, aligned with the actual 2.86 m bay spacing. Keep the centre
# hatch and the space beside the store entry free for pedestrians.
const CUSTOMERS=[[-5,0,"567076"],[-2,2,"aa503b"],[1,1,"46645a"],[2,0,"cbad87"]]

static func build(p):
	var saved=p.frame
	# Stock sectors straddle both sides of Mill. Their AABBs span 32 m
	# and stay visible from inside the opposite shop. Reuse the street kit
	# batch builder, with a separate non-roof key per parking row.
	var street=p.sectors
	var compact="wide_bays" not in OS.get_cmdline_user_args()
	if compact:p.sectors={}
	for i in SLOTS.size():
		var bay=SLOTS[i]
		p.place(bay[0],bay[1],bay[2])
		p.frame.origin.y=bay[3]
		if bay[5]==2:preload("mill_pickup.gd").pickup(p,bay[4])
		else:wagon(p,bay[4],bay[5]==1)
		if compact and i%2==1:
			finish_row(p,street,Vector3i(-2,2,1 if bay[1]>30 else 0))
	for bay in CUSTOMERS:
		var x=-16.+bay[0]*2.86+2.58
		p.place(x,7.42,179. if bay[0]==1 else 0.)
		p.frame.origin.y=-.025
		# The market uses its own yard material. Inset undersides keep
		# the tyres grounded here even when sun shadows are culled.
		p.box(0,.005,0,1.667,.01,3.805,"6b665e")
		p.box(0,.012,0,1.452,.008,3.42,"57524e")
		if bay[1]==2:preload("mill_pickup.gd").pickup(p,bay[2])
		else:wagon(p,bay[2],bay[1]==1)
	if compact:
		finish_row(p,street,Vector3i(-1,2,0))
		p.sectors=street
	p.frame=saved

static func finish_row(p,street,key):
	var parts=[]
	for group in p.sectors.values():parts.append_array(group)
	assert(not street.has(key))
	street[key]=parts
	p.sectors.clear()

static func wagon(p,paint:String,estate:bool):
	var lower=Color(paint).darkened(.19)
	p.wall(0,.701,0,1.77,1.396,4.46)
	p.shade(0,0,1.761,4.33,.69,.96)
	# Shadowed chassis and staggered arch openings. The front wheel
	# stops in the west lot sit ahead of the tyre, under the bumper.
	p.box(0,.405,0,1.24,.42,4.37,GASKET)
	p.box(0,.79,0,1.799,.256,4.42,paint)
	p.box(0,.486,0,1.786,.352,2.01,paint)
	for side in [-1.,1.]:
		p.box(0,.49,side*1.969,1.785,.344,.482,paint)
		p.box(0,.357,side*2.218,1.803,.174,.154,GASKET)
		p.box(0,.466,side*2.219,1.808,.077,.136,BRIGHT)
		p.box(0,.356,side*2.302,.419,.163,.028,"e2c88e")
		p.box(0,.353,side*2.321,.254,.063,.013,"615c4a")
		for axle in [-1.361,1.361]:
			p.shade(side*.766,axle,.34,.48,.382,1.)
			var hub=p.frame
			p.frame=p.frame.translated_local(Vector3(side*.775,.316,axle))
			for spoke in 4:
				p.frame.basis=hub.basis*Basis(Vector3.RIGHT,spoke*PI/4.)
				p.box(0,0,0,.258-spoke*.005,.632,.263,RUBBER)
			p.frame=hub
			p.box(side*.907,.316,axle,.036,.346,.346,BRIGHT)
			p.box(side*.928,.316,axle,.016,.265,.265,"6c7275")
			p.box(side*.946,.316,axle,.029,.141,.141,BRIGHT)
		p.box(side*.9,.563,0,.034,.063,1.99,GASKET)
		p.box(side*.897,.359,0,.015,.092,1.98,lower)
		p.box(side*.901,.792,-.16,.009,.245,.023,lower)
		for z in [-.873,.023]:p.box(side*.915,.827,z,.038,.048,.184,BRIGHT)
		p.box(side*.911,.994,.665,.182,.077,.081,GASKET)
		p.box(side*.985,1.037,.661,.137,.14,.128,paint)
		p.box(side*.987,1.037,.591,.102,.091,.017,"778489")
		p.box(side*.607,.698,2.225,.421,.193,.042,"ece5ca")
		p.box(side*.844,.689,2.225,.082,.174,.045,"dc8e40")
		p.box(side*.619,.724,-2.23,.49,.217,.052,"98282b")
		p.box(side*.479,.718,-2.265,.145,.076,.022,"f1dcc3")
		p.box(side*.751,.753,-2.265,.156,.077,.021,"cd5531")
	p.box(0,.685,2.226,.747,.237,.05,GASKET)
	for y in [.636,.721]:p.box(0,y,2.263,.684,.023,.029,"8b8e86")
	p.box(0,.696,2.288,.105,.083,.028,BRIGHT)
	p.box(0,.732,-2.222,.74,.123,.036,lower)
	p.box(0,.941,1.663,1.654,.046,1.076,paint)
	p.box(0,.937,-1.874,1.663,.038,.643,paint)
	cabin(p,paint,estate)

static func cabin(p,paint,estate):
	# Long glazed cargo quarters and roof rails distinguish the estate.
	var back=-1.814 if estate else -1.049
	var height=.513 if estate else .459
	var nose=.586
	var down=-.182 if estate else -.548
	var crown=.918+height
	var run=nose-back
	p.box(0,.918+height*.5,(nose+back)*.5,1.59,height,run,GLASS)
	for s in [-1.,1.]:
		p.box(s*.803,.926,(nose+back)*.5,.044,.062,run+.045,BRIGHT)
		p.box(s*.807,.957+height*.45,-.167,.042,height*.94,.107,GASKET)
		p.box(s*.803,crown-.067,(nose+back)*.5,.026,.07,run-.027,"597182")
		if estate:
			p.box(s*.816,1.18,-1.062,.045,.52,.118,paint)
			p.box(s*.908,.743,-.101,.024,.098,3.79,"946344")
			for z in [-1.554,.317]:p.box(s*.621,1.536,z,.079,.083,.137,GASKET)
			p.box(s*.621,1.599,-.618,.073,.058,2.108,"4d5050")
	p.box(0,crown+.038,(nose+back)*.5,1.632,.076,run+.107,paint)
	p.box(0,crown+.093,(nose+back)*.5,1.447,.036,run-.079,paint)
	# Horizontal courses close the two triangular ends of the greenhouse.
	for front in [false,true]:
		var edge=nose if front else back
		var shift=.622 if front else down
		var h=height/4.
		for j in 4:
			var width=(3.04-j)*.25*absf(shift)
			p.box(0,.918+h*(j+.5),edge+signf(shift)*width*.5,1.57,h,width,GLASS)
		var saved=p.frame
		p.frame=p.frame.translated_local(Vector3(0,.918+height*.5,edge+shift*.5))
		p.frame.basis=p.frame.basis*Basis(Vector3.RIGHT,atan2(-shift,height))
		var pane=Vector2(shift,height).length()
		p.box(0,0,0,1.55,pane,.078,"456477" if front else GLASS)
		for s in [-1.,1.]:p.box(s*.796,0,0,.081,pane+.074,.109,paint)
		p.box(0,pane*.31,signf(shift)*.044,1.493,.054,.014,"577586")
		p.frame=saved
