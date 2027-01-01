class_name ItemDef
extends GameDef

var kind: StringName = &"consumable" ## consumable, material, key
var target: StringName = &"one_ally"
var hp: int = 0
var mp: int = 0
var hp_percent: float = 0.0
var mp_percent: float = 0.0
var revive: bool = false
var cures: Array = []                ## ailments removed
var skill: StringName                ## skill cast for free when used in battle
var price: int = 20
