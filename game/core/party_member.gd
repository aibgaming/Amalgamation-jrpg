class_name PartyMember
extends RefCounted
## Live state of one party member, shared by the field and battles.

var id: StringName
var level := 1
var xp := 0                          ## progress toward the next level
var hp := 1
var mp := 0
var weapon: StringName
var armor: StringName
var accessory: StringName
var skills: Array[StringName] = []
var bonus: Dictionary = {}           ## permanent stat bonuses (dev mode, items)


static func create(character_id: StringName, start_level := 1) -> PartyMember:
	var m := PartyMember.new()
	m.id = character_id
	m.weapon = m.def().start_weapon
	m.armor = m.def().start_armor
	m.set_level(start_level)
	return m


func def() -> CharacterDef:
	return Db.character(id)


func is_alive() -> bool:
	return hp > 0


## Final stats: level growth, permanent bonuses, equipment and passives.
func stats() -> Dictionary:
	var out := def().stats_at(level)
	_add(out, bonus)
	if weapon:
		_add(out, Db.weapon(weapon).stats)
	for g in [armor, accessory]:
		if g:
			_add(out, Db.gear(g).stats)
	var percent := {}
	for s in skills:
		_add(percent, Db.skill(s).passive)
	for stat: StringName in percent:
		out[stat] = floori(out.get(stat, 0) * (1.0 + percent[stat] / 100.0))
	for stat: StringName in out:
		out[stat] = maxi(out[stat], 1)
	return out


func max_hp() -> int: return stats()[&"hp"]
func max_mp() -> int: return stats()[&"mp"]


func weapon_type() -> StringName:
	return Db.weapon(weapon).type if weapon else &"gauntlet"


func weapon_power() -> int:
	return Db.weapon(weapon).power if weapon else 0


func armor_value() -> int:
	var total := 0
	for g in [armor, accessory]:
		if g:
			total += Db.gear(g).armor
	return total


## Character affinity, overridden by equipment.
func affinity(element: StringName) -> StringName:
	var out: StringName = def().affinities.get(element, &"normal")
	for g in [armor, accessory]:
		if g:
			out = Db.gear(g).affinities.get(element, out)
	return out


func can_equip(weapon_id: StringName) -> bool:
	return Db.weapon(weapon_id).type in def().weapon_types.map(func(t): return StringName(t))


## Changes HP, clamped. Returns the amount actually applied.
func change_hp(amount: int) -> int:
	var before := hp
	hp = clampi(hp + amount, 0, max_hp())
	return hp - before


func change_mp(amount: int) -> int:
	var before := mp
	mp = clampi(mp + amount, 0, max_mp())
	return mp - before


func restore() -> void:
	hp = max_hp()
	mp = max_mp()


func clamp_vitals() -> void:
	hp = clampi(hp, 0, max_hp())
	mp = clampi(mp, 0, max_mp())


## Jumps to a level, learns its skills and restores HP/MP. Keeps extra skills.
func set_level(value: int) -> Array[StringName]:
	level = clampi(value, 1, Rules.LEVEL_CAP)
	xp = 0
	var learned := learn_level_skills()
	restore()
	return learned


func learn_level_skills() -> Array[StringName]:
	var learned: Array[StringName] = []
	for s: StringName in def().skills:
		if def().skills[s] <= level and s not in skills:
			skills.append(s)
			learned.append(s)
	return learned


## Adds XP already scaled for this member. Level-ups raise current HP/MP by the gain.
func add_xp(amount: int) -> Array[StringName]:
	var learned: Array[StringName] = []
	if level >= Rules.LEVEL_CAP:
		return learned
	xp += amount
	while level < Rules.LEVEL_CAP and xp >= Formulas.xp_to_next(level):
		xp -= Formulas.xp_to_next(level)
		var before := stats()
		level += 1
		learned.append_array(learn_level_skills())
		if is_alive():
			change_hp(stats()[&"hp"] - before[&"hp"])
		change_mp(stats()[&"mp"] - before[&"mp"])
	if level >= Rules.LEVEL_CAP:
		xp = 0
	return learned


func to_dict() -> Dictionary:
	return {"id": id, "level": level, "xp": xp, "hp": hp, "mp": mp, "weapon": weapon,
		"armor": armor, "accessory": accessory, "skills": skills, "bonus": bonus}


static func from_dict(d: Dictionary) -> PartyMember:
	var m := PartyMember.new()
	m.id = StringName(d.id)
	m.level = int(d.level)
	m.xp = int(d.xp)
	m.hp = int(d.hp)
	m.mp = int(d.mp)
	m.weapon = StringName(d.weapon)
	m.armor = StringName(d.armor)
	m.accessory = StringName(d.accessory)
	for s in d.skills:
		if Db.has_def(&"skills", StringName(s)):
			m.skills.append(StringName(s))
	for s in d.bonus:
		m.bonus[StringName(s)] = int(d.bonus[s])
	return m


static func _add(into: Dictionary, from: Dictionary) -> void:
	for k in from:
		into[k] = into.get(k, 0) + from[k]
