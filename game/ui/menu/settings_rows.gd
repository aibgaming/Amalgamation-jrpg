class_name SettingsRows
extends RefCounted
## The options list, shared by the title screen and the pause menu.

const KEYS: Array[StringName] = [&"animations", &"screen_shake", &"haptics", &"master_volume", &"music_volume",
	&"sfx_volume", &"camera_sensitivity", &"invert_y", &"fullscreen"]
const INFO := {
	&"animations": ["Battle animations", "Full, fast, or skip straight to the result."],
	&"screen_shake": ["Screen shake", "How hard impacts move the camera."],
	&"haptics": ["Controller rumble", "How hard impacts shake the controller."],
	&"master_volume": ["Volume", "Everything."],
	&"music_volume": ["Music", "Music only."],
	&"sfx_volume": ["Sounds", "Effects only."],
	&"camera_sensitivity": ["Camera speed", "How fast the camera turns in the field."],
	&"invert_y": ["Invert camera", "Flips looking up and down."],
	&"fullscreen": ["Full screen", "Fill the whole screen."],
}


static func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key in KEYS:
		var v: Variant = Settings.value(key)
		var row := {"label": INFO[key][0]}
		if v is bool:
			row.right = "On" if v else "Off"
		elif v is float:
			row.value = v / _most(key)
		else:
			row.right = "<  %s  >" % String(v).capitalize()
		out.append(row)
	return out


static func hint(i: int) -> String:
	return INFO[KEYS[i]][1]


static func adjust(i: int, step: int) -> void:
	var key := KEYS[i]
	var v: Variant = Settings.value(key)
	if v is bool:
		Settings.set_value(key, not v)
	elif v is float:
		var low := 0.2 if key == &"camera_sensitivity" else 0.0
		Settings.set_value(key, clampf(snappedf(v + step * 0.1, 0.1), low, _most(key)))
		if key == &"haptics" or key == &"screen_shake":
			Feedback.impact(&"heavy_hit")
	else:
		var modes := Settings.ANIMATION_MODES
		Settings.set_value(key, modes[wrapi(modes.find(StringName(v)) + step, 0, modes.size())])
	Audio.play_sfx(&"ui_move")


static func _most(key: StringName) -> float:
	return 2.0 if key == &"camera_sensitivity" else 1.0
