extends RefCounted
## The deck follows the survey and is independent of the wet stream bed.
## Each frame has its X axis along the crossing, Z across the rails.
static func build(p,terrain):
	var saved=p.frame
	var rows=terrain.survey.bridges
	for i in rows.size():
		var row=rows[i]
		var a=Vector2(row[0],row[1])
		var b=Vector2(row[2],row[3])
		var mid=(a+b)*.5
		var run=a.distance_to(b)
		var width=row[4]
		var paved=width>=9
		var axis=Transform3D(Basis(Vector3.UP,-(b-a).angle()),Vector3(mid.x,row[5]+.021,mid.y))
		# The two Eastlake spans meet on the angle bisector. At lateral
		# distance z the cut moves x by -z * tan(half the signed turn).
		var joint_at_end=i==4
		var joint_at_start=i==5
		var skew=0.
		if joint_at_end or joint_at_start:
			var other=rows[i+1 if joint_at_end else i-1]
			var next_axis=Vector2(other[2]-other[0],other[3]-other[1])
			skew=-tan(.5*(b-a).angle_to(next_axis))
		var reach=absf(skew)*width*.5
		# Overlap the bank by one cell. Terrain collision interpolates
		# corner heights here and otherwise traps a capsule on the end face.
		# Keep physics axes orthogonal and cover the full miter at the bend.
		p.frame=axis
		var lead=reach if joint_at_start else 1.2
		var tail=1.2 if i in [0,1,2,3,5] else .04
		if joint_at_end:tail=reach
		p.wall((tail-lead)*.5,-.21,0,run+lead+tail,.42,width)
		# Use the same cut on boards, wheel tracks and rails. Extend only
		# the bank end so both corners still sit on the level approach.
		var shift=(-reach if joint_at_end else reach)*.5
		var cut=Basis(Vector3.RIGHT,Vector3.UP,Vector3(skew,0,1))
		var deck=axis*Transform3D(cut,Vector3(shift,0,0))
		p.frame=deck
		var length=run+reach
		var half=length*.5
		var join=0. if joint_at_start or joint_at_end else .02
		p.box(0,-.295,0,length+join,.32,width,"888575" if paved else "634835")
		if paved:
			p.box(0,-.065,0,length+.01,.13,width,"62676b")
			for s in [-1,1]:
				p.box(0,.037,s*(width*.5-.858),length,.08,1.69,"b6ae98")
				for x in range(1,int(length),3):
					p.box(x-half,.078,s*(width*.5-.857),.028,.004,1.67,"736f62")
		else:
			var n=ceili(length/.365)
			var pitch=length/n
			for j in n:
				var x=(j+.5)*pitch-half
				p.box(x,-.064,0,pitch-.009,.128,width,["946943","9c7852","966e4b","876340","8f704e"][(j*3+i+int(j/7))%5])
			if width>=5:
				for s in [-1,1]:p.box(0,.017,1.04*s,length,.034,.59,"ad8c63")
		var bays=ceili(length/2.95)
		var first=-half+(0. if joint_at_start else .12)
		var last=half-(0. if joint_at_end else .12)
		for s in [-1,1]:
			var outer=s*(width*.5-.14)
			p.frame=axis
			var center=shift+skew*outer
			p.wall(center,.5,outer,length+absf(skew)*.21,1.1,.21)
			p.frame=deck
			p.box(0,.19,outer,length,.38,.24,"989486" if paved else "6c4e35")
			for h in [.57,.965]:
				p.box(0,h,outer,length,.13,.15,"838a86" if paved else "997752")
			p.frame=axis
			for j in bays+1:
				# The incoming span owns the one square post at the joint.
				if joint_at_start and j==0:continue
				var x=center+lerpf(first,last,float(j)/bays)
				p.box(x,.55,outer,.163,1.1,.19,"566469" if paved else "765436")
				p.box(x,1.11,outer,.195,.06,.215,"a1aaa7" if paved else "bb9961")
				if j==0 or (j==bays and not joint_at_end):p.box(x,.82,outer,.197,.117,.203,"edb035")
		var spans=ceili(run/(12. if paved else 7.))
		for j in spans:
			var x=(j+.5)*run/spans-run*.5
			p.box(x,-.54,0,.57,.42,width-.12,"888377" if paved else "594738")
			for s in [-1,1]:
				var z=s*width*.33
				var at=p.frame*Vector3(x,0,z)
				var h=maxf(.46,at.y-terrain.ground(at.x,at.z)+.5)
				p.box(x,-.41-h*.5,z,.65 if paved else .4,h,.83 if paved else .44,"787367" if paved else "504030")
	p.frame=saved
