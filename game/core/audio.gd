extends Node
## Plays music, sounds and ambience by id. Files live at assets/audio/bgm/<id>.ogg and
## assets/audio/sfx/<id>.ogg (or .wav); assets/audio/README.md lists them all. A missing file is
## silent, so callers can use an id before its sound exists.
##
## assets/audio/manifest.json, written by tools/audio/build.py, adds loop points and alternate takes.

const VOICES := 16
const VOICES_3D := 12
const MANIFEST := "res://assets/audio/manifest.json"
## Music files are mastered loud; this leaves room for hits on top of them.
const MUSIC_TRIM_DB := -7.0
## Tracks that continue where they left off when the party comes back from a battle.
const RESUMABLE: Array[String] = ["city_", "dungeon_", "world_map", "combat"]
## Sounds that push the music down for a moment: id -> seconds held.
const DUCKS := {
	&"finisher": 1.6, &"finisher_party": 2.4, &"deathblow": 0.9, &"battle_start": 0.8,
	&"cutin": 0.6, &"almighty": 1.4, &"afterimage": 1.0, &"perfect_dodge": 1.0, &"stun": 0.6, &"level_up": 1.2,
}

var current_bgm: StringName
var current_ambience: StringName
## 0 plays a track's calm mix, 1 the full one. Only tracks with a `<id>_calm` file respond.
var intensity := 1.0
var _music: Array[AudioStreamPlayer] = []
var _ambience: Array[AudioStreamPlayer] = []
var _sfx: Array[AudioStreamPlayer] = []
var _sfx_3d: Array[AudioStreamPlayer3D] = []
var _next_voice := 0
var _next_voice_3d := 0
var _fade: Tween
var _ambience_fade: Tween
var _intensity_fade: Tween
var _duck: Tween
var _duck_db := 0.0
var _manifest := {"music": {}, "sfx": {}}
var _last_take := {}
var _positions := {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(MANIFEST):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		if parsed is Dictionary:
			_manifest.merge(parsed, true)
	for bus: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in 2:
		_music.append(_player(&"Music"))
		_ambience.append(_player(&"SFX"))
	for i in VOICES:
		_sfx.append(_player(&"SFX"))
	for i in VOICES_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.unit_size = 8.0
		p.max_distance = 60.0
		p.panning_strength = 0.7
		add_child(p)
		_sfx_3d.append(p)
	Settings.changed.connect(func(_k, _v): _apply_volumes())
	_apply_volumes()


func _player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _apply_volumes() -> void:
	for pair in [["Master", &"master_volume"], ["Music", &"music_volume"], ["SFX", &"sfx_volume"]]:
		var volume := linear_to_db(maxf(0.0001, Settings.value(pair[1])))
		if pair[0] == "Music":
			volume += MUSIC_TRIM_DB + _duck_db
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]), volume)


func find(kind: String, id: StringName) -> AudioStream:
	for ext: String in ["ogg", "wav"]:
		var path := "res://assets/audio/%s/%s.%s" % [kind, id, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null


# --- music ---

## Crossfades to a track. Asking for the current track does nothing.
func play_bgm(id: StringName, fade := 0.6) -> void:
	if id == current_bgm:
		return
	var outgoing := _music[0]
	if current_bgm and outgoing.playing:
		_positions[current_bgm] = outgoing.get_playback_position()
	current_bgm = id
	_music.reverse()
	var incoming := _music[0]
	incoming.stream = _music_stream(id) if id else null
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	if incoming.stream:
		incoming.volume_linear = 0.0
		incoming.play(_resume_position(id))
		_fade.tween_property(incoming, "volume_linear", 1.0, fade)
	_fade.tween_property(outgoing, "volume_linear", 0.0, fade)
	_fade.chain().tween_callback(outgoing.stop)


func stop_bgm(fade := 0.6) -> void:
	play_bgm(&"", fade)


## Moves between a track's calm and full mix without restarting it.
func set_intensity(value: float, fade := 1.2) -> void:
	value = clampf(value, 0.0, 1.0)
	if _intensity_fade:
		_intensity_fade.kill()
	if fade <= 0.0:
		_apply_intensity(value)
		return
	_intensity_fade = create_tween()
	_intensity_fade.tween_method(_apply_intensity, intensity, value, fade)


func _apply_intensity(value: float) -> void:
	intensity = value
	for p in _music:
		if p.stream is AudioStreamSynchronized:
			var s: AudioStreamSynchronized = p.stream
			s.set_sync_stream_volume(0, linear_to_db(maxf(0.0001, value)))
			s.set_sync_stream_volume(1, linear_to_db(maxf(0.0001, 1.0 - value)))


func _music_stream(id: StringName) -> AudioStream:
	var full := _looped(id)
	var calm := _looped(StringName("%s_calm" % id))
	if full == null or calm == null:
		return full
	var s := AudioStreamSynchronized.new()
	s.stream_count = 2
	s.set_sync_stream(0, full)
	s.set_sync_stream(1, calm)
	s.set_sync_stream_volume(0, linear_to_db(maxf(0.0001, intensity)))
	s.set_sync_stream_volume(1, linear_to_db(maxf(0.0001, 1.0 - intensity)))
	return s


func _looped(id: StringName) -> AudioStream:
	var stream := find("bgm", id)
	if stream is AudioStreamOggVorbis:
		var info: Dictionary = _manifest.music.get(String(id), {})
		stream.loop = info.get("loop", true)
		stream.loop_offset = info.get("loop_offset", 0.0)
	return stream


func _resume_position(id: StringName) -> float:
	for prefix in RESUMABLE:
		if String(id).begins_with(prefix):
			return _positions.get(id, 0.0)
	return 0.0


## The name to show for a track, such as in a jukebox.
func bgm_title(id: StringName) -> String:
	return _manifest.music.get(String(id), {}).get("title", String(id).capitalize())


func bgm_ids() -> Array:
	return _manifest.music.keys().filter(func(id: String): return not id.ends_with("_calm"))


## Lowers the music, holds, and brings it back.
func duck_music(seconds: float, by_db := -9.0) -> void:
	if _duck:
		_duck.kill()
	_duck = create_tween()
	_duck.tween_method(_set_duck, _duck_db, by_db, 0.04)
	_duck.tween_interval(seconds)
	_duck.tween_method(_set_duck, by_db, 0.0, 0.5)


func _set_duck(value: float) -> void:
	_duck_db = value
	_apply_volumes()


# --- ambience ---

## Loops a background bed (`amb_*` sounds) under the music. An empty id fades it out.
func play_ambience(id: StringName, fade := 1.0) -> void:
	if id == current_ambience:
		return
	current_ambience = id
	_ambience.reverse()
	var incoming := _ambience[0]
	var outgoing := _ambience[1]
	incoming.stream = find("sfx", id) if id else null
	if incoming.stream is AudioStreamOggVorbis:
		incoming.stream.loop = true
	if _ambience_fade:
		_ambience_fade.kill()
	_ambience_fade = create_tween().set_parallel()
	if incoming.stream:
		incoming.volume_linear = 0.0
		incoming.play()
		_ambience_fade.tween_property(incoming, "volume_linear", 1.0, fade)
	_ambience_fade.tween_property(outgoing, "volume_linear", 0.0, fade)
	_ambience_fade.chain().tween_callback(outgoing.stop)


# --- sounds ---

func play_sfx(id: StringName, volume := 1.0, pitch_variance := 0.0) -> void:
	var stream := _take(id)
	if stream == null:
		return
	var p := _sfx[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	p.stream = stream
	p.volume_linear = volume
	p.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	p.play()
	if DUCKS.has(id):
		duck_music(DUCKS[id])


## The same sound, placed in the world.
func play_sfx_at(id: StringName, position: Vector3, volume := 1.0, pitch_variance := 0.0) -> void:
	var stream := _take(id)
	if stream == null:
		return
	var p := _sfx_3d[_next_voice_3d]
	_next_voice_3d = (_next_voice_3d + 1) % VOICES_3D
	p.stream = stream
	p.global_position = position
	p.volume_linear = volume
	p.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	p.play()
	if DUCKS.has(id):
		duck_music(DUCKS[id])


## A random take of a sound, never the same one twice running.
func _take(id: StringName) -> AudioStream:
	var takes: int = _manifest.sfx.get(String(id), {}).get("files", []).size()
	if takes < 2:
		return find("sfx", id)
	var previous: int = _last_take.get(id, -1)
	var n := randi() % takes
	if n == previous:
		n = (n + 1 + randi() % (takes - 1)) % takes
	_last_take[id] = n
	return find("sfx", id if n == 0 else StringName("%s_%d" % [id, n + 1]))
