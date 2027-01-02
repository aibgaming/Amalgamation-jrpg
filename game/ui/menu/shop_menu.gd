class_name ShopMenu
extends MenuScreen
## Buying and selling. Gear shows who can wear it and what they would gain.
## Open it with Menus.open_shop(title, stock).

const SECTIONS := ["Buy", "Sell", "Leave"]
const SELL_RATE := 0.5

var title := "Shop"
var stock: Array[StringName] = []
var _ids: Array[StringName] = []
## Who would get the most out of the highlighted thing.
var _who: PartyMember
var _live: LivePortrait
var _swap := 0.0


func _ready() -> void:
	super()
	_live = LivePortrait.new()
	add_child(_live)
	_suit(GameState.active_members()[0])


static func def_of(id: StringName) -> GameDef:
	for table: StringName in [&"items", &"weapons", &"gear"]:
		if Db.has_def(table, id):
			return Db.tables[table][id]
	return null


static func sell_price(id: StringName) -> int:
	return maxi(1, floori(def_of(id).price * SELL_RATE))


static func can_wear(m: PartyMember, id: StringName) -> bool:
	var d := def_of(id)
	return d is GearDef or (d is WeaponDef and m.can_equip(id))


static func worn(m: PartyMember, d: GameDef) -> StringName:
	return m.weapon if d is WeaponDef else (m.armor if d.slot == &"armor" else m.accessory)


## How much stronger a weapon or piece of gear would make someone.
static func gain(m: PartyMember, id: StringName) -> int:
	var d := def_of(id)
	var now := worn(m, d)
	if d is WeaponDef:
		return d.power - (Db.weapon(now).power if now else 0)
	return d.armor - (Db.gear(now).armor if now else 0)


## The hero in the party who gains most, or for medicine whoever is hurt worst.
static func best_for(id: StringName) -> PartyMember:
	var heroes := GameState.active_members()
	if def_of(id) is ItemDef:
		heroes.sort_custom(func(a: PartyMember, b: PartyMember) -> bool:
			return float(a.hp) / a.max_hp() < float(b.hp) / b.max_hp())
		return heroes[0]
	var best: PartyMember = null
	for m in heroes:
		if can_wear(m, id) and (best == null or gain(m, id) > gain(best, id)):
			best = m
	return best


static func can_sell(id: StringName) -> bool:
	var d := def_of(id)
	return d != null and not (d is ItemDef and d.kind == &"key")


func open(p_title: String, p_stock: Array[StringName]) -> void:
	title = p_title
	stock = p_stock.filter(func(id: StringName) -> bool: return def_of(id) != null)
	_accent = GameState.active_members()[0].def().color
	_accent_to = _accent
	list.hovered.connect(_describe)
	var rows: Array[Dictionary] = []
	for s: String in SECTIONS:
		rows.append({"label": s})
	sections.fill(rows)
	sections.focus()


func _on_section_hovered(_i: int) -> void:
	_fill(0)


func _enter_section() -> void:
	if sections.index == 2:
		closed.emit()
	else:
		super()


func _selling() -> bool:
	return sections.index == 1


func _fill(start: int, animate := true) -> void:
	_ids = []
	var rows: Array[Dictionary] = []
	if sections.index == 0:
		_ids = stock.duplicate()
	elif sections.index == 1:
		for id: StringName in GameState.inventory:
			if can_sell(id):
				_ids.append(id)
	for id in _ids:
		var owned := GameState.item_count(id)
		var price := sell_price(id) if _selling() else def_of(id).price as int
		rows.append({"label": def_of(id).name + ("  ×%d" % owned if owned > 0 else ""), "right": str(price), "glyph": _glyph(id),
			"dim": not _selling() and (price > GameState.money or owned >= 99)})
	list.visible_rows = floori(700.0 / list.step())
	list.fill(rows, start, animate)
	_describe(list.index)


func _glyph(id: StringName) -> String:
	var d := def_of(id)
	if d is WeaponDef:
		return String(d.type)
	if d is GearDef:
		return "armored" if d.slot == &"armor" else "light"
	return "heal" if (d as ItemDef).kind == &"consumable" else "magic"


func _describe(i: int) -> void:
	hint = def_of(_ids[i]).description if i < _ids.size() else ""
	if i < _ids.size():
		_suit(best_for(_ids[i]))
		_live.glance(1.0 - 2.0 * i / maxf(1.0, _ids.size() - 1))


func _suit(m: PartyMember) -> void:
	# When nobody can use it, whoever is there stays.
	if m == null or m == _who:
		return
	_who = m
	_swap = 0.0
	_accent_to = m.def().color


func _process(delta: float) -> void:
	super(delta)
	_swap = UiKit.damp(_swap, 1.0, 10.0, UiKit.real(delta))
	_live.cast(_who)
	_live.pose(_mat, size, _swap)


func _on_chosen(i: int) -> void:
	var id := _ids[i]
	if _selling():
		if GameState.remove_item(id):
			GameState.add_money(sell_price(id))
			Audio.play_sfx(&"ui_buy")
			_say("Sold %s" % def_of(id).name)
	else:
		GameState.add_money(-def_of(id).price)
		GameState.add_item(id)
		Audio.play_sfx(&"ui_buy")
		_say("Bought %s" % def_of(id).name)
		_live.react("smile")
	_fill(i, false)
	if list.rows.is_empty():
		_leave_list()


func _draw() -> void:
	draw_title(title)
	_draw_purse()
	if list.index < _ids.size():
		_draw_fit(_ids[list.index])
	draw_footer()


func _draw_purse() -> void:
	var text := "%d credits" % GameState.money
	var w := UiKit.text_width(text, 44) + 90
	UiKit.shard(self, Vector2(size.x - w - 50, 60), Vector2(w, 66), UiKit.INK, UiKit.LEAN, 14)
	UiKit.text(self, Vector2(size.x - 84, 109), text, 44, UiKit.PAPER, 2)


## One plate per hero: what the highlighted weapon or armor would change.
func _draw_fit(id: StringName) -> void:
	var d := def_of(id)
	if d is ItemDef:
		return
	var heroes := GameState.active_members()
	for i in heroes.size():
		var m := heroes[i]
		var p := Vector2(size.x - 500 - i * 24, 500 + i * 104)
		var fits := can_wear(m, id)
		UiKit.shard(self, p, Vector2(430, 86), UiKit.INK, UiKit.LEAN, 14)
		UiKit.shard(self, p, Vector2(9, 86), m.def().color)
		UiKit.text(self, p + Vector2(48, 38), m.def().name.get_slice(" ", 0), 32, UiKit.PAPER if fits else UiKit.ASH)
		var now := worn(m, d)
		if not fits:
			UiKit.text(self, p + Vector2(40, 70), "Cannot use", 24, UiKit.ASH)
			continue
		UiKit.text(self, p + Vector2(40, 70), def_of(now).name if now else "Nothing", 24, UiKit.ASH)
		var diff := gain(m, id)
		if now == id:
			UiKit.text(self, p + Vector2(412, 56), "Worn", 30, UiKit.PAPER, 2)
		elif diff != 0:
			UiKit.text(self, p + Vector2(412, 58), "%+d" % diff, 42, UiKit.HEAL if diff > 0 else UiKit.ALERT, 2)
