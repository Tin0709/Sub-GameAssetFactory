extends "res://tests/creek_travel.gd"
## Longer continuous visits from the street, with the live Jade controller.
## Pass comma-separated site keys as third argument to replay a subset.
var selected:=PackedStringArray()
var here:String
var speeds:FileAccess
var both:=true
var observations=[0,0]
var peaks=[0.,0.]

func run():
	await setup()
	var args=OS.get_cmdline_user_args()
	if args.size()>2 and not args[2].begins_with("--"):selected=args[2].split(",")
	report=FileAccess.open(out.path_join("visits.tsv"),FileAccess.WRITE)
	report.store_line("site\taged\troute\tdirection\tpassed\tx\ty\tz")
	speeds=FileAccess.open(out.path_join("motion.tsv"),FileAccess.WRITE)
	speeds.store_line("site\taged\troute\tleg\tdirection\tmode\tmax_mps\tframes\tdistance_error\ty_error\tpass")
	s.set_lens(3)
	s.pitch=.89
	s.zoom=.534
	for state in [false,true]:
		s.command("aged" if state else "fresh")
		lab.lighting.set_minutes(1280 if state else 780)
		for site in ["alder","finch","house0","house1","house2","house3","house4","house5","house6","house7","house8","house9","house10","house11","house12"]:
			if not selected.is_empty() and site not in selected:continue
			here=site
			s.residential=int(site.substr(5)) if site.begins_with("house") else -1
			s.at_finch=site=="finch"
			m=s.plan.homes[s.residential] if s.residential>=0 else (s.plan.station if s.at_finch else s.plan.market)
			await visits()
			report.flush()
			speeds.flush()
			print("VISIT ",site," ",state," ",passed,"/",attempts)
	report.close()
	speeds.close()
	print("SPEEDS ",peaks," samples ",observations)
	print("VISITS ",passed,"/",attempts)
	lab.command("back")
	quit(int(passed!=attempts))

func visit(label:String,path:Array):
	var points=[]
	for p in path:points.append(Vector3(p[0],p[2] if p.size()>2 else 0.,p[1]))
	s.orbit=m.rotation.y
	s.cam_y=m.to_global(points[0]).y
	s.player._reset_map_actor_at(m.to_global(points[0]+Vector3.UP*.012),PI)
	for j in 12:await physics_frame
	for turn in 2:
		var ok=true
		attempts+=1
		for i in range(1,points.size()):
			var dest:Vector3=points[i]
			var length_xz:float=Vector2(dest.x-points[i-1].x,dest.z-points[i-1].z).length()
			# Alternate plain movement and Shift on short legs. Forward/reverse both use the doors.
			var run=length_xz>4.9 or ((i+turn+int(m.aged))%3!=1)
			if run!=s.player.using_original_source:Input.action_press("sprint")
			var best=100.
			var stuck=0
			var peak=0.
			var frames=0
			var diff:Vector3
			var dist:float
			for j in range(92+int(length_xz*46)):
				diff=dest-m.to_local(s.player.position)
				dist=Vector2(diff.x,diff.z).length()
				if dist<.109:break
				if best-dist>.006:
					best=dist
					stuck=0
				else:stuck+=1
				if stuck>27:break
				release()
				Input.action_press(("move_left" if diff.x<0 else "move_right") if absf(diff.x)>absf(diff.z) else ("move_forward" if diff.z<0 else "move_backward"))
				await physics_frame
				peak=maxf(peak,s.player.current_speed)
				frames+=1
			release()
			Input.action_release("sprint")
			for j in 6:await physics_frame
			diff=dest-m.to_local(s.player.position)
			ok=dist<.109 and absf(diff.y)<.24 and Vector2(diff.x,diff.z).length()<.275
			observations[int(run)]+=frames
			peaks[int(run)]=maxf(peaks[int(run)],peak)
			speeds.store_line("%s\t%s\t%s\t%d\t%d\t%s\t%.4f\t%d\t%.4f\t%.4f\t%s"%[here,m.aged,label,i,turn,"run" if run else "walk",peak,frames,Vector2(diff.x,diff.z).length(),diff.y,ok])
			if not ok:
				print("BLOCK ",here," ",label," ",turn," ",m.to_local(s.player.position)," -> ",dest)
				break
		var loc=m.to_local(s.player.position)
		report.store_line("%s\t%s\t%s\t%d\t%s\t%.3f\t%.3f\t%.3f"%[here,m.aged,label,turn,ok,loc.x,loc.y,loc.z])
		if not ok:break # never pretend a partial walk has a valid return
		passed+=1
		points.reverse()

func visits():
	match here:
		"alder":
			await visit("west",[[-6.,12.],[-6.,8.56],[-5.86,3.48],[-5.86,-2.18],[-5.86,-5.18],[-1.04,-5.18],[-1.04,-7.21],[-1.04,-8.1]])
			await visit("east",[[5.,11.5],[5.,8.44],[5.34,8.44],[5.34,3.53],[8.55,3.53],[8.55,-5.17],[3.98,-5.17],[3.98,-6.74],[4.85,-6.74],[4.85,-8.04]])
			await visit("wc",[[5.,11.7],[5.,8.34],[5.34,8.34],[5.34,3.53],[8.58,3.53],[8.58,-5.19],[7.92,-5.19],[7.92,-8.02]])
			await visit("shelves",[[5.,11.6],[5.,8.4],[5.33,8.4],[5.33,3.5],[4.72,3.5],[4.72,-1.83],[1.2,-1.83],[1.2,3.51],[-2.32,3.51],[-2.32,-1.8]])
			await visit("delivery",[[-10.8,-12.32],[-10.8,-6.24],[-9.18,-6.24]])
			await visit("service",[[10.9,-12.1],[10.9,-7.18],[10.9,-5.12],[14.66,-5.12],[14.66,-7.55]])
			await visit("bakery",[[-6.,12.],[-6.,8.42],[-14.92,8.42],[-14.92,-1.31],[-12.,-1.31]])
			await visit("dairy",[[5.,11.5],[5.,8.59],[14.45,8.59],[14.45,-2.14]])
		"finch":
			await visit("fill",[[.11,9.34],[.11,1.47],[3.26,1.47],[5.8,1.47],[5.8,2.33],[5.8,-1.94],[6.23,-1.94]])
			await visit("staff",[[.1,6.1],[.1,-1.62],[3.45,-1.62]])
			await visit("chiller",[[.1,6.1],[.1,2.2],[-5.89,2.2],[-5.89,-1.67],[-2.12,-1.67]])
		"house0":
			var e=[[-.68,6.46],[-.68,1.23]]
			await visit("desk",e+[[-3.71,1.23],[-3.71,2.55]])
			await visit("master",e+[[-.68,-1.23],[-2.5,-1.23],[-2.5,-3.3]])
			await visit("wc",e+[[.01,1.23],[.01,-2.87]])
			await visit("lounge",e+[[-.68,.13],[4.15,.13],[4.15,3.52],[3.03,3.52]])
			await visit("carport",[[7.,5.75],[7.,.12],[8.04,.12],[8.04,-.86],[7.04,-.86],[7.04,-1.52],[4.68,-1.52],[4.68,-3.09],[2.,-3.09]])
		"house1":
			var e=[[.12,8.25],[.12,1.654]]
			await visit("shower",e+[[.12,-2.61]])
			await visit("sew",e+[[3.71,1.654]])
			await visit("master",e+[[.12,-.71],[2.32,-.71],[2.32,-1.04],[4.31,-1.04]])
			await visit("kitchen",e+[[.12,-.56],[-1.58,-.56],[-1.58,-2.86],[-3.68,-2.86]])
			await visit("parlor",e+[[.12,.28],[-3.3,.28]])
			await visit("laundry",[[.18,-5.21],[-2.64,-5.21],[-2.64,-7.04]])
		"house2","house9":
			var e=[[0.,8.67],[0.,3.69]]
			var h=e+[[0.,-3.69,3.2]]
			var up=h+[[1.66,-3.69,3.2],[1.66,3.69,3.2]]
			var b=[[0.,-10.8],[0.,-3.72]] if here=="house9" else e+[[2.08,3.69],[2.08,-3.72],[0.,-3.72]]
			await visit("lounge",e+[[-2.21,3.69],[-2.21,1.98],[-3.39,1.98]])
			await visit("table",e+[[2.31,3.69],[2.31,1.53]])
			await visit("kitchen",b+[[4.21,-3.72]])
			await visit("wash",b+[[-2.14,-3.72],[-2.14,-2.44],[-3.62,-2.44]])
			await visit("child",h+[[-2.39,-3.69,3.2],[-2.39,-1.72,3.2]])
			await visit("study-bath",h+[[3.,-3.69,3.2],[3.,-1.86,3.2]])
			await visit("master",up+[[-2.35,3.69,3.2],[-2.35,3.18,3.2],[-4.81,3.18,3.2],[-4.62,1.69,3.2]])
			await visit("guest-stars",up+[[2.99,3.69,3.2],[2.99,1.29,3.2]])
		"house3":
			for i in 5:
				var x=5.2-i*4.6
				var a=x-1.19
				await visit(str(101+i),[[a,6.42],[a,2.52],[x+.335,2.52],[a,2.52],[a,.83],[a,-1.99],[x+1.3,-1.99]])
			await visit("front-desk",[[11.07,9.1],[11.07,2.72],[11.07,.57],[10.99,-1.57],[10.11,-1.57]])
			await visit("linen",[[17.1,-1.2],[14.33,-1.2],[14.33,-2.49],[12.73,-2.49]])
		"house4":
			var e=[[3.43,10.],[3.43,3.66]]
			await visit("radio",e+[[6.28,3.66],[6.28,4.83],[8.84,4.83]])
			await visit("crew",e+[[3.43,-.413],[6.31,-.413],[6.31,-1.75],[5.77,-1.75],[5.77,-5.16],[8.67,-5.16]])
			await visit("wc",e+[[3.43,-4.99]])
			await visit("turnout",[[-1.16,10.],[-1.16,-3.42],[-2.7,-3.42],[-2.7,-5.36],[-.265,-5.36]])
			await visit("tools",[[-9.5,9.],[-9.5,-2.95],[-8.645,-2.95],[-8.645,-5.15]])
		"house5","house6","house7":
			var z=-.24 if here=="house6" else -1.019
			await visit("through",[[0.,9.],[0.,z],[-2.91,z],[-2.91,-5.22],[2.66,-5.22],[-2.91,-5.22],[-2.91,-9.51]])
			await visit("retail",[[0.,9.],[0.,4.16],[-1.91,4.16],[2.94,4.16],[2.94,z],[0.,z]])
			if here=="house6":await visit("dispense",[[-2.91,-9.],[ -2.91,-2.42],[2.93,-2.42]])
			else:await visit("register",[[0.,9.],[0.,z],[-2.91,z],[-2.91,2.31],[-3.875,2.31],[-3.875,5.52]])
		"house8":
			var e=[[0.,11.55,-.5],[0.,6.43],[0.,-3.702]]
			await visit("pulpit",e+[[0.,-5.788,.31]])
			await visit("hall",e+[[-7.039,-3.702],[-7.039,-9.96,-.5]])
			await visit("study",e+[[-6.91,-3.702],[-6.91,1.17]])
			await visit("wc",[[-7.04,-9.96,-.5],[-7.04,-1.32],[-12.21,-1.32],[-12.21,.72]])
			await visit("kitchen",[[-16.1,-2.625,-.5],[-12.73,-2.625],[-12.73,-6.347],[-7.13,-6.347]])
			await visit("yard",[[2.417,9.671,-.5],[10.21,9.671,-.5],[10.21,.123,-.5],[16.625,.123,-.5]])
		"house10":
			await visit("hay",[[0.,12.],[0.,4.],[-5.59,4.],[-5.59,-4.1,3.2],[-.1,-4.1,3.2]])
			await visit("bench",[[0.,-12.],[0.,2.76],[4.77,2.76]])
		"house11":
			await visit("wheelbarrow",[[-3.8,8.],[-3.8,-1.11]])
			await visit("east",[[3.,10.],[3.,.71]])
			await visit("gate",[[-10.,47.48],[-21.,47.48]])
		"house12":
			await visit("mercer",[[0.,10.7],[0.,4.],[0.,0.],[-2.24,0.],[-2.24,-3.7]])
			await visit("camp",[[0.,10.7],[0.,-1.225],[1.85,-1.225],[1.85,-4.2]])
