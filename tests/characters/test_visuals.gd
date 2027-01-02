extends TestCase
## Every finished character has the clips, weapons and art the README promises.

const WEAPONS := ["sword", "lance", "axe", "gauntlet", "magic"]
const WEAPON_CLIPS := ["idle", "light_1", "light_2", "light_3", "light_4", "heavy_1", "heavy_2", "heavy_3", "launcher",
	"air_light_1", "air_light_2", "air_light_3", "air_slam", "dodge_counter", "guard", "parry",
	"battle_idle", "ready_attack", "attack", "skill", "finisher",
	"guard_start", "guard_end", "guard_walk_f", "guard_walk_b", "guard_walk_l", "guard_walk_r", "guard_hit", "guard_hit_heavy",
	"walk_b", "strafe_l", "strafe_r"]
const HERO_CLIPS := ["relax", "walk", "run", "sprint", "jump", "fall", "land", "dodge_f", "dodge_b", "dodge_l", "dodge_r",
	"perfect_dodge", "grapple_throw", "grapple_pull", "grapple_reel", "deathblow", "guard_hit", "guard_break",
	"hit_light", "hit_heavy", "knockdown", "getup", "ready_skill", "ready_shoot", "ready_defend", "ready_item",
	"cast", "cast_big", "shoot", "item", "guard_battle", "evade", "hit", "down", "revive", "low_hp", "summon",
	"victory", "victory_loop", "walk_slow",
	"rise", "apex", "fall_fast", "land_heavy", "land_run", "run_start", "run_stop"]
const MOVING := ["walk", "walk_b", "strafe_l", "strafe_r", "run", "sprint", "guard_walk_f", "guard_walk_b", "guard_walk_l", "guard_walk_r"]
const ENEMY_CLIPS := ["idle", "walk", "run", "alert", "telegraph", "attack_1", "attack_2", "attack_heavy", "guard", "parried",
	"hit", "stagger", "stunned", "launched", "airborne", "air_hit", "slammed", "getup", "grappled", "deathblown", "death",
	"battle_idle", "ready_attack", "attack", "cast", "walk_b", "strafe_l", "strafe_r", "guard_hit", "fall", "land"]
const TOWN_CLIPS := ["relax", "idle", "walk", "walk_slow", "run", "talk", "listen", "wave", "look", "phone", "sit", "work", "cheer"]
const NO_FIGHT := ["elin", "townsfolk"]
const BOSSES := ["night_shift", "tenant", "mother_crucible", "last_ferry", "partition", "ovi"]


func test_heroes_have_every_clip() -> void:
	for id in _ids("characters"):
		if id in NO_FIGHT:
			continue
		var v := _spawn("characters", id)
		for w: String in WEAPONS:
			v.set_weapon(w)
			for c: String in WEAPON_CLIPS:
				check(v.resolve(c) == StringName(w + "_" + c), "%s has %s_%s" % [id, w, c])
		for c: String in HERO_CLIPS:
			check(v.has_clip(c), "%s has %s" % [id, c])
		v.free()


func test_enemies_have_every_clip() -> void:
	for id in _ids("enemies"):
		var v := _spawn("enemies", id)
		for c: String in ENEMY_CLIPS + (["intro", "phase"] if id in BOSSES else []):
			check(v.has_clip(c), "%s has %s" % [id, c])
		v.free()


func test_hits_fall_inside_their_clip() -> void:
	for folder: String in ["characters", "enemies"]:
		for id in _ids(folder):
			var v := _spawn(folder, id)
			for c: String in v._info:
				if c.begins_with("art_"):   # still poses for portraits
					continue
				var length := v.anim.get_animation(c).length
				check(absf(length - v._info[c].length) < 0.05, "%s %s length" % [id, c])
				for h: Array in v._info[c].hits:
					check(h[0] >= 0.0 and h[0] < h[1] and h[1] <= length + 0.01, "%s %s hit window" % [id, c])
			v.free()


func test_hit_signal_and_sockets() -> void:
	var v := _spawn("characters", "ivo")
	var seen: Array[int] = []
	v.hit_frame.connect(func(_c: StringName, i: int) -> void: seen.append(i))
	check(v.play("light_4"), "plays")
	check(not v.play("no_such_clip"), "unknown clip is refused")
	await get_tree().create_timer(1.0).timeout
	check_eq(seen, [0, 1] as Array[int], "both hits of light_4 fire once")
	for s: String in ["weapon_r", "weapon_l", "weapon_tip", "hand_l", "head", "chest", "muzzle"]:
		check(v.socket(s) != null, s)
	check(v.socket("head").global_position.y > 1.2, "head socket follows the head")
	v.free()


func test_party_has_art() -> void:
	for id in _ids("splash"):
		for kind: String in ["portrait", "face", "cutin", "splash"]:
			check(Assets.splash(id, kind) != null, "%s %s" % [id, kind])


func _ids(folder: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at("res://assets/" + folder):
		if folder == "splash" or ResourceLoader.exists("res://assets/%s/%s/%s.tscn" % [folder, d, d]):
			out.append(d)
	return out


func _spawn(folder: String, id: String) -> CharacterVisual:
	var v: CharacterVisual = load("res://assets/%s/%s/%s.tscn" % [folder, id, id]).instantiate()
	add_child(v)
	return v


func test_townsfolk_and_elin() -> void:
	var elin := _spawn("characters", "elin")
	for c: String in TOWN_CLIPS:
		check(elin.has_clip(c), "elin has " + c)
	for c: String in ["curtsy", "twirl", "shy", "veil"]:
		check(elin.has_clip(c), "elin has " + c)
	for w: String in ["lance", "magic"]:
		elin.set_weapon(w)
		check(elin._weapon_nodes.size() == 1, "elin has her %s parasol" % w)
		for c: String in WEAPON_CLIPS:
			check(elin.resolve(c) == StringName(w + "_" + c), "elin has %s_%s" % [w, c])
	for c: String in HERO_CLIPS:
		check(elin.has_clip(c), "elin has " + c)
	check(elin.resolve("glide") == &"magic_glide" and elin.clip_info("glide").loop, "elin glides under her open parasol")
	# her skirt must always hang and cover her, so no clip may tip her over
	var hips := elin.skeleton.find_bone("Hips")
	for c: String in elin._info:
		if c.begins_with("art_"):
			continue
		elin.play(c, 0.0)
		for i in 9:
			elin.anim.seek(elin.anim.current_animation_length * i / 8.0, true)
			var up := elin.skeleton.get_bone_global_pose(hips).basis.y.normalized().y
			check(up > 0.85, "elin stays upright in %s (%.2f)" % [c, up])
	elin.free()
	for kind: String in Townsfolk.KINDS:
		var t := Townsfolk.make({"kind": kind, "coat": "ff0000", "h": 1.1}, 7)
		add_child(t)
		for c: String in TOWN_CLIPS:
			check(t.has_clip(c), "%s has %s" % [kind, c])
		check(t.play("walk"), kind + " walks")
		check_eq(t.coat, Color("ff0000"), "takes the given colour")
		check(is_equal_approx(t.scale.x, 1.1), "takes the given height")
		t.free()
	var a := Townsfolk.make({}, 3)
	var b := Townsfolk.make({}, 3)
	check(a.kind == b.kind and a.coat == b.coat and a.skin == b.skin, "a seed always gives the same person")
	a.free()
	b.free()


func test_moving_clips_say_how_fast_they_walk() -> void:
	var v := _spawn("characters", "ivo")
	for w: String in WEAPONS:
		v.set_weapon(w)
		for c: String in MOVING:
			var info := v.clip_info(c)
			check(info.get("loop", false), "%s %s loops" % [w, c])
			check(info.get("speed", 0.0) > 1.5, "%s %s has a ground speed" % [w, c])
	v.free()


func test_face_blinks_talks_and_looks() -> void:
	var v := _spawn("characters", "maren")
	v.set_expression("neutral")
	v.set_gaze(Vector2(1, 0))
	v._blink = 2.0
	v._animate_face(0.01)
	check_eq(v._eyes, CharacterVisual.TILE_LOOK_L, "looks to her left")
	var seen: Array[int] = []
	v._blink = 0.0
	for i in 20:
		v._animate_face(0.01)
		if v._eyes not in seen:
			seen.append(v._eyes)
	check(CharacterVisual.TILE_HALF in seen and CharacterVisual.TILE_CLOSED in seen, "a blink passes through half-closed eyes")
	v.set_talking(true)
	var mouths := {}
	for i in 60:
		v._animate_face(0.02)
		mouths[v._mouth] = true
	check(mouths.size() > 3, "the mouth moves while talking")
	v.set_talking(false)
	v.set_expression("smile")
	check_eq(v._mouth, CharacterVisual.EXPRESSIONS.find("smile"), "then smiles")
	v.free()


func test_wind_moves_hair_but_not_a_hooped_skirt() -> void:
	for id: String in ["ivo", "maren", "bram", "samira", "elin"]:
		var v := _spawn("characters", id)
		v.set_wind(Vector3(2, 0, 0))
		await get_tree().process_frame
		check(v._springs != null and v._springs.external_force.x > 0.0, id + " has hair or cloth in the wind")
		if id == "elin":
			var still: SpringBoneSimulator3D = v.skeleton.get_node("StillSprings")
			check_eq(still.external_force, Vector3.ZERO, "her skirt stays down")
		v.free()


func test_backlight_reaches_weapons_attached_later() -> void:
	var v := _spawn("characters", "ivo")
	check_eq(v._mats[0].get_shader_parameter("backlight").a, 0.0, "off by default")
	v.set_backlight(Color.RED, 0.5)
	v.set_weapon("axe")
	for m in v._mats:
		check_eq(m.get_shader_parameter("backlight"), Color(1, 0, 0, 0.5), "every part has the backlight")
	v.free()
