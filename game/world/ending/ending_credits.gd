class_name EndingCredits
extends Control
## The credits: one page for each of the cast, torn in over the last, then the closing card.

const TURN := 0.6

var pages: Array[Dictionary] = [
	{"id": &"ivo", "name": "Ivo Tarn", "line": "Night courier. Still on time.", "role": "Concept and direction", "by": "AIB Gaming"},
	{"id": &"maren", "name": "Maren Sol", "line": "Runs the ferry with her brother. They argue about the timetable.", "role": "Story and world", "by": "Claude"},
	{"id": &"bram", "name": "Bram Ostrow", "line": "Orchard keeper. Returned the ladder.", "role": "Characters and animation", "by": "Claude"},
	{"id": &"samira", "name": "Samira Quill", "line": "Makes lenses for doctors. Only for doctors.", "role": "Music and sound", "by": "Claude"},
	{"id": &"elin", "name": "Elin", "line": "Has opinions about soup.", "role": "Combat and battles", "by": "Claude"},
	{"id": &"ovi", "name": "Ovi", "line": "Has a cat. Is allergic to it.", "role": "Art, menus and effects", "by": "Claude"},
	{"id": &"thole", "name": "Cassian Thole", "line": "Writes forty letters a week. Every one begins with sorry.", "role": "Made with", "by": "Godot and Blender"},
	{"id": &"", "time": 0.0},
]
var page := 0
## Kept here because drawing does not hold on to a texture.
var _art: Dictionary = {}
var _last := -1
var _t := 0.0
var _on := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit)
	UiKit.fit(self)


func start() -> void:
	for p in pages:
		if p["id"] != &"":
			_art[p["id"]] = Assets.splash(p["id"], &"splash")
	show()
	_on = true
	page = 0
	_last = -1
	_t = -0.3


func turn() -> void:
	_last = page
	page += 1
	_t = 0.0
	Audio.play_sfx(&"ui_move")


func _process(delta: float) -> void:
	if _on:
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
	var k := clampf(_t / TURN, 0.0, 1.0)
	if _last >= 0 and k < 1.0:
		_page(_last, 99.0, -pow(k, 3.0))
	_page(page, _t, 0.0)


func _page(i: int, t: float, leave: float) -> void:
	var p := pages[i]
	if p["id"] == &"":
		_closing(t)
		return
	var accent: Color = WorldData.SPEAKERS[String(p["id"])][1]
	var come := 1.0 - pow(1.0 - clampf(t / TURN, 0.0, 1.0), 4.0)
	# Once in, the art keeps drifting.
	var slide := (1.0 - come) * size.x * 1.1 + leave * size.x * 1.2 - t * 9.0 * (0.0 if t > 90.0 else 1.0)
	var tex: Texture2D = _art.get(p["id"])
	if tex:
		var h := size.y * 1.06
		var w := h * tex.get_width() / tex.get_height()
		var at := Vector2(size.x - w * 0.86 + slide, -size.y * 0.03)
		draw_texture_rect(tex, Rect2(at, Vector2(w, h)), false)
	var late := 1.0 - pow(1.0 - clampf((t - 0.25) / 0.5, 0.0, 1.0), 4.0)
	var x := -(1.0 - late) * 1200.0 + leave * 1400.0
	var who: String = p["name"]
	var ww := UiKit.text_width(who, 96)
	UiKit.rot(self, Vector2(x, 0), -0.045)
	UiKit.shard(self, Vector2(-60, size.y - 330), Vector2(ww + 250, 128), accent)
	UiKit.shard(self, Vector2(-60, size.y - 344), Vector2(ww + 236, 128), UiKit.PAPER)
	UiKit.text(self, Vector2(110, size.y - 246), who, 96, UiKit.INK)
	var line: String = p["line"]
	UiKit.shard(self, Vector2(-60, size.y - 208), Vector2(UiKit.text_width(line, 34) + 230, 58), UiKit.INK)
	UiKit.text(self, Vector2(120, size.y - 167), line, 34, UiKit.PAPER)
	UiKit.rot_end(self)
	# The credit itself, up on the left.
	var later := 1.0 - pow(1.0 - clampf((t - 0.45) / 0.5, 0.0, 1.0), 4.0)
	var x2 := -(1.0 - later) * 1000.0 + leave * 1400.0
	var bw := maxf(UiKit.text_width(p["role"], 38), UiKit.text_width(p["by"], 76)) + 90.0
	UiKit.shard(self, Vector2(70 + x2, 120), Vector2(bw, 172), Color(UiKit.INK, 0.94))
	UiKit.shard(self, Vector2(58 + x2, 120), Vector2(14, 172), accent)
	UiKit.text(self, Vector2(138 + x2, 176), p["role"], 38, accent)
	UiKit.text(self, Vector2(128 + x2, 258), p["by"], 76, UiKit.PAPER)


## Two printings of the title slide together until they line up, joined in gold.
func _closing(t: float) -> void:
	var come := clampf(t / 0.5, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.INK, come))
	var word := "AMALGAMATION"
	var px := 250
	px = int(px * minf(1.0, (size.x - 200) / UiKit.text_width(word, px)))
	var w := UiKit.text_width(word, px)
	var at := Vector2((size.x - w) * 0.5, size.y * 0.5 + 30)
	var apart := pow(1.0 - clampf((t - 0.3) / 1.6, 0.0, 1.0), 3.0)
	var gold := Color("ffdc73")
	UiKit.rot(self, Vector2(0, 40), -0.045)
	UiKit.text(self, at + Vector2(apart * 420, apart * 160 + 6), word, px, Color("8a5cff"))
	UiKit.text(self, at + Vector2(-apart * 420, -apart * 160), word, px, Color(UiKit.PAPER, come))
	var run := clampf((t - 1.7) / 0.9, 0.0, 1.0)
	if run > 0.0:
		UiKit.shard(self, Vector2(-80, at.y + 42), Vector2((size.x + 200) * run, 7), gold)
	var a := clampf((t - 2.4) * 1.6, 0.0, 1.0)
	UiKit.text(self, Vector2(size.x * 0.5, at.y + 112), "Thank you for playing", 46, Color(UiKit.PAPER, a), 1)
	UiKit.rot_end(self)
	var b := clampf((t - 3.4) * 1.5, 0.0, 1.0) * (0.7 + 0.3 * sin(t * 3.0))
	UiKit.text(self, Vector2(size.x * 0.5, size.y - 70), "The roads are open. Press confirm to walk them.", 30, Color(UiKit.ASH, b), 1)


func _fit() -> void:
	UiKit.fit(self)
