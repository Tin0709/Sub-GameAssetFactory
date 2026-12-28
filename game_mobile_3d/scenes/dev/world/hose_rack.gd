extends RefCounted
## Station 1 wash yard. Two lines flaked back and forth over a steel saddle.
## The hanging legs alternate their return folds between faces of the rack.
const STEEL="38464b"
const PAINT="526a70"
const IRON="283436"
const BRASS="ba823a"

static func build(p):
	var home=p.frame
	p.wall(0,.86,0,2.92,1.72,.74)
	p.shade(0,0,2.67,.28,.43,.34)
	p.box(0,.212,0,2.786,.079,.067,STEEL)
	p.box(0,1.619,0,3.,.132,.161,PAINT)
	for x in [-1.405,1.405]:
		p.shade(x,0,.16,.76,.26,.84)
		p.box(x,.082,0,.123,.084,.82,STEEL)
		p.box(x,.849,0,.1,1.468,.097,PAINT)
		p.box(x,.161,0,.128,.098,.118,IRON)
		p.box(x,1.551,0,.137,.111,.173,STEEL)
		p.box(x,1.688,0,.153,.059,.176,"788989")
		for s in [-1.,1.]:
			p.box(x,.023,s*.327,.153,.046,.146,IRON)
			p.frame=home.translated_local(Vector3(x,.321,s*.161)).rotated_local(Vector3.RIGHT,-s*.625)
			p.box(0,0,0,.06,.534,.058,STEEL)
			p.frame=home
	# A narrower attack line and a larger supply line. Stagger the folds so
	# that both faces show a coupling and a return on each length.
	line(p,-1.153,.381,.168,.38,.495,"b34c34","8b372c","df8b57")
	line(p,.159,.459,.221,.558,.322,"dac399","b39872","a76b45")

static func line(p,x,pitch,w,front,back,canvas,fold,selvedge):
	var home=p.frame
	for i in 3:
		var at_x=x+pitch*i
		p.box(at_x,1.708,0,w,.048,.187,canvas)
		for s in [-1.,1.]:
			# Two short sloped cheeks keep the canvas wrapped over the pipe.
			p.frame=home.translated_local(Vector3(at_x,1.667,s*.12)).rotated_local(Vector3.RIGHT,-s*.759)
			p.box(0,0,0,w-.002,.122,.048,canvas)
			p.frame=home
			var end_leg=(s>0 and i==2) or (s<0 and i==0)
			var bottom=front if s>0 else back
			if end_leg:bottom=.706 if s>0 else .619
			var mid=(1.636+bottom)*.5
			p.box(at_x,mid,s*.158,w,1.636-bottom,.046,canvas)
			p.box(at_x-w*.28,mid,s*.181,.021,1.599-bottom,.009,selvedge)
			if end_leg:coupler(p,at_x,bottom,s*.158,w)
	# The first pair returns in front and the second behind. A darker
	# overlap and a diagonal hem mark the turn of the flattened jacket.
	for s in [-1.,1.]:
		var y=front if s>0 else back
		var left=x if s>0 else x+pitch
		p.box(left+pitch*.5,y,s*.153,pitch+w-.004,w*.84,.051,fold)
		p.frame=home.translated_local(Vector3(left+w*.04,y,s*.18)).rotated_local(Vector3.BACK,-.694)
		p.box(0,0,0,w*1.147,.044,.027,canvas)
		p.frame=home

static func coupler(p,x,y,z,w):
	# Binding, threaded body, paired spanner lugs and a recessed dark mouth.
	p.box(x,y+.053,z,w+.013,.057,.076,"564737")
	p.box(x,y-.018,z,.128,.111,.13,BRASS)
	p.box(x,y-.081,z,.151,.058,.153,"e0ae5e")
	for s in [-1.,1.]:p.box(x+s*.081,y-.069,z,.033,.068,.056,"93622c")
	p.box(x,y-.109,z,.107,.009,.109,IRON)
