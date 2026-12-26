extends "res://tests/creek_travel.gd"
# Run at --fixed-fps 60, supply an absolute ffmpeg executable as third user argument.
var writer:FileAccess
func run():
	await setup()
	m=s.plan.homes[4]
	s.select_house(4)
	s.set_lens(3)
	s.zoom=.767
	s.pitch=.852
	s.command("fresh")
	lab.lighting.set_minutes(780)
	s.lighting()
	report=FileAccess.open(out.path_join("film.tsv"),FileAccess.WRITE)
	film_walk=true
	var options:=PackedStringArray(["-hide_banner","-loglevel","error","-y","-f","image2pipe","-framerate","30","-vcodec","mjpeg","-i","pipe:0","-c:v","libx264","-pix_fmt","yuv420p","-crf","17","-movflags","+faststart","-an",out.path_join("Jade.mp4")])
	var pipe:=OS.execute_with_pipe(OS.get_cmdline_user_args()[2],options)
	if pipe.is_empty():
		quit(1)
		return
	writer=pipe.stdio
	await travel("bay",[[-7.45,13.4],[-7.45,9.22],[-2.68,9.22],[-2.68,3.438],[-4.63,3.438],[-4.63,-.828]])
	s.zoom=.627
	lab.lighting.set_minutes(1260)
	s.lighting()
	await travel("dispatch",[[3.43,11.37],[3.43,3.66],[6.28,3.66],[6.28,4.83],[8.84,4.83]])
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
