extends SceneTree
## Verify the actual indexed stream, since a segment-order regression can
## bridge stalks, open a row or isolate an ear in the low-resolution mesh.
func _initialize():
	run.call_deferred()
func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var plants=current_scene.valley.flora.herbs
	var faults=0
	for crop in [6,7,8,19]:
		var data=plants[crop].surface_get_arrays(0)
		var points=data[Mesh.ARRAY_VERTEX]
		var uv=data[Mesh.ARRAY_TEX_UV]
		var full=data[Mesh.ARRAY_INDEX]
		var far=preload("haymaking.gd").distant_row(full) if crop==19 else preload("cereal.gd").cut(full,crop)
		var before=faults
		for tri in [full,far]:
			for i in range(0,tri.size(),3):
				var v=points[tri[i]]
				var a=points[tri[i+1]]
				var b=points[tri[i+2]]
				if (v-a).cross(v-b).length()<.00002:faults+=1
				if crop==19:
					# On a two-sided surface reversed triangles turn black in sunlight.
					var normals=data[Mesh.ARRAY_NORMAL]
					var outward=normals[tri[i]]+normals[tri[i+1]]+normals[tri[i+2]]
					if (a-v).cross(b-v).dot(outward)>=0.:faults+=1
					if uv[tri[i]].x!=.3125:faults+=1
				if crop==19 and tri==far and i<24:
					if maxf(v.x,maxf(a.x,b.x))-minf(v.x,minf(a.x,b.x))<1.:faults+=1
				if crop<8:
					for k in [tri[i],tri[i+1],tri[i+2]]:
						var lift=maxf(0.,points[k].y)*(.5 if crop==7 else 1.)
						if absf(uv[k].y-lift)>.001 or absf(uv[k].x-1.25)>.001:faults+=1
		print("Cereal ",crop," triangles ",full.size()/3," -> ",far.size()/3," faults ",faults-before)
	quit(int(faults!=0))
