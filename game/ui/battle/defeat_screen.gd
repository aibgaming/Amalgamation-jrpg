class_name DefeatScreen
extends Control
## Quiet by design: retry at once, or wake up elsewhere.

signal chosen(what: String)

const OPTIONS := [["retry", "Try again"], ["leave", "Let go"]]

var _index := 0
var _open := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func open() -> void:
	_index = 0
	_open = 0.0
	show()


func handle(event: InputEvent) -> bool:
	if not visible:
		return false
	if UiInput.pressed(event, "up") or UiInput.pressed(event, "down"):
		_index = 1 - _index
	elif UiInput.pressed(event, "confirm", false) and _open > 0.6:
		_choose()
	elif event is InputEventMouse:
		var p := UiInput.at(self, event)
		for i in OPTIONS.size():
			if Rect2(_option_at(i), Vector2(360, 64)).has_point(p):
				_index = i
				if UiInput.clicked(event) and _open > 0.6:
					_choose()
				return true
		return false
	else:
		return false
	return true


func _choose() -> void:
	hide()
	chosen.emit(OPTIONS[_index][0])


func _option_at(i: int) -> Vector2:
	return Vector2(size.x * 0.5 - 170 - i * 20, size.y * 0.42 + 110 + i * 82)


func _process(delta: float) -> void:
	if visible:
		_open = UiKit.damp(_open, 1.0, 2.5, UiKit.real(delta))
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.INK, 0.88 * _open))
	var mid := size.y * 0.42
	UiKit.shard(self, Vector2(-80, mid + 30), Vector2((size.x + 160) * _open, 5), UiKit.ALERT)
	UiKit.text(self, Vector2(size.x * 0.5, mid), "LEFT OVER", 150, Color(UiKit.PAPER, _open), 1)
	for i in OPTIONS.size():
		var on := i == _index
		var p := _option_at(i)
		UiKit.shard(self, p, Vector2(360, 64), Color(UiKit.PAPER if on else UiKit.INK_SOFT, _open))
		UiKit.text(self, p + Vector2(188, 47), OPTIONS[i][1], 40, Color(UiKit.INK if on else UiKit.ASH, _open), 1)
