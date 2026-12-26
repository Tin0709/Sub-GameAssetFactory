extends "res://tests/creek_045.gd"
# One teleport per route, real physics and input to all waypoints AND back.
var tick:=0
var attempts:=0
var passed:=0
var film_walk:=false
var report:FileAccess
func run():
	await setup()
	report=FileAccess.open(out.path_join("walk.tsv"),FileAccess.WRITE)
	report.store_line("site\taged\troute\tdirection\tpassed\tx\ty\tz")
	film_walk=mode=="movie"
	s.set_lens(3)
	s.pitch=.841
	s.zoom=.484
	for state in [false,true]:
		s.command("aged" if state else "fresh")
		lab.lighting.set_phase(1 if not state else 2)
		if mode=="ruraltest":
			await rural_routes()
			continue
		if mode=="farmtest":
			await farm_routes()
			continue
		if mode=="parish":
			await parish()
			continue
		m=s.plan.station
		await travel("WC",[[.11,5.3],[.11,1.41],[3.51,1.41],[5.8,1.41],[5.8,-1.78]])
		await travel("staff",[[.15,1.42],[.15,-1.69],[3.55,-1.69]])
		if not film_walk:
			await travel("coffee",[[3.44,1.24],[5.78,1.24],[5.78,2.25]])
			await travel("cooler",[[-5.88,2.49],[-5.88,-1.72],[.1,-1.72]])
		m=s.plan.homes[0]
		await travel("side",[[4.46,-1.52],[7.04,-1.52],[7.04,.58],[8.03,.58],[8.03,-.58]])
		if not film_walk:
			await travel("entry+child",[[-.68,6.53],[-.68,1.232],[-3.1,1.232]])
			await travel("bed",[[-.68,-1.21],[-3.24,-1.21]])
			await travel("bath",[[-.27,-.95],[-.27,-2.74]])
			await travel("workbench",[[8.04,.12],[8.04,-.87],[7.28,-.87]])
			await travel("nightstand",[[-2.5,-1.54],[-2.5,-3.31]])
			await travel("desk",[[-2.78,1.24],[-3.82,1.24]])
			await travel("lounge",[[4.14,.16],[4.14,3.54],[3.03,3.54]])
			await travel("kitchen",[[1.98,.15],[1.98,-3.12],[3.52,-3.12]])
			m=s.plan.homes[1]
			await travel("entry+bath",[[.12,8.25],[.12,-2.58]])
			await travel("bed",[[.1,1.627],[2.55,1.627]])
			await travel("sewing",[[.1,-.711],[2.62,-.711]])
			await travel("range",[[-1.52,-.56],[-1.52,-2.86],[-3.62,-2.86]])
			await travel("wardrobe",[[2.25,-1.04],[4.32,-1.04]])
			await travel("quilt",[[2.06,1.64],[3.51,1.64]])
			await travel("laundry",[[-2.64,-5.03],[-2.64,-7.04]])
		m=s.plan.homes[2]
		await travel("hall+stairs",[[0.,8.41],[0.,3.59],[0.,-3.79,3.2]])
		if not film_walk:
			for h in [0.,3.2]:
				for side in [-1,1]:
					for end in [-1,1]:
						await travel("door%.1f_%d_%d"%[h,side,end],[[0.,end*3.68,h],[side*(2.99 if h and side==1 else 2.26),end*3.68,h]])
			await travel("sink",[[2.18,-3.61],[4.32,-3.61]])
			await travel("sofa",[[-2.21,3.78],[-2.21,1.979],[-3.39,1.979]])
			await travel("bath",[[-2.14,-3.68],[-2.14,-2.44],[-3.62,-2.44]])
			await travel("telescope",[[2.97,3.64,3.2],[2.97,1.2,3.2],[3.67,1.2,3.2]])
			await travel("reading",[[3.,-3.68,3.2],[3.,-1.86,3.2]])
			await travel("toys",[[-2.41,-3.68,3.2],[-2.41,-1.68,3.2]])
			await travel("pillow",[[-2.35,3.4,3.2],[-2.35,3.18,3.2],[-4.81,3.18,3.2],[-4.62,1.69,3.2]])
			await travel("gallery",[[1.66,-3.67,3.2],[1.66,3.7,3.2]])
			m=s.plan.market
			for x in [-6.,5.]:await travel("entry"+str(x),[[x,11.3],[x,8.53]])
			for x in [-5.9,8.58]:await travel("staff"+str(x),[[x,-3.59],[x,-5.14]])
			for x in [-1.12,3.83,7.86,14.59]:await travel("office"+str(x),[[x+.13,-5.1],[x+.13,-6.91]])
			for x in [-10.8,10.9]:await travel("back"+str(x),[[x,-8.65],[x,-11.05]])
			await travel("checkout",[[2.01,8.54],[2.01,3.53]])
			await travel("checkout2",[[5.33,8.54],[5.33,3.53]])
			await travel("employee",[[-5.9,-5.18],[8.56,-5.18]])
			await travel("office desk",[[4.,-6.64],[4.81,-6.64],[4.81,-8.02]])
			await travel("dairy",[[14.34,3.77],[14.34,-2.12]])
			for i in 4:
				var x:float=-5.84+i*3.52
				await travel("aisle"+str(i),[[x,3.42],[x,-1.79]])
			if s.plan.homes.size()>3:
				m=s.plan.homes[3]
				for i in 5:
					var x=5.2-i*4.6
					var door=x-1.19
					await travel("room"+str(101+i),[[door,5.64],[door,2.3],[door,-1.98],[x-.09,-1.98],[x+1.245,-1.98]])
					await travel("desk"+str(101+i),[[door,3.02],[door,2.52],[x+.335,2.52]])
				await travel("reception",[[11.07,8.99],[11.07,2.72],[11.07,.57],[10.99,-1.57],[10.11,-1.57]])
				await travel("wash",[[16.88,-1.2],[14.33,-1.2],[14.33,-2.49],[12.73,-2.49]])
				await travel("porch",[[14.74,5.947],[0.,5.947],[-14.8,5.947]])
				await travel("approach",[[-5.1,26.],[-5.1,13.1],[-5.1,8.24]])
				await travel("road",[[20.53,10.68],[16.8,10.68],[16.8,5.9],[11.06,5.9]])
			if s.plan.homes.size()>4:
				m=s.plan.homes[4]
				await travel("front",[[3.43,18.],[3.43,4.3],[3.43,.53],[-3.85,.53]])
				await travel("dispatch",[[3.47,3.66],[6.28,3.66],[6.28,4.83],[8.84,4.83]])
				await travel("dayroom",[[3.32,-.413],[6.38,-.413],[6.38,-1.84],[7.76,-1.84]])
				await travel("mess",[[6.31,-1.75],[5.773,-1.75],[5.773,-5.16],[8.667,-5.16]])
				await travel("WC",[[3.4,-1.27],[3.4,-4.99]])
				await travel("turnout",[[-1.16,19.],[-1.16,6.],[-1.16,-3.42],[-2.7,-3.42],[-2.7,-5.36],[-.265,-5.36]])
				await travel("pump",[[-7.45,14.],[-7.45,9.22],[-2.68,9.22],[-2.68,3.438],[-4.5,3.438],[-4.5,2.042],[-4.5,-3.022],[-5.74,-3.022],[-5.74,-8.831]])
				await travel("hose",[[-9.5,9.],[-9.5,-2.95],[-8.645,-2.95],[-8.645,-5.15]])
				await travel("parking",[[-5.74,-8.72],[6.36,-8.72],[13.488,-8.72],[13.488,3.3],[13.488,11.96],[3.41,11.96]])
				await travel("mill",[[-7.45,18.],[-7.45,25.5],[-18.2,25.5],[-27.,25.5]])
				await travel("west",[[-11.76,18.69],[-11.76,6.],[-11.76,-9.18],[-5.74,-9.18]])
			if s.plan.homes.size()>7:
				for idx in range(5,8):
					m=s.plan.homes[idx]
					var cross=-.24 if idx==6 else -1.019
					await travel("entry",[[0.,10.],[0.,5.5],[0.,cross],[-2.91,cross],[-2.91,-4.29],[-2.91,-9.51]])
					for x in [-2.93,2.937]:await travel("run"+str(x),[[0.,cross],[x,cross],[x,2.39]])
					await travel("stock",[[-2.91,-5.221],[2.698,-5.221]])
					await travel("east",[[0.,4.148],[2.983,4.148],[2.983,1.812]])
					if idx!=6:
						await travel("till",[[0.,4.057],[-1.99,4.057]])
						await travel("clerk",[[-3.875,3.212],[-3.875,5.281],[-3.875,5.59]])
					else:
						await travel("rx",[[-2.9,-2.42],[2.93,-2.42]])
						await travel("wait",[[0.,4.104],[-3.29,4.104]])
				await travel("sidewalk",[[3.,9.51],[-6.,9.51],[-16.,9.51],[-23.,9.51]])
				await travel("shop-to-shop",[[0.,4.],[0.,9.34],[-10.,9.34],[-10.,3.8],[-10.,9.34],[-20.,9.34],[-20.,3.83]])
				for idx in range(5,8):
					m=s.plan.homes[idx]
					await stop_at("glass",Vector3(2.974,0,9.22),"move_forward",2,7.08)
					await stop_at("party",Vector3(2.97,0,4.216),"move_right",0,4.83)
			if s.plan.homes.size()>8:await parish()
			if s.plan.homes.size()>11:await farm_routes()
			if s.plan.country:await rural_routes()
		else:break
	report.close()
	print("WALK ",passed,"/",attempts)
	if film_walk:board("frames")
	lab.command("back")
	quit(int(passed!=attempts))

func stop_at(label:String,start:Vector3,action:String,axis:int,limit:float):
	s.orbit=m.rotation.y
	s.player._reset_map_actor_at(m.to_global(start+Vector3.UP*.012),PI)
	for j in 12:await physics_frame
	Input.action_press(action)
	for j in 58:await step()
	release()
	var p:Vector3=m.to_local(s.player.position)
	var good=absf(p[axis]-limit)<.7 and start.distance_to(p)>.7 and (p[axis]>=limit if axis==2 else p[axis]<limit)
	attempts+=1
	if good:passed+=1
	else:print("PENETRATION ",m.name," ",label," ",p)
	report.store_line("%s\t%s\t%s\t0\t%s\t%.3f\t%.3f\t%.3f"%[m.name,m.aged,label,good,p.x,p.y,p.z])

func step():
	await physics_frame
	if film_walk and tick%2==0:await record(tick/2)
	tick+=1

func release():
	for action in ["move_left","move_right","move_forward","move_backward"]:Input.action_release(action)

func travel(label:String,route:Array):
	var points:=[]
	for pt in route:points.append(Vector3(pt[0],pt[2] if pt.size()>2 else 0.,pt[1]))
	s.orbit=m.rotation.y
	s.cam_y=m.to_global(points[0]).y
	s.player._reset_map_actor_at(m.to_global(points[0]+Vector3.UP*.012),PI)
	for j in 12:await physics_frame
	for turn in (1 if mode=="wind" or mode=="movie" and (m.name=="Sycamore Fork Church" or m.name.begins_with("Holloway")) else 2):
		attempts+=1
		var good:=true
		for dest in points:
			var reached:=false
			var best:=100.
			var stuck:=0
			for j in 244:
				var diff:Vector3=dest-m.to_local(s.player.position)
				var dist:=Vector2(diff.x,diff.z).length()
				if dist<.126:
					reached=absf(diff.y)<.24
					break
				if best-dist>.007:
					best=dist
					stuck=0
				else:stuck+=1
				if stuck>19:break
				release()
				Input.action_press(("move_left" if diff.x<0 else "move_right") if absf(diff.x)>absf(diff.z) else ("move_forward" if diff.z<0 else "move_backward"))
				await step()
			release()
			for j in (12 if film_walk else 4):await step()
			if not reached:
				good=false
				print("BLOCK ",m.name," ",label," ",turn," ",m.to_local(s.player.position)," -> ",dest)
				break
		var p:Vector3=m.to_local(s.player.position)
		report.store_line("%s\t%s\t%s\t%d\t%s\t%.3f\t%.3f\t%.3f"%[m.name,m.aged,label,turn,good,p.x,p.y,p.z])
		if good:passed+=1
		points.reverse()

func parish():
	m=s.plan.homes[8]
	await travel("nave",[[0.,11.55,-.5],[0.,6.43],[0.,1.],[0.,-4.19],[0.,-5.788,.31]])
	for side in [-1.,1.]:
		await travel("side",[[4.557*side,3.002],[4.557*side,-3.702],[0.,-3.702]])
	await travel("hall",[[0.,-3.702],[-7.039,-3.702],[-7.039,-9.963,-.5]])
	await travel("study",[[-6.906,-3.702],[-6.906,1.19]])
	await travel("bath",[[-7.23,-1.33],[-12.212,-1.33],[-12.212,.672]])
	await travel("coffee",[[-7.13,-6.347],[-12.73,-6.347],[-12.73,-2.625],[-16.1,-2.625,-.5]])
	await travel("yard",[[2.417,9.671,-.5],[10.21,9.671,-.5],[10.21,.123,-.5],[16.625,.123,-.5]])

func farm_routes():
	m=s.plan.homes[9]
	await travel("mill",[[ -52.,19.],[-39.,19.],[-26.,19.],[-13.,19.],[0.,19.],[10.,19.]])
	await travel("entry",[[0.,12.],[0.,3.46],[0.,-3.76,3.2]])
	await travel("rear",[[0.,-11.],[0.,-3.72],[2.,-3.72]])
	for h in [0.,3.2]:
		for side in [-1,1]:
			for end in [-1,1]:
				await travel("door%.1f_%d_%d"%[h,side,end],[[0.,end*3.68,h],[side*(2.99 if h and side==1 else 2.26),end*3.68,h]])
	await travel("sink",[[2.18,-3.61],[4.32,-3.61]])
	await travel("sofa",[[-2.21,3.78],[-2.21,1.979],[-3.39,1.979]])
	await travel("bath",[[-2.14,-3.68],[-2.14,-2.44],[-3.62,-2.44]])
	await travel("guest",[[2.97,3.64,3.2],[2.97,1.29,3.2]])
	await travel("upstairs_bath",[[3.,-3.68,3.2],[3.,-1.86,3.2]])
	await travel("toys",[[-2.41,-3.68,3.2],[-2.41,-1.68,3.2]])
	await travel("pillow",[[-2.35,3.4,3.2],[-2.35,3.18,3.2],[-4.81,3.18,3.2],[-4.62,1.69,3.2]])
	await travel("gallery",[[1.66,-3.67,3.2],[1.66,3.7,3.2]])

	m=s.plan.homes[10]
	await travel("center",[[0.,13.],[0.,1.],[0.,-12.]])
	await travel("loft",[[-5.59,4.],[-5.59,-4.1,3.2],[-.1,-4.1,3.2]])
	await travel("workshop",[[0.,2.76],[4.8,2.76]])
	m=s.plan.homes[11]
	await travel("pen",[[-10.,47.48],[-21.,47.48]])
	await travel("shed",[[-3.8,8.],[-3.8,1.],[-3.8,-1.11]])
	await travel("tractor",[[3.,10.],[3.,5.]])


func on_ground(points):
	var route=[]
	for p in points:
		var h=m.v.elevation(p[0],p[1])
		if absf(p[0]-56.)<1.2 and p[1]>=56 and p[1]<=76:h=.019
		route.append([p[0],p[1],h])
	return route

func town_path():
	return on_ground([[-126,24],[-113,24],[-100,24],[-87,24],[-74,24],[-63,24],[-52,24],[-41,24],[-41,12],[-42,5],[-31,5],[-31,-7],[-31,-20],[-31,-33],[-31,-45],[-31,-57],[-31,-69],[-31,-81]])

func rural_routes():
	m=s.plan.country
	await travel("valley",town_path())
	await travel("field gate",on_ground([[9,26],[9,17],[9,9],[21,9],[33,9],[33,-3],[33,-15],[33,-26]]))
	await travel("corn",on_ground([[102,-16],[114,-16],[116,-16],[116,-5],[116,6],[116,17]]))
	await travel("corn gate",on_ground([[121,-16],[131,-16],[143,-16],[155,-16]]))
	await travel("brook",on_ground([[56,45],[56,54],[56,64],[56,74],[56,83],[56,93]]))
	await travel("fishing",on_ground([[49,54],[39,54],[31,54],[31,57.9],[31,64.5]]))
	await travel("meadow",on_ground([[83,97],[93,97],[105,97],[117,97],[129,97],[140,97]]))
	await travel("trail",on_ground([[153,-62],[146,-62],[146,-74],[146,-86],[146,-94]]))
	await travel("wood",on_ground([[155,94],[166,94],[166,107],[166,117]]))
	m=s.plan.homes[12]
	await travel("mercer",[[0,10.7],[0,4],[0,0],[-2.24,0],[-2.24,-3.7]])
	await travel("camp",[[0,4],[0,-1.225],[1.85,-1.225],[1.85,-4.2]])
