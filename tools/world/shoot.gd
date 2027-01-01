extends SceneTree
## Renders a world scene to PNGs. Usage:
## godot --path . -s tools/world/shoot.gd -- <scene> <out prefix> [flags,comma] [x,z,yaw,pitch,dist ...]
func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var bridge: GDScript = load("res://game/world/world_bridge.gd")
	if a.size() > 2:
		for f in a[2].split(",", false):
			bridge.call("set_flag", f)
	change_scene_to_file(a[0])
	for i in 8:
		await process_frame
	var views := a.slice(3)
	if views.is_empty():
		views = PackedStringArray(["-"])
	var n := 0
	for v in views:
		var player := get_first_node_in_group("player")
		if v != "-" and player:
			var p := v.split_floats(",")
			player.global_position = Vector3(p[0], 0.1, p[1])
			player.distance = p[4]
			player.face(p[2])
			player.pitch = p[3]
			player._snap_camera()
		for i in 14:
			await process_frame
		if v != "-" and player:
			player._snap_camera()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%d.png" % [a[1], n])
		n += 1
	quit()
