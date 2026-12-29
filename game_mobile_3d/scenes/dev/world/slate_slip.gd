extends RefCounted
## End of the haul ramp. Two ribbed concrete wheel strips continue
## below the waterline. No solid bridge over the playable shallows.
static func build(p):
	var saved=p.frame
	p.frame=Transform3D(Basis(Vector3.UP,.634),Vector3(725.5,-1.,-325.5))
	for side in [-1,1]:
		for i in range(-6,7):
			var z=i*1.04
			var top=.043 if i<2 else -.926
			var x=side*1.15
			var colour=["a69880","ac9e86","9b917e"][posmod(i+side,3)] if i<2 else "797769"
			p.box(x,top-.104,z,.88,.208,1.015,colour)
			p.box(x,top+.005,z,.46,.011,.98,"8e806c" if i<2 else "67695e")
			for joint in [-.34,.34]:
				p.box(x,top+.014,z+joint,.81,.012,.048,"b7a991" if i<2 else "858679")
		# Paired faded hazard markers, last post bends lost to flooding.
		for station in [-3.8,.15,4.3]:
			var x=side*2.62
			var base=0. if station<1. else -1.
			var tall=1.24 if station<1. else (1.62 if side>0 else .94)
			p.box(x,base+.09,station,.47,.32,.47,"8a8275")
			p.box(x,base+tall*.5,station,.19,tall,.19,"79452e")
			p.wall(x,base+tall*.5,station,.26,tall,.26)
			for j in 3:
				p.box(x,base+tall-.09-j*.131,station,.208,.129,.208,"403834" if j==1 else "d69c41")
			p.box(x,base+tall,station,.237,.054,.235,"534335")
	p.frame=saved
