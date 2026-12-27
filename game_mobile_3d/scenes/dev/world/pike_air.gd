extends RefCounted
## Pike Tire's free air stand. Origin on the paving at the brick face.
## The enamel dial and the parked chuck face local +Z.
const MARINE="255464"
const ENAMEL="3f7480"
const OXIDE="ad422d"
const GOLD="f3b643"
const IVORY="f4e7c7"
const RUBBER="262a2e"
const IRON="3d494c"
const BRASS="c38a4b"
const SILVER="bbc2b5"

static func build(p):
	var home=p.frame
	p.wall(0,1.087,.228,.819,2.174,.392)
	p.shade(0,.222,.817,.371,.211,.81)
	# Bolted foot and a recessed hose panel below the cast gauge housing.
	p.box(0,.052,.225,.815,.104,.39,IRON)
	p.box(0,.127,.223,.784,.056,.35,OXIDE)
	p.box(0,.648,.157,.661,1.006,.244,MARINE)
	p.box(0,.655,.281,.552,.846,.029,"1e414c")
	for s in [-1.,1.]:
		p.box(s*.344,.173,.341,.046,.046,.041,SILVER)
		p.box(s*.308,.65,.277,.043,.943,.041,ENAMEL)
	p.box(0,1.126,.211,.798,.119,.349,IRON)
	p.box(0,1.466,.202,.824,.644,.345,MARINE)
	p.box(0,1.477,.378,.761,.568,.023,ENAMEL)
	for x in [-.344,.344]:
		for y in [1.232,1.72]:p.box(x,y,.397,.029,.029,.021,SILVER)
	header(p)
	shade_dial(p)
	gauge(p)
	hose(p)
	p.frame=home

static func header(p):
	p.box(0,1.788,.217,.851,.062,.379,IRON)
	p.box(0,1.97,.212,.848,.334,.357,OXIDE)
	p.box(0,2.158,.227,.896,.078,.397,MARINE)
	p.box(0,2.178,.426,.871,.026,.019,ENAMEL)
	# AIR in painted block capitals with two short amber wings.
	for r in [[0,1,1,4],[1,0,2,1],[3,1,1,4],[1,2,2,1],
			[5,0,3,1],[6,1,1,3],[5,4,3,1],
			[9,0,1,5],[10,0,2,1],[12,1,1,1],[10,2,2,1],[11,3,1,1],[12,4,1,1]]:
		p.box((r[0]+r[2]*.5-6.5)*.043,1.966+(2.5-r[1]-r[3]*.5)*.048,.397,
			r[2]*.043,r[3]*.048,.021,IVORY)
	for s in [-1.,1.]:
		p.box(s*.354,1.987,.397,.082,.03,.021,GOLD)
		p.box(s*.34,1.935,.397,.054,.022,.021,GOLD)
	# FREE on the black kick strip, no coin slot.
	for r in [[0,0,1,5],[1,0,2,1],[1,2,1,1],
			[4,0,1,5],[5,0,2,1],[7,1,1,1],[5,2,2,1],[6,3,1,1],[7,4,1,1],
			[9,0,1,5],[10,0,2,1],[10,2,2,1],[10,4,2,1],
			[13,0,1,5],[14,0,2,1],[14,2,2,1],[14,4,2,1]]:
		p.box((r[0]+r[2]*.5-8)*.019,1.117+(2.5-r[1]-r[3]*.5)*.016,.389,
			r[2]*.019,r[3]*.016,.017,GOLD)

static func gauge(p):
	var home=p.frame
	var hub=home.translated_local(Vector3(0,1.474,.39))
	# Shallow octagonal chrome bezel around the cream gauge face.
	for i in 4:
		p.frame=hub.rotated_local(Vector3.BACK,i*PI*.25)
		p.box(0,0,0,.206,.502,.032-i*.002,SILVER)
		p.box(0,0,.018,.183,.446,.016-i*.001,IVORY)
	for i in range(-4,5):
		p.frame=hub.rotated_local(Vector3.BACK,i*.532)
		p.box(0,.182,.028,.019,.047 if i%2==0 else .028,.012,OXIDE if i< -2 else IRON)
	p.frame=hub.rotated_local(Vector3.BACK,1.986)
	p.box(0,.053,.037,.021,.226,.013,OXIDE)
	p.box(0,0,.041,.057,.057,.015,IRON)
	p.frame=home

static func hose(p):
	# Two and a half turns from the brass outlet to the thumb chuck.
	# Bring the inner winding forward so the loops meet without crossing.
	p.box(0,.877,.325,.174,.093,.105,IRON)
	p.box(0,.889,.379,.204,.107,.041,OXIDE)
	p.box(-.319,1.032,.34,.074,.096,.066,BRASS)
	p.box(-.319,.927,.34,.061,.125,.062,RUBBER)
	var last=Vector3(-.319,.87,.34)
	for i in 21:
		var turn=PI+i*PI*.25
		var radius=.267-.0049*i
		var knot=Vector3(radius*cos(turn),.644+radius*sin(turn),.34+.0027*i)
		segment(p,last,knot)
		last=knot
	for knot in [Vector3(.213,.488,.39),Vector3(.319,.513,.378),Vector3(.349,.704,.37)]:
		segment(p,last,knot)
		last=knot
	p.box(.349,.797,.369,.073,.206,.072,RUBBER)
	p.box(.349,.914,.368,.083,.056,.078,BRASS)
	p.box(.349,.966,.366,.046,.087,.049,SILVER)
	p.box(.314,.991,.366,.098,.046,.05,SILVER)
	p.box(.309,.817,.377,.028,.103,.051,OXIDE)
	p.box(.321,.893,.313,.131,.042,.101,IRON)

static func segment(p,a,b):
	var home=p.frame
	p.frame=home*Transform3D(Basis.looking_at(b-a),(a+b)*.5)
	p.box(0,0,0,.043,.043,a.distance_to(b)+.019,RUBBER)
	p.frame=home

# A shielded bulb lights the gauge for late fill-ups, without throwing
# light across the service bay. Supply follows the roadside circuit.
static func shade_dial(p):
	p.box(0,2.128,.539,.852,.067,.246,MARINE)
	p.box(0,2.087,.558,.615,.024,.111,IVORY)
	p.box(0,2.086,.654,.854,.065,.036,IRON)
	var beam=SpotLight3D.new()
	beam.name="Pike gauge hood"
	beam.visible=false
	beam.light_color=Color("ffdda2")
	beam.spot_angle=30.
	beam.spot_range=1.19
	beam.spot_angle_attenuation=.92
	beam.distance_fade_enabled=true
	beam.distance_fade_begin=12.
	beam.distance_fade_length=13.
	beam.transform=p.frame.translated_local(Vector3(0,2.049,.581)).rotated_local(Vector3.RIGHT,-1.256)
	p.add_child(beam)
