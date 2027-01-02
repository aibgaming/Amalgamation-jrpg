class_name BossGimmick
extends RefCounted
## The puzzle inside a boss fight. The engine calls these hooks; each boss below
## overrides the few it needs. What the player works out is kept as a note, so
## the field notes screen can recall it in later attempts.

var boss: BattleUnit
## Multiplies what the boss deals this phase.
var fury := 1.0
## Icons the boss loses at the start of its next phase.
var lost_icons := 0


static func for_foes(foes: Array[BattleUnit]) -> BossGimmick:
	for u in foes:
		var g := of(u.def_id)
		if g:
			g.boss = u
			return g
	return null


static func of(id: StringName) -> BossGimmick:
	match id:
		&"night_shift":
			return Coils.new()
		&"tenant":
			return Crows.new()
		&"mother_crucible":
			return Glass.new()
		&"last_ferry":
			return Tide.new()
		&"ovi":
			return Mirror.new()
		&"partition":
			return Doors.new()
	return null


# --- What a boss can override ---

## What anyone can see from the start. Never the answer.
func clue() -> String:
	return ""


## id -> what the player has learned once it has happened in front of them.
func notes() -> Dictionary:
	return {}


## The short label under the boss's name: {text, count, max, glyph, hot}.
func status() -> Dictionary:
	return {}


## Runs as a side begins its phase, before anyone acts.
func phase_started(_party_phase: bool, _round: int, _ev: Array[Dictionary]) -> void:
	pass


## The reaction to an attack, given the ordinary one.
func react(_type: StringName, _skill: BattleSkill, usual: StringName) -> StringName:
	return usual


## The note that makes react() common knowledge, so menus may show it.
func react_note() -> StringName:
	return &""


## Damage multiplier of one hit, just before it lands.
func hit(_type: StringName, _skill: BattleSkill, _ev: Array[Dictionary]) -> float:
	return 1.0


## Runs once after an attack that landed at least one hit.
func struck(_type: StringName, _skill: BattleSkill, _landed: int, _ev: Array[Dictionary]) -> void:
	pass


## Runs when react() stopped the attack outright.
func blocked(_type: StringName, _ev: Array[Dictionary]) -> void:
	pass


# --- Shared ---

static func note_flag(id: StringName, note: StringName) -> StringName:
	return StringName("note_%s_%s" % [id, note])


func knows(note: StringName) -> bool:
	return GameState.flag(note_flag(boss.def_id, note))


func _learn(note: StringName, ev: Array[Dictionary]) -> void:
	if not knows(note):
		GameState.set_flag(note_flag(boss.def_id, note))
		ev.append({"type": "note", "target": boss, "text": notes()[note]})


## good is from the party's point of view. An empty text only updates the label.
func _say(text: String, good: bool, ev: Array[Dictionary]) -> void:
	ev.append({"type": "gimmick", "target": boss, "text": text, "good": good, "status": status()})


# --- The six ---

## The Night Shift charges every other round. Gunfire breaks the charge.
class Coils extends BossGimmick:
	const HITS := 2
	var charge := 0

	func clue() -> String:
		return "The coils on its back hum before a heavy shift."

	func notes() -> Dictionary:
		return {
			&"overtime": "With full coils it hits a third harder. Defend, or stop it first.",
			&"vent": "Two shots while the coils charge vent them. It then loses a turn.",
		}

	func status() -> Dictionary:
		return {"text": "COILS CHARGED" if charge > 0 else "COILS COLD", "count": charge, "max": HITS, "glyph": "volt", "hot": charge > 0}

	func phase_started(party_phase: bool, round: int, ev: Array[Dictionary]) -> void:
		if party_phase:
			fury = 1.0
			if round % 2 == 0:
				charge = HITS
				_say("COILS CHARGING", false, ev)
			elif round == 1:
				_say("", true, ev)
		elif charge > 0:
			charge = 0
			fury = 1.35
			_say("OVERTIME", false, ev)
			_learn(&"overtime", ev)

	func struck(_type: StringName, skill: BattleSkill, landed: int, ev: Array[Dictionary]) -> void:
		if charge > 0 and skill.category == &"shoot":
			charge = maxi(0, charge - landed)
			if charge == 0:
				lost_icons = 1
				_say("VENTED", true, ev)
				_learn(&"vent", ev)
			else:
				_say("", true, ev)


## Crows soak up hits for the Tenant, one each, until they are driven off.
class Crows extends BossGimmick:
	const FLOCK := 3
	const AWAY := 2
	var crows := FLOCK
	var back := 0

	func clue() -> String:
		return "The crows take the blows it should be taking."

	func notes() -> Dictionary:
		return {
			&"crows": "Each crow soaks up one hit. Attacks that hit several times clear them fast.",
			&"fire": "Fire scares off the whole flock at once.",
			&"bare": "With no crows left it takes extra damage until they return two rounds later.",
		}

	func status() -> Dictionary:
		return {"text": "CROWS" if crows > 0 else "NO CROWS", "count": crows, "max": FLOCK, "glyph": "dark", "hot": crows > 0}

	func phase_started(party_phase: bool, round: int, ev: Array[Dictionary]) -> void:
		if party_phase and crows == 0 and round >= back:
			crows = FLOCK
			_say("THE CROWS RETURN", false, ev)
		elif party_phase and round == 1:
			_say("", false, ev)
		if party_phase:
			_round = round

	var _round := 1

	func react(type: StringName, skill: BattleSkill, usual: StringName) -> StringName:
		if crows >= skill.hits and type not in [&"fire", &"almighty"] and usual in [&"weak", &"normal"]:
			return &"resist"
		return usual

	func react_note() -> StringName:
		return &"crows"

	func hit(type: StringName, _skill: BattleSkill, ev: Array[Dictionary]) -> float:
		if crows == 0:
			return 1.3
		if type == &"fire":
			crows = 0
			_learn(&"fire", ev)
		elif type != &"almighty":
			crows -= 1
			_learn(&"crows", ev)
		if crows == 0:
			back = _round + AWAY
			_say("CROWS SCATTERED", true, ev)
			_learn(&"bare", ev)
			return 1.0
		_say("", true, ev)
		return 1.0 if type == &"almighty" else 0.35


## Molten glass shrugs off weapons. Chilled, it is brittle until the party's turn ends.
class Glass extends BossGimmick:
	var brittle := false

	func clue() -> String:
		return "Blades sink into the molten glass. Hot glass hates a sudden chill."

	func notes() -> Dictionary:
		return {
			&"molten": "While molten she resists every weapon.",
			&"brittle": "Ice sets the glass. Until your turn ends, every weapon is a weakness.",
		}

	func status() -> Dictionary:
		return {"text": "BRITTLE" if brittle else "MOLTEN", "glyph": "ice" if brittle else "fire", "hot": not brittle}

	func phase_started(party_phase: bool, round: int, ev: Array[Dictionary]) -> void:
		if brittle and not party_phase:
			brittle = false
			_say("MOLTEN AGAIN", false, ev)
		elif party_phase and round == 1:
			_say("", false, ev)

	func react(type: StringName, _skill: BattleSkill, usual: StringName) -> StringName:
		if type in Rules.WEAPON_TYPES and type != &"magic":
			return &"weak" if brittle else &"resist"
		return usual

	func react_note() -> StringName:
		return &"brittle" if brittle else &"molten"

	func hit(type: StringName, _skill: BattleSkill, _ev: Array[Dictionary]) -> float:
		if type in Rules.WEAPON_TYPES and type != &"magic":
			return 1.5 if brittle else 0.6
		return 1.0

	func struck(type: StringName, _skill: BattleSkill, _landed: int, ev: Array[Dictionary]) -> void:
		if type == &"ice" and not brittle:
			brittle = true
			_say("BRITTLE", true, ev)
			_learn(&"brittle", ev)
		elif type in Rules.WEAPON_TYPES and not brittle:
			_learn(&"molten", ev)


## The tide rises every round and breaks on the third. Volt drives it back.
class Tide extends BossGimmick:
	const HIGH := 3
	var tide := 0

	func clue() -> String:
		return "Water climbs the deck each round. The engine room still sparks."

	func notes() -> Dictionary:
		return {
			&"flood": "On the third mark the tide breaks and it hits far harder. Defend that round.",
			&"volt": "Each volt attack drives the tide back one mark.",
			&"aground": "With no water left it runs aground and takes extra damage.",
		}

	func status() -> Dictionary:
		return {"text": "TIDE" if tide > 0 else "AGROUND", "count": tide, "max": HIGH, "glyph": "ice", "hot": tide >= HIGH - 1}

	func phase_started(party_phase: bool, _round: int, ev: Array[Dictionary]) -> void:
		if party_phase:
			if fury > 1.0:
				tide = 0
			fury = 1.0
			tide = mini(tide + 1, HIGH)
			_say("HIGH TIDE" if tide == HIGH else "", false, ev)
		elif tide == HIGH:
			fury = 1.5
			_say("THE TIDE BREAKS", false, ev)
			_learn(&"flood", ev)

	func hit(_type: StringName, _skill: BattleSkill, _ev: Array[Dictionary]) -> float:
		return 1.3 if tide == 0 else 1.0

	func struck(type: StringName, _skill: BattleSkill, _landed: int, ev: Array[Dictionary]) -> void:
		if type == &"volt" and tide > 0:
			tide -= 1
			_say("RUN AGROUND" if tide == 0 else "THE TIDE FALLS", true, ev)
			_learn(&"volt", ev)
			if tide == 0:
				_learn(&"aground", ev)


## Ovi reads whatever was used last, so nothing works twice in a row.
class Mirror extends BossGimmick:
	var last: StringName

	func clue() -> String:
		return "They watch your hands, and they only need to see a thing once."

	func notes() -> Dictionary:
		return {
			&"read": "Repeat the last type of attack and Ovi resists it, then hits back harder. Change it every time.",
			&"fresh": "An attack they have not just seen lands a little harder.",
		}

	func status() -> Dictionary:
		return {"text": "READING" if last else "WATCHING", "glyph": String(last) if last else "almighty", "hot": last != &""}

	func phase_started(party_phase: bool, round: int, ev: Array[Dictionary]) -> void:
		if party_phase:
			fury = 1.0
			if round == 1:
				_say("", false, ev)

	func react(type: StringName, _skill: BattleSkill, usual: StringName) -> StringName:
		return &"resist" if type == last and usual in [&"weak", &"normal"] else usual

	func react_note() -> StringName:
		return &"read"

	func hit(type: StringName, _skill: BattleSkill, _ev: Array[Dictionary]) -> float:
		return 0.5 if type == last else 1.05

	func struck(type: StringName, _skill: BattleSkill, _landed: int, ev: Array[Dictionary]) -> void:
		if type == last:
			_learn(&"read", ev)
			fury = 1.3
			_say("READ", false, ev)
			return
		if last:
			_learn(&"fresh", ev)
		last = type
		_say("", true, ev)


## One door is open at a time. Weapons pass the white one, magic the black one.
class Doors extends BossGimmick:
	var white := true

	func clue() -> String:
		return "Two doors, and only ever one of them open."

	func notes() -> Dictionary:
		return {
			&"white": "While the white door is open, only weapons and shots get through, and they hit harder.",
			&"black": "While the black door is open, only magic gets through, and it hits harder.",
			&"swap": "The doors trade places every round. Almighty attacks ignore both.",
		}

	func status() -> Dictionary:
		return {"text": "WHITE DOOR OPEN" if white else "BLACK DOOR OPEN", "glyph": "light" if white else "dark", "hot": not white}

	func phase_started(party_phase: bool, round: int, ev: Array[Dictionary]) -> void:
		if not party_phase:
			return
		white = round % 2 == 1
		_say("" if round == 1 else status().text, true, ev)
		if round == 3:
			_learn(&"swap", ev)

	func react(type: StringName, skill: BattleSkill, usual: StringName) -> StringName:
		if type != &"almighty" and BattleMath.is_spell(skill) == white:
			return &"null"
		return usual

	func react_note() -> StringName:
		return &"white" if white else &"black"

	func hit(_type: StringName, _skill: BattleSkill, _ev: Array[Dictionary]) -> float:
		return 1.45

	func blocked(_type: StringName, ev: Array[Dictionary]) -> void:
		_learn(react_note(), ev)
