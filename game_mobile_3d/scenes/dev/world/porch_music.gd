extends RefCounted
## A small room taken from the eastern end of a wraparound porch and
## a saltbox with narrow dormers. The two additions have separate frames.
const FINLEY="Ridge-1"
const DUNBAR="Six-2"
const JAMB=1.91
const SOURCE="../../world/porch_music.gd::"
const DARK="422a24"
const WALNUT="7e4831"
const GILT="c99652"
const IVORY="e7dabc"
const IRON="2b2926"
const Joinery=preload("joinery.gd")
const Porch=preload("porch_houses.gd")

static func music_room(k,holes):
	var span=k.width-JAMB
	var cx=JAMB+span*.5
	var mid=(JAMB-k.width)*.5
	var run=k.spec[6][2]
	var front=k.depth+run
	var opening=2.715
	k.window_spans[1]=[cx,opening+.335,front+.245,front,0.]
	k.flat_front(mid,(JAMB+k.width)*.5,[[holes[0][0]-mid,holes[0][1],1.],[k.entrance-mid,1.56]])
	k.flat_front(cx,span*.5,[[0.,opening,.913]],run)
	for s in [-1,1]:
		var x=cx+s*span*.5
		k.at(x,0.,k.depth+run*.5,90.*s)
		k.cladding(0.,0.,3.05,run-.376)
		k.hit(0.,1.5,0.,run-.376,3.,.29)
		k.at(x,0.,front)
		k.base(0.,1.526,0.,.376,3.052,.376,k.trim,k.WOOD)
		k.box(0.,.246,0.,.423,.493,.425,"965438",k.BRICK,.011)
	k.at(JAMB,0.,k.depth)
	k.base(0.,1.523,0.,.376,3.046,.376,k.trim,k.WOOD)
	k.at(cx,0.,k.depth)
	k.box(0.,-.177,(run+.42)*.5,span+.41,.29,run,"837769",k.BLOCK,.009)
	k.box(0.,-.041,run*.5-.06,span-.214,.086,run,"bf8d61",k.WOOD)
	k.box(0.,2.949,run,span-.376,.182,.381,k.trim,k.WOOD,.007)
	k.layer="roof"
	k.box(0.,3.014,run*.5+.21025,span+.38,.097,run,k.trim,k.WOOD)
	k.zone(cx,k.depth+run*.5,span,run,"Góc đàn")

static func finley_gable(k):
	# The lower ridge on the old house meets a projecting, steeper gable.
	# Valley courses die back into the main pitch.
	k.layer="roof"
	var x=(JAMB+k.width)*.5
	var z=k.depth+k.spec[6][2]
	k.at(x,0.,z)
	var half=2.674
	var stride=half/10.
	for j in 10:
		var y=3.062+j*.239
		var d=3.351+.429*j
		for s in [-1,1]:
			var u=s*(half-(j+.5)*stride)
			k.box(u,y+.129,.452-d*.5,stride,.272,d,k.spec[12],k.TAR,.009)
			k.box(u,y+.062,.472,stride,.325,.124,k.trim,k.WOOD,.009)
			if j>=2:
				k.box(u,3.044+.5*(y-3.04),.024,stride,y-3.04,.216,"8c5642",k.WOOD)
	k.box(0.,5.494,-3.153,.366,.147,7.349,"64332a",k.TAR,.01)
	k.box(0.,3.089,.201,4.849,.214,.229,k.trim,k.WOOD,.012)
	for j in 5:
		k.box(0.,3.51+j*.169,.142,3.287-.406*j,.04,.053,k.paint,k.WOOD)
	k.box(0.,4.02,.212,1.178,1.174,.141,k.trim,k.WOOD,.013)
	k.box(0.,4.02,.297,.941,.958,.086,"493332",k.WOOD)
	for j in 6:k.box(0.,3.634+j*.156,.357,.917,.097,.118,"d6b385",k.WOOD,.01)
	for s in [-1,1]:
		Joinery.beam(k,s*1.976,3.221,s*.732,4.357,.215,.146,k.trim)
		k.box(s*1.536,3.391,.219,.121,.553,.124,k.trim,k.WOOD)
	# Close the raised end of the new ridge above the older roof.
	k.at(x,0.,-.141)
	k.box(0.,5.265,0.,.533,.244,.314,k.paint,k.WOOD)
	# Two sawn brackets above the long porch rail.
	k.layer="outside"
	k.at(0,0,z-.185)
	for x0 in [-k.width,-1.79]:
		var sign_x=1. if x0<-3. else -1.
		Joinery.beam(k,x0,1.784,x0+.737*sign_x,2.446,.029,.136,k.trim)

static func dunbar(k):
	k.layer="roof"
	# The terrace at z=4.79 has risen three courses of the twelve.
	for x in [-4.322,0.,4.165]:
		var pitch=1.027 if x!=0. else 1.163
		k.at(x,0.,4.79)
		k.box(0,4.764,-1.197,1.826,1.672,2.394,k.paint,k.WOOD)
		Porch.sash(k,0.,4.817,1.099,1.17)
		for s in [-1,1]:
			k.box(.85*s,4.75,.049,.127,1.597,.131,k.trim,k.WOOD,.009)
			k.box(s*.86,5.482,-1.093,.134,.172,2.697,k.trim,k.WOOD,.011)
		k.gable(x,3.487,1.679,1.132,5.764,pitch,k.spec[12],6,0.,90.)
		k.at(x,0.,5.123)
		k.box(0.,5.609,-.056,2.078,.133,.226,k.trim,k.WOOD,.013)
		k.box(0.,5.972,-.071,.447,.424,.094,k.accent,k.WOOD,.013)
		for j in 3:k.box(0.,5.856+j*.116,-.009,.363,.054,.086,k.trim,k.WOOD)
	k.at(-k.width-.56,0.,1.396,-90.)
	Porch.sash(k,0.,4.497,.912,1.123)
	for s in [-1,1]:k.box(.715*s,4.497,.148,.326,1.318,.139,k.accent,k.WOOD,.012)

static func piano(k):
	# Spinet with the full A0–C8 keyboard in front of the action.
	k.at(k.width-.809,0.,k.depth+.856,-90.)
	k.tag_item("finley_piano","Đàn piano gỗ óc chó","living","piano","1954",SOURCE+"piano","Góc đàn")
	k.hit(0.,.491,-.074,1.554,.981,.71)
	k.box(0.,.537,-.268,1.565,1.05,.341,WALNUT,k.WOOD,.023)
	k.box(0.,.112,-.097,1.451,.174,.097,DARK,k.WOOD,.014)
	k.box(0.,.382,-.089,1.336,.321,.041,"603321",k.WOOD,.006)
	for s in [-1,1]:
		k.box(s*.764,.398,-.069,.089,.792,.498,DARK,k.WOOD,.01)
		k.box(s*.74,.041,.106,.167,.081,.46,DARK,k.WOOD,.012)
		k.box(s*.743,.343,.223,.077,.541,.091,WALNUT,k.WOOD,.012)
		k.box(s*.743,.516,.225,.12,.144,.131,DARK,k.WOOD,.013)
		k.box(s*.747,.742,.127,.124,.163,.381,WALNUT,k.WOOD,.013)
	k.box(0.,.622,.121,1.59,.093,.424,DARK,k.WOOD,.014)
	k.box(0.,.663,.151,1.399,.012,.304,IRON,k.METAL)
	var step=1.339/52.
	for i in 52:
		var key_x=(i-25.5)*step
		k.box(key_x,.686,.172,step-.0019,.035,.276,IVORY,k.CHINA)
		if i==0 or (i>1 and i<50 and (i-2)%7 in [0,1,3,4,5]):
			k.box(key_x+.5*step,.719,.109,.016,.036,.171,IRON,k.WOOD)
	k.box(0.,.784,-.021,1.412,.137,.169,WALNUT,k.WOOD,.017)
	k.box(0.,.881,.019,.793,.054,.258,DARK,k.WOOD,.008)
	k.box(0.,.919,.127,.817,.037,.041,WALNUT,k.WOOD,.006)
	k.box(0.,1.035,.002,.632,.26,.069,WALNUT,k.WOOD,.008)
	k.box(0.,1.088,-.231,1.682,.076,.497,DARK,k.WOOD,.018)
	k.box(0.,1.124,-.227,1.646,.033,.476,WALNUT,k.WOOD,.011)
	for i in 3:k.box((i-1)*.089,.067,.042,.049,.035,.204,GILT,k.METAL)
	for s in [-1,1]:
		k.box(.146*s,1.067,.059,.289,.317,.042,IVORY,k.CLOTH)
		for j in 3:
			var h=.975+j*.073
			k.box(.146*s,h,.084,.223,.006,.008,"846e55",k.WOOD)
			for i in 3:
				var x=.146*s+(i-1)*.069+.006*j
				var y=h+.012*((j+i)%3-1)
				k.box(x,y,.091,.018,.015,.009,IRON,k.WOOD)
				k.box(x+.008,y+.014,.091,.006,.031,.008,IRON,k.WOOD)
	k.end_item()
	k.frame=k.frame.translated_local(Vector3(0.,0.,.806))
	k.tag_item("piano_bench","Ghế đệm piano","living","piano_stool","pine",SOURCE+"piano","Góc đàn")
	k.hit(0.,.234,0.,.891,.468,.433)
	for s in [-1,1]:
		for v in [-1,1]:k.box(.354*s,.188,.143*v,.085,.376,.079,DARK,k.WOOD,.009)
	k.box(0.,.368,0.,.899,.092,.435,WALNUT,k.WOOD,.014)
	k.box(0.,.45,0.,.874,.112,.427,"39534f",k.CLOTH,.033)
	k.end_item()
