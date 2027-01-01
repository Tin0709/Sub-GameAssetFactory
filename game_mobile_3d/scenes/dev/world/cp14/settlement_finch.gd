extends "res://scenes/dev/architecture/creek/station.gd"
## The shop is hemmed in by the alley (north) and Mill Road (south).
## Shorten only the last paving strip. Keep canopy and pump geometry,
## move the fill covers onto the delivery spur beside the forecourt.
const SETBACK=1.55

func box(x,y,z,w,h,d,c,kind:=0,edge:=.0,glow:=.0,vertical:=false,profile:=0)->void:
	if layer=="yard":
		if z==23.19 and kind==ROAD:
			d=24.7-17.33
			z=17.33+d*.5
		elif z==26.76:
			x+=18.
			z=21.6
		elif z==24.3 or z==24.47:
			z-=SETBACK
	super.box(x,y,z,w,h,d,c,kind,edge,glow,vertical,profile)

func at(x,y,z,angle:=0.)->void:
	if (layer=="pylon" and z==24.3) or (layer=="yard" and z==23.857):z-=SETBACK
	super.at(x,y,z,angle)

func plant_beds(f,stage:int)->void:
	if stage!=0:
		super.plant_beds(f,stage)
		return
	for s in [-1,1]:
		for i in 7:
			for j in [-1,1]:
				var x:float=9*s+(i-3)*.548
				f.shrub(Vector3(x,.163,24.3-SETBACK+j*.527),.39+.18*sin(i*.86+3*j),i%3==0)
