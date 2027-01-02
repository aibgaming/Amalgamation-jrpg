class_name PartyStrip
extends Control
## Four slim plates: face, name, HP and MP. Nothing else unless it matters.

const PLATE := Vector2(268, 92)
const STEP := 284.0

var units: Array[BattleUnit] = []
## unit id -> {hp, mp, ghost, hit}. What has been shown so far, not the rules state.
var shown := {}
var active_id := ""
## Shown as a small tag beside the plates, or null.
var guest: BattleUnit
var target_ids: Array = []
var _rise := {}
var _faces := {}
var _time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func setup(p_units: Array[BattleUnit], p_guest: BattleUnit = null) -> void:
	units = p_units
	guest = p_guest
	if guest:
		_faces[guest.id] = Assets.splash(guest.def_id, &"face")
	for u in units:
		shown[u.id] = {"hp": float(u.hp), "mp": float(u.mp), "ghost": float(u.hp), "hp_to": u.hp, "mp_to": u.mp, "hit": 0.0, "heal": 0.0, "down": 0.0}
		var face := Assets.splash(u.def_id, &"face")
		if face:
			_faces[u.id] = face


func set_hp(u: BattleUnit, hp: int) -> void:
	if shown.has(u.id):
		if hp < shown[u.id].hp_to:
			shown[u.id].hit = 1.0
		elif hp > shown[u.id].hp_to:
			shown[u.id].heal = 1.0
		shown[u.id].hp_to = hp


func set_mp(u: BattleUnit, mp: int) -> void:
	if shown.has(u.id):
		shown[u.id].mp_to = mp


func _process(delta: float) -> void:
	delta = UiKit.real(delta)
	_time += delta
	for u in units:
		var s: Dictionary = shown[u.id]
		s.hp = UiKit.damp(s.hp, s.hp_to, 14.0, delta)
		s.mp = UiKit.damp(s.mp, s.mp_to, 14.0, delta)
		s.ghost = maxf(s.hp, UiKit.damp(s.ghost, s.hp_to, 3.0, delta))
		s.hit = UiKit.damp(s.hit, 0.0, 6.0, delta)
		s.heal = UiKit.damp(s.heal, 0.0, 3.5, delta)
		s.down = UiKit.damp(s.down, 1.0 if s.hp_to <= 0 else 0.0, 9.0, delta)
		_rise[u.id] = UiKit.damp(_rise.get(u.id, 0.0), 1.0 if u.id == active_id or u.id in target_ids else 0.0, 14.0, delta)
	if guest:
		_rise[guest.id] = UiKit.damp(_rise.get(guest.id, 0.0), 1.0 if active_id == guest.id else 0.0, 14.0, delta)
	queue_redraw()


func _draw() -> void:
	for i in units.size():
		# The plates are dealt in from below, one after another.
		var deal := exp(-maxf(0.0, _time - 0.25 - i * 0.07) * 9.0)
		_draw_plate(units[i], Vector2((i - units.size()) * STEP - deal * 60.0, deal * 220.0))
	if guest:
		_draw_guest(Vector2(-units.size() * STEP - 196.0, 30.0 + exp(-maxf(0.0, _time - 0.6) * 9.0) * 220.0))


## No numbers: nothing can happen to a guest.
func _draw_guest(pos: Vector2) -> void:
	var up: float = _rise.get(guest.id, 0.0)
	pos.y -= 18.0 * up
	if up > 0.02:
		UiKit.shard(self, pos + Vector2(7, 7) * up, Vector2(180, 62), Color(guest.color, up), UiKit.LEAN, 12)
	UiKit.shard(self, pos, Vector2(180, 62), Color(UiKit.INK, 0.92), UiKit.LEAN, 12)
	UiKit.shard(self, pos, Vector2(7, 62), guest.color)
	if _faces.get(guest.id):
		draw_texture_rect(_faces[guest.id], Rect2(pos + Vector2(14, -10), Vector2(68, 68)), false)
	UiKit.text(self, pos + Vector2(88, 28), guest.name, 24, UiKit.PAPER)
	UiKit.text(self, pos + Vector2(84, 52), "GUEST", 18, guest.color)


func _draw_plate(u: BattleUnit, pos: Vector2) -> void:
	var s: Dictionary = shown[u.id]
	var up: float = _rise.get(u.id, 0.0)
	var down: bool = s.hp_to <= 0
	pos += Vector2(sin(_time * 70.0) * 9.0 * s.hit, -24.0 * up + 16.0 * s.down)
	if up > 0.02:
		UiKit.shard(self, pos + Vector2(8, 8) * up, PLATE, Color(u.color, up), UiKit.LEAN, 16)
	UiKit.shard(self, pos, PLATE, Color(UiKit.INK.lerp(UiKit.ALERT, s.hit * 0.8).lerp(UiKit.HEAL, s.heal * 0.55), 0.92), UiKit.LEAN, 16)
	# Signature colour runs down the leading edge.
	UiKit.shard(self, pos, Vector2(8, PLATE.y), u.color if not down else UiKit.ASH)
	var x := pos.x + 34.0
	if _faces.has(u.id):
		draw_texture_rect(_faces[u.id], Rect2(pos + Vector2(20, -14), Vector2(96, 96)), false, Color.WHITE if not down else Color(0.35, 0.35, 0.4))
		x = pos.x + 112.0
	UiKit.text(self, Vector2(x + 14, pos.y + 28), u.name, 22, UiKit.ASH if down else UiKit.PAPER)
	var low: bool = s.hp_to < u.max_hp * 0.3
	var hp_col := UiKit.ASH if down else (UiKit.ALERT.lerp(UiKit.PAPER, 0.5 + 0.5 * sin(_time * 6.0)) if low else UiKit.PAPER)
	UiKit.text(self, Vector2(x + 4, pos.y + 66), "DOWN" if down else str(roundi(s.hp)), 42, hp_col)
	UiKit.text(self, Vector2(pos.x + PLATE.x - 14, pos.y + 64), str(roundi(s.mp)), 26, Color(u.color, 1.0 if not down else 0.3), 2)
	var w := pos.x + PLATE.x - 26 - x
	UiKit.bar(self, Vector2(x, pos.y + 72), Vector2(w, 7), s.hp / u.max_hp, s.ghost / u.max_hp, UiKit.PAPER)
	UiKit.bar(self, Vector2(x - 2, pos.y + 82), Vector2(w, 4), s.mp / maxf(1.0, u.max_mp), 0.0, u.color)
	_draw_status(u, pos + Vector2(38, -20))


func _draw_status(u: BattleUnit, pos: Vector2) -> void:
	draw_status(self, u, pos)


## Buff arrows and ailment chips, shared with the enemy tag.
static func draw_status(ci: CanvasItem, u: BattleUnit, pos: Vector2) -> void:
	for stat: StringName in u.stages:
		var st: int = u.stages[stat]
		if st != 0:
			var col := UiKit.HEAL if st > 0 else UiKit.ALERT
			UiKit.shard(ci, pos + Vector2(-6, -14), Vector2(74, 26), Color(UiKit.INK, 0.9))
			UiKit.text(ci, pos + Vector2(4, 6), String(stat).left(3).to_upper(), 18, col)
			for i in absi(st):
				var tip := pos + Vector2(50 + i * 7, -5 if st > 0 else 5)
				var base := 9.0 if st > 0 else -9.0
				ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(4, base), tip + Vector2(-4, base)]), col)
			pos.x += 82
	if u.ailment:
		UiKit.shard(ci, pos + Vector2(-6, -14), Vector2(100, 26), UiKit.AILMENT_COLORS.get(String(u.ailment), UiKit.ASH))
		UiKit.text(ci, pos + Vector2(4, 6), String(u.ailment).to_upper(), 18, UiKit.INK)
