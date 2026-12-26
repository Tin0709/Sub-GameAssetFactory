extends "res://tests/creek_travel.gd"
# Run at --fixed-fps 60, supply an absolute ffmpeg executable as third user argument.
var writer:FileAccess
func run():
	await setup()
	report=FileAccess.open(out.path_join("film.tsv"),FileAccess.WRITE)
	film_walk=true
	var options:=PackedStringArray(["-hide_banner","-loglevel","error","-y","-f","image2pipe","-framerate","30","-vcodec","mjpeg","-i","pipe:0","-c:v","libx264","-pix_fmt","yuv420p","-crf","17","-movflags","+faststart","-an",out.path_join("Jade.mp4")])
	var pipe:=OS.execute_with_pipe(OS.get_cmdline_user_args()[2],options)
	if pipe.is_empty():
		quit(1)
		return
	writer=pipe.stdio
	s.command("fresh")
	for i in 3:
		m=s.plan.homes[5+i]
		s.select_house(5+i)
		s.set_lens(3)
		s.zoom=.56
		s.pitch=.898
		lab.lighting.set_minutes([780,1095,1260][i])
		s.lighting()
		await travel("entry",[[0.,10.32],[0.,.71]])
		s.pov()
		s.pitch=.089
		await travel("eyes",[[0.,6.16],[0.,.641]])
		for j in 124:
			s.orbit=m.rotation.y+1.126*sin(TAU*j/124.)*sin(PI*j/124.)
			s.frame_view()
			await step()
		s.pov()
	writer.close()
	report.close()
	for i in 200:
		if not OS.is_process_running(pipe.pid):break
		OS.delay_msec(20)
	print("END film ",passed,"/",attempts," ticks ",tick)
	quit(int(passed!=attempts or tick<300))

func step():
	await physics_frame
	if tick%2==0:writer.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.936))
	tick+=1


