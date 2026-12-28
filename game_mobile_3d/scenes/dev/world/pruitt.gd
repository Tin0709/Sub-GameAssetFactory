extends RefCounted
## Pruitt on Mill Road. Hipped green shingles over the original block,
## a lower projecting gable carried by the two existing right porch piers.
const DRIP="538073"
const TRIM="f2e4c3"
const LOG="735137"

static func roof(k):
	k.layer="roof"
	k.at(0,0,0)
	var height=3.063
	var run=k.depth+.54
	var stride=run/14.
	var base=k.spec[12]
	var rise=k.spec[5]/14.
	for s in [-1.,1.]:
		k.box(0,3.018,s*(run-.097),2.*(k.width+.415),.165,.178,TRIM,k.WOOD,.012)
		k.box(s*(k.width+.41),3.018,0,.178,.165,2.*run,TRIM,k.WOOD,.012)
	# Hips step in on all sides and finish on a short ridge along Mill.
	for i in 14:
		var x=k.width+.52-i*stride*.84
		var z=run-i*stride
		var y=height+i*rise
		k.box(0,y+rise*.5,0,x*2.,rise,z*2.,base,k.TAR,.013)
		for sign in [-1.,1.]:
			k.box(0,y+.046,(z+.013)*sign,x*2.+.068,.083,.057,DRIP,k.TAR,.008)
			k.box((x+.013)*sign,y+.046,0,.057,.083,z*2.-.031,DRIP,k.TAR,.008)
	k.box(0,height+k.spec[5]+.052,0,4.171,.158,.271,"294f49",k.RIB,.013)
	k.at(k.width+.24,0,0)
	k.layer="walls"
	k.base(0,1.539,0,.78,3.078,1.091,"974d3a",k.BRICK)
	k.layer="roof"
	k.box(0,3.972,0,.78,1.79,1.091,"974d3a",k.BRICK)
	k.box(0,4.765,0,.852,.139,1.184,"824636",k.BRICK,.013)
	k.box(0,4.923,0,.926,.184,1.236,"d2c5a8",k.STONE,.01)
	k.box(0,5.105,0,.554,.206,.831,"663427",k.BRICK,.008)

static func porch(k):
	var left=k.entrance+1.36
	var mid=(k.width+left)*.5
	var half=k.width-mid+.398
	var dist=k.depth+k.spec[6][2]+.484
	var back=2.74
	var span=dist-back
	k.layer="roof"
	k.at(mid,0,dist)
	k.box(0,2.948,-.452,half*2.-.33,.327,.926,k.trim,k.WOOD,.01)
	for s in [-1.,1.]:
		k.box(s*(half-.398),2.754,-.673,.501,.264,.605,LOG,k.WOOD,.012)
		k.box(s*(half-.398),2.883,-1.55,.218,.291,2.973,k.trim,k.WOOD,.009)
	for i in 9:
		var y=3.066+i*.184
		var r=half*(9-i)/9.
		k.box(0,y+.092,-span*.5,2.*r,.184,span,k.spec[12],k.TAR,.011)
		k.box(0,y+.092,.014,r*2.-.133,.184,.084,k.paint,k.WOOD)
		for s in [-1.,1.]:
			k.box(s*(r+.014),y+.047,-span*.5,.056,.083,span+.073,DRIP,k.TAR,.006)
			k.box(s*(r-.092),y+.091,.067,.202,.191,.165,k.trim,k.WOOD,.007)
	k.box(0,4.741,-span*.5,.308,.139,span+.31,"27443b",k.RIB,.012)
	k.box(0,3.079,.126,half*2.-.077,.179,.163,k.trim,k.WOOD,.011)
	k.box(0,3.632,.093,1.117,.785,.077,k.trim,k.WOOD,.011)
	for i in 4:k.box(0,3.401+i*.151,.153,.926,.107,.119,k.accent,k.WOOD,.008)
	for x in [-1.717,0.,1.717]:
		k.box(x,2.908,.15,.178,.17,.361,LOG,k.WOOD,.008)
		k.box(x,2.916,.345,.108,.105,.045,"95734e",k.WOOD)
