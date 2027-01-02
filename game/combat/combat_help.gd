class_name CombatHelp
extends CanvasLayer
## Controls for the test arena as key caps. Folds into a small tab after a while, or with H.

const FOLD_AFTER := 14.0
const ROW := 46.0
const ROWS: Array = [
	["Light attack", &"attack_light"], ["Heavy attack", &"attack_heavy"], ["Jump", &"jump"],
	["Dodge", &"dodge"], ["Guard, parry", &"guard"], ["Grapple", &"grapple"],
	["Deathblow, battle", &"engage"], ["Lock on", &"lock_on"], ["Next weapon", &"weapon_next"],
	["Walk", &"walk"], ["Choose character", &"map"], ["Add enemy", "5 - 0"], ["Reset", "Back"],
]

## Kept over resets, so it stays folded once folded.
static var folded := false

var _canvas: Control
var _open := 0.0
var _seen := 0.0


func _ready() -> void:
	layer = 4
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_panel)
	add_child(_canvas)
	UiKit.fit(_canvas)
	get_viewport().size_changed.connect(func() -> void: UiKit.fit(_canvas))


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_H:
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	folded = not folded
	# Opened by hand, it stays until it is closed by hand.
	_seen = -INF
	Audio.play_sfx(&"ui_close" if folded else &"ui_open")


func _process(delta: float) -> void:
	var real := UiKit.real(delta)
	_seen += real
	if _seen > FOLD_AFTER:
		folded = true
		_seen = -INF
	_open = UiKit.damp(_open, 0.0 if folded else 1.0, 11.0, real)
	_canvas.queue_redraw()


func _draw_panel() -> void:
	var tab := Vector2(34, 30)
	UiKit.shard(_canvas, tab + Vector2(-60, 5), Vector2(270, 50), UiKit.ALERT)
	UiKit.shard(_canvas, tab + Vector2(-60, 0), Vector2(264, 50), UiKit.INK)
	var after := _cap(tab + Vector2(-8, 4), "H", 1.0)
	UiKit.text(_canvas, Vector2(after + 12, tab.y + 36), "Controls", 28, UiKit.PAPER)
	for i in ROWS.size():
		# Rows slide in one after another from the left.
		var t := clampf(_open * (1.0 + ROWS.size() * 0.09) - i * 0.09, 0.0, 1.0)
		if t < 0.02:
			continue
		var at := Vector2(26.0 - (1.0 - t) * 90.0, 98.0 + i * ROW)
		UiKit.shard(_canvas, at + Vector2(-40, 0), Vector2(372, ROW - 6), Color(UiKit.INK, 0.72 * t))
		var key: Variant = ROWS[i][1]
		var end := _cap(at, Controls.label(key) if key is StringName else String(key), t)
		UiKit.text(_canvas, Vector2(maxf(end + 14, at.x + 104), at.y + 29), ROWS[i][0], 25, Color(UiKit.PAPER, t))


## A key cap with a lip underneath. Returns where it ends.
func _cap(at: Vector2, label: String, alpha: float) -> float:
	var wide := maxf(40.0, UiKit.text_width(label, 23) + 22.0)
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(7)
	box.bg_color = Color(UiKit.ASH.darkened(0.25), alpha)
	_canvas.draw_style_box(box, Rect2(at + Vector2(0, 5), Vector2(wide, 34)))
	box.bg_color = Color(UiKit.PAPER, alpha)
	_canvas.draw_style_box(box, Rect2(at + Vector2(0, 1), Vector2(wide, 33)))
	UiKit.text(_canvas, at + Vector2(wide * 0.5, 26), label, 23, Color(UiKit.INK, alpha), 1)
	return at.x + wide
