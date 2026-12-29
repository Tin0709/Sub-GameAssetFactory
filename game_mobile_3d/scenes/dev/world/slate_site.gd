extends "homestead.gd"
func build_lot(id:String,defer_fit:=false):
	disconnected=defer_fit
	super.build_lot(id,defer_fit)
	if disconnected:emitters.clear()
# The last utility bill dates to 1989. Test the installed lamps in
# ArchitectureLab, but keep the abandoned world building disconnected.
var disconnected:=false
func condition(value:bool)->void:
	super.condition(value)
	if disconnected:mat.set_shader_parameter("power",false)

func light_windows()->void:
	super.light_windows()
	if disconnected:glass_mat.set_shader_parameter("room_glow",0.)
