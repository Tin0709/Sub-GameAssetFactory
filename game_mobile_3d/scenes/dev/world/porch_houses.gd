extends RefCounted
## Two unrelated street elevations. Open attics are part of the roof layer.
const VAUGHN="Park-1"
const BARTON="Six-3"
const DARK="344545"
const STONE="b9aa91"
const GREEN="486156"
const CLAY="9f4c35"
const TIMBER="71482e"

# Vaughn. A broad three-light shed cuts through the flared gambrel.
# Each course fills the end walls only. Keep the rear curve unbroken.
static func gambrel(k):
	k.layer="roof"
	k.at(0.,0.,0.)
	var eave=k.width+.48
	var y=3.059
	var shoulders=[5.71,5.12,4.83,4.54,4.25,3.96,3.67,3.38,3.09,2.57,2.05,1.53,1.01,.49,0.]
	for i in range(shoulders.size()-1):
		var edge=shoulders[i]
		var next=shoulders[i+1]
		var h=.173 if i==0 else .354 if i<8 else .152
		for side in [-1,1]:
			var center=side*(next+edge)*.5
			k.box(0,y+h*.5,center,2.*eave,h,edge-next,k.spec[12],k.TAR,.009)
			k.box(0,y+.04,side*(edge+.018),2.*eave+.023,.08,.042,"5e5a53",k.TAR,.005)
			if i>0:
				var fill=y-3.052
				for flank in [-1,1]:
					k.box(flank*k.width,3.052+fill*.5,center,.226,fill,edge-next,k.paint,k.WOOD)
			k.box(side*(eave-.046),y+h*.5-.041,0,.144,h+.082,2.*edge+.018,k.trim,k.WOOD,.011)
		y+=h
	k.box(0,y+.054,0,eave*2.+.118,.14,.32,DARK,k.TAR,.015)
	for side in [-1,1]:
		k.box(0,3.026,5.62*side,2.*eave,.208,.196,k.trim,k.WOOD,.01)
		if side>0:continue # flue on this end
		k.box(side*(k.width+.12),4.834,0,.19,1.05,1.017,k.trim,k.WOOD,.009)
		for i in 6:k.box(side*(k.width+.247),4.49+i*.135,0,.121,.093,.835,GREEN,k.WOOD,.007)
	# The dormer cheek meets the steeper lower pitch and dies into the upper.
	k.at(0,0,4.366)
	k.box(0,4.985,-.878,9.42,1.884,1.756,"b2b69b",k.WOOD,.008)
	for i in range(1,8):
		k.box(0,4.098+i*.213,.011,9.401,.033,.025,"939879",k.WOOD,.005)
	for x in [-3.162,0.,3.162]:
		sash(k,x,4.987,1.392,1.284)
		for side in [-1,1]:
			k.box(x+side*1.032,4.987,.072,.439,1.448,.104,DARK,k.WOOD,.011)
			for t in [-1,1]:k.box(x+side*1.032,4.987+t*.461,.131,.437,.093,.054,GREEN,k.WOOD,.006)
	k.box(0,5.833,.119,9.872,.17,.359,k.trim,k.WOOD,.011)
	k.box(0,4.182,.079,9.661,.13,.31,k.trim,k.WOOD,.009)
	for i in 6:
		k.box(0,5.991+i*.093,.193-i*.416,9.933,.149,.418,"444248",k.RIB,.008)
	k.at(k.width+.449,0,0.)
	k.layer="walls"
	k.base(0,2.124,0,1.01,4.248,1.568,"914a38",k.BRICK)
	k.box(0,4.353,0,.947,.209,1.269,"a15442",k.BRICK,.014)
	k.box(0,5.733,0,.762,2.573,.943,"914a38",k.BRICK,.011)
	k.box(0,7.09,0,.934,.164,1.137,STONE,k.STONE,.01)
	k.box(0,7.242,0,.517,.145,.634,CLAY,k.BRICK,.009)

static func sash(k,x,y,w,h):
	k.box(x,y,.071,w+.166,h+.172,.173,k.trim,k.WOOD,.016)
	k.box(x,y,.168,w,h,.035,"324650",k.GLAZE)
	k.box(x,y,.219,w,.091,.071,k.trim,k.WOOD,.01)
	k.box(x,y,.198,.064,h,.032,k.trim,k.WOOD)
	for s in [-1,1]:k.box(x,y+s*h*.252,.191,w,.052,.019,k.trim,k.WOOD)
	k.box(x,y-.5*h-.11,.117,w+.345,.109,.31,k.trim,k.WOOD,.009)

static func portico(k):
	var cx=k.entrance
	var run=k.spec[6][2]
	var front=k.depth+run
	k.at(0,0.,0.)
	k.layer="outside"
	k.box(cx,-.052,k.depth+run*.5,3.639,.138,run,STONE,k.STONE,.015)
	k.approach(front)
	k.at(cx,0.,front-.241)
	for sign in [-1,1]:
		for u in [1.205,1.574]:
			var x=sign*u
			k.box(x,.197,0,.312,.39,.329,k.trim,k.WOOD,.017)
			k.box(x,.442,0,.341,.105,.374,k.trim,k.WOOD,.01)
			k.base(x,1.432,0,.223,1.889,.221,k.trim,k.WOOD,.021)
			k.box(x,2.401,0,.311,.161,.309,k.trim,k.WOOD,.013)
		k.box(sign*1.391,2.517,0,.748,.113,.428,k.trim,k.WOOD,.011)
		k.box(sign*1.385,2.611,-run*.5,.567,.22,run+.13,k.trim,k.WOOD,.01)
	k.box(0,2.683,0,3.757,.224,.416,k.trim,k.WOOD,.011)
	k.box(0,2.838,.031,3.956,.108,.532,GREEN,k.WOOD,.013)
	k.layer="roof"
	for i in 7:
		var reach=2.011-.282*i
		k.box(0,2.951+i*.113,-run*.5,reach*2.,.123,run+1.066,k.spec[12],k.TAR,.009)
		k.box(0,2.923+i*.113,.514,reach*2.-.029,.123,.102,k.trim,k.WOOD,.006)
	for i in range(-3,4):
		k.box(.181*i,2.98+.036*(3-absi(i)),.581,.147,.127+.078*(3-absi(i)),.052,DARK,k.WOOD,.006)

# Barton. The roof of the deep front porch crosses the ridge over the rooms,
# reaching back into the structure. No isolated triangular patch at the eave.
static func bungalow(k):
	var run=k.spec[6][2]
	var face=k.depth+run
	var cx=(k.spec[6][1]-k.spec[6][0])*.5
	var half=(k.spec[6][1]+k.spec[6][0])*.5
	k.at(cx,0.,face-.31)
	k.layer="roof"
	var span=half+.725
	var depth=face+.719
	for i in 10:
		var x=span*(1.-i*.1)
		var y=2.987+i*.202
		k.box(0,y,-depth*.5+.732,x*2.,.202,depth,k.spec[12],k.TAR,.011)
		for side in [-1,1]:
			k.box(side*(x+.023),y-.028,-depth*.5+.756,.052,.106,depth+.03,"645d52",k.TAR,.006)
			k.box(side*(x-.05),y-.046,.762,.117,.316,.132,STONE,k.WOOD,.008)
		k.box(0,y-.102,.424,x*2.-.324,.207,.223,GREEN,k.WOOD)
		k.box(0,y-.023,.511,x*2.-.247,.065,.118,"798674",k.WOOD,.009)
	k.box(0,4.984,.745-depth*.5,.276,.174,depth+.146,DARK,k.TAR,.013)
	k.box(0,2.856,.112,span*2.-.494,.229,.717,TIMBER,k.WOOD,.019)
	for j in [-2,-1,0,1,2]:
		var h=4.569-.421*absf(j)
		k.box(j*.813,h,.712,.219,.196,.695,TIMBER,k.WOOD,.011)
		k.box(j*.813,h-.161,.666,.18,.149,.344,TIMBER,k.WOOD,.008)
	for i in 5:k.box(0,3.188+.155*i,.706,1.86-.108*i,.104,.175,"243c38",k.WOOD,.011)
	k.box(0,3.043,.699,2.076,.117,.228,k.trim,k.WOOD,.011)
	k.layer="outside"
	k.box(0,2.608,0,2.*half+.894,.33,.447,"76462c",k.WOOD,.021)
	k.box(0,2.413,.02,2.*half+.647,.096,.514,STONE,k.WOOD,.01)
	for s in [-1,1]:
		k.box(s*half,2.586,-run*.5,.331,.312,run+.44,TIMBER,k.WOOD,.01)
	for center in [-half,k.entrance+1.443-cx,half]:
		k.base(center,.431,0,.69,.856,.683,CLAY,k.BRICK)
		k.box(center,.889,0,.801,.15,.786,STONE,k.STONE,.017)
		for j in 4:
			var w=.514-j*.071
			k.box(center,1.112+.352*j,0,w,.352,w,k.trim,k.WOOD,.012)
		k.hit(center,1.679,0,.421,1.444,.421)
		k.box(center,2.336,0,.525,.176,.514,k.trim,k.WOOD,.012)
	var left=k.entrance+1.443-cx+.345
	var right=half-.345
	k.base((left+right)*.5,.277,0,right-left,.547,.397,CLAY,k.BRICK)
	k.box((left+right)*.5,.605,0,right-left,.126,.483,STONE,k.STONE,.012)
	k.at(0.,0.,0.)
	k.box(cx,-.057,k.depth+run*.5,2.*half+.818,.145,run,"ac9476",k.STONE,.012)
	k.approach(face)
