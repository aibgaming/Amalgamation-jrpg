class_name PartyPicker
extends MenuScreen
## Chooses who fights in a test: up to four of everyone playable, in order.
## Open it with Menus.pick_party(on_done).

signal picked

var _ids: Array[StringName] = []
var _chosen: Array[StringName] = []
var _live: LivePortrait
var _swap := 1.0
var _shown: StringName


func _ready() -> void:
	super()
	_live = LivePortrait.new()
	add_child(_live)
	sections.hide()
	list.position = Vector2(290, 246)
	list.row_size = Vector2(640, 88)
	list.visible_rows = 7
	list.hovered.connect(_describe)


func open() -> void:
	_ids.assign(Db.ids(&"characters"))
	_chosen = GameState.active.duplicate()
	_accent = Db.character(_ids[0]).color
	_accent_to = _accent
	list.fill(_rows(), _ids.size())
	list.focus()


func _rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id in _ids:
		var m := GameState.member(id)
		var place := _chosen.find(id)
		rows.append({"label": m.def().name, "note": "LV %d   %s" % [m.level, String(m.weapon_type()).capitalize()],
			"right": "" if place < 0 else ("Leads" if place == 0 else "No. %d" % (place + 1)),
			"color": m.def().color, "face": Assets.splash(id, &"face")})
	rows.append({"label": "Start", "right": "%d of %d" % [_chosen.size(), Rules.PARTY_SIZE], "dim": _chosen.is_empty()})
	return rows


func _describe(i: int) -> void:
	if i >= _ids.size():
		hint = "Begin with this party." if not _chosen.is_empty() else "Pick at least one hero."
		if _shown == &"":
			_show(_ids[0])
		return
	hint = "Take them out of the party." if _ids[i] in _chosen else ("Add them to the party." if _chosen.size() < Rules.PARTY_SIZE else "The party is full. Take someone out first.")
	_show(_ids[i])
	_live.glance(1.0 - 2.0 * i / _ids.size())


func _show(id: StringName) -> void:
	if id != _shown:
		_shown = id
		_swap = 0.0
		_live.show_hero(id)
		_accent_to = Db.character(id).color


func _on_chosen(i: int) -> void:
	if i == _ids.size():
		GameState.set_active(_chosen)
		Audio.play_sfx(&"ui_confirm")
		picked.emit()
		return
	if _ids[i] in _chosen:
		_chosen.erase(_ids[i])
		Audio.play_sfx(&"ui_cancel")
	elif _chosen.size() < Rules.PARTY_SIZE:
		_chosen.append(_ids[i])
		Audio.play_sfx(&"ui_equip")
		_live.react("smile")
	else:
		Audio.play_sfx(&"ui_error")
		_say("Four at most")
		return
	list.fill(_rows(), i, false)
	_describe(i)


func _on_cancelled() -> void:
	closed.emit()


func _process(delta: float) -> void:
	super(delta)
	_swap = UiKit.damp(_swap, 1.0, 10.0, UiKit.real(delta))
	_live.pose(_mat, size, _swap)


func _draw() -> void:
	draw_title("Who fights?")
	draw_footer()
