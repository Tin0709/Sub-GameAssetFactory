extends RefCounted
## Reed’s. Creel weighing under the bank sign and a visiting angler.
## Leave the other stall and the gap behind both bumpers walkable.
const Stock=preload("street_stock.gd")

static func build(p):
	var home=p.frame
	p.place(671.10,37.45,175.)
	preload("derby_board.gd").build(p)
	p.place(680.04,34.67,0.)
	p.box(0,.004,0,1.652,.007,4.257,"655446")
	p.box(0,.009,0,1.391,.006,3.784,"483e38")
	for side in [-.8,.8]:
		for z in [-1.39,1.39]:
			p.box(side,.011,z,.362,.008,.507,"463b33")
	preload("mill_pickup.gd").pickup(p,"953e33")
	Stock.fresh(p,"Minnow delivery",49.,bait.bind(p))
	p.frame=home

# Galvanised live-bait cans. The wooden cradle rests on the bed ribs,
# between the wheel wells. The driver has taken both cans after evacuation.
static func bait(p):
	p.box(.021,.751,-1.549,.933,.094,.627,"895d3e")
	for end in [-1.,1.]:
		p.box(.021,.852,-1.549+end*.282,.92,.135,.059,"af8053")
		p.box(.021+end*.445,.855,-1.549,.065,.14,.504,"ab7046")
	for i in 2:
		var x=-.187+i*.413
		var z=-1.571+i*.051
		for band in [[.835,.077,.364,"555754"],[1.032,.348,.346,"8c9a95"],
				[1.132,.064,.358,"487478" if i else "b34433"],
				[1.227,.05,.371,"c6c9b6"],[1.27,.054,.285,"61716f"]]:
			for angle in [0.,PI*.25]:
				p.box(x,band[0],z,band[2],band[1],band[2]*.4143,band[3],angle)
				p.box(x,band[0],z,band[2]*.4143,band[1],band[2],band[3],angle)
		for side in [-1.,1.]:
			p.box(x+side*.063,1.325,z,.025,.063,.04,"454843")
		p.box(x,1.359,z,.161,.035,.04,"51392a")
