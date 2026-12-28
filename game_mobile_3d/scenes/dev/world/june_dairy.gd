extends RefCounted
## June Diner, morning delivery. Hand truck and loose empties use the
## same vented crate. Local +Z faces out over the toe plate.
const JADEITE="417c79"
const VINYL="ab3935"
const ALLOY="bfc9c4"
const BAKED="813934"
const IRON="42484b"
const RUBBER="272c32"
const RIB="316663"

static func trolley(p):
	var home=p.frame
	p.wall(0,.632,-.011,.614,1.264,.524)
	p.shade(0,.042,.547,.47,.27,.83)
	# The axle sits behind the uprights. Both tyres and the folded steel
	# toe rest on the pavement when the load is standing.
	p.box(0,.024,.087,.569,.048,.479,IRON)
	p.box(0,.031,.319,.561,.027,.033,"838c88")
	p.box(0,.137,-.22,.693,.052,.055,IRON)
	for s in [-1.,1.]:
		var x=s*.207
		p.shade(s*.31,-.22,.108,.161,.22,.94)
		p.box(x,.131,-.186,.052,.13,.196,BAKED)
		p.box(x,.549,-.124,.044,1.034,.051,VINYL)
		p.box(x,.224,-.123,.052,.078,.056,BAKED)
		p.frame=home.translated_local(Vector3(x,1.171,-.187)).rotated_local(Vector3.RIGHT,-.47)
		p.box(0,0,0,.043,.268,.049,VINYL)
		var hub=home.translated_local(Vector3(s*.308,.137,-.22))
		for i in 4:
			p.frame=hub.rotated_local(Vector3.RIGHT,i*PI/4.)
			p.box(0,0,0,.092-i*.002,.274,.113,RUBBER)
		p.frame=home
		p.box(s*.353,.137,-.22,.021,.142,.14,ALLOY)
		p.box(s*.365,.137,-.22,.024,.069,.067,BAKED)
	for y in [.316,.654,1.006]:p.box(0,y,-.125,.397,.073,.032,BAKED)
	p.box(0,1.29,-.248,.459,.047,.05,VINYL)
	p.box(0,1.29,-.248,.323,.061,.063,RUBBER)
	crate(p,0,.048,.09)
	for x in [-.177,-.059,.059,.177]:bottle(p,x,.084,-.009)
	for x in [-.177,-.059]:bottle(p,x,.084,.09)
	for x in [-.167,-.045,.077]:carton(p,x,.084,.189)

static func returns(p):
	p.shade(-.052,0,.498,.354,.22,.81)
	crate(p,-.061,0,0)
	p.shade(.265,.084,.094,.092,.14,.71)
	bottle(p,.265,0,.084,true)

static func crate(p,x,y,z):
	# Open lattice below the handholds. Raised ribs catch light and the
	# darker inset base stays visible through the empty crate.
	var home=p.frame
	p.frame=home.translated_local(Vector3(x,y,z))
	p.box(0,.018,0,.519,.036,.358,"285251")
	for s in [-1.,1.]:
		for t in [-1.,1.]:p.box(s*.249,.117,t*.168,.032,.199,.032,RIB)
		p.box(0,.211,s*.169,.532,.032,.034,"578981")
		p.box(s*.249,.211,0,.033,.034,.31,JADEITE)
		p.box(0,.106,s*.169,.529,.036,.027,JADEITE)
		p.box(s*.249,.106,0,.027,.038,.338,RIB)
		for a in [-.139,.139]:p.box(a,.114,s*.167,.025,.173,.022,RIB)
		p.box(0,.065,s*.166,.022,.075,.021,RIB)
		for a in [-.086,.086]:p.box(s*.248,.115,a,.021,.169,.025,JADEITE)
	p.frame=home

static func bottle(p,x,y,z,empty:=false):
	var body="779a96" if empty else "f5e9cd"
	var glass="61817f" if empty else "d4d7c4"
	p.box(x,y+.105,z,.101,.21,.092,body)
	p.box(x,y+.217,z,.079,.036,.078,glass)
	p.box(x,y+.25,z,.048,.051,.048,glass)
	p.box(x,y+.196,z,.103,.019,.095,"9cb6ab")
	p.box(x,y+.278,z,.057,.022,.057,ALLOY if empty else VINYL)
	if empty:p.box(x,y+.289,z,.035,.004,.035,"35494a")

static func carton(p,x,y,z):
	var home=p.frame
	p.box(x,y+.122,z,.11,.244,.093,"f4e5c9")
	p.box(x,y+.188,z,.113,.043,.096,VINYL)
	p.box(x,y+.149,z,.112,.012,.097,"d26b4b")
	p.box(x,y+.255,z,.105,.034,.046,"e7d2ac")
	# Folded gables with a narrow crimp at the peak.
	for s in [-1.,1.]:
		p.frame=home.translated_local(Vector3(x,y+.261,z+s*.023)).rotated_local(Vector3.RIGHT,-s*.828)
		p.box(0,0,0,.108,.074,.017,"c45440")
	p.frame=home
	p.box(x,y+.293,z,.109,.03,.014,"f1ddba")
