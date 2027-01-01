extends SceneTree
## Run using -- study street_pages
## Verify packed colour tags and transforms and exercise the hysteresis in both directions.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var plan=current_scene.street.plan
	var pages=plan.street_pages
	var seen={}
	var boxes=0
	assert(pages.groups.size()>0)
	for group in pages.groups:
		var proxy=group[2]
		var source=PackedFloat32Array()
		for node in group[3]:
			assert(not seen.has(node) and node not in plan.roofs)
			seen[node]=true
			assert(node.multimesh.mesh==proxy.multimesh.mesh)
			source.append_array(node.multimesh.buffer)
		assert(proxy.multimesh.instance_count>0 and proxy.multimesh.instance_count<=pages.BUDGET)
		assert(proxy.multimesh.buffer==source)
		boxes+=proxy.multimesh.instance_count
		assert(group[1]>0.)
		for sample in [[0.,false],[180.,true],[137.,true],[100.,false],[137.,false]]:
			var i=sample[0]
			pages.update(group[0]+Vector2.RIGHT*(group[1]+i))
			assert(proxy.visible==sample[1])
			for node in group[3]:assert(node.visible!=proxy.visible)
	print("PAGES PASS ",pages.groups.size()," groups ",seen.size()," nodes ",boxes," boxes ",boxes*64," buffer bytes")
	quit()
