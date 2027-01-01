extends RefCounted
## Shift House • furniture designed for 1958 rooms still in use in 1996.
## All fixtures share Creek's material palette and inspector address space.
const SRC="../../world/staff_props.gd::"
const STEEL="a3b0a7"
const ENAMEL="d8d5bc"
const SEA="507a72"
const FILM="243f41"
const AMBER="dd9c3e"

static func lockers(k,slot,count,opened):
	k.tag_item("sv_lockers","Tủ đồ công nhân","utility",slot,"%d-%d"%[count,opened],SRC+"lockers")
	var span=.642*count
	k.hit(0,1.016,0,span,2.032,.705)
	k.box(0,.071,0,span-.096,.142,.58,FILM,k.METAL)
	k.box(0,1.054,-.294,span,1.824,.077,FILM,k.METAL)
	k.box(0,1.995,0,span+.051,.073,.699,STEEL,k.METAL)
	for j in count+1:k.box(.642*j-.5*span,1.05,0,.046,1.818,.66,SEA,k.METAL)
	for j in count:
		var x=(j+.5)*.642-span*.5
		if j==opened:
			k.part_name="Đồ bảo hộ"
			for h in [.157,.527,1.607]:k.box(x,h,0,.602,.05,.669,STEEL,k.METAL)
			k.sculpt(k.Form.COAT,x,1.083,.014,.565,.978,.282,"315261",k.print_face(94,k.CLOTH,k.Faces.PAIR))
			for s in [-1,1]:k.boot(x+.12*s,.182,.028,.167,.298,.373,k.INK)
			_helmet(k,x,1.632,.042)
		else:
			k.part_name="Cánh tủ"
			k.box(x,1.045,.289,.582,1.807,.102,"678d84" if j%2 else "739690",k.METAL,.031)
			k.box(x+.189,1.019,.362,.068,.188,.059,FILM,k.METAL)
			k.box(x+.189,1.042,.402,.045,.106,.033,ENAMEL,k.METAL)
			for h in [.371,1.738]:k.box(x,h,.344,.332,.178,.015,"345554",k.print_face(17,k.METAL))
			k.box(x,1.483,.345,.18,.068,.018,ENAMEL,k.METAL)
	k.end_item()

static func _helmet(k,x,bottom,z):
	k.box(x,bottom+.024,z,.335,.048,.387,AMBER,k.PLASTIC,.016)
	k.sculpt(k.Form.HEAD,x,bottom+.135,z-.017,.304,.187,.308,"f6bb43",k.ink(60,k.PLASTIC))

static func _lunch(k,x,bottom,z):
	k.box(x,bottom+.092,z,.412,.184,.226,"3f6872",k.METAL,.032)
	k.box(x,bottom+.213,z,.435,.066,.239,FILM,k.METAL)
	k.box(x,bottom+.17,z+.119,.057,.085,.027,STEEL,k.METAL)
	for s in [-1,1]:k.box(x+s*.106,bottom+.279,z,.028,.068,.035,k.IRON,k.PLASTIC)
	k.box(x,bottom+.324,z,.242,.03,.035,k.IRON,k.PLASTIC)

static func boots(k,slot,tin):
	k.tag_item("shift_bench","Băng ghế thay giày","utility",slot,"lunch" if tin else "helmet",SRC+"boots")
	k.hit(0,.251,0,2.376,.5,.561)
	for side in [-1,1]:
		k.box(.908*side,.217,0,.135,.434,.412,FILM,k.METAL)
		k.box(.908*side,.046,0,.206,.092,.549,SEA,k.METAL)
		k.boot(-.62+.127*side,0,.069,.171,.318,.359,"65432f")
	for j in [-1,0,1]:k.box(0,.462,.193*j,2.376,.093,.176,k.HONEY,k.WOOD,.029)
	if tin:_lunch(k,.811,.5085,.026)
	else:_helmet(k,.761,.5085,.016)
	k.end_item()

static func shower(k,slot,tint):
	k.tag_item("shift_shower","Buồng tắm cuối ca","bath",slot,tint,SRC+"shower")
	# Open-front tray. Collide only with the partitions, leaving the mat free.
	k.base(0,1.123,-.781,1.741,2.246,.092,"bbc6bd",k.TILE)
	for s in [-1,1]:k.base(s*.821,1.072,.046,.096,2.144,1.56,tint,k.TILE)
	k.box(0,.031,.049,1.55,.062,1.566,"eae2cb",k.TILE)
	k.box(.011,.064,-.367,.229,.011,.216,k.IRON,k.print_face(17,k.METAL,k.Faces.TOP))
	k.box(0,1.502,-.692,.051,1.215,.051,STEEL,k.METAL)
	k.box(0,2.084,-.548,.054,.056,.324,STEEL,k.METAL)
	k.sculpt(k.Form.CAP,0,2.007,-.409,.187,.136,.192,STEEL,k.METAL)
	k.box(0,1.012,-.673,.469,.14,.093,ENAMEL,k.CHINA)
	for s in [-1,1]:k.box(.151*s,1.027,-.576,.096,.075,.107,k.WINE if s<0 else SEA,k.PLASTIC,.018)
	k.box(-.448,1.243,-.64,.341,.068,.192,ENAMEL,k.CHINA)
	k.box(-.448,1.309,-.598,.147,.064,.094,tint,k.CHINA,.021)
	k.part_name="Màn tắm"
	k.box(0,2.114,.682,1.672,.057,.061,STEEL,k.METAL)
	for j in 4:
		var x=.388+j*.107
		k.box(x,2.073,.682,.041,.14,.09,FILM,k.PLASTIC)
		k.box(x,1.108,.676+.048*(j%2),.113,1.814,.112,tint,k.CLOTH)
		k.box(x,.467,.676+.048*(j%2),.11,.09,.124,ENAMEL,k.CLOTH)
	k.end_item()

static func rota(k):
	k.tag_item("shift_board","Bảng giao ca","office","rota","day",SRC+"rota")
	k.box(0,1.559,.062,3.206,1.517,.123,k.WALNUT,k.WOOD,.032)
	k.box(0,1.555,.125,3.01,1.376,.037,FILM,k.CLOTH)
	k.box(0,.842,.156,3.2,.093,.132,k.HONEY,k.WOOD)
	k.word("STAFF",-.927,2.,.151,.037,k.MILK,0.)
	for i in 4:
		k.box(-.856,1.809-.239*i,.151,1.177,.021,.014,ENAMEL,k.CLOTH)
		k.box(-1.332,1.69-.239*i,.156,.113,.076,.02,AMBER if i==1 else SEA,k.CLOTH)
		k.box(-.906,1.69-.239*i,.156,.409+.141*sin(i*3.),.036,.02,ENAMEL,k.CLOTH)
	for i in 3:
		var x=.136+.483*i
		k.box(x,1.649,.157,.419,.74,.023,ENAMEL,k.print_face(13,k.PACK,9))
		k.box(x,2.003,.17,.052,.049,.026,k.WINE,k.METAL)
	k.box(.96,.926,.192,.171,.041,.037,k.MILK,k.CHINA)
	k.end_item()

static func punch(k):
	k.tag_item("shift_clock","Máy chấm công và thẻ ca","office","yard","spring",SRC+"punch")
	k.box(0,1.414,.16,.578,.833,.318,SEA,k.METAL,.055)
	k.box(0,1.056,.347,.648,.184,.273,FILM,k.METAL)
	k.box(0,1.158,.389,.387,.031,.074,k.INK,k.PLASTIC)
	k.box(0,1.244,.384,.191,.175,.022,k.MILK,k.print_face(13,k.PACK,9))
	var old=k.frame
	k.frame=old.translated_local(Vector3(0,1.547,.329)).rotated_local(Vector3.RIGHT,PI*.5)
	k.sculpt(k.Form.ROLL,0,0,0,.439,.071,.439,k.IRON,k.print_face(5,k.METAL,10))
	k.frame=old
	for s in [-1,1]:
		k.box(.66*s,1.379,.041,.569,1.181,.08,FILM,k.METAL)
		for i in 5:
			var h=.929+.203*i
			k.box(.66*s,h,.094,.511,.163,.029,k.PAPERWHITE,k.print_face(10,k.PACK,9))
			k.box(.66*s,h-.06,.122,.57,.085,.071,SEA,k.METAL)
	k.end_item()

static func vendor(k):
	k.tag_item("shift_pop","Máy bán nước ngọt","shop","lunch","red",SRC+"vendor")
	k.hit(0,1.019,0,1.201,2.037,.988)
	k.box(0,.081,0,1.073,.162,.791,k.INK,k.METAL)
	k.box(0,1.065,-.06,1.207,1.918,.836,k.WINE,k.METAL,.037)
	k.box(0,1.04,.362,1.124,1.827,.109,FILM,k.METAL)
	k.box(-.204,1.28,.43,.683,1.194,.059,"ba4834",k.METAL)
	k.word("POP",-.204,1.575,.465,.03,k.CREAM,.43)
	for i in 3:
		var x=-.395+i*.187
		k.box(x,1.007,.465,.155,.344,.032,[AMBER,ENAMEL,SEA][i],k.PLASTIC)
		k.box(x,1.018,.484,.154,.094,.013,k.MILK,k.PLASTIC)
		k.box(x,1.186,.467,.151,.026,.038,STEEL,k.METAL)
	k.box(.351,1.648,.44,.18,.375,.089,STEEL,k.METAL)
	k.box(.35,1.695,.486,.025,.137,.016,k.INK,k.METAL)
	for i in 4:k.box(.328,1.31-.137*i,.451,.311,.101,.071,ENAMEL if i!=3 else AMBER,k.PLASTIC)
	k.box(-.17,.535,.429,.711,.237,.051,k.INK,k.PLASTIC)
	k.box(-.17,.446,.48,.762,.066,.126,STEEL,k.METAL)
	k.box(0,.253,.434,.937,.146,.04,k.IRON,k.print_face(17,k.METAL))
	k.end_item()

static func servery(k):
	k.tag_item("shift_line","Quầy thức ăn ca","kitchen","hot","enamel",SRC+"servery")
	k.hit(0,.469,0,3.058,.939,.769)
	k.box(0,.079,0,2.848,.158,.644,FILM,k.METAL)
	k.box(0,.49,0,2.974,.702,.687,SEA,k.RIB)
	k.box(0,.878,0,3.058,.106,.769,ENAMEL,k.CHINA,.036)
	k.box(0,.739,.345,2.976,.06,.047,AMBER,k.METAL)
	for s in [-1,1]:
		k.box(-.342+s*.865,1.23,.082,.067,.618,.073,STEEL,k.METAL)
		k.box(-.342+s*.865,.971,0,.114,.081,.327,FILM,k.METAL)
	k.box(-.342,1.571,.041,1.973,.112,.722,FILM,k.METAL,.03)
	k.box(-.342,1.508,.096,1.577,.041,.399,k.BULB,k.CHINA,0.,.73)
	for i in 3:
		var x=-.854+.515*i
		k.box(x,.956,0,.466,.061,.499,STEEL,k.METAL)
		k.box(x,.995,0,.413,.034,.445,"b7c5c3",k.METAL)
		k.box(x,1.039,0,.177,.057,.048,k.IRON,k.PLASTIC)
	k.part_name="Bình cà phê"
	k.sculpt(k.Form.ROLL,1.105,1.19,-.054,.487,.517,.477,STEEL,k.METAL)
	k.sculpt(k.Form.CAP,1.105,1.48,-.054,.52,.081,.519,FILM,k.METAL)
	k.box(1.105,1.131,.217,.096,.065,.128,k.IRON,k.METAL)
	k.box(1.105,1.182,.261,.059,.177,.059,k.WINE,k.PLASTIC)
	k.cup(1.105,.932,.256,.143,.15,k.MILK)
	k.end_item()

static func dining_set(k,slot,meal):
	k.tag_item("shift_set","Bàn ăn công nhân","kitchen",slot,meal,SRC+"dining_set")
	k.hit(0,.413,0,2.036,.826,2.117)
	for s in [-1,1]:
		k.box(.699*s,.237,0,.105,.117,1.835,FILM,k.METAL)
		k.box(.699*s,.512,0,.122,.513,.154,SEA,k.METAL)
		for t in [-1,1]:
			k.box(.699*s,.216,.849*t,.113,.432,.119,SEA,k.METAL)
			k.box(.699*s,.042,.849*t,.157,.084,.177,k.INK,k.PLASTIC)
		k.box(0,.463,.849*s,2.024,.102,.424,k.HONEY,k.WOOD,.033)
	k.box(0,.745,0,2.009,.112,.916,FILM,k.METAL)
	k.box(0,.801,0,2.041,.081,.949,ENAMEL,k.PLASTIC,.033)
	k.part_name="Hộp cơm và đồ uống"
	if meal==1:_lunch(k,.397,.842,-.167)
	if meal==2:
		k.box(-.547,.853,.187,.694,.023,.431,"784439",k.PLASTIC)
		k.sculpt(k.Form.PLATE,-.639,.891,.187,.372,.056,.363,k.MILK,k.print_face(36,k.CHINA,k.Faces.COVER))
		k.cup(-.31,.865,.269,.121,.153,k.MOSS)
	k.box(-.068,.932,-.032,.282,.179,.171,STEEL,k.METAL)
	k.box(-.068,.933,.055,.217,.137,.011,k.LINEN,k.CLOTH)
	k.end_item()
