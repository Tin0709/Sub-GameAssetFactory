extends RefCounted
## Camp Hemlock • folding doubles table, 2.74 × 1.525 m.
const SOURCE="../../world/sycamore_play.gd::"
const ROOM="Nhà sinh hoạt"
const FELT="346853"
const APRON="284638"
const STEEL="516360"
const GRIP="282e2d"
const ZINC="9fa59b"
const TAPE="f3eacb"
const TOP=.76

static func furnish(b):
	var old=b.frame
	var section=b.layer
	var slot=b.furnishing_slot
	b.layer="decor"
	b.furnishing_slot="sycamore_ping"
	b.at(-3.18,0,0)
	var base=b.frame
	table(b,base)
	net(b)
	rackets(b,base)
	case_box(b)
	b.frame=old
	b.layer=section
	b.furnishing_slot=slot

static func table(b,base):
	b.tag_item("sycamore_table","Bàn bóng bàn gấp","living",b.furnishing_slot,"green",SOURCE+"table",ROOM)
	b.hit(0,.38,0,1.533,.76,2.74)
	for s in [-1,1]:
		# Two leaves and their return aprons, with a small hinge gap.
		b.box(0,.721,.687*s,1.525,.078,1.366,FELT,b.WOOD,.009)
		b.box(0,.634,1.293*s,1.35,.104,.068,APRON,b.METAL,.009)
		b.box(0,.763,1.339*s,1.489,.006,.027,TAPE,b.PLASTIC)
		b.box(0,.763,.664*s,.014,.006,1.318,TAPE,b.PLASTIC)
		b.box(0,.643,.459*s,1.341,.083,.073,STEEL,b.METAL)
		b.box(0,.207,.961*s,1.213,.074,.073,STEEL,b.METAL)
		for t in [-1,1]:
			b.box(t*.702,.635,.659*s,.067,.107,1.321,APRON,b.METAL,.009)
			b.box(t*.731,.763,.664*s,.027,.006,1.319,TAPE,b.PLASTIC)
			b.box(t*.604,.345,.961*s,.081,.592,.079,STEEL,b.METAL,.01)
			b.box(t*.604,.039,.961*s,.111,.078,.126,GRIP,b.PLASTIC,.009)
			b.box(t*.618,.579,.961*s,.172,.162,.149,STEEL,b.METAL,.013)
			b.box(t*.71,.576,.961*s,.028,.064,.068,ZINC,b.METAL)
			b.frame=base.translated_local(Vector3(t*.605,.438,.713*s)).rotated_local(Vector3.RIGHT,-s*.902)
			b.box(0,0,0,.048,.648,.051,ZINC,b.METAL,.005)
			b.frame=base
		b.box(.745*s,.63,.728*s,.022,.063,.268,"d4b579",b.METAL)
		b.box(.758*s,.63,.728*s,.008,.025,.146,APRON,b.METAL)
	# Low shelf between the folding frames, clear of players' knees.
	for x in [-.29,.29]:b.box(x,.251,0,.069,.061,1.966,STEEL,b.METAL)
	b.box(0,.294,0,.718,.038,.506,APRON,b.METAL)
	b.end_item()

static func net(b):
	b.tag_item("sycamore_net","Lưới và kẹp bàn","utility",b.furnishing_slot,"canvas",SOURCE+"net",ROOM)
	for s in [-1,1]:
		b.box(s*.79,.799,0,.046,.263,.053,GRIP,b.METAL,.006)
		b.box(s*.748,.667,0,.149,.043,.089,ZINC,b.METAL)
		b.box(s*.759,.772,0,.095,.02,.086,GRIP,b.METAL)
		b.box(s*.79,.929,0,.059,.021,.065,ZINC,b.METAL)
	# Open mesh. Dark twine lets the tabletop show between strands.
	for i in 25:
		b.box((i-12)*.062,.838,0,.011,.143,.011,GRIP,b.CLOTH)
	for j in 4:b.box(0,.779+.034*j,.006,1.565,.012,.009,"384944",b.CLOTH)
	b.box(0,.907,0,1.566,.024,.031,TAPE,b.CLOTH)
	b.end_item()

static func rackets(b,base):
	b.tag_item("sycamore_rackets","Vợt đôi và bóng","living",b.furnishing_slot,"pair",SOURCE+"rackets",ROOM)
	for i in 2:
		var pos=Vector3(.291,TOP,.949) if i==0 else Vector3(-.367,TOP,-.87)
		b.frame=base.translated_local(pos).rotated_local(Vector3.UP,.76 if i==0 else -2.592)
		var rubber="ab392d" if i==0 else "25282b"
		b.sculpt(b.Form.ROLL,0,.012,0,.186,.018,.209,"c99c68",b.WOOD)
		b.sculpt(b.Form.ROLL,0,.026,0,.18,.011,.201,rubber,b.PLASTIC)
		b.box(0,.021,.137,.051,.042,.164,"986337",b.WOOD,.007)
		b.box(0,.043,.156,.023,.006,.114,"e5bb7c",b.WOOD)
		b.box(0,.022,.217,.061,.038,.018,GRIP,b.PLASTIC)
	b.frame=base
	b.sculpt(b.Form.ROLL,.435,TOP+.025,.883,.053,.03,.053,"fff6dc",b.PLASTIC)
	b.sculpt(b.Form.ROLL,.435,TOP+.025,.883,.036,.05,.036,"fff6dc",b.PLASTIC)
	b.end_item()

static func case_box(b):
	b.tag_item("sycamore_case","Túi vợt dự phòng","utility",b.furnishing_slot,"canvas",SOURCE+"case_box",ROOM)
	b.box(0,.364,0,.546,.105,.321,"a26135",b.CLOTH,.028)
	b.box(0,.403,0,.549,.022,.324,"603e2c",b.CLOTH)
	for x in [-.137,.137]:b.box(x,.365,0,.052,.112,.335,"d9b676",b.CLOTH,.012)
	for x in [-.081,.081]:b.box(x,.356,.181,.026,.031,.058,GRIP,b.CLOTH)
	b.box(0,.356,.213,.179,.032,.029,GRIP,b.CLOTH)
	b.end_item()
