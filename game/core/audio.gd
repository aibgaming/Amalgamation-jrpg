extends Node
## Plays music and sounds by id. Files live at assets/audio/bgm/<id>.ogg and
## assets/audio/sfx/<id>.ogg (or .wav). A missing file is silent, so callers can
## use an id before its sound exists.

const VOICES := 16

var current_bgm: StringName
var _music: Array[AudioStreamPlayer] = []
var _sfx: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _fade: Tween


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	for i in 2:
		_music.append(_player(&"Music"))
	for i in VOICES:
		_sfx.append(_player(&"SFX"))
	Settings.changed.connect(func(_k, _v): _apply_volumes())
	_apply_volumes()


func _player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _apply_volumes() -> void:
	for pair in [["Master", &"master_volume"], ["Music", &"music_volume"], ["SFX", &"sfx_volume"]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]), linear_to_db(maxf(0.0001, Settings.value(pair[1]))))


func find(kind: String, id: StringName) -> AudioStream:
	for ext: String in ["ogg", "wav"]:
		var path := "res://assets/audio/%s/%s.%s" % [kind, id, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Crossfades to a track. Asking for the current track does nothing.
func play_bgm(id: StringName, fade := 0.6) -> void:
	if id == current_bgm:
		return
	current_bgm = id
	_music.reverse()
	var incoming := _music[0]
	var outgoing := _music[1]
	incoming.stream = find("bgm", id) if id else null
	if incoming.stream is AudioStreamOggVorbis:
		incoming.stream.loop = true
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	if incoming.stream:
		incoming.volume_linear = 0.0
		incoming.play()
		_fade.tween_property(incoming, "volume_linear", 1.0, fade)
	_fade.tween_property(outgoing, "volume_linear", 0.0, fade)
	_fade.chain().tween_callback(outgoing.stop)


func stop_bgm(fade := 0.6) -> void:
	play_bgm(&"", fade)


func play_sfx(id: StringName, volume := 1.0, pitch_variance := 0.0) -> void:
	var stream := find("sfx", id)
	if stream == null:
		return
	var p := _sfx[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	p.stream = stream
	p.volume_linear = volume
	p.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	p.play()
