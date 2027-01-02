extends Node
## Player options, saved to user://settings.cfg. Change them with set_value().

signal changed(key: StringName, value: Variant)

## animations: full, fast (double speed), skip (jump to the result).
const ANIMATION_MODES: Array[StringName] = [&"full", &"fast", &"skip"]
const DEFAULTS := {
	&"animations": &"full", &"screen_shake": 1.0, &"haptics": 1.0,
	&"master_volume": 0.8, &"music_volume": 0.8, &"sfx_volume": 0.9,
	&"camera_sensitivity": 1.0, &"invert_y": false, &"fullscreen": false,
}

var path := "user://settings.cfg"
var values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		for key: StringName in DEFAULTS:
			var v: Variant = cfg.get_value("settings", key, DEFAULTS[key])
			if typeof(v) == typeof(DEFAULTS[key]):
				values[key] = v
	_apply_window()


func value(key: StringName) -> Variant:
	return values[key]


func set_value(key: StringName, v: Variant) -> void:
	assert(DEFAULTS.has(key), "Unknown setting %s" % key)
	if values[key] == v:
		return
	values[key] = v
	if key == &"fullscreen":
		_apply_window()
	var cfg := ConfigFile.new()
	for k: StringName in values:
		cfg.set_value("settings", k, values[k])
	cfg.save(path)
	changed.emit(key, v)


func skip_animations() -> bool:
	return values[&"animations"] == &"skip"


## Multiply cinematic playback speed by this. Field combat ignores it.
func animation_speed() -> float:
	return 2.0 if values[&"animations"] == &"fast" else 1.0


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if values[&"fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and (values[&"fullscreen"] or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
		DisplayServer.window_set_mode(want)
