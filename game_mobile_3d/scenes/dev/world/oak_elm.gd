extends RefCounted
## Hale: brick cottage built around the forward bedroom and a sheltered arch.
## Gibson: low, continuous street line with a screened summer porch.
const OAK="Oak-2"
const ELM="Elm-4"
const RETURN=-1.96
const OAKWOOD="593833"
const STONE="ceac88"
const BRICK="994c39"
const CHARCOAL="403c41"
const ENAMEL="467374"

static func project(k,openings):
	var front=k.depth+k.spec[6][2]
	var run=front-k.depth
	var cx=(RETURN-k.width)*.5
	var length=k.width+RETURN
	var joint=(k.width+RETURN)*.5
	k.window_spans[-1][2]+=run
	k.window_spans[-1][3]+=run
	k.flat_front(joint,(k.width-RETURN)*.5,[[k.entrance-joint,1.56],[openings[2][0]-joint,openings[2][1],1.12]])
	k.flat_front(cx,length*.5,[[0.,openings[0][1],1.]],run)
	for sign in [-1,1]:
		k.at(cx+sign*length*.5,0.,k.depth+run*.5,90.*sign)
		k.cladding(0.,0.,3.05,run-.376)
		k.hit(0.,1.5,0.,run-.376,3.,.29)
		k.at(cx+sign*length*.5,0.,front)
		k.base(0.,1.527,0.,.376,3.054,.376,BRICK,k.BRICK)
		k.box(0.,.209,0.,.459,.418,.437,STONE,k.STONE,.011)
	k.at(RETURN,0.,k.depth)
	k.base(0.,1.528,0.,.376,3.056,.376,BRICK,k.BRICK)
	k.at(cx,0.,k.depth)
	k.box(0.,-.177,(run+.42)*.5,length+.41,.29,run,"837769",k.BLOCK,.009)
	k.box(0.,-.041,run*.5-.06,length-.21,.086,run,"bf8d61",k.WOOD)
	k.box(0.,2.942,run,length-.376,.181,.382,BRICK,k.BRICK,.012)
	k.layer="roof"
	k.box(0.,3.014,run*.5+.21,length+.38,.097,run,k.trim,k.WOOD)

static func hale_roof(k):
	var high=6.458
	var peak=-4.55
	var z=k.depth+k.spec[6][2]
	# The main ridge and crossing meet in the attic, behind the front plane.
	k.gable(0.,0.,k.width+.47,k.depth+.49,3.217,3.288,CHARCOAL,12)
	k.at(0.,0.,0.)
	for hand in [-1,1]:
		var count=10 if hand<0 else 20
		var span=3.03 if hand<0 else 6.87
		var stride=span/count
		for i in count:
			var u=float(i)/count
			var curve=u if hand<0 else u*(1.56-.56*u)
			var y=high-curve*(3.67 if hand<0 else 3.409)
			var x=peak+hand*(i+.5)*stride
			# Individual strips on the valley are solid down to the ceiling.
			var height=maxf(y-3.025,.014)
			if height>.015:
				k.box(x,3.025+height*.5,z,stride,height,.231,k.paint if y<4. else "d9bd94",k.BRICK if y<4. else k.CLOTH)
			k.box(x,y+.094,(z+.394)*.5,stride,.378,z+.435,CHARCOAL,k.TAR,.011)
			k.box(x,y+.028,z+.41,stride,.364,.151,OAKWOOD,k.WOOD,.009)
			k.box(x,y+.231,z+.427,stride,.053,.152,"807271",k.TAR,.006)
	k.box(peak,high+.24,(z+.45)*.5,.394,.168,z+.617,"62514b",k.TAR,.016)
	k.at(peak,0.,z+.148)
	k.box(.26,3.895,0.,4.558,.19,.153,OAKWOOD,k.WOOD,.01)
	k.box(.609,3.111,.069,5.831,.18,.169,OAKWOOD,k.WOOD,.01)
	for s in [-1,1]:
		preload("joinery.gd").beam(k,s*.84,4.961,s*1.664,3.934,.047,.143,OAKWOOD)
		for i in 2:k.box(s*(.791+i*1.088),3.498,.021,.139,.698,.16,OAKWOOD,k.WOOD,.009)
	# Paired attic louvers framed by timber uprights.
	k.box(0.,4.802,0.,1.448,1.479,.148,STONE,k.STONE,.016)
	for s in [-1,1]:
		k.box(.307*s,4.826,.092,.541,1.164,.092,"332828",k.TAR)
		for j in 7:k.box(.307*s,4.34+j*.162,.15,.553,.082,.123,"80583f",k.WOOD,.008)
		k.box(s*.804,4.845,.047,.144,1.789,.173,OAKWOOD,k.WOOD,.009)
	k.box(0.,4.079,.124,1.774,.163,.21,OAKWOOD,k.WOOD,.013)
	k.box(0.,5.591,.044,1.795,.155,.169,OAKWOOD,k.WOOD,.011)
	k.box(0.,6.,.027,.167,.71,.162,OAKWOOD,k.WOOD)
	# Brick flue rises behind the arch. The shoulders shed rain off the joint.
	k.at(1.51,0.,k.depth+.492)
	k.layer="outside"
	k.base(0.,1.46,0.,.682,2.92,.774,BRICK,k.BRICK)
	k.layer="roof"
	k.box(0.,4.317,0.,.658,2.854,.75,BRICK,k.BRICK,.012)
	for y in [5.392,5.765]:k.box(0.,y,0.,.776,.121,.816,STONE,k.STONE,.009)
	for s in [-1,1]:
		k.box(0.,5.975,s*.171,.234,.392,.237,"79382d",k.BRICK,.01)
		k.box(0.,6.159,s*.171,.183,.047,.184,CHARCOAL,k.TAR)

static func arch(k):
	var face=k.depth+k.spec[6][2]
	var mid=k.entrance
	k.at(mid,0.,face)
	k.layer="outside"
	k.box(0.,-.058,-.91,3.091,.135,1.922,"b89b86",k.STONE,.014)
	for s in [-1,1]:
		k.base(1.284*s,1.066,0.,.539,2.132,.355,BRICK,k.BRICK)
		k.box(1.284*s,.174,0.,.571,.351,.41,STONE,k.STONE,.01)
		k.box(1.284*s,1.935,0.,.617,.144,.402,STONE,k.STONE,.011)
		for j in 5:
			var x=.102+.203*j
			var lo=[2.59,2.54,2.437,2.301,2.107][j]
			k.box(x*s,(lo+3.094)*.5,0.,.203,3.094-lo,.345,BRICK,k.BRICK)
			k.box(x*s,lo-.064,.038,.206,.16,.392,STONE,k.STONE,.009)
		k.box(s*1.286,2.608,0.,.54,.952,.348,BRICK,k.BRICK)
		k.box(s*1.335,2.883,-.904,.262,.306,1.463,OAKWOOD,k.WOOD,.012)
	k.box(0.,2.572,.104,.269,.308,.381,"e8ca9c",k.STONE,.019)
	k.at(0.,0.,0.)
	k.approach(face)

# The low ridge continues over the attached garage. Pull the north roof
# inward behind its rear wall, rather than spanning the vegetable yard.
static func gibson_roof(k):
	var left=-k.width-.73
	var right=k.width+3.58+.48
	var ridge=(left+right)*.5
	k.layer="roof"
	k.at(0.,0.,0.)
	var step=(k.depth+.682)/12.
	for j in 12:
		var z=(j+.5)*step
		var y=3.138+(11-j)*.113
		for s in [-1,1]:
			var end=right if s==1 or j<4 else k.width+.72
			k.box((end+left)*.5,y,z*s,end-left,.168,step,k.spec[12],k.TAR,.007)
			k.box((end+left)*.5,y+.037,(z+step*.5+.02)*s,end-left+.01,.062,.049,"73736b",k.TAR,.005)
			for x in [-k.width,end-.48]:
				var base_y=3.025 if x<k.width+.55 else 2.673
				var length=y-.062-base_y
				if length>0.:
					k.box(x,base_y+length*.5,s*z,.119,length,step,"916847",k.WOOD)
					k.box(x,y-.034,s*z,.235,.153,step,"bf9165",k.WOOD,.01)
					if length>.46:k.box(x+signf(x)*.072,base_y+length*.5,s*z,.051,length,.052,OAKWOOD,k.WOOD)
	# A closed valley return behind the bay plus the inside party wall.
	k.box(k.width+1.78,3.326,-step*4.,3.681,1.298,.168,"94623d",k.WOOD)
	k.box(k.width,3.477,-.071,.179,.955,3.804,"925f36",k.WOOD)
	k.box(ridge,4.452,0.,right-left+.3,.138,.31,"454644",k.TAR,.013)
	for s in [-1,1]:
		var end=right if s>0 else k.width+.72
		var x=(left+end)*.5
		k.box(x,3.053,s*(k.depth+.65),end-left+.08,.251,.131,ENAMEL,k.WOOD,.011)
		k.box(x,3.151,s*(k.depth+.702),end-left+.117,.076,.091,"d5c7a7",k.METAL,.009)
	k.box(k.width+1.792,2.903,k.depth+.161,3.587,.346,.412,"a57042",k.WOOD,.015)
	# A broad utility stack with a cast cap on the rear roof.
	k.box(2.51,4.358,-2.076,1.086,1.37,.82,"94533b",k.BRICK,.015)
	k.box(2.51,5.074,-2.076,1.236,.133,.956,k.trim,k.STONE,.015)
	k.box(2.51,5.221,-2.076,.819,.202,.56,"6d4237",k.BRICK,.007)

static func gibson_porch(k):
	var width=k.spec[6][0]+k.spec[6][1]
	var cx=(k.spec[6][1]-k.spec[6][0])*.5
	var length=k.spec[6][2]
	var z=k.depth+length
	k.layer="roof"
	k.at(cx,0.,k.depth+length*.5)
	k.box(0.,2.693,0.,width+.788,.138,length+.334,"d7c6a0",k.WOOD,.017)
	k.box(0.,2.851,.025,width+.882,.196,length+.445,"485853",k.TAR,.009)
	k.box(0.,2.785,length*.5+.272,width+.963,.225,.136,ENAMEL,k.METAL,.019)
	k.box(0.,2.915,length*.5+.305,width+.978,.073,.122,k.trim,k.METAL,.009)
	for i in 6:
		k.box(0.,2.615,(i-2.5)*.356,width+.586,.052,.047,"9d805e",k.WOOD)
	k.layer="outside"
	k.box(0.,-.046,0.,width+.52,.116,length+.18,"ad9c83",k.STONE,.012)
	for sign in [-1,1]:
		var x=cx+sign*(width*.5-.04)
		k.at(x,0.,z-.28)
		k.base(0.,1.29,0.,.231,2.589,.217,ENAMEL,k.METAL)
		k.box(0.,.077,0.,.338,.139,.317,"ded1ae",k.STONE,.013)
		for bolt in [-.082,.082]:k.box(bolt,.224,.116,.026,.026,.036,k.IRON,k.METAL)
		for u in [-1,1]:preload("joinery.gd").beam(k,0.,1.75,u*.318,2.562,0.,.116,ENAMEL)
	# Four bays of perforated masonry screen the sewing room at street level.
	# Open centres let sunlight and sightlines pass through from both sides.
	k.at(-k.spec[6][0]+1.034,0.,z-.26)
	k.base(0.,.237,0.,1.886,.464,.325,k.paint,k.BRICK)
	k.box(0.,.479,0.,1.954,.113,.39,k.trim,k.STONE,.009)
	k.hit(0.,1.432,0.,1.773,1.806,.185)
	for j in 5:
		k.box((j-2)*.422,1.361,0.,.081,1.698,.174,k.trim,k.STONE,.008)
		k.box(0.,.562+.403*j,0.,1.788,.081,.201,"e5d6b8",k.STONE,.008)
	for j in 4:
		for i in 4:
			var x=(i-1.5)*.422
			var y=.763+j*.403
			k.box(x,y,0.,.356,.055,.11,"d4c6a3",k.STONE,.006)
			k.box(x,y,0.,.056,.336,.11,"d4c6a3",k.STONE,.006)
	k.at(0.,0.,0.)
	k.approach(z)

# Folding aluminium chair. Crossed braces pivot on the rivet below the arm.
static func seat(k):
	k.at(-2.794,.014,k.depth+.829,-13.)
	k.tag_item("web_chair","Ghế xếp dây đan","living","screen_porch","lagoon","../../world/oak_elm.gd::seat","Hiên")
	k.hit(0.,.476,0.,.76,.956,.815)
	var frame=k.frame
	var silver="aaa797"
	var web=["276365","d8cca7","56948a","297779","56948a","d8cca7","276365"]
	for side in [-1,1]:
		var x=side*.352
		for foot in [-1,1]:
			k.frame=frame.translated_local(Vector3(x,.251,0.)).rotated_local(Vector3.RIGHT,foot*.903)
			k.box(0.,0.,0.,.044,.749,.054,silver,k.METAL,.009)
			k.frame=frame
			k.box(x,.033,.291*foot,.071,.064,.122,k.IRON,k.METAL,.01)
			k.box(x,.527,foot*.219,.044,.274,.053,silver,k.METAL,.009)
		k.box(x,.657,.006,.101,.062,.614,"af733d",k.WOOD,.012)
		k.box(x+side*.022,.251,0.,.036,.062,.062,k.IRON,k.METAL,.009)
		k.box(0.,.447,side*.291,.726,.053,.055,silver,k.METAL,.011)
		k.box(x,.442,0.,.047,.046,.579,silver,k.METAL)
	for i in 7:
		k.box((i-3)*.086,.454,0.,.071,.024,.617,web[i],k.CLOTH)
		k.box(0.,.466,(i-3)*.08,.712,.011,.064,web[6-i],k.CLOTH)
	k.frame=frame.translated_local(Vector3(0.,.747,-.332)).rotated_local(Vector3.RIGHT,-.172)
	for s in [-1,1]:k.box(s*.348,0.,0.,.047,.641,.049,silver,k.METAL,.008)
	k.box(0.,.301,0.,.712,.052,.058,silver,k.METAL,.009)
	for i in 7:
		k.box((i-3)*.086,0.,0.,.071,.624,.024,web[i],k.CLOTH)
		k.box(0.,(i-3)*.08,.012,.706,.064,.011,web[6-i],k.CLOTH)
	k.frame=frame
	k.end_item()

# A family star sampler above the lowboy. Sewn bands of colour, no separate
# collision and no duplicate surface between adjacent scraps of cotton.
static func heirloom(k):
	k.furnishing_slot="hale_lowboy"
	k.at(-3.974,0.,k.split_z()+.523)
	k.chest(1.746,3)
	k.at(-4.242,0.,2.766)
	k.quilt(0.,0.,2.921,1.347,"4a736d",k.LINEN)
	k.at(-3.974,1.822,k.split_z()+.162)
	k.tag_item("star_sampler","Thảm tường sao tám cánh","decor","hale_lowboy","copper","../../world/oak_elm.gd::heirloom","Phòng ngủ")
	k.box(0.,.736,0.,1.764,.053,.058,k.CORD,k.WOOD,.007)
	k.box(0.,-.02,.019,1.41,1.41,.039,"6e3930",k.CLOTH,.011)
	k.box(0.,-.02,.045,1.307,1.307,.018,"ecd8a7",k.CLOTH)
	var rows=["1..2.2..1",".3.121.3.","..31113..","211434112",".2138312."]
	for j in 9:
		var row=rows[mini(j,8-j)]
		for i in 9:
			var n=row[i]
			if n==".":continue
			var cotton={"1":"a04731","2":"d39c42","3":"327171","4":"584440","8":"e3af57"}[n]
			k.box((i-4)*.136,(4-j)*.136-.02,.058,.136,.136,.012,cotton,k.CLOTH)
	for i in 5:k.box((i-2)*.302,.691,.042,.106,.142,.031,k.LINEN,k.CLOTH,.005)
	k.end_item()
