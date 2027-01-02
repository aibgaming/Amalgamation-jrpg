extends SceneTree
## Renders characters on transparency for portraits. Run by art.py.
func _init() -> void:
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var vps: Array[SubViewport] = []
	for j: Dictionary in jobs:
		var vp := SubViewport.new()
		vp.size = Vector2i(j.w, j.h)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_8X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		vps.append(vp)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-32, j.sun, 0)
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 12
		vp.add_child(sun)
		var n: CharacterVisual = load(j.scene).instantiate()
		n.rotation_degrees.y = 180
		vp.add_child(n)
		if j.has("weapon"):
			n.set_weapon(j.weapon)
		n.set_expression(j.expr)
		n.play(j.clip, 0.0)
		n.anim.seek(j.get("t", 0.0), true)
		n.anim.pause()
		if j.clip.begins_with("art_"):
			n.set_weapon_visible(true)
		n.get_node("Model").find_child("Skeleton3D").force_update_all_bone_transforms()
		var cam := Camera3D.new()
		cam.fov = j.fov
		vp.add_child(cam)
		var target := Vector3(j.x, j.y, j.get("z", 0.0))
		if j.get("on_head", false):
			await process_frame
			target = n.socket("head").global_position + Vector3(j.x, j.y, 0)
		var yaw := deg_to_rad(j.yaw)
		var el := deg_to_rad(j.get("el", -4.0))
		cam.look_at_from_position(target + Vector3(sin(yaw) * cos(el), sin(el), cos(yaw) * cos(el)) * j.dist, target)
		cam.rotate_object_local(Vector3.BACK, deg_to_rad(j.roll))
		cam.current = true
	RenderingServer.render_loop_enabled = false
	for i in 12:
		await process_frame
	RenderingServer.render_loop_enabled = true   # only the saved frames are drawn
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	for i in jobs.size():
		vps[i].get_texture().get_image().save_png(jobs[i].out)
	quit()
