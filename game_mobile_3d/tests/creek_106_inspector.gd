extends "res://tests/creek_105.gd"
## Native Inspector snapshots. Select the environmental layer before framing.
## The replay owns isolated state, never a user's review data.
func catalog_images():
	var book=[]
	var variants={}
	var last_site=""
	var v=panel.view
	var cat=panel.catalog
	var story=false
	var selected=OS.get_cmdline_user_args()
	for solo in [true,false]:
		v.solo=solo
		for uid in cat.ordered:
			var r=cat.items[uid]
			var key=r.id+"/"+r.variant
			if solo and variants.has(key):continue
			var stem=("s"+str(variants.size())) if solo else ("p"+str(cat.ordered.find(uid)))
			if solo:variants[key]=stem
			else:book.append([uid,variants[key],stem,r.title,r.category,r.building,r.room,r.variant])
			if selected.size()>2 and not selected[2].begins_with("--") and not selected[2].split(",").has(stem):continue
			if not solo:
				var only_story=r.bins.values().all(func(span):return span[3] in ["story","wear","greenery"])
				if story!=only_story:
					story=only_story
					s.command("aged" if story else "fresh")
			v.show_walls=not solo and r.id in ["creek.strip_lamp","creek.row_light","creek.ceiling"]
			v.select(r)
			if solo:
				v.factor=.82
				v.orbit()
				v.cam.h_offset=0.
			else:
				if v.approach(r)!=null:
					v.eye_view=true
					v.extent=r.bounds.size.length()*2.35
					v.redraw_view()
				s.view.h_offset=0.
				v.overlay.hide()
				s.lighting()
				var site=str(r.place,r.floor,story)
				if site!=last_site:
					await wait_frames(38)
					last_site=site
				for frame in 90:
					if not s.settling:break
					await wait_frames(1)
			await wait_frames(2)
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.resize(800 if solo else 480,450 if solo else 270,Image.INTERPOLATE_LANCZOS)
			check(im.save_webp(out+"/"+stem+".webp",true,.91)==OK,stem)
	write_data("shots",book)
	print("COVER ",cat.uses.size()," ",variants.size()," ",book.size())
