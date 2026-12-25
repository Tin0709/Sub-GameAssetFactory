extends CanvasLayer
## Always active so Tab/B can leave a paused review.
signal shortcut(event:InputEventKey)

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		shortcut.emit(event)
