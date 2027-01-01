extends RefCounted
## World street kit only. Sparse 16 m cells at the town chart's 4 samples/m.
## Top 96 rows: world page lookup (0 empty, 1..127 ground, +128 station).
## Below: individual R8 contact tiles. Each gets a one-texel neighbour halo.
const ORIGIN=Vector2i(64,48)
const DIM=Vector2i(128,96)
const STEP=66
const COLUMNS=4
var pages={}
var skipped=false

func stamp(frame:Transform3D,x,z,width,depth,fade:float,strength:float):
	var pos=frame*Vector3(x,0,z)
	var center=Vector2(pos.x,pos.z)
	var half=Vector2(width,depth)*.5
	# Reserve the darkest part of the channel for small load-bearing
	# contacts, so the tyres can bite without darkening the chassis.
	var hard=maxf(width,depth)<.55 and strength>=.99
	if hard:half+=Vector2(.063,.016)
	var opacity=strength*(.97 if hard else .67)
	var radius=half.length()+fade+.25
	if maxf(absf(center.x),absf(center.y))+radius<112.:return
	var high=pos.y>1.
	if absf(pos.y-(1.5 if high else 0.))>.12:return
	var rot=Transform2D(frame.basis.get_euler().y,Vector2.ZERO)
	var first=Vector2i(((center-Vector2.ONE*radius)/16.).floor())
	var last=Vector2i(((center+Vector2.ONE*radius)/16.).floor())
	for j in range(first.y,last.y+1):
		for i in range(first.x,last.x+1):
			var cell=Vector2i(i,j)+ORIGIN
			if not Rect2i(Vector2i.ZERO,DIM).has_point(cell):continue
			var at=(center-Vector2(i,j)*16.)*4.+Vector2.ONE
			var image:Image
			for v in range(maxi(0,floori(at.y-radius*4.)),mini(STEP,ceili(at.y+radius*4.))):
				for u in range(maxi(0,floori(at.x-radius*4.)),mini(STEP,ceili(at.x+radius*4.))):
					var point=(rot*(Vector2(u+.5,v+.5)-at)*.25).abs()
					var distance=(point-half).max(Vector2.ZERO).length()
					if distance>=fade:continue
					if not image:
						if not pages.has(cell):
							if pages.size()>=127:
								skipped=true
								return
							pages[cell]=[Image.create_empty(STEP,STEP,false,Image.FORMAT_R8),high]
						if pages[cell][1]!=high:
							skipped=true
							break
						image=pages[cell][0]
					var amount=opacity*(1.-smoothstep(0.,fade,distance))
					if amount>image.get_pixel(u,v).r:image.set_pixel(u,v,Color(amount,0,0))

func bake()->Image:
	if skipped:push_warning("Outlying contacts exceeded page or elevation capacity")
	var result=Image.create_empty(COLUMNS*STEP,DIM.y+STEP*ceili(pages.size()/float(COLUMNS)),false,Image.FORMAT_R8)
	var index=0
	for cell in pages:
		var data=pages[cell]
		var code=index+1+(128 if data[1] else 0)
		result.set_pixelv(cell,Color(code/255.,0,0))
		var corner=Vector2i(index%COLUMNS*STEP,DIM.y+floori(index/float(COLUMNS))*STEP)
		result.blit_rect(data[0],Rect2i(0,0,STEP,STEP),corner)
		index+=1
	print("Rural contacts ",index," pages ",result.get_data_size()," bytes")
	return result
