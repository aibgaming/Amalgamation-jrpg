class_name ToastStack
extends Control
## Short notices that slide in on the left and leave by themselves.

const LIFE := 3.2

var _items: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func push(text: String, color: Color) -> void:
	_items.append({"text": text, "color": color, "t": 0.0, "y": float(_items.size())})
	if _items.size() > 5:
		_items.pop_front()


func _process(delta: float) -> void:
	if _items.is_empty():
		return
	UiKit.fit(self)
	delta = UiKit.real(delta)
	for i in _items.size():
		_items[i].t += delta
		_items[i].y = UiKit.damp(_items[i].y, i, 12.0, delta)
	_items = _items.filter(func(d: Dictionary) -> bool: return d.t < LIFE)
	queue_redraw()


func _draw() -> void:
	for d in _items:
		var enter := 1.0 - exp(-d.t * 12.0)
		var leave := clampf((d.t - LIFE + 0.3) / 0.3, 0.0, 1.0)
		var w := UiKit.text_width(d.text, 32) + 110
		var pos := Vector2(-30 - w * (1.0 - enter) - w * leave, 210 + d.y * 64)
		UiKit.shard(self, pos + Vector2(9, 7), Vector2(w, 50), d.color)
		UiKit.shard(self, pos, Vector2(w, 50), UiKit.INK)
		UiKit.text(self, pos + Vector2(66, 37), d.text, 32, UiKit.PAPER)
