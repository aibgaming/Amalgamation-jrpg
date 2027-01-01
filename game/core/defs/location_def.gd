class_name LocationDef
extends GameDef

var kind: StringName = &"city"       ## city, dungeon, field
var biome: StringName                ## grass, desert, ocean, neopunk, ...
var scene: String                    ## res:// path of the location scene
var map_position: Array = [0, 0]     ## pixel position on the world map
var enemy_level: int = 1
var unlock_chapter: int = 1
var bgm: StringName
