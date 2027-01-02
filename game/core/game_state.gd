extends Node
## The current playthrough: party, inventory, money, story progress.

var members: Dictionary = {}                 ## character id -> PartyMember
var active: Array[StringName] = []           ## battle order; first is the field leader
var guest: StringName                        ## fights beside the party without a place in it
var inventory: Dictionary = {}               ## item/weapon/gear id -> count
var money := 0
var chapter := 1
var flags: Dictionary = {}
var unlocked_locations: Array[StringName] = []
var defeated: Dictionary = {}                ## spawn id -> true
var location: StringName
var play_seconds := 0.0


func _ready() -> void:
	new_game()


func _process(delta: float) -> void:
	play_seconds += delta


## Every hero can be used until the story starts, so every part of the game can be tested.
func new_game() -> void:
	members.clear()
	active.clear()
	guest = &""
	inventory.clear()
	flags.clear()
	defeated.clear()
	unlocked_locations.clear()
	money = 300
	location = &""
	play_seconds = 0.0
	for id: StringName in Db.ids(&"characters"):
		members[id] = PartyMember.create(id)
		if active.size() < Rules.PARTY_SIZE:
			active.append(id)
	add_item(&"potion", 5)
	add_item(&"ether", 2)
	add_item(&"revive", 1)
	set_chapter(1)
	Events.party_changed.emit()


# --- Party ---

func member(id: StringName) -> PartyMember:
	return members.get(id)


func active_members() -> Array[PartyMember]:
	var out: Array[PartyMember] = []
	for id in active:
		out.append(members[id])
	return out


func leader_id() -> StringName:
	return active[0]


func set_leader(id: StringName) -> void:
	if id in active:
		active.erase(id)
		active.push_front(id)
		Events.field_leader_changed.emit(id)
		Events.party_changed.emit()


## True when the player may put this hero in the party: always before the story starts,
## then once they join or dev mode adds them.
func has_joined(id: StringName) -> bool:
	return not flag(&"story_started") or id == members.keys()[0] \
		or flag(StringName("join_" + id)) or flag(StringName("dev_" + id))


## Everyone the player may use now: the active party in order, then the reserve.
func roster() -> Array[StringName]:
	var out := active.duplicate()
	for id: StringName in members:
		if id not in out and has_joined(id):
			out.append(id)
	return out


## Matches the party to the story: drops heroes who have not joined and fills free places.
func sync_party() -> void:
	var next: Array[StringName] = []
	for id in roster():
		if has_joined(id) and id != guest and next.size() < Rules.PARTY_SIZE:
			next.append(id)
	set_active(next)


## Sets the active party, leader first. Repeats and anyone past the last place are ignored.
func set_active(ids: Array[StringName]) -> void:
	var next: Array[StringName] = []
	for id in ids:
		if members.has(id) and id not in next and next.size() < Rules.PARTY_SIZE:
			next.append(id)
	if next.is_empty() or next == active:
		return
	var old_leader: StringName = active[0] if active else &""
	active = next
	if guest in active:
		guest = &""
	if active[0] != old_leader:
		Events.field_leader_changed.emit(active[0])
	Events.party_changed.emit()


## Trades two places, within the party or between the party and the reserve.
func swap(a: StringName, b: StringName) -> void:
	if a == b or a not in roster() or b not in roster():
		return
	var next := active.duplicate()
	for i in next.size():
		next[i] = b if active[i] == a else (a if active[i] == b else active[i])
	set_active(next)


## Starts a guest's visit, or ends it with an empty id. Guests are brought up to the
## party's level and rested. A hero already in the party cannot be a guest.
func set_guest(id: StringName) -> void:
	if id == guest or id in active or (id and not members.has(id)):
		return
	guest = id
	if id:
		catch_up(member(id))
	Events.party_changed.emit()


func guest_member() -> PartyMember:
	return members.get(guest)


## Raises a hero to the party's level and rests them. Late in the game they also bring better gear.
func catch_up(m: PartyMember) -> void:
	if m.level < party_level():
		m.set_level(party_level())
	var d := m.def()
	if m.level < Rules.LATE_JOIN_LEVEL:
		m.restore()
		return
	if d.join_weapon and m.weapon == d.start_weapon:
		m.weapon = d.join_weapon
	if d.join_armor and m.armor == d.start_armor:
		m.armor = d.join_armor
	m.restore()


func party_level() -> int:
	var total := 0
	for m in active_members():
		total += m.level
	return roundi(float(total) / maxi(1, active.size()))


## Everyone gets full XP, including fallen and benched members, scaled per
## enemy by the level gap. `kills` entries are {xp, level}. Heroes the player has not
## met yet gain it quietly, so they never join far behind.
## Returns [{id, xp, old_level, new_level, skills}] for the roster and the guest.
func award_xp(kills: Array) -> Array:
	var report := []
	for m: PartyMember in members.values():
		var gained := 0
		for k in kills:
			gained += maxi(1, roundi(k.xp * Formulas.xp_scale(m.level, k.level)))
		var old := m.level
		var learned := m.add_xp(gained)
		if not has_joined(m.id) and m.id != guest:
			continue
		report.append({"id": m.id, "xp": gained, "old_level": old, "new_level": m.level, "skills": learned})
		if m.level > old:
			Events.member_leveled_up.emit(m.id, old, m.level, learned)
	Events.xp_awarded.emit(report)
	Events.party_changed.emit()
	return report


func restore_party() -> void:
	for m: PartyMember in members.values():
		m.restore()
	Events.party_changed.emit()


## Defeat is gentle: everyone wakes at half health.
func recover_from_defeat() -> void:
	for m: PartyMember in members.values():
		m.hp = maxi(m.hp, ceili(m.max_hp() * 0.5))
	Events.party_changed.emit()


# --- Inventory ---

func item_count(id: StringName) -> int:
	return inventory.get(id, 0)


func add_item(id: StringName, count := 1) -> void:
	set_item_count(id, item_count(id) + count)


func remove_item(id: StringName, count := 1) -> bool:
	if item_count(id) < count:
		return false
	set_item_count(id, item_count(id) - count)
	return true


func set_item_count(id: StringName, count: int) -> void:
	count = clampi(count, 0, 99)
	if count == 0:
		inventory.erase(id)
	else:
		inventory[id] = count
	Events.inventory_changed.emit(id, count)


## Owned ids that belong to a Db table: items, weapons or gear.
func owned(table: StringName) -> Array:
	return inventory.keys().filter(func(id): return Db.has_def(table, id))


## Equips from the inventory and returns the old piece to it. An empty id unequips.
func equip(character_id: StringName, slot: StringName, id: StringName) -> bool:
	var m := member(character_id)
	if id:
		if item_count(id) < 1:
			return false
		if slot == &"weapon":
			if not Db.has_def(&"weapons", id) or not m.can_equip(id):
				return false
		elif not Db.has_def(&"gear", id) or Db.gear(id).slot != slot:
			return false
		remove_item(id)
	var old: StringName = m.get(slot)
	m.set(slot, id)
	if old:
		add_item(old)
	m.clamp_vitals()
	if slot == &"weapon":
		Events.field_weapon_changed.emit(character_id, id)
	Events.party_changed.emit()
	return true


## Uses a healing item outside battle. Party-wide items ignore `target`. Returns
## false, and keeps the item, when it would do nothing. Battles apply
## ItemDef themselves because of ailments and skill items.
func use_item(id: StringName, target: PartyMember) -> bool:
	var d := Db.item(id)
	if d.kind != &"consumable" or d.skill or item_count(id) < 1:
		return false
	var targets: Array = active_members() if d.target == &"all_allies" else [target]
	var changed := 0
	for m: PartyMember in targets:
		if m.is_alive() == d.revive:
			continue
		changed += m.change_hp(d.hp + ceili(m.max_hp() * d.hp_percent / 100.0))
		changed += m.change_mp(d.mp + ceili(m.max_mp() * d.mp_percent / 100.0))
	if changed == 0:
		return false
	remove_item(id)
	Events.party_changed.emit()
	return true


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	Events.money_changed.emit(money)


# --- Story and world ---

func set_flag(flag: StringName, value: Variant = true) -> void:
	flags[flag] = value
	if value and flag.begins_with("join_"):
		var id := StringName(flag.trim_prefix("join_"))
		if id == guest:
			guest = &""
		if members.has(id) and id not in active:
			catch_up(member(id))
	Events.flag_changed.emit(flag, value)


func flag(key: StringName, default: Variant = false) -> Variant:
	return flags.get(key, default)


func set_chapter(value: int) -> void:
	chapter = maxi(1, value)
	for id: StringName in Db.ids(&"locations"):
		if Db.location(id).unlock_chapter <= chapter:
			unlock_location(id)
	Events.chapter_changed.emit(chapter)


func unlock_location(id: StringName) -> void:
	if id not in unlocked_locations:
		unlocked_locations.append(id)
		Events.location_unlocked.emit(id)


func mark_defeated(spawn_id: StringName) -> void:
	if spawn_id:
		defeated[spawn_id] = true


func is_defeated(spawn_id: StringName) -> bool:
	return defeated.has(spawn_id)


## Regular enemies come back after resting or fast travel; bosses should use flags.
func respawn_enemies() -> void:
	defeated.clear()


# --- Saving ---

func to_dict() -> Dictionary:
	return {
		"members": members.values().map(func(m): return m.to_dict()),
		"active": active, "guest": guest, "inventory": inventory, "money": money, "chapter": chapter,
		"flags": flags, "unlocked_locations": unlocked_locations,
		"defeated": defeated.keys(), "location": location, "play_seconds": play_seconds,
	}


func from_dict(d: Dictionary) -> void:
	members.clear()
	for entry in d.members:
		if Db.has_def(&"characters", StringName(entry.id)):
			members[StringName(entry.id)] = PartyMember.from_dict(entry)
	# Characters added to the game after this save was made.
	for id: StringName in Db.ids(&"characters"):
		if not members.has(id):
			members[id] = PartyMember.create(id)
	active.clear()
	for id in d.active:
		if members.has(StringName(id)):
			active.append(StringName(id))
	guest = StringName(d.get("guest", ""))
	inventory.clear()
	for id in d.inventory:
		inventory[StringName(id)] = int(d.inventory[id])
	money = int(d.money)
	flags.clear()
	for k in d.flags:
		flags[StringName(k)] = d.flags[k]
	unlocked_locations.clear()
	for id in d.unlocked_locations:
		unlocked_locations.append(StringName(id))
	defeated.clear()
	for id in d.defeated:
		defeated[StringName(id)] = true
	location = StringName(d.location)
	play_seconds = float(d.play_seconds)
	set_chapter(int(d.chapter))
	Events.party_changed.emit()
	Events.money_changed.emit(money)
