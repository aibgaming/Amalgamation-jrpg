extends TestCase
## Every finished character has the clips, weapons and art the README promises.

const WEAPONS := ["sword", "lance", "axe", "gauntlet", "magic"]
const WEAPON_CLIPS := ["idle", "light_1", "light_2", "light_3", "light_4", "heavy_1", "heavy_2", "heavy_3", "launcher",
	"air_light_1", "air_light_2", "air_light_3", "air_slam", "dodge_counter", "guard", "parry",
	"battle_idle", "ready_attack", "attack", "skill", "finisher"]
const HERO_CLIPS := ["relax", "walk", "run", "sprint", "jump", "fall", "land", "dodge_f", "dodge_b", "dodge_l", "dodge_r",
	"perfect_dodge", "grapple_throw", "grapple_pull", "grapple_reel", "deathblow", "guard_hit", "guard_break",
	"hit_light", "hit_heavy", "knockdown", "getup", "ready_skill", "ready_shoot", "ready_defend", "ready_item",
	"cast", "cast_big", "shoot", "item", "guard_battle", "evade", "hit", "down", "revive", "low_hp", "summon",
	"victory", "victory_loop", "walk_slow"]
const ENEMY_CLIPS := ["idle", "walk", "run", "alert", "telegraph", "attack_1", "attack_2", "attack_heavy", "guard", "parried",
	"hit", "stagger", "stunned", "launched", "airborne", "air_hit", "slammed", "getup", "grappled", "deathblown", "death",
	"battle_idle", "ready_attack", "attack", "cast"]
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
