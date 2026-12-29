extends SceneTree
## Check the uploaded map, including tile borders and the optional RGB-only preview.
const Contacts=preload("res://scripts/terrain_step_contacts.gd")

func _initialize():
	run.call_deferred()

func test_grid()->bool:
	# Four directions, opposite banks, no accidental wrap at either end of a row.
	var h=PackedFloat32Array([0.,1.,0.,-.5,0.,1.,0.,-.5,0.])
	if Contacts.edge_mask(h,3,4)!=2+3+9+54:return false
	if Contacts.edge_mask(h,3,2)!=1+27:return false
	var rgb=PackedByteArray()
	for i in 9:rgb.append_array(PackedByteArray([9,1,128]))
	var sheet=Image.create(3,3,false,Image.FORMAT_RGBA8)
	var kinds=PackedByteArray([9,10])
	if Contacts.stamp_tracks(rgb,h,sheet,kinds)!=9:return false
	if sheet.get_pixel(1,1).a8!=88:return false
	return Contacts.stamp_tracks(rgb,PackedFloat32Array(),sheet,kinds)==0

func run():
	if not test_grid():
		push_error("Wrong track neighbourhood")
		quit(1)
		return
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var sheet=v.mat.get_shader_parameter("survey")
	var errors=int(sheet!=v.park.get_shader_parameter("survey"))
	var img:Image=sheet.get_image()
	var rgba=img.get_format()==Image.FORMAT_RGBA8
	var data=img.get_data()
	var stride=4 if rgba else 3
	var height:PackedFloat32Array=v.top
	var land:PackedByteArray=v.land
	var enabled=rgba and not ("root_ring" in OS.get_cmdline_user_args() or "old_ground" in OS.get_cmdline_user_args())
	if enabled:
		for m in [v.mat,v.park]:
			if not is_equal_approx(m.get_shader_parameter("track_relief"),w.meadow_profile.track_relief):errors+=1
	# Off-track tags must resolve to an actual registered post. Require
	# all four sides at each foot, including cells across an atlas seam.
	var farms={}
	var poles={}
	var feet={}
	if rgba:
		farms=v.farm_posts(w.street.plan)
		print("FARM POSTS ",farms.size())
		if farms.is_empty():errors+=1
		for pole:Vector2 in w.street.plan.pole_positions.keys()+farms.keys():
			var key=Vector2i((pole*Vector2(5,4)).round())
			poles[key]=pole
			for x in [-.22,.22]:
				for z in [-.22,.22]:
					feet[Vector3i(v.index(pole.x+x,pole.y+z),key.x,key.y)]=key
	if rgba:
		var marked=0
		for cell in v.waymark_cells:
			if img.get_pixelv(cell-v.offset).a8==20:marked+=1
		print("WAYMARKS ",marked,"/",v.waymark_cells.size())
		if marked!=v.waymark_cells.size() or marked==0:errors+=1
	var pairs=v.mat.get_shader_parameter('post_pairs')
	var posts=0
	var tracks=0
	var tagged=0
	var seams=0
	for cell in height.size():
		var start=stride*cell
		var byte=3*cell
		var a=int(data[start+3]) if rgba else 255
		var tag=a>20 and a<=100
		if land[byte] not in [9,10] or land[byte+1]==0:
			if tag:
				var pos=Vector2i(cell%v.span.x,cell/v.span.x)+v.offset
				var id=a-21
				if id>=70:
					var pair:Vector4=pairs[id-70]
					for pivot in [Vector2(pair.x,pair.y),Vector2(pair.z,pair.w)]:
						var code=pos*Vector2i(5,4)+Vector2i((pivot*Vector2(5,4)).round())
						if not poles.has(code):errors+=1
						feet.erase(Vector3i(cell,code.x,code.y))
					posts+=1
					continue
				var key=pos*Vector2i(5,4)+Vector2i(id%10-2,id/10-1)
				if not poles.has(key) or data[start] not in [0,1,2,11,13,20,21,22,23,24,25,26,27]:
					errors+=1
				elif absf(v.ground(poles[key].x,poles[key].y)-height[cell])>(.15 if farms.has(poles[key]) else .02):
					errors+=1
				feet.erase(Vector3i(cell,key.x,key.y))
				posts+=1
			continue
		tracks+=1
		for i in 3:
			if data[start+i]!=land[byte+i]:errors+=1
		if not enabled:
			if tag:errors+=1
			continue
		var pos=Vector2i(cell%v.span.x,cell/v.span.x)+v.offset
		var expected=0
		for d in [Vector2i.DOWN,Vector2i.UP,Vector2i.RIGHT,Vector2i.LEFT]:
			var next=pos+d
			var delta=v.ground(next.x,next.y)-height[cell]
			expected=expected*3+(1 if delta>.31 else 2 if delta<-.31 else 0)
			if absf(delta)>.31 and (pos-v.offset)/50!=(next-v.offset)/50:seams+=1
		if a!=(20+expected if expected else 255):errors+=1
		if tag:tagged+=1
	if feet.size()>0:print('MISSED ',feet.values().slice(0,10))
	errors+=feet.size()
	print("POLES ",poles.size()," tagged cells ",posts," missing ",feet.size())
	print("TRACKS ",tracks," tagged ",tagged," seams ",seams," errors ",errors)
	quit(int(errors>0 or tracks==0 or (enabled and (tagged==0 or seams==0))))
