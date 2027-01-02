class_name WeaponDef
extends GameDef

var type: StringName = &"sword"
var power: int = 5
var element: StringName = &"physical"
var stats: Dictionary = {}           ## flat stat bonuses
var stamina_damage: float = 1.0      ## multiplier on enemy stamina drained
var price: int = 100
