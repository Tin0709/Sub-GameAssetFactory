extends RefCounted
const VIEWS=[
 [233,51,1.64,280,-78,13],[256,-46,1.64,281,-85,17],[276.5,-80.5,2.4,164,0,1.],
 [293,24,1.65,170,8,1.],[217,-120,1.72,181,-126,-3.],[334,-69,1.65,297,-105,14.],
 [152,15,1.61,144,6,2.],[168,1,1.64,178,-18,3.],[157,14,0,0,0,0],
 [227,99,104,231,-65,1.],[283.5,-51.5,1.35,283,-60,12.],[128,39,3.,283,-76,12.]]
func run(w,path):
	var s=w.street
	var cam=s.view
	for j in VIEWS.size():
		var a=VIEWS[j]
		var pos=Vector3(a[0],(0. if j in [1,3,6,7,8,9,11] else 25. if j==2 else 6. if j==10 else 4. if j==4 else 1. if j==0 else w.valley.ground(a[0],a[1]))+a[2],a[1])
		w.valley.refresh(pos,true)
		s.actor.visible=j==8
		s.lens=3 if j==8 else 2
		if j==8:w.teleport(a[0],a[1])
		else:
			cam.set_perspective(57.,.055,640.)
			cam.position=pos
			cam.look_at(Vector3(a[3],a[5],a[4]))
			s.target=pos
			s.update_cover()
		for t in ([720] if "quick" in w.args else [480,720,1050]):
			w.lighting.set_minutes(t)
			s.lighting()
			if j==9:cam.environment.fog_density=.39
			for k in 5:await RenderingServer.frame_post_draw
			var name="%s/%s%02d-%04d.jpg"%[path,w.mode,j+1,t]
			cam.get_viewport().get_texture().get_image().save_jpg(name,.935)
			print(name)
