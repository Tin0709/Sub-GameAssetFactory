extends RefCounted
## Carry a single centre stripe through each terrace. Break across intersecting
## lanes and leave the secondary residential lanes unpainted.
static func build(p,v):
	p.frame=Transform3D.IDENTITY
	var segments=[]
	var pilot="--original-main-street" not in OS.get_cmdline_user_args()
	for road in v.layout.roads.asphalt:
		for j in range(1,road.points.size()):
			var a=road.points[j-1]
			var b=road.points[j]
			segments.append([Vector2(a[0]-600.,a[1]-450.),Vector2(b[0]-600.,b[1]-450.),road.width])
	for i in [0,1]:
		var section=segments[i]
		var a=section[0]
		var b=section[1]
		var cuts=[]
		for s in segments:
			if (s[0].x==s[1].x)!=(i==0):continue
			if a[1-i]<minf(s[0][1-i],s[1][1-i]) or a[1-i]>maxf(s[0][1-i],s[1][1-i]):continue
			var full_crossing=pilot and s[0][i]==(-56. if i==0 else 0.)
			cuts.append([s[0][i],7.65 if full_crossing else s[2]*.5+1.35])
		var start=int(a[i])
		var height=-999.
		for t in range(start,int(b[i])+1):
			var at=a
			at[i]=t+.5
			var y=v.ground(at.x,at.y)
			var deck=v.deck[v.index(at.x,at.y)]
			if not is_nan(deck):y=deck+.021
			for cut in cuts:
				if absf(t+.5-cut[0])<cut[1]:
					y=-999.
					break
			if t==start:
				height=y
				continue
			if y!=height or (t%16)==0 or t==int(b[i]):
				if height> -999.:
					at[i]=(start+t)*.5
					p.frame=Transform3D(Basis(Vector3.UP,-i*PI*.5),Vector3(at.x,height,at.y))
					for side in [-1,1]:
						p.box(0,.009,side*.147,t-start,.014,.111,"deb047")
						p.box(0,.007,side*3.206,t-start,.012,.109,"e3ded0")
				start=t
				height=y
	p.frame=Transform3D.IDENTITY
	for x in [-300,-180,-56,72]:
		for side in [-1,1]:
			for j in 9:p.box(x+side*5.62,.011,(j-4)*.82,2.26,.015,.355,"dcd6b9")
			p.box(x+side*7.54,.012,side*1.87,.27,.014,3.26,"e4e0cd")
	for z in [-72,74]:
		for j in 9:p.box(-56+(j-4)*.77,.012,z+4.64,.37,.015,1.83,"d9d8c2")
	# The short town circuit is within the shared CP13 fixture texture.
	var line=[]
	for x in [-344,-317,-288,-264,-239,-213,-192,-171,-144,-120,-94,-70,-43,-20,0,27,53,86,110]:
		line.append(Vector2(x,4.86))
	p.poles(line)
	for x in [-300,-180,-56,72]:
		p.poles([Vector2(x+4.23,-55),Vector2(x+4.23,-31),Vector2(x+4.23,-10)])
		p.poles([Vector2(x+4.23,12),Vector2(x+4.23,42),Vector2(x+4.23,66)])
	for pole in p.pole_positions:
		var along=Vector2.UP if pole.y<6. and pole.y>0. else Vector2.LEFT
		if pole.x< -335. or pole.y< -47.:continue
		var yaw=atan2(along.x,along.y)
		p.frame=Transform3D(Basis(Vector3.UP,yaw),Vector3(pole.x,0,pole.y))
		p.box(0.,6.24,1.22,.105,.119,2.51,"727776")
		p.box(0.,6.14,2.43,.59,.241,1.04,"49595a")
		p.box(0.,5.99,2.43,.495,.139,.84,Color(1.,.904,.676,.79))
		p.box(0.,6.15,0.,.31,.42,.306,"465152")
		var l=SpotLight3D.new()
		l.position=p.frame*Vector3(0.,5.91,2.43)
		l.rotation.x=-PI*.5
		l.spot_angle=63.
		l.spot_attenuation=.73
		l.spot_range=13.
		l.distance_fade_enabled=true
		l.distance_fade_begin=37.
		l.distance_fade_length=22.
		p.add_child(l)
		p.streetlamps.append(l)
	p.frame=Transform3D.IDENTITY
	# Keep access from the other lane at the bridge, clinic and dispatch points.
	const Gate=preload("../road_gate.gd")
	for post in [[140.,.012,1.95,-90.,"ONE LANE"],[-315.,.012,-1.92,90.,"SLOW"],
			[-54.2,.012,-112.,0.,"STOP"],[-166.,.012,1.93,-90.,"DETOUR"]]:
		var gate=Gate.new()
		p.outbreak.add_child(gate)
		gate.build(post)
