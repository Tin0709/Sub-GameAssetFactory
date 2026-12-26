extends RefCounted
# Route before descendants (notably buttons, sliders and LineEdit) can consume wheel events.
static func handle(e,scroll,keys=true):
	if e is InputEventMouseButton and e.button_index in [4,5]:
		if e.pressed:
			var step=maxi(1,roundi(48.*(e.factor if e.factor>0 else 1.)))
			scroll.scroll_vertical+=step if e.button_index==5 else -step
		return true
	if not keys or not (e is InputEventKey and e.pressed):return false
	if not e.keycode in [KEY_UP,KEY_DOWN,KEY_ENTER,KEY_KP_ENTER]:return false
	var buttons=scroll.find_children("*","Button",true,false).filter(func(b):return b.is_visible_in_tree() and not b.disabled)
	if buttons.is_empty():return true
	var i=buttons.find(scroll.get_viewport().gui_get_focus_owner())
	if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		if i<0:
			if scroll.get_viewport().gui_get_focus_owner() is LineEdit:return false
			i=maxi(0,buttons.find_custom(func(b):return b.get_meta("chosen",false)))
		if not e.echo:buttons[i].pressed.emit()
	else:
		if i<0:
			i=buttons.find_custom(func(b):return b.get_meta("chosen",false))
			if i<0:i=-1 if e.keycode==KEY_DOWN else buttons.size()
		i=clampi(i+(1 if e.keycode==KEY_DOWN else -1),0,buttons.size()-1)
		var b=buttons[i]
		b.focus_mode=Control.FOCUS_CLICK
		b.grab_focus()
		scroll.ensure_control_visible(b)
	return true

static func reveal(scroll):
	var tree=scroll.get_tree()
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(scroll) or not scroll.is_inside_tree():return
	for b in scroll.find_children("*","Button",true,false):
		if b.get_meta("chosen",false):
			scroll.ensure_control_visible(b)
			break
