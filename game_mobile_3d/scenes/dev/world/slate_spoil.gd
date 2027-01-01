extends RefCounted
## Slate Run's last discharge. The conveyor ends at X718.51 and its
## last trestle feet end at X717.452. Leave the west face cut by a loader.
const SHALE=["5f605e","686966","75746d","817d72","8f897c","a59981"]

static func build(p):
	var saved=p.frame
	p.frame=Transform3D(Basis.IDENTITY,Vector3(719.35,2.,-193.15))
	# Interlocking steps. Each entry is x, z, width, depth, top, tone.
	# Split the bench on its longer side so the toe isn't a square skirt.
	for rock in [
		[-.31,-1.82,1.78,.96,.28,1],[.96,-1.63,.76,1.34,.37,2],
		[-1.43,-.49,.64,1.70,.31,1],[1.48,.15,.61,2.22,.25,1],
		[-1.16,.99,.93,1.26,.37,2],[.01,1.93,1.41,1.09,.33,1],
		[1.14,1.58,.85,.64,.26,2],[-.32,-.96,1.58,.76,.78,2],
		[.82,-.77,.70,1.03,.81,3],[-.81,.15,.60,1.46,.92,2],
		[.89,.50,.56,1.51,.71,2],[-.04,1.13,1.30,.51,.74,3],
		[.045,.15,1.11,1.45,1.24,3],
	]:
		p.box(rock[0],rock[4]*.5-.02,rock[1],rock[2],rock[4]+.04,rock[3],SHALE[rock[5]])
	# Angular scree lodged into the shelves. Keep the highest point
	# directly below the thrown rock, a little east of the head pulley.
	for shard in [
		[-.28,1.34,-.02,.59,.36,.73,4,-.17],[.29,1.29,.18,.53,.26,.96,3,.11],
		[-.07,1.50,-.08,.46,.22,.41,5,.31],[-.62,1.01,-.17,.43,.26,.67,3,-.29],
		[.63,.86,.45,.42,.46,.65,4,.25],[-.47,.89,-.87,.85,.31,.38,3,-.27],
		[.56,.87,-.83,.52,.23,.46,4,.14],[-.21,.83,1.09,.73,.24,.44,4,.18],
		[-1.18,.44,.98,.57,.29,.71,3,.35],[.31,.42,1.64,.51,.31,.53,3,.33],
		[-1.22,.47,-.69,.45,.44,.66,2,.15],[1.26,.47,-.43,.42,.54,.59,3,-.39],
		[.14,.35,-1.63,.61,.25,.51,3,.29],[.74,.41,-1.55,.44,.21,.57,4,.16],
		[.98,.32,1.34,.53,.26,.42,3,-.33],[-.35,.34,2.08,.44,.22,.38,4,.26],
	]:
		p.box(shard[0],shard[1],shard[2],shard[3],shard[4],shard[5],SHALE[shard[6]],shard[7])
	# Larger fragments at the foot, fine chips trailing off southward
	# along the old bucket drag. Nothing projects into the trestle pads.
	for chip in [
		[-1.54,-1.66,.39],[-1.12,-2.37,.27],[-.81,-2.46,.18],[.54,-2.32,.29],
		[.82,-2.59,.15],[1.58,-1.43,.25],[1.80,-1.62,.12],[1.50,1.94,.24],
		[-1.55,1.83,.38],[-1.11,2.06,.31],[-.96,2.39,.19],[.84,2.42,.42],
		[.47,2.71,.25],[.81,2.93,.17],[-.21,3.08,.21],[-.57,3.37,.15],
		[.33,3.62,.11],[.43,3.87,.14],[-.39,4.21,.12],[-.49,4.39,.08],
	]:
		var size:float=chip[2]
		var phase:float=chip[0]*3.1+chip[1]*2.4
		p.box(chip[0],size*.19,chip[1],size,size*.51,size*.74,SHALE[1+absi(roundi(phase))%4],phase)
	p.wall(.012,.41,.01,2.26,.85,2.66)
	p.wall(.052,.97,.08,1.24,.63,1.51)
	p.wall(-.20,.14,.09,3.08,.31,3.56)
	p.frame=saved
