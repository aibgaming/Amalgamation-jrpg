class_name BattleEngine
extends RefCounted
## Press turn battle without any presentation. Every call returns a list of
## event dictionaries, in order, for the scene to play. Same seed, same battle.


var party: Array[BattleUnit] = []
var enemies: Array[BattleUnit] = []
## Fights beside the party without a place in it: acts alone once at the end of
## each party phase, costs no icon, and cannot be targeted. Or null.
var guest: BattleUnit
var icons := PressTurns.new()
var rng := RandomNumberGenerator.new()
var opening: StringName = &"neutral"
var opener_id: StringName
var bonus_icons := 0
var escape_allowed := true
var party_phase := true
var round_number := 1
## "", "victory", "defeat" or "escaped".
var outcome := ""
var last_actor: BattleUnit
## "solo" or "party". Which finisher the scene should show on victory.
var finisher := ""
## The puzzle of a boss fight, or null.
var gimmick: BossGimmick
var _order: Array[BattleUnit] = []
var _turn := 0
var _acted := {}


## Builds both sides from the field's request and the current party.
static func from_request(request: EncounterRequest, p_seed := 0) -> BattleEngine:
	var heroes: Array[BattleUnit] = []
	for m in GameState.active_members():
		heroes.append(BattleUnit.from_member(m))
	var foes: Array[BattleUnit] = []
	var totals := {}
	for e in request.enemies:
		totals[e.id] = totals.get(e.id, 0) + 1
	var seen := {}
	for e in request.enemies:
		seen[e.id] = seen.get(e.id, 0) + 1
		var suffix := " " + char(64 + seen[e.id]) if totals[e.id] > 1 else ""
		foes.append(BattleUnit.from_enemy(e.id, e.level, e.get("hp_ratio", 1.0), suffix))
	var engine := BattleEngine.new()
	if GameState.guest and GameState.guest not in GameState.active:
		engine.guest = BattleUnit.from_member(GameState.member(GameState.guest))
	engine.setup(heroes, foes, request.opening, request.character_id, p_seed)
	engine.bonus_icons = request.bonus_turns()
	engine.escape_allowed = request.can_escape and not request.is_boss
	return engine


func setup(p_party: Array[BattleUnit], p_enemies: Array[BattleUnit], p_opening: StringName = &"neutral", p_opener: StringName = &"", p_seed := 0) -> void:
	party = p_party
	enemies = p_enemies
	opening = p_opening
	opener_id = p_opener
	gimmick = BossGimmick.for_foes(enemies)
	if p_seed != 0:
		rng.seed = p_seed
	else:
		rng.randomize()


func start() -> Array[Dictionary]:
	var ev: Array[Dictionary] = [{"type": "battle_start", "opening": opening}]
	if opening in [&"ground_stun", &"air_stun"]:
		for e in living(enemies):
			e.stunned = e.weight != &"boss"
			e.airborne = opening == &"air_stun" and e.weight != &"boss"
		ev.append_array(_opening_strike())
		if outcome != "":
			return ev
	ev.append_array(_begin_phase(opening != &"ambushed"))
	return ev


func current() -> BattleUnit:
	if outcome != "" or _order.is_empty():
		return null
	return _order[_turn % _order.size()]


func living(side: Array[BattleUnit]) -> Array[BattleUnit]:
	return side.filter(func(u: BattleUnit) -> bool: return u.alive())


## Everyone standing on the heroes' side, the guest included.
func company() -> Array[BattleUnit]:
	var out := living(party)
	if guest:
		out.append(guest)
	return out


func foes_of(u: BattleUnit) -> Array[BattleUnit]:
	return enemies if u.is_party else party


func allies_of(u: BattleUnit) -> Array[BattleUnit]:
	return party if u.is_party else enemies


func valid_targets(user: BattleUnit, skill: BattleSkill) -> Array[BattleUnit]:
	match skill.target:
		"self":
			return [user]
		"one_enemy", "all_enemies":
			return living(foes_of(user))
		"fallen_ally":
			return allies_of(user).filter(func(u: BattleUnit) -> bool: return not u.alive())
		_:
			return living(allies_of(user))


## What the player has learned so far: weak, resist... or "unknown".
func known_affinity(user: BattleUnit, target: BattleUnit, skill: BattleSkill) -> String:
	if skill.kind != &"attack":
		return ""
	var type := BattleMath.attack_type_of(user, skill)
	var usual := BattleMath.reaction(user, target, skill)
	var twisted := reaction(user, target, skill)
	if twisted != usual and gimmick.knows(gimmick.react_note()):
		return twisted
	return usual if target.known.has(type) or type in [&"almighty", &"shot"] else &"unknown"


## The reaction right now, including whatever a boss is up to.
func reaction(user: BattleUnit, target: BattleUnit, skill: BattleSkill) -> StringName:
	var usual := BattleMath.reaction(user, target, skill)
	if gimmick and target == gimmick.boss:
		return gimmick.react(BattleMath.attack_type_of(user, skill), skill, usual)
	return usual


func use(user: BattleUnit, skill: BattleSkill, target: BattleUnit = null) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if outcome != "" or user != current() or not user.can_use(skill):
		return ev
	var targets := valid_targets(user, skill)
	if targets.is_empty():
		return ev
	if not skill.is_multi():
		targets = [target if target in targets else targets[0]]
	user.pay(skill)
	_acted[user.id] = true
	last_actor = user
	ev.append({"type": "action", "user": user, "skill": skill, "targets": targets, "user_hp": user.hp, "user_mp": user.mp})
	var worst := "normal"
	for t in targets:
		var result := _apply(user, skill, t, ev)
		worst = _worse(worst, result)
	_spend(worst, ev)
	ev.append_array(_after_action())
	return ev


func guard(user: BattleUnit) -> Array[Dictionary]:
	if outcome != "" or user != current():
		return []
	user.guarding = true
	var regained := mini(user.max_mp - user.mp, maxi(1, int(user.max_mp * 0.05)))
	user.mp += regained
	_acted[user.id] = true
	var ev: Array[Dictionary] = [{"type": "guard", "user": user, "mp": regained, "user_mp": user.mp}]
	_spend("normal", ev)
	ev.append_array(_after_action())
	return ev


func pass_turn(user: BattleUnit) -> Array[Dictionary]:
	if outcome != "" or user != current():
		return []
	icons.pass_turn()
	var ev: Array[Dictionary] = [{"type": "pass", "user": user}, _icons_event("pass")]
	ev.append_array(_after_action())
	return ev


func waste_turn(user: BattleUnit, reason: StringName) -> Array[Dictionary]:
	if outcome != "" or user != current():
		return []
	var ev: Array[Dictionary] = [{"type": "cannot_act", "user": user, "reason": reason}]
	_spend("normal", ev)
	ev.append_array(_after_action())
	return ev


func can_escape() -> bool:
	return escape_allowed and party_phase


func escape(user: BattleUnit) -> Array[Dictionary]:
	if outcome != "" or user != current() or not can_escape():
		return []
	var mean := func(side: Array[BattleUnit]) -> float:
		return side.reduce(func(sum: float, u: BattleUnit) -> float: return sum + u.agility(), 0.0) / side.size()
	var chance := clampf(0.6 + 0.02 * (mean.call(living(party)) - mean.call(living(enemies))), 0.3, 0.95)
	if living(enemies).all(func(e: BattleUnit) -> bool: return e.cannot_act()) or rng.randf() < chance:
		outcome = "escaped"
		return [{"type": "escape", "success": true}, {"type": "battle_end", "outcome": outcome}]
	icons.lose_all()
	var ev: Array[Dictionary] = [{"type": "escape", "success": false}, _icons_event("lost")]
	ev.append_array(_after_action())
	return ev


func _opening_strike() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	var opener: BattleUnit = living(party)[0]
	for u in living(party):
		if u.id == opener_id:
			opener = u
	var air := opening == &"air_stun"
	ev.append({"type": "opening_strike", "user": opener, "air": air, "targets": living(enemies)})
	for e in living(enemies):
		_hurt(e, Formulas.opening_damage(e.max_hp, opening), ev, {"affinity": "normal", "crit": air, "hit": 0})
	last_actor = opener
	_acted[opener.id] = true
	_check_end(ev)
	return ev


func _apply(user: BattleUnit, skill: BattleSkill, t: BattleUnit, ev: Array[Dictionary]) -> String:
	if skill.kind == &"attack":
		return _apply_damage(user, skill, t, ev)
	if skill.item and skill.item.revive:
		t.hp = ceili(t.max_hp * maxf(1.0, skill.item.hp_percent) / 100.0)
		ev.append({"type": "revive", "target": t, "amount": t.hp, "hp": t.hp})
		return "normal"
	if skill.kind == &"heal":
		var before := t.hp
		t.hp += BattleMath.heal_amount(user, t, skill)
		if t.hp > before or not skill.item:
			ev.append({"type": "heal", "target": t, "amount": t.hp - before, "hp": t.hp})
	if skill.item:
		var mp_before := t.mp
		t.mp += skill.item.mp + ceili(t.max_mp * skill.item.mp_percent / 100.0)
		if t.mp > mp_before:
			ev.append({"type": "mp", "target": t, "amount": t.mp - mp_before, "mp": t.mp})
		if t.ailment and t.ailment in skill.item.cures:
			ev.append({"type": "cure", "target": t, "ailment": t.ailment})
			t.set_ailment(&"")
	if skill.ailment:
		_try_ailment(skill, t, ev)
	_apply_buffs(skill, t, ev)
	return "normal"


func _apply_damage(user: BattleUnit, skill: BattleSkill, t: BattleUnit, ev: Array[Dictionary]) -> String:
	var aff := String(reaction(user, t, skill))
	var type := BattleMath.attack_type_of(user, skill)
	var puzzle := gimmick if gimmick and t == gimmick.boss else null
	# A blow the puzzle stopped says nothing about the foe's own nature.
	if aff != "null" or BattleMath.reaction(user, t, skill) == &"null":
		t.learn(type)
	if t.guarding and aff == "weak":
		aff = "normal"
	if aff == "null":
		ev.append({"type": "null", "target": t})
		if puzzle:
			puzzle.blocked(type, ev)
		return "null"
	var landed := 0
	var any_crit := false
	for i in skill.hits:
		if not t.alive() or (aff == "repel" and not user.alive()):
			break
		if aff not in ["repel", "drain"] and rng.randf() > BattleMath.hit_chance(user, t, skill):
			ev.append({"type": "miss", "target": t, "hit": i})
			continue
		var crit := aff != "repel" and aff != "drain" and rng.randf() < BattleMath.crit_chance(user, t, skill)
		any_crit = any_crit or crit
		landed += 1
		var victim := user if aff == "repel" else t
		var scale := rng.randf_range(0.95, 1.05)
		if puzzle and aff not in ["repel", "drain"]:
			scale *= puzzle.hit(type, skill, ev)
		if gimmick and user == gimmick.boss:
			scale *= gimmick.fury
		var dmg := maxi(1, roundi(BattleMath.damage(user, victim, skill, crit) * scale))
		if aff == "drain":
			dmg = mini(dmg, t.max_hp - t.hp)
			t.hp += dmg
			ev.append({"type": "drain", "target": t, "amount": dmg, "hp": t.hp})
		else:
			if aff == "repel":
				ev.append({"type": "repel", "target": t})
			_hurt(victim, dmg, ev, {"affinity": aff, "crit": crit, "hit": i})
	if landed == 0:
		return "miss"
	if aff in ["repel", "drain"]:
		return aff
	if t.alive():
		if puzzle:
			puzzle.struck(type, skill, landed, ev)
		if skill.ailment:
			_try_ailment(skill, t, ev)
		_apply_buffs(skill, t, ev)
	if aff == "weak":
		return "weak"
	return "crit" if any_crit else "normal"


func _hurt(t: BattleUnit, dmg: int, ev: Array[Dictionary], info: Dictionary) -> void:
	if t.is_party and DevMode.god_mode:
		dmg = 0
	if t == guest:
		dmg = mini(dmg, t.hp - 1)
	t.hp -= dmg
	var e := {"type": "damage", "target": t, "amount": dmg, "hp": t.hp}
	e.merge(info)
	ev.append(e)
	if t.ailment in [&"sleep", &"freeze"]:
		t.set_ailment(&"")
		ev.append({"type": "wake", "target": t})
	if not t.alive():
		t.clear_on_down()
		ev.append({"type": "down", "target": t})


func _apply_buffs(skill: BattleSkill, t: BattleUnit, ev: Array[Dictionary]) -> void:
	for stat: StringName in skill.buffs:
		var changed := t.add_stage(stat, int(skill.buffs[stat]))
		ev.append({"type": "buff", "target": t, "stat": stat, "amount": changed, "stage": t.stages[stat]})


func _try_ailment(skill: BattleSkill, t: BattleUnit, ev: Array[Dictionary]) -> void:
	# Bosses shrug off anything that would cost them turns.
	if t.weight == &"boss" and skill.ailment in [&"sleep", &"freeze", &"confuse"]:
		return
	if t.ailment == &"" and rng.randf() < skill.ailment_chance:
		t.set_ailment(skill.ailment)
		ev.append({"type": "ailment", "target": t, "ailment": skill.ailment})


func _worse(a: String, b: String) -> String:
	const RANK := ["normal", "crit", "weak", "miss", "null", "drain", "repel"]
	return a if RANK.find(a) >= RANK.find(b) else b


func _spend(result: String, ev: Array[Dictionary]) -> void:
	icons.resolve(result)
	ev.append(_icons_event(result))


func _icons_event(reason: String) -> Dictionary:
	return {"type": "icons", "full": icons.full, "half": icons.half, "reason": reason}


func _after_action() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if _check_end(ev):
		return ev
	var acting := current()
	_order = _order.filter(func(u: BattleUnit) -> bool: return u.alive())
	if icons.empty() or _order.is_empty():
		ev.append_array(_end_phase())
		return ev
	# Downed units drop out of the order, so find the next slot from who just acted.
	var at := _order.find(acting)
	_turn = at + 1 if at >= 0 else _turn % _order.size()
	ev.append_array(_settle_turn())
	return ev


## Skip units that cannot act. Each skip costs one icon.
func _settle_turn() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	while true:
		if icons.empty():
			ev.append_array(_end_phase())
			return ev
		var u := current()
		if u.cannot_act():
			ev.append({"type": "cannot_act", "user": u, "reason": &"stun" if u.stunned else u.ailment})
			icons.spend()
			ev.append(_icons_event("skip"))
			_turn += 1
			continue
		ev.append({"type": "turn", "user": u})
		return ev
	return ev


func _begin_phase(is_party_phase: bool) -> Array[Dictionary]:
	party_phase = is_party_phase
	var side := living(party if party_phase else enemies)
	for u in side:
		u.guarding = false
	_order = side
	_order.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		return a.agility() > b.agility())
	_turn = 0
	var count := 0
	for u in side:
		count += u.icons
	if party_phase:
		count += bonus_icons
		bonus_icons = 0
	elif gimmick and gimmick.lost_icons > 0:
		count = maxi(1, count - gimmick.lost_icons)
		gimmick.lost_icons = 0
	icons.start(count)
	var ev: Array[Dictionary] = [{"type": "phase", "party": party_phase, "round": round_number}, _icons_event("start")]
	if gimmick and gimmick.boss.alive():
		gimmick.phase_started(party_phase, round_number, ev)
	ev.append_array(_settle_turn())
	return ev


## The guest's own move, when the heroes are done.
func _guest_turn() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	guest.hp = guest.max_hp
	guest.mp = guest.max_mp
	var pick := BattleAI.choose(self, guest)
	if pick.is_empty():
		return ev
	var skill: BattleSkill = pick[0]
	var targets := valid_targets(guest, skill)
	if not skill.is_multi():
		targets = [pick[1]]
	var before := last_actor
	last_actor = guest
	ev.append({"type": "action", "user": guest, "skill": skill, "targets": targets, "user_hp": guest.hp, "user_mp": guest.mp})
	for t in targets:
		_apply(guest, skill, t, ev)
	ev.append(_icons_event("guest"))
	if not _check_end(ev):
		last_actor = before
	return ev


func _end_phase() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if party_phase and guest:
		ev.append_array(_guest_turn())
		if outcome != "":
			return ev
	var side := party if party_phase else enemies
	for u in living(side):
		if u.ailment in [&"burn", &"poison"] and not (u.is_party and DevMode.god_mode):
			var tick := mini(ceili(u.max_hp * (0.05 if u.ailment == &"burn" else 0.1)), u.hp - 1)
			if u.weight == &"boss":
				tick = mini(tick, u.level * 4)
			if tick > 0:
				u.hp -= tick
				ev.append({"type": "ailment_tick", "target": u, "amount": tick, "hp": u.hp, "ailment": u.ailment})
		if u.ailment:
			u.ailment_turns -= 1
			if u.ailment_turns <= 0:
				ev.append({"type": "cure", "target": u, "ailment": u.ailment})
				u.set_ailment(&"")
		for stat in u.end_phase():
			ev.append({"type": "buff_end", "target": u, "stat": stat})
		if not party_phase and (u.stunned or u.airborne):
			u.stunned = false
			u.airborne = false
			ev.append({"type": "recover", "target": u})
	if not party_phase or (opening == &"ambushed" and round_number == 1):
		round_number += 1
	ev.append_array(_begin_phase(not party_phase))
	return ev


func _check_end(ev: Array[Dictionary]) -> bool:
	if living(enemies).is_empty():
		outcome = "victory"
		# Everyone contributed: the whole party walks. Otherwise the finisher gets a portrait.
		finisher = "party" if living(party).size() > 1 and living(party).all(
			func(u: BattleUnit) -> bool: return _acted.has(u.id)) else "solo"
	elif living(party).is_empty():
		outcome = "defeat"
	if outcome != "":
		ev.append({"type": "battle_end", "outcome": outcome, "finisher": finisher, "user": last_actor})
	return outcome != ""
