extends TestCase

const MUSIC: Array[StringName] = [
	&"title", &"menu", &"world_map", &"combat", &"battle", &"battle_advantage", &"boss", &"boss_ovi", &"boss_partition",
	&"victory", &"game_over", &"city_kilowatt", &"city_windrow", &"city_ochre", &"city_undertow", &"dungeon_kilowatt",
	&"dungeon_windrow", &"dungeon_ochre", &"dungeon_undertow", &"dungeon_seam", &"story_tender", &"story_tension", &"story_epilogue",
]
const FIELD_SOUNDS: Array[StringName] = [
	&"swing_light", &"swing_heavy", &"hit", &"heavy_hit", &"block", &"parry", &"perfect_dodge", &"guard_break", &"stun",
	&"grapple", &"peril", &"slam", &"deathblow", &"kill", &"battle_start", &"dodge", &"jump",
]


func test_every_track_exists_and_loops_from_its_loop_point() -> void:
	check_eq(Audio.bgm_ids().size(), MUSIC.size(), "track count")
	for id in MUSIC:
		var stream := Audio._looped(id) as AudioStreamOggVorbis
		check(stream != null, "%s is missing" % id)
		if stream:
			check(stream.loop, "%s loops" % id)
			check(stream.loop_offset > 0.0 and stream.loop_offset < stream.get_length() * 0.5, "%s loop point" % id)
			check(absf(stream.get_length() - float(Audio._manifest.music[String(id)].length)) < 0.05, "%s length" % id)


## Plays each track across its loop, and straight through the loop point the first time round.
## The loop point is a downbeat, so the two must be compared: a drum hit there is not a click.
func test_loops_have_no_click() -> void:
	for id in MUSIC:
		var stream := Audio._looped(id) as AudioStreamOggVorbis
		var straight := _biggest_step(stream, stream.loop_offset - 0.25)
		var looped := _biggest_step(stream, stream.get_length() - 0.25)
		check(straight.x > 0.0 and looped.x > 0.0, "%s is silent at its loop" % id)
		check(looped.x <= straight.x * 1.25 + 0.01, "%s clicks at its loop: %.3f against %.3f" % [id, looped.x, straight.x])
		check(absf(looped.y - straight.y) < 0.02, "%s carries on as written: %.3f against %.3f" % [id, looped.y, straight.y])


## x: biggest jump between samples within 7 ms of 0.25 s in. y: loudness of the 0.2 s after that.
func _biggest_step(stream: AudioStream, from: float) -> Vector2:
	var playback := stream.instantiate_playback()
	playback.start(from)
	var rate := int(AudioServer.get_mix_rate())
	var frames := playback.mix_audio(1.0, rate / 2)
	var step := 0.0
	var power := 0.0
	for i in range(rate / 4 - 300, rate / 4 + 300):
		step = maxf(step, (frames[i] - frames[i - 1]).length())
	for i in range(rate / 4, rate / 4 + rate / 5):
		power += frames[i].length_squared()
	return Vector2(step, sqrt(power / (rate / 5)))


func test_every_sound_has_all_its_takes() -> void:
	for id: String in Audio._manifest.sfx:
		for file: String in Audio._manifest.sfx[id].files:
			check(ResourceLoader.exists("res://assets/audio/" + file), file)
	for id in FIELD_SOUNDS:
		check(Audio.find("sfx", id) != null, "%s is missing" % id)


func test_takes_never_repeat() -> void:
	var previous: AudioStream
	for i in 30:
		var take := Audio._take(&"hit")
		check(take != null and take != previous, "a new take each time")
		previous = take


func test_music_resumes_after_a_battle() -> void:
	Audio.play_bgm(&"city_kilowatt", 0.0)
	Audio._music[0].seek(30.0)
	await get_tree().create_timer(0.1).timeout
	Audio.play_bgm(&"battle", 0.0)
	await get_tree().create_timer(0.1).timeout
	check(Audio._music[0].get_playback_position() < 5.0, "battle starts at its intro")
	Audio.play_bgm(&"city_kilowatt", 0.0)
	await get_tree().create_timer(0.1).timeout
	check(Audio._music[0].get_playback_position() >= 29.9, "the city picks up where it was")
	Audio.stop_bgm(0.0)
	await get_tree().create_timer(0.1).timeout
	check(not Audio._music[0].playing and not Audio._music[1].playing, "stopped")


func test_combat_has_a_calm_mix() -> void:
	Audio.play_bgm(&"combat", 0.0)
	var stream := Audio._music[0].stream as AudioStreamSynchronized
	check(stream != null, "two layers in step")
	check_eq(stream.get_sync_stream(0).get_length(), stream.get_sync_stream(1).get_length(), "same length")
	Audio.set_intensity(0.0, 0.0)
	check(stream.get_sync_stream_volume(0) < -60.0 and stream.get_sync_stream_volume(1) > -0.1, "calm")
	Audio.set_intensity(1.0, 0.0)
	check(stream.get_sync_stream_volume(0) > -0.1 and stream.get_sync_stream_volume(1) < -60.0, "full")
	Audio.stop_bgm(0.0)


func test_big_hits_duck_the_music_and_let_go() -> void:
	var bus := AudioServer.get_bus_index("Music")
	var before := AudioServer.get_bus_volume_db(bus)
	Audio.duck_music(0.05)
	await get_tree().create_timer(0.1).timeout
	check(AudioServer.get_bus_volume_db(bus) < before - 5.0, "ducked")
	await get_tree().create_timer(0.8).timeout
	check(absf(AudioServer.get_bus_volume_db(bus) - before) < 0.1, "restored")


func test_missing_ids_are_silent() -> void:
	Audio.play_sfx(&"no_such_sound")
	Audio.play_sfx_at(&"no_such_sound", Vector3.ZERO)
	Audio.play_bgm(&"no_such_track", 0.0)
	check(not Audio._music[0].playing, "silent")
	Audio.stop_bgm(0.0)
