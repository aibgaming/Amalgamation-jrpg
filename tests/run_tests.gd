extends Node
## Runs every tests/<area>/test_*.gd. Filter with: -- --only=<text in the path>

const TIMEOUT_SECONDS := 60.0


func _ready() -> void:
	Settings.path = "user://test_settings.cfg"
	Settings.values = Settings.DEFAULTS.duplicate()
	SaveManager.directory = "user://test_saves"
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var total := 0
	var failed := 0
	for area in DirAccess.get_directories_at("res://tests"):
		for file in DirAccess.get_files_at("res://tests/" + area):
			var path := "res://tests/%s/%s" % [area, file]
			if not file.begins_with("test_") or not file.ends_with(".gd") or (only and only not in path):
				continue
			var script: GDScript = load(path)
			if script == null or not script.can_instantiate():
				print("FAIL %s does not compile" % path)
				failed += 1
				continue
			for method in script.get_script_method_list():
				if not method.name.begins_with("test_"):
					continue
				total += 1
				GameState.new_game()
				var t: TestCase = script.new()
				add_child(t)
				var done := [false]
				_run(t, method.name, done)
				var deadline := Time.get_ticks_msec() + int(TIMEOUT_SECONDS * 1000)
				while not done[0] and Time.get_ticks_msec() < deadline:
					await get_tree().process_frame
				if not done[0]:
					t.failures.append("timed out, or stopped on a script error")
				if not t.failures.is_empty():
					failed += 1
					for f in t.failures:
						print("FAIL %s %s: %s" % [path, method.name, f])
				t.queue_free()
				await get_tree().process_frame
	print("%d tests, %d failed" % [total, failed])
	get_tree().quit(1 if failed or total == 0 else 0)


func _run(t: TestCase, method: String, done: Array) -> void:
	await t.call(method)
	done[0] = true
