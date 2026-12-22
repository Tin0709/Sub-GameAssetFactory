extends SceneTree
## Run with --headless --script res://tests/test_evergreen_trails.gd.
## Exercise every EVT1 mask without a private world or source atlas.
const Reader = preload("res://scenes/dev/evergreen/evergreen_tile.gd")


func _initialize() -> void:
	var reader := Reader.new()
	var uv := PackedVector2Array()
	var colors := PackedByteArray()
	var records := PackedByteArray()
	records.resize(6 + 4 * 256)
	for mask in 256:
		records.encode_u32(6 + mask * 4, (mask << 8) | mask)
		for j in 4:
			uv.append(Vector2((2428 + 16 * (j & 1)) / 4096., (1688 + 16 * (j >> 1)) / 2048.))
			colors.append_array(PackedByteArray([145, 189, 89, 1]))
	var originals := uv.duplicate()
	var batch := []
	batch.resize(Mesh.ARRAY_MAX)
	batch[Mesh.ARRAY_TEX_UV] = uv
	batch[Mesh.ARRAY_CUSTOM0] = colors
	# An invalid last record must not leave the sector partially marked.
	for bad in [254, 256]:
		var broken := records.duplicate()
		broken.encode_u32(broken.size() - 4, bad << 8)
		reader._mark_trails(batch, broken)
		if uv != originals or colors[3] != 1:
			push_error("Invalid EVT1 indices modified a sector")
			quit(1)
			return
	reader._mark_trails(batch, records)
	for i in uv.size():
		var face := colors[i * 4 + 3]
		var mask := (face & 248) | floori(-uv[i].x)
		var restored := Vector2(fposmod(-uv[i].x, 1.), uv[i].y)
		if (face & 7) != 7 or mask != i >> 2 or restored != originals[i] or colors[i*4+1] != 189:
			push_error("EVT1 round trip failed at vertex %d" % i)
			quit(1)
			return
	print("EVERGREEN_TRAILS PASS masks=256 vertices=1024")
	quit()
