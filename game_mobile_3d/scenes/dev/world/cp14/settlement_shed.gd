extends "res://scenes/dev/architecture/creek/tool_shed.gd"
## Reuse the Holloway fence, pump, tank and road sign with their Inspector
## slots. The CP09 pen used to cross the new Red Barn rear wall. Keep each
## assembly rigid and move the gate opening over the new farm lane.
var plotting=false

func yard():
	plotting=true
	super.yard()
	plotting=false

func at(x,y,z,angle:=0.)->void:
	if plotting and layer in ["yard","wear"]:
		if x<0:
			x-=3.5
			z+=1.75
		elif z>30.:
			z-=17.7
		elif z==15. or layer=="wear":
			z-=6.2
	super.at(x,y,z,angle)

func rails(slot,n,gated:=false,stride:=2.55,omit_start:=false,omit_end:=false):
	if plotting and n==9 and frame.origin.x==12.:
		stride=13.8/9.
		omit_start=true
	super.rails(slot,n,gated,stride,omit_start,omit_end)

func build(index:int):
	super.build(index)
	stops[4][2]-=17.7
	stops[6][1]-=3.5
	stops[6][2]+=1.75
	for i in [3,6]:shots[6][i]-=17.7
	for i in [1,4]:shots[8][i]-=3.5
	for i in [3,6]:shots[8][i]+=1.75
