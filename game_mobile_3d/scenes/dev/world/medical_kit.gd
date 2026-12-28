extends RefCounted
## Creek Community Clinic • 1996. Ground objects use centre pivots.
## Wall fixtures start at the face of the finish and project into +Z.
## Intake and lab work surfaces face the operator, bed feet face +Z.
const SOURCE="../../world/medical_kit.gd::"
const FLOOR=.024
const ENAMEL="e8e7d9"
const BONE="d9d2b8"
const STEEL="a6b6b5"
const CHROME="cbd5d2"
const SLATE="47585c"
const TEAL="35716f"
const GLASS="548b97"
const VINYL="244251"
const RUBBER="242f35"
const RUST="b75339"
const FACE=9
const TOP=10

# One record and at most one simple collider per assembly. Preserve caller
# space, including when installed after the deferred shell has streamed in.
static func _begin(k,x,z,yaw,key,title,group,variant="1996"):
	var parent=k.frame
	k.at(x,FLOOR,z,yaw)
	var slot="%s_%d_%d"%[k.furnishing_slot,roundi(x*100.),roundi(z*100.)]
	k.tag_item("medical_"+key,title,group,slot,variant,SOURCE+key)
	return parent

static func _end(k,parent):
	k.end_item()
	k.frame=parent

static func _casters(k,x,z):
	for s in [-1,1]:
		for t in [-1,1]:
			k.box(s*x,.061,t*z,.078,.122,.122,RUBBER,k.PLASTIC)
			k.box(s*x,.136,t*z,.094,.068,.065,STEEL,k.METAL)

static func _base(k,x,z):
	_casters(k,x,z)
	for s in [-1,1]:k.box(s*x,.192,0,.092,.066,z*2.+.086,STEEL,k.METAL)
	k.box(0,.209,0,x*2.,.077,.116,SLATE,k.METAL)

static func _legs(k,x,z,top):
	for s in [-1,1]:
		for t in [-1,1]:k.box(x*s,top*.5,z*t,.074,top,.074,SLATE,k.METAL)

static func _rail(k,x,y,z,w,h,d):
	for s in [-1,1]:k.box(x+s*(w-.043)*.5,y+h*.5,z,.043,h,d,STEEL,k.METAL)
	k.box(x,y+h,z,w,.05,d,CHROME,k.METAL)

static func exam(k,x,z,yaw=0.,color="3a7475"):
	var parent=_begin(k,x,z,yaw,"exam","Bàn khám có tựa nâng","office",color)
	k.hit(0,.413,0,.857,.826,2.046)
	k.box(0,.069,-.093,.614,.138,1.41,SLATE,k.METAL)
	k.box(0,.409,-.093,.736,.542,1.50,BONE,k.METAL,.033)
	k.box(0,.64,-.015,.82,.108,1.825,"6f8580",k.METAL)
	# Shallow pull-out step under the foot, inset drawers facing the aisle.
	k.box(0,.205,.803,.53,.086,.416,STEEL,k.METAL)
	k.box(0,.255,.851,.503,.019,.31,RUBBER,k.RIB)
	for s in [-1,1]:
		for j in 2:
			k.box(s*.382,.372,-.471+.754*j,.027,.406,.717,ENAMEL,k.METAL)
			k.box(s*.409,.491,-.471+.754*j,.038,.044,.197,SLATE,k.METAL)
	k.part_name="Đệm và cuộn giấy"
	k.box(0,.761,.317,.812,.148,1.423,color,k.PLASTIC,.044)
	var pivot=k.frame
	k.frame=pivot.translated_local(Vector3(0,.853,-.687)).rotated_local(Vector3.RIGHT,.31)
	k.box(0,0,0,.812,.143,.617,color,k.PLASTIC,.042)
	k.box(0,.074,.001,.555,.008,.598,ENAMEL,k.CLOTH)
	k.frame=pivot
	k.box(0,.836,.283,.555,.009,1.36,ENAMEL,k.CLOTH)
	k.box(0,.776,.999,.555,.123,.013,BONE,k.CLOTH)
	k.frame=pivot.translated_local(Vector3(0,.813,-.926)).rotated_local(Vector3.BACK,PI*.5)
	k.sculpt(k.Form.ROLL,0,0,0,.15,.588,.15,ENAMEL,k.print_face(32,k.CLOTH,k.Faces.ENDS))
	k.frame=pivot
	for s in [-1,1]:k.box(s*.31,.758,-.92,.039,.185,.08,STEEL,k.METAL)
	_end(k,parent)

static func bed(k,x,z,yaw=0.,color="668a9c"):
	var parent=_begin(k,x,z,yaw,"bed","Giường theo dõi có lan can","bedroom",color)
	k.hit(0,.41,0,1.039,.82,2.217)
	_casters(k,.403,.87)
	k.box(0,.225,0,.868,.117,1.841,SLATE,k.METAL)
	for s in [-1,1]:
		k.box(0,.344,s*.559,.583,.155,.26,STEEL,k.METAL)
		k.box(0,.371,s*1.074,.929,.219,.065,STEEL,k.METAL)
		k.box(0,.808 if s<0 else .693,s*1.068,.969,.681 if s<0 else .449,.091,ENAMEL,k.PLASTIC,.039)
		k.box(0,1.041 if s<0 else .813,s*1.074,.86,.079,.104,color,k.PLASTIC)
	k.box(0,.47,0,.978,.106,2.111,CHROME,k.METAL)
	k.part_name="Chăn và gối"
	k.box(0,.613,0,.938,.197,2.07,ENAMEL,k.CLOTH,.053)
	k.box(0,.782,-.73,.694,.161,.401,"f8f5dd",k.CLOTH,.052)
	k.box(0,.735,.304,.973,.087,1.442,color,k.CLOTH,.03)
	k.box(0,.785,-.355,.954,.043,.185,"d9ddcc",k.CLOTH)
	for s in [-1,1]:
		k.box(s*.448,.639,.326,.087,.174,1.358,color,k.CLOTH,.029)
		k.box(s*.496,.707,-.416,.048,.412,.062,STEEL,k.METAL)
		k.box(s*.496,.71,.301,.048,.418,.062,STEEL,k.METAL)
		k.box(s*.496,.902,-.063,.058,.067,.81,CHROME,k.METAL)
	k.part_name="Phiếu theo dõi"
	k.box(.18,.661,1.119,.28,.196,.011,BONE,k.print_face(13,k.PACK,FACE))
	_end(k,parent)

static func stretcher(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"stretcher","Băng ca gấp","utility")
	k.hit(0,.406,0,.793,.812,2.10)
	_casters(k,.301,.803)
	for s in [-1,1]:
		k.box(s*.301,.186,0,.085,.066,1.839,SLATE,k.METAL)
		for t in [-1,1]:
			var home=k.frame
			k.frame=home.translated_local(Vector3(s*(.27+t*.038),.41,0)).rotated_local(Vector3.RIGHT,t*.375)
			k.box(0,0,0,.068,.077,1.074,"de983e",k.METAL)
			k.frame=home
		k.box(s*.314,.411,0,.084,.128,.128,SLATE,k.METAL)
		k.box(s*.361,.624,0,.067,.083,2.117,STEEL,k.METAL)
		for z0 in [-.491,.491]:k.box(.361*s,.739,z0,.056,.219,.058,STEEL,k.METAL)
		k.box(.361*s,.85,0,.058,.057,1.071,RUST,k.PLASTIC)
		k.box(0,.627,s*1.019,.671,.076,.077,RUBBER,k.PLASTIC)
	k.box(0,.637,0,.681,.079,1.944,SLATE,k.METAL)
	k.box(0,.734,0,.638,.135,1.906,VINYL,k.PLASTIC,.042)
	for z0 in [-.419,.334]:k.box(0,.802,z0,.66,.018,.091,RUST,k.CLOTH)
	k.box(0,.834,-.715,.488,.1,.273,BONE,k.CLOTH,.031)
	_end(k,parent)

static func wheelchair(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"wheelchair","Xe lăn có gác chân","utility")
	k.hit(0,.445,0,.738,.89,1.033)
	k.box(0,.468,-.059,.502,.106,.489,VINYL,k.PLASTIC,.033)
	k.box(0,.737,-.312,.488,.486,.091,"386478",k.CLOTH,.031)
	for s in [-1,1]:
		k.box(s*.266,.628,-.312,.049,.674,.057,CHROME,k.METAL)
		k.box(s*.266,.933,-.413,.066,.072,.197,RUBBER,k.PLASTIC)
		k.box(s*.266,.487,.144,.046,.371,.061,STEEL,k.METAL)
		k.box(s*.266,.694,-.052,.09,.061,.461,RUBBER,k.PLASTIC)
		k.box(s*.239,.339,-.034,.051,.059,.604,STEEL,k.METAL)
		k.box(s*.239,.213,.248,.05,.223,.048,CHROME,k.METAL)
		k.box(s*.19,.303,.23,.048,.347,.054,STEEL,k.METAL)
		k.box(s*.19,.125,.258,.044,.057,.133,SLATE,k.METAL)
		k.box(s*.134,.142,.411,.206,.049,.244,SLATE,k.METAL)
		# The spoke guard is printed onto the outer cap of the wheel.
		var home=k.frame
		k.frame=home.translated_local(Vector3(s*.339,.31,-.159)).rotated_local(Vector3.BACK,-s*PI*.5)
		k.sculpt(k.Form.ROLL,0,0,0,.62,.082,.62,RUBBER,k.print_face(12,k.PLASTIC,TOP))
		k.sculpt(k.Form.ROLL,0,.048,0,.104,.015,.104,STEEL,k.METAL)
		k.frame=home.translated_local(Vector3(s*.247,.085,.226)).rotated_local(Vector3.BACK,-s*PI*.5)
		k.sculpt(k.Form.ROLL,0,0,0,.17,.058,.17,RUBBER,k.PLASTIC)
		k.frame=home
	_end(k,parent)

static func iv(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"iv","Giá truyền dịch","utility")
	_base(k,.179,.19)
	k.hit(0,1.,0,.356,2.,.361)
	k.box(0,.678,0,.067,.94,.068,STEEL,k.METAL)
	k.box(0,1.132,0,.084,.111,.086,TEAL,k.PLASTIC)
	k.box(0,1.626,0,.042,.96,.042,CHROME,k.METAL)
	k.box(0,2.086,0,.449,.042,.043,STEEL,k.METAL)
	for s in [-1,1]:k.box(s*.217,2.112,0,.037,.081,.038,CHROME,k.METAL)
	k.sculpt(k.Form.HANDLE,.134,2.034,0,.084,.112,.022,CHROME,k.METAL)
	k.box(.134,1.854,0,.164,.267,.084,"a4c9c6",k.PLASTIC,.028)
	k.box(.134,1.869,.043,.122,.096,.009,BONE,k.print_face(13,k.PACK,FACE))
	k.box(.134,1.676,0,.038,.099,.039,TEAL,k.PLASTIC)
	k.box(.134,1.462,0,.014,.336,.014,CHROME,k.PLASTIC)
	_end(k,parent)

static func oxygen(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"oxygen","Bình ôxy và xe đẩy","utility")
	k.hit(0,.67,0,.408,1.34,.421)
	for s in [-1,1]:
		k.box(s*.164,.091,-.122,.084,.182,.164,RUBBER,k.PLASTIC)
		k.box(s*.128,.713,-.151,.042,1.18,.039,STEEL,k.METAL)
	k.box(0,1.312,-.149,.318,.052,.059,RUBBER,k.PLASTIC)
	k.box(0,.112,.032,.339,.07,.368,SLATE,k.METAL)
	k.sculpt(k.Form.ROLL,0,.616,.024,.267,.94,.267,"456856",k.METAL)
	k.sculpt(k.Form.CAP,0,1.103,.024,.267,.114,.267,ENAMEL,k.METAL)
	for h in [.314,.896]:
		k.sculpt(k.Form.ROLL,0,h,.024,.294,.063,.294,SLATE,k.METAL)
	k.box(0,.648,.159,.143,.165,.01,ENAMEL,k.print_face(15,k.METAL,FACE))
	k.box(0,1.199,.024,.083,.092,.091,"c19045",k.METAL)
	k.box(-.045,1.227,.026,.224,.061,.061,"d7aa5f",k.METAL)
	k.box(.057,1.276,.086,.133,.124,.077,SLATE,k.print_face(6,k.METAL,FACE))
	_end(k,parent)

static func monitor(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"monitor","Máy theo dõi CRT di động","office")
	k.hit(0,.698,0,.582,1.396,.531)
	_base(k,.204,.21)
	k.box(0,.594,0,.138,.717,.12,BONE,k.METAL)
	k.box(0,.551,0,.477,.063,.403,STEEL,k.METAL)
	k.box(0,.619,-.032,.379,.092,.278,RUST,k.print_face(9,k.CLOTH,FACE))
	k.box(0,.968,0,.564,.066,.484,SLATE,k.METAL)
	k.box(0,1.195,-.043,.464,.371,.357,BONE,k.print_face(11,k.PLASTIC,k.Faces.TOP),.033)
	k.box(0,1.214,.182,.544,.429,.14,ENAMEL,k.PLASTIC,.034)
	k.box(0,1.214,.254,.478,.359,.01,SLATE,k.print_face(0,k.GLAZE,FACE),0.,.43)
	k.sculpt(k.Form.HANDLE,0,1.411,-.049,.271,.107,.049,SLATE,k.PLASTIC)
	_end(k,parent)

static func lamp(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"lamp","Đèn khám cần gập","light")
	k.hit(0,.864,-.073,.394,1.728,.441)
	_base(k,.204,.209)
	k.box(-.164,.834,-.162,.061,1.282,.067,CHROME,k.METAL)
	k.box(-.164,.584,-.162,.084,.774,.088,BONE,k.METAL)
	k.box(-.164,1.461,-.162,.14,.128,.14,TEAL,k.METAL,.031)
	var home=k.frame
	k.frame=home.translated_local(Vector3(-.032,1.626,-.162)).rotated_local(Vector3.BACK,-.682)
	k.box(0,0,0,.069,.433,.071,STEEL,k.METAL)
	k.frame=home
	k.box(.103,1.793,.003,.07,.073,.373,CHROME,k.METAL)
	k.frame=home.translated_local(Vector3(.103,1.702,.165)).rotated_local(Vector3.RIGHT,-.53)
	k.sculpt(k.Form.CAP,0,0,0,.312,.18,.312,TEAL,k.METAL)
	k.sculpt(k.Form.ROLL,0,-.088,0,.326,.037,.326,STEEL,k.METAL)
	k.sculpt(k.Form.ROLL,0,-.111,0,.268,.026,.268,k.BULB,k.CHINA)
	_end(k,parent)

static func curtain(k,x,z,yaw=0.,color="86bdb0"):
	var parent=_begin(k,x,z,yaw,"curtain","Vách rèm di động","utility",color)
	k.hit(0,.966,0,1.794,1.932,.19)
	_casters(k,.852,.193)
	for s in [-1,1]:
		k.box(s*.852,.183,0,.076,.049,.517,SLATE,k.METAL)
		k.box(s*.852,1.091,0,.045,1.771,.055,CHROME,k.METAL)
	k.box(0,1.973,0,1.792,.052,.064,STEEL,k.METAL)
	var home=k.frame
	for j in 7:
		var dx=(j-3)*.231
		k.box(dx,1.903,0,.038,.119,.044,SLATE,k.METAL)
		k.frame=home.translated_local(Vector3(dx,1.105,0)).rotated_local(Vector3.UP,.344 if j%2==0 else -.344)
		k.box(0,0,0,.251,1.519,.034,color if j%2==0 else Color(color).darkened(.09),k.CLOTH)
		k.box(0,-.661,0,.247,.062,.041,TEAL,k.CLOTH)
		k.frame=home
	_end(k,parent)

static func cabinet(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"cabinet","Tủ vật tư cửa kính","office")
	k.hit(0,.985,0,1.206,1.97,.468)
	k.box(0,.076,-.019,1.096,.152,.419,SLATE,k.METAL)
	k.box(0,1.031,-.037,1.194,1.758,.419,"7faaa5",k.METAL,.029)
	k.box(0,1.945,-.014,1.218,.07,.459,ENAMEL,k.METAL)
	for s in [-1,1]:
		k.box(s*.289,.434,.191,.559,.518,.05,"a4c1bc",k.METAL)
		k.box(s*.289,1.309,.187,.559,1.152,.047,STEEL,k.METAL)
		for j in 2:
			k.box(s*.289,1.039+.529*j,.213,.498,.525,.009,GLASS,k.print_face(7 if (s<0)==(j==0) else 8,k.GLAZE,FACE))
		for h in [.565,.985]:k.box(.079*s,h,.231,.041,.152,.036,SLATE,k.METAL)
	k.box(0,.717,.2,1.16,.033,.06,SLATE,k.METAL)
	_end(k,parent)

static func pharmacy(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"pharmacy","Kệ thuốc và ngăn lĩnh đơn","shop")
	k.hit(0,1.,0,1.62,2.,.466)
	k.box(0,.08,-.028,1.539,.16,.423,SLATE,k.METAL)
	k.box(0,1.089,-.215,1.62,1.858,.054,"485d57",k.METAL)
	for s in [-1,1]:k.box(.777*s,1.089,-.014,.081,1.858,.432,"839d95",k.METAL)
	for i in 5:
		var y=.188+i*.431
		k.box(0,y,.003,1.481,.056,.471,ENAMEL,k.METAL)
		if i==4:break
		for j in 3:
			var kind=[[9,7,9],[7,8,7],[8,7,8],[7,7,9]][i][j]
			k.box((j-1)*.48,y+.212,-.036+.029*((j+i)%2),.471,.369,.298,BONE,k.print_face(kind,k.PACK,FACE))
	k.box(0,1.959,.107,1.506,.126,.09,TEAL,k.METAL)
	k.word("RX",0,1.958,.162,.014,ENAMEL,0.)
	_end(k,parent)

static func fridge(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"fridge","Tủ lạnh y tế","utility")
	k.hit(0,.954,0,.786,1.908,.719)
	k.box(0,.067,-.021,.713,.134,.652,SLATE,k.METAL)
	k.box(0,1.022,-.067,.792,1.776,.594,ENAMEL,k.METAL,.034)
	k.box(0,.217,.251,.709,.156,.075,SLATE,k.print_face(14,k.METAL,FACE))
	k.box(0,1.082,.244,.74,1.541,.042,SLATE,k.METAL)
	k.box(0,1.082,.286,.721,1.496,.07,"c3d5ce",k.METAL)
	for i in 3:
		k.box(0,.649+i*.41,.325,.588,.397,.011,TEAL,k.print_face(7 if i!=1 else 8,k.GLAZE,FACE),0.,.064)
	k.box(.32,1.082,.349,.04,.412,.05,SLATE,k.METAL)
	k.box(0,1.787,.343,.306,.086,.026,TEAL,k.METAL)
	k.word("COLD",0,1.786,.361,.01,ENAMEL,0.)
	_end(k,parent)

static func trolley(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"trolley","Xe đẩy dụng cụ","utility")
	k.hit(0,.505,0,.808,1.01,.486)
	_casters(k,.348,.194)
	for s in [-1,1]:
		var home=k.frame
		k.frame=home.translated_local(Vector3(.348*s,.151,0)).rotated_local(Vector3.UP,PI*.5)
		_rail(k,0,0,0,.431,.822,.046)
		k.frame=home
	for h in [.211,.503,.817]:
		k.box(0,h,0,.753,.04,.465,STEEL,k.METAL)
		k.box(0,h+.027,.213,.727,.036,.032,CHROME,k.METAL)
	k.box(-.063,.337,-.011,.419,.212,.328,BONE,k.print_face(9,k.CLOTH,FACE))
	k.box(.011,.624,.01,.584,.202,.29,TEAL,k.print_face(7,k.PLASTIC,FACE))
	k.box(-.119,.854,0,.349,.034,.318,SLATE,k.METAL)
	for i in 3:
		var px=(i-1)*.101-.119
		k.sculpt(k.Form.ROLL,px,.947,0,.087,.152,.087,"985825",k.GLAZE)
		k.sculpt(k.Form.ROLL,px,1.034,0,.074,.033,.074,ENAMEL if i!=1 else RUST,k.PLASTIC)
	k.box(.169,.88,.013,.147,.085,.265,ENAMEL,k.CLOTH)
	_end(k,parent)

static func lab(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"lab","Bàn kính hiển vi","office")
	k.hit(0,.463,0,1.82,.926,.75)
	_legs(k,.824,.282,.811)
	k.box(0,.767,-.033,1.77,.13,.61,TEAL,k.METAL)
	k.box(0,.872,0,1.835,.108,.745,SLATE,k.STONE,.029)
	k.box(0,.996,-.346,1.824,.141,.052,SLATE,k.STONE)
	for s in [-1,1]:
		k.box(.578*s,.452,-.013,.461,.702,.6,"728985",k.METAL)
		for j in 3:
			k.box(.578*s,.23+.221*j,.301,.438,.212,.049,"a7b9ac",k.METAL)
			k.box(.578*s,.25+.221*j,.339,.164,.035,.035,SLATE,k.METAL)
	k.part_name="Kính hiển vi"
	var home=k.frame
	k.frame=home.translated_local(Vector3(-.334,.926,0)).rotated_local(Vector3.UP,.645)
	k.box(0,.039,0,.248,.078,.351,BONE,k.PLASTIC,.028)
	k.box(0,.235,-.112,.085,.325,.095,ENAMEL,k.METAL)
	k.box(0,.381,-.025,.092,.073,.248,ENAMEL,k.METAL)
	k.box(0,.187,.04,.291,.039,.154,RUBBER,k.METAL)
	k.box(.041,.21,.042,.112,.01,.052,GLASS,k.GLAZE)
	k.sculpt(k.Form.ROLL,0,.102,.042,.095,.054,.095,"9faead",k.METAL)
	k.sculpt(k.Form.ROLL,0,.317,.062,.069,.105,.069,STEEL,k.METAL)
	k.sculpt(k.Form.ROLL,0,.422,.062,.106,.116,.106,ENAMEL,k.METAL)
	k.frame=k.frame.translated_local(Vector3(0,.52,.09)).rotated_local(Vector3.RIGHT,.503)
	k.sculpt(k.Form.ROLL,0,0,0,.061,.131,.061,RUBBER,k.PLASTIC)
	k.frame=home
	k.part_name="Giá ống và sổ"
	k.box(.432,.962,-.132,.437,.072,.166,TEAL,k.PLASTIC)
	for j in 5:
		var px=.288+j*.072
		k.box(px,1.066,-.132,.036,.144,.036,"bbdbdc",k.GLAZE)
		k.box(px,1.151,-.132,.043,.035,.043,RUST if j<2 else VINYL,k.PLASTIC)
	k.box(.333,.946,.169,.397,.039,.268,ENAMEL,k.print_face(13,k.PACK,TOP))
	_end(k,parent)

static func scale(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"scale","Cân sức khỏe quả trượt","utility")
	k.hit(0,.664,-.033,.475,1.328,.54)
	k.box(0,.078,0,.518,.156,.648,ENAMEL,k.METAL,.036)
	k.box(0,.17,.064,.465,.035,.463,SLATE,k.RIB)
	k.box(0,.718,-.24,.086,1.126,.094,STEEL,k.METAL)
	k.box(0,1.761,-.259,.033,.948,.036,SLATE,k.METAL)
	k.box(0,2.195,-.135,.054,.044,.281,STEEL,k.METAL)
	k.box(0,1.323,-.206,.524,.176,.134,ENAMEL,k.print_face(11,k.PLASTIC,FACE),.029)
	_end(k,parent)

static func sink(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"sink","Bồn rửa phòng khám","bath")
	k.hit(0,.463,0,1.177,.926,.632)
	k.box(0,.066,-.02,1.079,.132,.538,SLATE,k.METAL)
	# Stop the cabinet below the actual well, including its base thickness.
	k.box(0,.418,-.039,1.148,.572,.536,"6d9690",k.METAL)
	for s in [-1,1]:
		k.box(s*.279,.422,.246,.531,.507,.064,"99b8ad",k.METAL)
		k.box(s*.092,.562,.297,.049,.142,.046,SLATE,k.METAL)
	k.basin_top(0,0,1.197,.658,.924,.22,-.093,.043,.632,.41)
	k.tap(-.093,.924,-.238)
	k.box(0,.971,-.304,1.197,.094,.048,ENAMEL,k.CHINA)
	k.box(.41,1.01,-.075,.102,.172,.132,TEAL,k.PLASTIC,.029)
	k.box(.41,1.119,-.075,.046,.059,.049,ENAMEL,k.PLASTIC)
	k.box(.41,1.155,-.041,.046,.024,.116,ENAMEL,k.PLASTIC)
	_end(k,parent)

static func waiting(k,x,z,yaw=0.,color="417172"):
	var parent=_begin(k,x,z,yaw,"waiting","Ghế chờ ba chỗ","office",color)
	k.hit(0,.458,0,1.925,.916,.627)
	for s in [-1,1]:
		k.box(s*.691,.033,0,.107,.066,.553,SLATE,k.METAL)
		k.box(s*.691,.195,0,.091,.266,.096,STEEL,k.METAL)
	k.box(0,.342,-.046,1.866,.091,.124,SLATE,k.METAL)
	for i in 3:
		var px=(i-1)*.611
		k.box(px,.417,-.197,.406,.095,.187,STEEL,k.METAL)
		k.box(px,.438,.06,.568,.12,.493,color,k.PLASTIC,.043)
		var home=k.frame
		k.frame=home.translated_local(Vector3(px,.707,-.227)).rotated_local(Vector3.RIGHT,-.145)
		k.box(0,0,0,.564,.464,.111,color,k.PLASTIC,.04)
		k.frame=home
	for s in [-1,1]:
		k.box(s*.913,.491,-.048,.048,.261,.077,STEEL,k.METAL)
		k.box(s*.913,.639,.028,.083,.062,.407,RUBBER,k.PLASTIC)
	_end(k,parent)

static func water(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"water","Bình nước uống","utility")
	k.hit(0,.686,0,.424,1.372,.427)
	k.box(0,.056,-.019,.351,.112,.348,SLATE,k.METAL)
	k.box(0,.331,-.007,.424,.441,.417,ENAMEL,k.PLASTIC,.03)
	k.box(0,.684,-.089,.386,.266,.244,STEEL,k.PLASTIC)
	k.box(0,.685,.042,.322,.226,.03,SLATE,k.PLASTIC)
	k.box(0,.884,0,.427,.143,.427,ENAMEL,k.PLASTIC,.031)
	k.box(0,.553,.119,.338,.035,.191,RUBBER,k.RIB)
	for s in [-1,1]:k.box(s*.077,.787,.113,.064,.076,.09,RUST if s<0 else TEAL,k.PLASTIC)
	k.sculpt(k.Form.ROLL,0,.984,0,.187,.06,.187,SLATE,k.PLASTIC)
	var home=k.frame
	k.frame=home.translated_local(Vector3(0,1.057,0)).rotated_local(Vector3.RIGHT,PI)
	k.sculpt(k.Form.CAP,0,0,0,.308,.107,.308,GLASS,k.GLAZE)
	k.frame=home
	k.sculpt(k.Form.ROLL,0,1.247,0,.308,.286,.308,"78afb5",k.GLAZE)
	for h in [1.153,1.312]:k.sculpt(k.Form.ROLL,0,h,0,.325,.041,.325,GLASS,k.GLAZE)
	_end(k,parent)

static func desk(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"desk","Bàn hành chính phòng khám","office")
	k.hit(0,.389,0,1.907,.778,.842)
	k.box(0,.507,-.323,1.745,.437,.064,"5b6b63",k.METAL)
	for s in [-1,1]:
		k.box(.672*s,.064,0,.373,.128,.628,SLATE,k.METAL)
		k.box(.672*s,.417,0,.437,.584,.686,"849991",k.METAL)
		for j in 2:
			k.box(.672*s,.275+j*.274,.357,.397,.246,.049,"bec3ac",k.METAL)
			k.box(.672*s,.314+j*.274,.395,.157,.045,.043,SLATE,k.METAL)
	k.box(0,.744,0,1.917,.092,.846,k.HONEY,k.WOOD,.028)
	var home=k.frame
	k.frame=home.translated_local(Vector3(-.139,.79,-.029))
	k.computer_parts(1,false)
	k.frame=home.translated_local(Vector3(.636,.79,-.229))
	k.part_name="Máy bàn"
	k.land_set(.309,BONE,TEAL,true)
	k.frame=home
	k.part_name="Hồ sơ"
	k.box(-.679,.921,-.197,.417,.262,.274,SLATE,k.print_face(10,k.PACK,FACE))
	k.box(-.711,.807,.167,.361,.034,.281,ENAMEL,k.print_face(13,k.PACK,TOP))
	_end(k,parent)

static func viewer(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"viewer","Hộp đèn đọc phim","office")
	k.box(0,1.64,.052,1.129,.78,.102,SLATE,k.METAL,.03)
	k.box(0,1.64,.106,1.077,.722,.009,ENAMEL,k.CHINA,0.,.19)
	for j in 2:
		var px=-.259+.518*j
		k.box(px,1.633,.113,.47,.626,.006,VINYL,k.print_face(j+1,k.GLAZE,FACE),0.,.53)
		k.box(px,1.957,.11,.312,.029,.016,STEEL,k.METAL)
	_end(k,parent)

static func poster(k,x,z,yaw=0.,design=0):
	var style=posmod(design,2)
	var parent=_begin(k,x,z,yaw,"poster","Áp phích phòng khám","decor","vision" if style else "heart")
	k.box(0,1.63,.015,.714,.874,.027,k.CORD,k.WOOD)
	k.box(0,1.63,.032,.668,.825,.01,ENAMEL,k.print_face(3+style,k.PACK,FACE))
	_end(k,parent)

static func clock(k,x,z,yaw=0.):
	var parent=_begin(k,x,z,yaw,"clock","Đồng hồ tường phòng chờ","decor")
	k.frame=k.frame.translated_local(Vector3(0,2.31,.039)).rotated_local(Vector3.RIGHT,PI*.5)
	k.sculpt(k.Form.ROLL,0,0,0,.399,.075,.399,RUBBER,k.print_face(5,k.PLASTIC,TOP))
	_end(k,parent)
