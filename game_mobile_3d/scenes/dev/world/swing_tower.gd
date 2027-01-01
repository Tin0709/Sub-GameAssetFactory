extends RefCounted
## Timber bents in the deck frame. The cable seats share the main span's axes.
static func build(p):
	var deck=p.frame
	for x in [-25.455844,25.455844]:
		# Twin cheeks sandwich the posts and the upper ends of both knees.
		for face in [-1,1]:
			p.box(x+face*.225,4.035,0,.15,.31,3.12,"996744")
			p.box(x+face*.225,4.206,0,.172,.036,3.16,"b68558")
		for side in [-1,1]:
			var z=side*1.23
			p.box(x,1.55,z,.30,5.70,.30,"815437")
			p.wall(x,1.55,z,.36,5.70,.36)
			# Iron boot and a shouldered oak kerb either side of the heel.
			p.box(x,-.47,z,.36,1.68,.36,"434347")
			p.box(x,.32,z,.394,.096,.39,"605c50")
			p.box(x,.095,side*1.146,1.76,.19,.16,"704832")
			for face in [-1,1]:
				p.box(x+face*.77,.105,side*1.146,.105,.21,.174,"514d43")
			# A groove between the two raised lips leaves the cable on centre.
			p.box(x,4.333,z,.47,.134,.36,"484443")
			for lip in [-1,1]:
				p.box(x,4.416,z+lip*.119,.43,.112,.059,"78776c")
			p.frame=deck*Transform3D(Basis(Vector3.RIGHT,-side*atan2(.85,1.06)),Vector3(x,3.38,side*.735))
			p.box(0,0,0,.236,1.36,.205,"a07049")
			p.frame=deck
			# Through bolts at the heel and both joints of the knee.
			p.box(x,.275,z,.418,.072,.072,"aaa18a")
			p.box(x,2.882,z,.343,.085,.085,"49423a")
			for pin in [z,side*.31]:
				p.box(x,3.98,pin,.644,.091,.091,"4a4239")
