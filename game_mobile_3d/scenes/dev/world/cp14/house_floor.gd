extends RefCounted
## The world places houses on a 60 mm plinth above the terrain. Use the
## actual floors, porch boards and aprons once, before Kit.finish() consumes
## their transforms. No GPU readback, per-plank bodies or changes to Jade.
static func attach(k):
	if not k.has_meta("cp14_id") or not k.batches.has("walls"):return
	if "--prior-house-base" in OS.get_cmdline_user_args():return
	var pads=[]
	for layer in ["walls","outside"]:
		for raw in k.batches.get(layer,{}).values():
			for i in range(0,raw.size(),3):
				var tr:Transform3D=raw[i]
				if tr.origin.y>=0. or tr.origin.y<-.12:continue
				var bounds=tr*AABB(-Vector3.ONE*.5,Vector3.ONE)
				var span=bounds.size
				if span.y<.064 or span.y>.24 or bounds.end.y<-.012 or bounds.end.y>.033:continue
				if minf(span.x,span.z)<.19 or maxf(span.x,span.z)<1.47:continue
				if roundi(raw[i+2].g) not in [k.WOOD,k.STONE,k.BRICK]:continue
				# A run of square-cut pavers or boards has one walking surface.
				# Bridge only their expansion joints. No fill across corners.
				var n=pads.size()-1
				while n>=0:
					var a:AABB=pads[n]
					if absf(a.end.y-bounds.end.y)<.001 and absf(a.position.x-bounds.position.x)<.001 and absf(a.size.x-bounds.size.x)<.001:
						if a.end.z+.031>=bounds.position.z and bounds.end.z+.031>=a.position.z:
							bounds=bounds.merge(a)
							pads.remove_at(n)
					n-=1
				pads.append(bounds)
	var old=k.frame
	k.frame=Transform3D.IDENTITY
	for a in pads:
		var c=a.get_center()
		k.hit(c.x,c.y,c.z,a.size.x,a.size.y,a.size.z)
	k.frame=old
	if "--trace-floors" in OS.get_cmdline_user_args():print("SUPPORT ",k.get_meta("cp14_id")," ",pads.size()," ",pads)
