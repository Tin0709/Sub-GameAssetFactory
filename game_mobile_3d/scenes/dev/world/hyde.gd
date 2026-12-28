extends RefCounted
## Hyde corn farm. The high side faces Mill Road, the long back pitch
## drains into the field. The existing full porch owns its five roof pans.
const PLATE=3.112
const RIDGE=2.46
const COURSES=14
const HEARTWOOD="593b2b"
const FOLD="526956"
const CAP="2e4338"
const BRICK="974d3a"

static func roof(b):
	var home=b.frame
	var layer=b.layer
	b.at(0.,0.,0.)
	b.layer="roof"
	var half=b.width+.405
	var front=b.depth+.36
	var back=-b.depth-.56
	var rise=b.spec[5]
	var step=rise/COURSES
	# End the soffit at the wall. The top of the separate porch skin
	# is 3.0935, just below the first course. Flash the narrow junction.
	b.box(0.,3.066,-.234,2.*half-.072,.104,b.depth*2.+.468,HEARTWOOD,b.WOOD)
	b.box(0.,3.098,front-.054,2.*half-.106,.059,.137,CAP,b.METAL,.007)
	b.box(0.,3.042,back+.097,2.*half+.022,.188,.188,b.trim,b.WOOD,.012)
	for i in COURSES:
		var z0=lerpf(back,RIDGE,float(i)/COURSES)
		var z1=lerpf(front,RIDGE,float(i)/COURSES)
		var y=PLATE+i*step
		var mid=(z0+z1)*.5
		var depth=z1-z0
		b.box(0.,y+step*.5,mid,2.*half,step,depth,b.spec[12],b.TAR,.009)
		for side in [-1.,1.]:
			# A turned lip on each course and cedar boards on the ends.
			b.box(0.,y+.055,z0-.014 if side<0 else z1+.014,2.*half+.036,.086,.048,FOLD,b.TAR,.006)
			if i>0:b.box(side*(half+.029),y+step*.5,mid,.058,step,depth-.211,b.paint,b.WOOD)
	b.box(0.,PLATE+rise+.047,RIDGE,2.*half+.129,.152,.326,CAP,b.RIB,.014)
	for side in [-1.,1.]:
		b.box(side*(half+.036),3.256,-.1,.118,.179,13.91,HEARTWOOD,b.WOOD,.011)
	# A louvred vent in the free end opposite the chimney.
	b.at(half+.059,4.318,RIDGE-.35,90.)
	b.box(0.,0.,.018,1.276,1.178,.129,HEARTWOOD,b.WOOD,.012)
	for i in 5:b.box(0.,-.378+i*.189,.102,1.059,.123,.139,b.trim,b.WOOD,.009)
	b.box(0.,-.584,.06,1.429,.112,.241,b.trim,b.WOOD,.008)
	dormer(b,front-.81,PLATE+step*3.)
	stack(b,PLATE+rise+.368)
	b.frame=home
	b.layer=layer

static func dormer(b,face,sill):
	# A shed dormer over the kitchen. The fixed sash belongs to the
	# shallow attic, so glass, cheeks and trim all follow the roof cut.
	b.at(1.088,sill,face)
	b.box(0.,.623,-1.003,3.938,1.288,2.006,b.paint,b.WOOD,.011)
	b.box(0.,.603,.033,3.762,1.075,.104,HEARTWOOD,b.WOOD)
	for j in range(-1,2):
		var x=j*1.155
		b.box(x,.591,.089,1.068,.887,.043,"42616b",b.GLAZE)
		b.box(x,.704,.126,1.113,.074,.071,b.trim,b.WOOD,.007)
		b.box(x,.598,.134,.056,.917,.063,b.trim,b.WOOD)
	for i in 4:
		b.box((i-1.5)*1.155,.611,.108,.112,1.102,.122,b.trim,b.WOOD,.008,0.,true)
	b.box(0.,.074,.078,4.093,.157,.34,b.trim,b.WOOD,.012)
	b.box(0.,1.125,.071,4.118,.167,.306,b.trim,b.WOOD,.012)
	# Four short metal sheets rise into the main pitch. Fill their ends
	# with a stepped cheek instead of leaving gaps under the uphill edge.
	for i in 4:
		var cover=.651 if i<3 else 1.175
		var z=.2795-.651*i-cover*.5
		var y=1.289+i*.091
		if i>0:b.box(0.,1.159+.0455*i,z,3.934,.099+.091*i,cover,HEARTWOOD,b.WOOD)
		b.box(0.,y,z,4.374,.161,cover,b.spec[12],b.RIB,.01)
	b.box(0.,1.241,.283,4.419,.126,.109,CAP,b.METAL,.009)

static func stack(b,top):
	# Preserve the original hearth, jamb clearance and solid footprint.
	# Split at the wall plate as on Holloway so no upper stack floats
	# over the cutaway. The brick continues through the west rake.
	b.at(-b.width-.24,0.,0.)
	b.layer="walls"
	var split=PLATE-.022
	b.box(0.,split*.5,0.,.78,split,1.091,BRICK,b.BRICK)
	b.hit(0.,top*.5,0.,.78,top,1.091)
	b.layer="roof"
	b.box(0.,(top+split)*.5,0.,.78,top-split,1.091,BRICK,b.BRICK)
	b.box(0.,top-.247,0.,.859,.136,1.178,"753c2e",b.BRICK,.009)
	b.box(0.,top,.0,.927,.18,1.238,"c7b89e",b.STONE,.016)
	for s in [-1.,1.]:
		b.box(0.,top+.185,s*.258,.441,.223,.416,"7a4030",b.BRICK,.011)
		b.box(0.,top+.299,s*.258,.313,.023,.297,"3b302b",b.METAL)
