extends SceneTree
const Day=preload("../architecture/creek/daylight.gd")
func _initialize():
	run.call_deferred()

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	await process_frame
	var street=w.street
	var plan=street.plan
	var receiver=plan.market.ambient
	var count=0
	var worst=0.
	var floors=0
	for row in plan.yards:
		var b=row[2]
		var pos=b.to_global(Vector3(b.entrance,0,b.depth-.85))
		w.teleport(pos.x,pos.z)
		for layer in (2 if b.high_field else 1):
			var img=b.high_field if layer else b.field
			floors+=1
			var ppm=float(img.get_width())/Day.RECT.size.x
			assert(ppm==(4. if layer else 2.))
			for x in [2,img.get_width()/2,img.get_width()-2]:
				var y=img.get_height()/2
				var v=Day.RECT.position+Vector2(x+.5,y+.5)/ppm
				assert(Day.sample_at(Vector3(v.x,0.,v.y),img).is_equal_approx(img.get_pixel(x,y)))
			for power in [true,false]:
				if plan.market.aged==power:w.cycle_state()
				for minute in [720,1050,1320]:
					w.set_hour(minute)
					var last
					for i in range(36,-24,-1):
						var foot=Vector3(b.entrance,layer*b.H,b.depth+i*.1)
						var loc=b.to_global(foot)
						street.player.position=loc
						street.target=loc
						plan.update_houses(loc,w.camera.position,true)
						assert(street.actor_house(loc)==b)
						street.update_cover()
						assert(b.floor_index==layer)
						var key=receiver.previous
						var state=Day.response(Day.sample_at(b.to_local(loc),img),b.dusk,power,true)
						assert(key.is_equal_approx(state))
						assert(key.g<=.43 and (power or key.g==0.))
						if last!=null:
							worst=maxf(worst,maxf(absf(key.r-last.r),absf(key.g-last.g)))
						if minute==1320 and i==0 and power:assert(key.g>.1)
						last=key
						count+=1
			if plan.market.aged:w.cycle_state()
	print("BOUNCE CHECK ",floors," floors ",count," samples, max change over 10 cm ",worst)
	assert(worst<.081)
	quit()
