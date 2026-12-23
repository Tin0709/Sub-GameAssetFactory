extends RefCounted
## Greyford infected. Dimensions are in metres, +Z forward. Each rigid
## joint has one vertex-coloured mesh, including its clothing and tears.
var brush := SurfaceTool.new()
var paint := StandardMaterial3D.new()
var kind:int
var skin:String
var shadow:String
var hair:String
var shirt:String
var pants:String
var boots:String
const INK := "302735"
const SCAR := "874750"
const SOLE := "2e2430"

func _init(variant:int) -> void:
	kind = variant
	skin = ["aba7a4","959598","b2acae"][kind]
	shadow = ["70686f","646371","746977"][kind]
	hair = ["5b302d","393038","302634"][kind]
	shirt = ["28736d","354453","93445d"][kind]
	pants = ["393549","394150","393040"][kind]
	boots = ["693e32","815034","523342"][kind]
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .94
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)

func joint(parent:Node3D, label:String, pos:Vector3) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = brush.commit()
	mesh.material_override = paint
	parent.add_child(mesh,true)
	mesh.position = pos
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	return mesh

func tri(a:Vector3,b:Vector3,c:Vector3,col:String) -> void:
	var n := (b-a).cross(c-a)
	if n.length_squared()<1.e-15:return
	brush.set_normal(n.normalized())
	brush.set_color(Color(col).srgb_to_linear())
	for p in [a,c,b]: brush.add_vertex(p)

# Join clipped rectangular sections. Rows specify y, width, depth and
# optional centre offsets x, z. Most shapes taper through the joints.
func loft(rows:Array,colour:Variant,cut:=.24,angle:=0.) -> void:
	var prev := PackedVector3Array()
	for j in rows.size():
		var row:Array = rows[j]
		var mid := Vector3(row[3] if row.size()>3 else 0.,row[0],row[4] if row.size()>4 else 0.)
		var span := Vector3(row[1],0.,row[2])*.5
		var t := 1.-cut*2.
		var ring := PackedVector3Array()
		for p in [Vector3(-t,0,1),Vector3(t,0,1),Vector3(1,0,t),Vector3(1,0,-t),Vector3(t,0,-1),Vector3(-t,0,-1),Vector3(-1,0,-t),Vector3(-1,0,t)]:
			ring.append(mid+(p*span).rotated(Vector3.BACK,angle))
		var col:String = colour if colour is String else colour[maxi(j-1,0)]
		for i in 8:
			var k := (i+1)%8
			if j==0:tri(mid,ring[k],ring[i],col)
			else:
				tri(prev[i],prev[k],ring[k],col)
				tri(prev[i],ring[k],ring[i],col)
			if j==rows.size()-1:tri(mid,ring[i],ring[k],col)
		prev = ring

func box(x:float,y:float,z:float,w:float,h:float,d:float,col:String,angle:=0.) -> void:
	var v := Vector3.UP.rotated(Vector3.BACK,angle)*h*.5
	loft([[y-v.y,w,d,x-v.x,z],[y+v.y,w,d,x+v.x,z]],col,.055,angle)

# Angular locks and uneven strips of torn fabric. Fold both sides of
# each strip toward its ridge so it stays readable in a three-quarter view.
func flap(x:float,y:float,z:float,w:float,h:float,dx:float,dz:float,col:String) -> void:
	var a := Vector3(x-w*.5,y,z)
	var b := Vector3(x+w*.5,y,z)
	var c := Vector3(x+dx,y-h,z+dz)
	var ridge := Vector3(x+dx*.25,y-h*.32,z+dz*.4+signf(z)*w*.18)
	if z<0:
		var tmp := a
		a = b
		b = tmp
	tri(a,c,ridge,col)
	tri(c,b,ridge,col)
	tri(b,a,ridge,col)
	tri(a,b,c,col)

func torso(root:Node3D) -> MeshInstance3D:
	loft([[-.059,.239,.162],[.031,.298,.187],[.108,.231,.152]],pants)
	loft([[.022,.301,.19],[.068,.29,.184]],"473038")
	box(.016,.045,.099,.072,.044,.019,"b59163")
	loft([[.067,.238,.157],[.144,.214,.148],[.273,.245,.18],[.356,.282,.157],[.394,.142,.11]],["baab8e","d1c4a6",shirt,shirt])
	loft([[.34,.119,.114],[.47,.102,.103]],shadow)
	var outer := ["1e625f","db6929","82344e"][kind] as String
	var trim := ["41857a","ffb43f","b85869"][kind] as String
	for s in [-1,1]:
		loft([[.007+.032*s,.102,.21,.121*s],[.16,.085,.182,.104*s],[.292,.102,.215,.111*s],[.359,.121,.178,.109*s],[.39,.068,.112,.086*s]],outer,.14)
		box(.071*s,.241,.109,.039,.21,.024,trim,-.14*s)
		flap(.12*s,.059,.106,.103,.124+.035*s,.042*s,.021,outer)
		flap(.113*s,.046,-.105,.11,.122-.043*s,-.044*s,-.055,outer)
		flap(.086*s,.045,.106,.059,.084,-.02*s,.015,trim)
	loft([[.057,.26,.056,0,-.078],[.31,.291,.049,0,-.081],[.377,.233,.041,0,-.071]],outer)
	if kind==0:
		# Shop apron tied around the hips, one loose strap and a name badge.
		box(0,.175,.113,.206,.204,.026,"814033")
		box(0,.12,.13,.218,.033,.021,"542f2e")
		box(-.029,.153,.136,.099,.067,.016,"a05438")
		box(.095,.286,.139,.106,.048,.016,"f2d8a3",-.21)
		box(.09,.283,.15,.057,.012,.005,"48545a",-.21)
		for s in [-1,1]:
			box(s*.084,.324,.1,.03,.144,.044,"64372d",-.18*s)
		for k in 4:flap(-.081+.054*k,.087,.126,.068,[.145,.095,.062,.131][k],.018,.024,"814033")
		box(0,.136,-.12,.292,.031,.017,"603336")
		flap(.043,.15,-.14,.046,.129,.038,-.036,"773c32")
		flap(.034,.15,-.14,.045,.085,-.052,-.039,"9b4b39")
		box(-.053,.168,.15,.014,.084,.01,"503235",.53)
		box(-.024,.155,.15,.013,.056,.01,"582d2e",.53)
		loft([[.333,.19,.193],[.383,.243,.19],[.41,.192,.148]],["a73e30","d15a35"])
		flap(.005,.377,.107,.16,.08,-.037,.038,"ad4136")
	elif kind==1:
		loft([[.062,.241,.181],[.359,.239,.172]],shirt)
		for s in [-1,1]:
			box(.117*s,.3,0,.049,.16,.222,"f6c14a",-.08*s)
			box(.119*s,.172,0,.096,.053,.201,"f1d9a5")
			box(.115*s,.163,0,.1,.018,.208,"b9b9a6")
			box(.161*s,.064,.044,.084,.106,.15,"603c2c")
			box(.161*s,.092,.119,.092,.044,.022,"925936")
		box(-.105,.26,.132,.084,.099,.046,"33303b")
		box(-.128,.348,.131,.012,.121,.018,INK)
		for i in 3:box(-.105,.232+.018*i,.157,.055,.008,.005,"77747a")
		for i in 2:box(.128,.222+.021*i,.115,.072,.015,.01,"683239",-.42)
		box(0,.173,-.109,.241,.047,.018,"dbcb9e")
		for i in 3:box(-.035,.173+.035*i,-.123,.11,.016,.013,"733937",-.65)
	else:
		loft([[.034,.22,.194],[.311,.23,.196],[.378,.246,.155]],shirt)
		loft([[.324,.286,.223],[.387,.376,.259],[.417,.302,.191]],["63283f",trim])
		box(0,.195,.108,.014,.28,.014,"e19b68")
		for s in [-1,1]:
			box(.049*s,.31,.134,.013,.115+s*.027,.019,"e7c48b",.128*s)
			box(.1*s,.271,.132,.046,.212,.027,"4d485b",-.15*s)
			box(.109*s,.239,.15,.05,.03,.012,"b9a779")
		loft([[.074,.238,.128,0,-.154],[.126,.291,.164,0,-.172],[.314,.273,.174,0,-.168],[.36,.244,.12,0,-.157]],["45394b","44516b","616980"])
		box(0,.172,-.258,.207,.106,.054,"526384")
		box(.033,.194,-.288,.064,.032,.012,"db9d50")
		flap(-.068,.208,-.286,.068,.091,.026,-.045,"342f42")
		for i in 3:box(.036,.114+i*.033,.149,.074,.015,.013,"502337",.36)
	return joint(root,"Spine",Vector3.ZERO)

func face(chest:Node3D) -> MeshInstance3D:
	# Narrow chin, broad temples, inset sockets and a pale vertical gaze.
	loft([[.033,.108,.191,0,.051],[.062,.253,.258,0,.034],[.09,.287,.297,0,.023],[.317,.294,.306,0,.022],[.375,.238,.228]],skin,.113)
	for s in [-1,1]:
		var y:float = .164+.007*s
		loft([[.108,.054,.065,.139*s,.099],[.162,.068,.08,.163*s,.098],[.196,.041,.055,.151*s,.092]],skin,.26)
		box(.077*s,y,.177,.093,.1,.01,shadow)
		box(.078*s,y+.004,.185,.077,.074,.01,"e0ddc4")
		box(.061*s,y+.003,.192,.034,.074,.006,"534956")
		box(.06*s,y+.013,.197,.016,.032,.006,"f7e9b6")
		box(.079*s,y+.058,.195,.1,.027,.027,hair,.143*s)
		box(.091*s,.11,.177,.063,.014,.008,"82757b",-.11*s)
	if kind==0:
		box(.003,.084,.174,.082,.014,.01,"593942",.07)
		box(.039,.072,.173,.014,.034,.009,SCAR,-.19)
		box(-.102,.112,.181,.019,.082,.013,SCAR,-.48)
		box(-.079,.091,.178,.01,.048,.009,"703b46",-.48)
	elif kind==1:
		box(-.009,.086,.177,.124,.035,.015,INK,-.055)
		box(.007,.096,.187,.053,.012,.011,"c5b7a1")
		box(.087,.098,.187,.032,.043,.012,"673543",.19)
		box(.064,.077,.19,.015,.041,.014,SCAR,.14)
	else:
		box(-.01,.08,.176,.074,.024,.01,"53333f",-.11)
		box(-.071,.093,.184,.041,.016,.012,SCAR,.17)
		for i in 3:box(.08+.016*i,.135,.2,.008,.042,.01,"694050",-.28)
	# Volume at the back and broken, overlapping planes at the hairline.
	if kind!=2:
		loft([[.088,.279,.159,0,-.098],[.215,.386,.232,0,-.064],[.334,.374,.256,0,-.041],[.41,.262,.212,0,-.005]],hair,.29)
	if kind==0:
		loft([[.28,.343,.371,0,.009],[.369,.385,.348,0,.006],[.429,.276,.297,-.035,.011],[.457,.106,.15,-.031,.012]],hair,.23)
	else:
		loft([[.25,.317,.319,0,.011],[.324,.333,.338,0,.011],[.38,.266,.242]],hair)
	for s in [-1,1]:
		loft([[.103,.037,.078,.147*s,.127],[.232,.063,.104,.161*s,.105],[.34,.077,.133,.15*s,.089]],hair)
	if kind==0:
		# A loose bob escaping a cracked sun visor.
		for s in [-1,1]:
			loft([[.028+.028*s,.08,.152,.183*s,.002],[.137,.113,.2,.198*s,.005],[.285,.103,.224,.177*s,.023],[.346,.079,.175,.141*s,.031]],hair)
			flap(.181*s,.245,.126,.093,.184-.033*s,.037*s,.008,"713932")
		loft([[.316,.45,.399],[.375,.434,.376]],"205556",.19)
		box(0,.322,.213,.393,.041,.145,"286962",.057)
		box(0,.318,.282,.37,.015,.014,"ebab60",.057)
		box(-.027,.353,.202,.096,.036,.01,"e6c78c",.04)
		flap(-.056,.311,.206,.228,.171,-.131,.015,"6b332d")
		flap(.075,.312,.205,.146,.093,.076,-.005,hair)
		flap(.154,.296,.18,.058,.073,.046,.01,"7e4435")
	elif kind==1:
		# Uneven stubble and a work helmet with a strapped head lamp.
		loft([[.003,.144,.191,0,.04],[.032,.266,.272,0,.033],[.07,.296,.302,0,.022]],"463b3f",.17)
		for s in [-1,1]:
			box(s*.117,.073,.148,.051,.058,.046,hair,.16*s)
			box(s*.193,.191,.001,.063,.128,.123,"563a31")
		loft([[.293,.402,.388],[.367,.428,.402],[.438,.343,.349],[.466,.238,.266]],["cd7923","efa431","f7b33b"])
		loft([[.281,.446,.494,0,.037],[.313,.457,.51,0,.037]],"d9891b",.19)
		box(0,.428,0,.082,.095,.337,"ffbe48")
		box(.014,.355,.207,.131,.098,.053,"503d34")
		box(.014,.356,.236,.089,.062,.015,"ffe095")
		flap(-.086,.295,.193,.157,.09,-.058,.012,hair)
	else:
		# Hood follows the skull. Layered lining and a split hem frame the face.
		loft([[-.008,.329,.2,0,-.078],[.201,.458,.261,0,-.07],[.361,.438,.26,0,-.063],[.426,.28,.206,0,-.016]],"6b334f",.3)
		loft([[.354,.455,.417,0,.011],[.439,.361,.373,-.016,.007],[.487,.207,.24,-.015,0]],["99465d","ab5266"])
		for s in [-1,1]:
			loft([[.008,.076,.198,.203*s,.025],[.142,.102,.322,.201*s,.043],[.332,.091,.303,.189*s,.063],[.407,.073,.277,.155*s,.046]],shirt,.15)
			box(.191*s,.24,.199,.028,.228,.026,"bd636d",.07*s)
			flap(.195*s,.136,.202,.066,.143,.008*s,-.022,"ae5066")
		flap(.052,.364,.218,.239,.169,-.109,.002,hair)
		flap(-.095,.342,.213,.152,.119,-.057,-.01,"41303e")
		flap(.135,.341,.205,.083,.131,.015,.006,hair)
		for i in 3:box(.201,.23+i*.026,.22,.048,.012,.009,"e8b08a",-.38)
	return joint(chest,"Head",Vector3(0,.421,.047))

func arm(chest:Node3D,s:int) -> Array:
	var cloth := shirt if kind!=1 else "414a55"
	var long_sleeve:bool = s==1 if kind==0 else s==-1
	var width := .14 if kind==1 else .118
	loft([[-.236,.087,.084],[-.128,.103,.112],[.005,.088,.11]],skin)
	var cuff := -.18 if long_sleeve else -.086
	loft([[cuff,width,.143],[-.049,width+.009,.154],[.017,width*.84,.129],[.045,.057,.072]],cloth)
	loft([[cuff-.025,width+.013,.15],[cuff+.024,width+.016,.159]],["438379","585862","a55365"][kind])
	for j in 3:
		flap((j-1)*.04,cuff-.009,.068,.051,.041+.026*((j+kind)%3),.008*s,-.015,cloth)
	flap(.013,cuff,-.069,.098,.09,-.034,.014,cloth)
	box(.052*s,cuff+.047,0,.029,.043,.069,"d29853" if kind!=2 else "ebae90")
	var upper := joint(chest,"Upper",Vector3((.199 if kind==1 else .175)*s,.327,0))
	loft([[-.214,.071,.082],[-.062,.094,.103],[.026,.085,.081]],skin)
	if long_sleeve:
		loft([[-.127,.088,.102],[-.084,.106,.115],[-.048,.094,.117]],["aea398","e1c9a5"])
		box(0,-.077,.057,.04,.044,.01,SCAR,.26)
	else:
		for i in 2:box(.013,-.05-.032*i,.051,.064,.012,.009,SCAR,.37)
	loft([[-.195,.093,.094],[-.164,.101,.103]],boots)
	var lower := joint(upper,"Lower",Vector3(0,-.207,0))
	var glove := "4d3740" if kind==1 or long_sleeve else skin
	loft([[-.086,.104,.08],[-.037,.101,.09],[.01,.069,.074]],glove)
	for j in 3:
		var x := (j-1)*.035
		loft([[-.152+.012*j,.027,.043,x,.012],[-.097,.032,.061,x,0],[-.074,.032,.067,x,0]],skin if kind!=1 else glove,.18)
	box(-.048*s,-.053,.036,.039,.073,.052,glove,-.38*s)
	return [upper,lower,joint(lower,"Hand",Vector3(0,-.201,0))]

func leg(root:Node3D,s:int) -> Array:
	var fold := ["594652","505361","504053"][kind] as String
	loft([[-.346,.142,.151],[-.271,.167,.172],[-.142,.176,.205],[.034,.164,.183]],pants)
	if s<0 and kind!=2:
		box(-.072,-.12,.013,.061,.135,.152,fold)
		box(-.087,-.075,.013,.042,.04,.162,boots)
		box(-.111,-.108,.042,.013,.03,.032,"ba8d66")
	elif kind==2 and s<0:
		box(.037*s,-.158,.095,.079,.075,.018,"6c5261",.21*s)
		box(.033*s,-.153,.107,.039,.043,.009,"b59978",.21*s)
		flap(.029*s,-.192,.102,.08,.082,.034*s,.006,fold)
	else:
		box(.006,-.233,.087,.097,.074,.016,shadow,.2)
		for j in 2:box(0,-.199-.052*j,.101,.113,.018,.014,fold,.28)
	var thigh := joint(root,"Thigh",Vector3(.098*s,0,0))
	loft([[-.282,.103,.106],[-.226,.119,.118],[-.183,.155,.158],[-.076,.16,.17],[.023,.147,.152]],[shadow,fold,pants,fold])
	if (kind==1 or s==1):
		box(.003,-.034,.081,.124,.112,.042,boots,.095)
		box(.003,-.033,.103,.099,.067,.025,"554445",.095)
	else:
		flap(.033,-.179,.071,.074,.091,.014,-.008,pants)
		flap(-.033,-.173,.061,.063,.057,-.011,-.009,fold)
	loft([[-.345,.115,.131],[-.24,.123,.129],[-.22,.144,.146],[-.187,.141,.14]],[boots,boots,"a2653b" if kind==1 else "704638"])
	var shin := joint(thigh,"Shin",Vector3(0,-.322,0))
	loft([[-.131,.166,.265,0,.051],[-.099,.169,.266,0,.05],[-.059,.164,.252,0,.044],[.009,.128,.141],[.054,.125,.124]],[SOLE,boots,boots,boots],.16)
	box(.002,.005,.089,.098,.026,.032,"cb9a69" if kind==1 else "956a57")
	return [thigh,shin,joint(shin,"Boot",Vector3(0,-.34,0))]
