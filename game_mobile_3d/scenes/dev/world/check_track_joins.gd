extends SceneTree
## Probe the same signed survey bytes and GPU routine used by The Creek.
## R/G compare the distances on either side of a join. B checks the
## change from one actual ground texel to its neighbour across that join.
const CODE="""
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D probe_grid : filter_nearest, repeat_disable;
uniform sampler2D locations : filter_nearest, repeat_disable;
uniform vec4 probe_extent;
#include "res://materials/trail_paint.gdshaderinc"

vec3 distances(vec2 pos){
    vec3 rec=round(textureLod(probe_grid,(pos-probe_extent.xy)/probe_extent.zw,0.).rgb*255.);
    float a=(rec.g-1.)*(TAU/254.)-PI;
    float raw=(rec.b-128.)/32.+dot(fract(pos)-.5,vec2(cos(a),sin(a)));
    vec2 fixed_axis=track_distances(probe_grid,probe_extent,pos,raw,vec2(0.,.12));
    return vec3(abs(raw),fixed_axis);
}

void fragment(){
    vec4 edge=textureLod(locations,UV,0.);
    vec2 h=edge.zw;
    vec3 gap=abs(distances(edge.xy-h*.001)-distances(edge.xy+h*.001));
    vec3 step_gap=abs(distances(edge.xy-h*.03125)-distances(edge.xy+h*.03125));
    COLOR=vec4(gap.x,max(gap.y,gap.z),max(step_gap.y,step_gap.z),1.);
}"""
const WIDTH=512
var errors:=0
func check(value:bool, msg:String):
	if not value:
		errors+=1
		push_error(msg)

func _initialize():
	run.call_deferred()

func run():
	if not RenderingServer.get_rendering_device():
		push_error("Requires Mobile renderer with a graphics device")
		quit(1)
		return
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var v=w.valley
	var profile=w.meadow_profile
	var defaults=preload("res://scripts/meadow_cover_profile.gd").new()
	check(defaults.track_blend==0. and defaults.trail_print==0.,"Unconfigured map")
	for mat in [v.mat,v.park]:
		for key in ["track_blend","trail_print"]:
			var level=mat.get_shader_parameter(key)
			check(level!=null and level>0. and is_equal_approx(level,profile.get(key)),key+" preset")
	var data:PackedByteArray=v.land
	var heights:PackedFloat32Array=v.top
	var width:int=v.span.x
	var points=PackedVector4Array()
	for k in [9,10]:
		var i:=data.find(k)
		while i>=0:
			if i%3==0 and data[i+1]>0:
				var slot:=int(i/3)
				var home:=Vector2(slot%width,floori(slot/width))+Vector2(v.offset)+Vector2(.5,.5)
				for stride in [1,width]:
					if stride==1 and slot%width==width-1:continue
					var other:int=slot+stride
					if other>=heights.size() or heights[other]!=heights[slot]:continue
					if data[3*other] not in [9,10] or data[3*other+1]==0:continue
					var dir:=Vector2.RIGHT if stride==1 else Vector2.DOWN
					var middle:=home+dir*.5
					points.append(Vector4(middle.x,middle.y,dir.x,dir.y))
			i=data.find(k,i+1)
	var count:=points.size()
	if count==0:
		push_error("No wheel contacts")
		quit(1)
		return
	var rows:=ceili(float(count)/WIDTH)
	points.resize(WIDTH*rows)
	var samples:=Image.create_from_data(WIDTH,rows,false,Image.FORMAT_RGBAF,points.to_byte_array())
	var view:=SubViewport.new()
	view.size=Vector2i(WIDTH,rows)
	view.disable_3d=true
	root.add_child(view)
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=CODE
	mat.set_shader_parameter("locations",ImageTexture.create_from_image(samples))
	mat.set_shader_parameter("probe_grid",v.mat.get_shader_parameter("survey"))
	mat.set_shader_parameter("probe_extent",v.mat.get_shader_parameter("domain"))
	var rect:=ColorRect.new()
	rect.size=Vector2(view.size)
	rect.material=mat
	view.add_child(rect)
	await process_frame
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var output:=view.get_texture().get_image()
	var before:=0
	var after:=0
	var top:=Vector3.ZERO
	for i in count:
		var color:=output.get_pixel(i%WIDTH,i/WIDTH)
		top=top.max(Vector3(color.r,color.g,color.b))
		if color.r>.1:before+=1
		if color.g>.1:after+=1
	print("JOINS ",count," gaps >10cm ",before," -> ",after," peak raw/join/one texel ",top)
	check(before>0 and top.z>.04,"No signal in readback")
	check(after==0 and top.y<.02,"Broken join")
	quit(int(errors>0))
