extends Node
## Renders a world scene to PNGs. Usage:
## godot --path . res://tools/world/shoot.tscn -- <location id or scene path> <out prefix> [flags,comma] [view ...]
## A view is x,z,yaw,pitch,distance or talk:<scene id> or travel or - (as it opens)
## or person:<n>, the nth person in the scene seen from in front (crowd included).
func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 2:
		for f in a[2].split(",", false):
			WorldBridge.set_flag(f)
	if a[0].begins_with("res://"):
		SceneRouter.show_scene(a[0])
	else:
		SceneRouter.go_to_location(StringName(a[0]))
	# Only the last frames before each shot are drawn, which is most of the time saved.
	# Run with --fixed-fps 60 so the undrawn frames still advance the game normally.
	RenderingServer.render_loop_enabled = false
	for i in 8:
		await get_tree().process_frame
	var views := a.slice(3)
	if views.is_empty():
		views = PackedStringArray(["-"])
	var n := 0
	for v in views:
		var player := get_tree().get_first_node_in_group("player")
		if v.begins_with("talk:"):
			DialogueBox.play(SceneRouter.current, v.trim_prefix("talk:"))
		elif v == "travel":
			SceneRouter.current.call("_open_travel")
		elif v.begins_with("person:"):
			var people := SceneRouter.current.find_children("*", "WorldFigure", true, false)
			people = people.filter(func(f: Node) -> bool: return not player.is_ancestor_of(f))
			var who: Node3D = people[int(v.trim_prefix("person:")) % people.size()]
			var cam := Camera3D.new()
			cam.fov = 40.0
			who.add_child(cam)
			cam.position = Vector3(0.9, 1.5, -3.6)
			cam.look_at(who.to_global(Vector3(0, 0.95, 0)))
			cam.make_current()
		elif v != "-" and player:
			var p := v.split_floats(",")
			player.global_position = Vector3(p[0], 0.1, p[1])
			if player is WorldExplorer:
				player.distance = p[4]
				player.face(p[2])
				player.pitch = p[3]
				player._snap_camera()
		for i in 300 if n == 0 else 40:
			await get_tree().process_frame
		if "," in v and player is WorldExplorer:
			player._snap_camera()
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png("%s_%d.png" % [a[1], n])
		RenderingServer.render_loop_enabled = false
		n += 1
	get_tree().quit()
