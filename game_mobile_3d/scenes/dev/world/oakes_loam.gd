extends RefCounted
## Four beds share one cutout of hand-hoed soil. One pixel = 1/16 m.
const EARTH=["805435","926242","855c3d","9b6947","74492e"]
const WIDTH=128
const LENGTH=96
const START=[-2.57,-2.87,-2.42,-2.69]
const END=[2.75,2.46,2.86,2.38]

static func build(parent):
	var sheet=Image.create(WIDTH,LENGTH,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=19960817
	for row in 4:
		var cx=roundi((4.375-3.21+row*1.88)*16.)
		var top=roundi((START[row]+3.)*16.)
		var bottom=roundi((END[row]+3.)*16.)
		# Broken shoulders beside the furrow, rounded ends and darker
		# soil under the leaves. Cluster sizes stay above individual grain.
		for v in range(top,bottom,2):
			var edge=mini(v-top,bottom-v)
			var half=11-maxi(0,6-edge)
			var left=cx-half+rng.randi_range(-2,2)
			var right=cx+half+rng.randi_range(-2,2)
			var x=left
			while x<right:
				var span=mini(right-x,rng.randi_range(2,6))
				var hue=rng.randi_range(0,2)
				if absi(x+span/2-cx)<4:hue=4 if rng.randf()<.6 else 0
				elif rng.randf()<.22:hue=3
				sheet.fill_rect(Rect2i(x,v,span,2),Color(EARTH[hue]))
				x+=span
			if rng.randf()<.45:
				var chip=left-3 if rng.randf()<.5 else right+1
				sheet.fill_rect(Rect2i(chip,v,2,1),Color("996d47"))
		for j in 5:
			var z=roundi((1.24+j*1.03)*16.)
			var n=row*5+j
			if n in [9,14,18,19]:continue
			var core=cx+(4 if n%2 else -3)
			var radius=3+(n*3%5)/2
			for dz in range(-radius,radius+1):
				for dx in range(-radius,radius+1):
					var r=sqrt(float(dx*dx+dz*dz))/radius
					if r>1.:continue
					var q=Vector2i(core+dx,z+1+dz)
					var tint=sheet.get_pixelv(q)
					if tint.a>.5:sheet.set_pixelv(q,tint.darkened(.52-.28*r))
	var material=StandardMaterial3D.new()
	material.albedo_texture=ImageTexture.create_from_image(sheet)
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold=.5
	material.roughness=1.
	var quad=PlaneMesh.new()
	quad.size=Vector2(8.,6.)
	quad.material=material
	var patch=MeshInstance3D.new()
	patch.mesh=quad
	patch.name="Mulch"
	patch.position=Vector3(-.375,.017,0.)
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)
