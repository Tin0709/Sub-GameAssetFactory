extends "res://tests/creek_travel.gd"
# Run at --fixed-fps 60, supply an absolute ffmpeg executable as third user argument.
var writer:FileAccess
func run():
	await setup()
	report=FileAccess.open(out.path_join(mode+".tsv"),FileAccess.WRITE)
	film_walk=true
	var options:=PackedStringArray(["-hide_banner","-loglevel","error","-y","-f","image2pipe","-framerate","30","-vcodec","mjpeg","-i","pipe:0","-c:v","libx264","-pix_fmt","yuv420p","-crf","17","-movflags","+faststart","-an",out.path_join("Wind.mp4" if mode=="wind" else "Jade.mp4")])
	var pipe:=OS.execute_with_pipe(OS.get_cmdline_user_args()[2],options)
	if pipe.is_empty():
		quit(1)
		return
	writer=pipe.stdio
	s.command("fresh")
	m=s.plan.country
	s.set_lens(3)
	s.zoom=1.19
	s.pitch=.679
	if mode=="wind":
		s.zoom=.588
		s.pitch=.744
		lab.lighting.set_minutes(545)
		s.lighting()
		await travel("wheat",on_ground([[34,1],[34,-10],[34,-20]]))
		await travel("corn",on_ground([[110,-9],[110,-21],[110,-28]]))
		s.pov()
		await travel("path",on_ground([[116,-6],[116,-16],[116,-25]]))
		await look_around(.614)
		s.pov()
		s.command("aged")
		s.pitch=.862
		s.zoom=.661
		await travel("trampled",on_ground([[106,-20],[106,-10],[106,0]]))
	else:
		lab.lighting.set_minutes(546)
		s.lighting()
		var route=on_ground([[-188,24],[-176,24],[-163,24],[-151,24],[-138,24]])
		route.append_array(town_path())
		route.append_array(on_ground([[-39,-81],[-46,-81]]))
		await travel("millroad",route)
	writer.close()
	report.close()
	for i in 200:
		if not OS.is_process_running(pipe.pid):break
		OS.delay_msec(20)
	print("END film ",passed,"/",attempts," ticks ",tick)
	quit(int(passed!=attempts or tick<300))

func step():
	await physics_frame
	if mode=="movie" and tick>2450:
		s.zoom=lerpf(1.19,.772,smoothstep(2450.,3460.,tick))
	if tick%2==0:writer.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.936))
	tick+=1

func look_around(arc:float):
	for j in 174:
		s.orbit=m.rotation.y+arc*sin(TAU*j/174.)*sin(PI*j/174.)
		s.frame_view()
		await step()
