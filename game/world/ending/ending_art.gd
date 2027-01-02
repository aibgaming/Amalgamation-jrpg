class_name EndingArt
extends Control
## Everything drawn over a StoryReel's scenes: the ink sheet with a place's name that hides each
## change of scene, the caption slip and the skip note.

var accent := Color.WHITE
var skip_asked := false
var skip_note := "Press again to skip"
var _sheet := 1.0          ## 0 clear, 1 covered
var _opening := false
var _word := ""
var _line := ""
var _next_line := ""
var _line_a := 0.0
var _skip_a := 0.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit)
	UiKit.fit(self)


func cover(word: String) -> void:
	_opening = false
	if _sheet >= 1.0:
		_word = word
		_t = 0.0
		return
	_word = word
	_t = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_sheet", 1.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished


## Gives the name time to be read, then slides the sheet off.
func uncover() -> void:
	if _word != "":
		await get_tree().create_timer(maxf(0.0, 1.1 - _t)).timeout
	_opening = true
	var tw := create_tween()
	tw.tween_property(self, "_sheet", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func say(line: String) -> void:
	_next_line = line


func _process(delta: float) -> void:
	_t += delta
	if _line != _next_line:
		_line_a = move_toward(_line_a, 0.0, delta * 5.0)
		if _line_a <= 0.0:
			_line = _next_line
	else:
		_line_a = move_toward(_line_a, 1.0 if _line != "" else 0.0, delta * 2.6)
	_skip_a = move_toward(_skip_a, 1.0 if skip_asked else 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	if _line_a > 0.0:
		var e := 1.0 - pow(1.0 - _line_a, 3.0)
		var w := UiKit.text_width(_line, 40) + 170.0
		var at := Vector2(-60.0 - (1.0 - e) * w, size.y - 190.0)
		UiKit.shard(self, at + Vector2(14, 12), Vector2(w + 70, 78), accent)
		UiKit.shard(self, at, Vector2(w + 60, 78), UiKit.INK)
		UiKit.text(self, at + Vector2(150, 54), _line, 40, UiKit.PAPER)
	if _sheet > 0.0:
		_draw_sheet()
	if _skip_a > 0.0:
		var note := skip_note
		var w := UiKit.text_width(note, 28)
		var at := Vector2(size.x - (w + 110.0) * _skip_a, 48)
		UiKit.shard(self, at + Vector2(-10, 8), Vector2(w + 200, 52), accent)
		UiKit.shard(self, at, Vector2(w + 200, 52), UiKit.INK)
		UiKit.text(self, at + Vector2(46, 37), note, 28, UiKit.PAPER)


func _draw_sheet() -> void:
	var lean := size.y * 0.35
	var full := size.x + lean + 120.0
	# Comes in from the left and leaves to the right, with the accent on the moving edge.
	var x0 := -lean - 60.0 + (full * (1.0 - _sheet) if _opening else 0.0)
	var x1 := -lean - 60.0 + (full if _opening else full * _sheet)
	var edge := 46.0
	for k: Array in [[x0 - edge if _opening else x0, x1 if _opening else x1 + edge, accent], [x0, x1, UiKit.INK]]:
		draw_colored_polygon(PackedVector2Array([Vector2(k[0] + lean, 0), Vector2(k[1] + lean + 60, 0), Vector2(k[1] + 60, size.y), Vector2(k[0], size.y)]), k[2])
	if _word == "":
		return
	var a := clampf((_sheet - 0.45) * 2.2, 0.0, 1.0)
	var px := 210
	var word := _word.to_upper()
	var w := UiKit.text_width(word, px)
	var at := Vector2((size.x - w) * 0.5 + (1.0 - a) * (160.0 if _opening else -160.0) + _t * 14.0, size.y * 0.5 + 76)
	UiKit.rot(self, Vector2(0, 40), -0.05)
	UiKit.text(self, at + Vector2(14, 12), word, px, Color(accent, a))
	UiKit.text(self, at, word, px, Color(UiKit.PAPER, a))
	UiKit.rot_end(self)


func _fit() -> void:
	UiKit.fit(self)
