extends RefCounted
## Retired skid diesel. The pump coupling meets the stub at x = -.38.
static func build(p):
	# Cast feet, oil pan and block under the removable bonnet.
	for x in [-1.41,-.76]:
		p.box(x,.295,0,.19,.11,.861,"544438",p.METAL,.009)
		for s in [-1,1]:
			p.box(x,.366,s*.379,.061,.032,.062,"79614a",p.METAL,.004)
	p.box(-1.074,.431,0,.932,.18,.556,"493f36",p.METAL,.016)
	p.box(-1.073,.688,0,.994,.431,.641,"956335",p.METAL,.018)
	p.box(-1.082,.927,0,1.034,.383,.718,"bd893f",p.METAL,.015)
	p.box(-1.084,1.13,0,1.072,.054,.761,"d5a452",p.METAL,.008)

	# Pressed louvres above the rusty lower door seam.
	for s in [-1,1]:
		p.box(-1.289,.93,s*.362,.467,.271,.018,"3c352b",p.METAL)
		for j in 4:
			p.box(-1.291,.854+j*.063,s*.384,.486,.034,.054,"c39248",p.METAL,.004)
		p.box(-.806,.922,s*.364,.361,.304,.024,"ac7436",p.METAL,.006)
		p.box(-.8,.818,s*.384,.099,.034,.033,"504338",p.METAL)
		p.box(-1.081,.751,s*.36,.947,.027,.019,"80462b",p.METAL)
	# Blank fleet plate and abandoned filter bowl on the service side.
	p.box(-.809,.985,.38,.257,.078,.014,"e1c68c",p.METAL)
	p.box(-1.311,.643,.36,.198,.077,.127,"524639",p.METAL,.006)
	p.box(-1.324,.532,.375,.137,.165,.135,"87604a",p.METAL,.014)

	# Flywheel housing, bearing and bare splined shaft.
	p.box(-.57,.64,0,.139,.455,.448,"725334",p.METAL,.036)
	p.box(-.489,.64,0,.064,.27,.27,"433e36",p.METAL,.027)
	p.box(-.42,.64,0,.08,.115,.115,"847767",p.METAL,.013)
	p.box(-.423,.698,0,.069,.022,.029,"55463a",p.METAL)

	# Gravity tank with two retaining straps and a stained filler neck.
	p.box(-1.275,1.239,0,.53,.18,.578,"ad7639",p.METAL,.025)
	for x in [-1.449,-1.102]:
		p.box(x,1.246,0,.043,.19,.601,"625340",p.METAL,.006)
	p.box(-1.27,1.343,.141,.114,.04,.118,"79462d",p.METAL)
	p.box(-1.27,1.372,.141,.143,.035,.144,"47423a",p.METAL,.007)

	# Short soot-black stack with a seized rain flap.
	p.box(-.769,1.178,-.156,.205,.061,.209,"78432b",p.METAL,.007)
	p.box(-.769,1.38,-.156,.095,.376,.095,"39312b",p.METAL,.009)
	p.box(-.769,1.355,-.156,.161,.217,.163,"654030",p.METAL,.015)
	p.box(-.758,1.578,-.156,.153,.027,.135,"332e29",p.METAL,.004)
