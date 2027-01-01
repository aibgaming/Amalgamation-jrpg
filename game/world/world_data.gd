class_name WorldData
extends RefCounted
## Static facts about every place in the world.

const ORDER: Array[String] = ["kilowatt", "windrow", "ochre", "undertow", "seam"]

const PLACES := {
	"kilowatt": {
		"name": "Kilowatt", "tag": "The city that never pays its bill", "accent": Color("ff2f8e"), "second": Color("19e0ff"),
		"scene": "res://game/world/cities/kilowatt.tscn", "dungeon": "res://game/world/dungeons/substation_zero.tscn",
		"dungeon_name": "Substation Zero", "map": Vector2(20, 33), "unlock": "", "level": 1,
	},
	"windrow": {
		"name": "Windrow", "tag": "Everyone waves. Nobody asks.", "accent": Color("5fbf3a"), "second": Color("fff2c4"),
		"scene": "res://game/world/cities/windrow.tscn", "dungeon": "res://game/world/dungeons/hollow_granary.tscn",
		"dungeon_name": "Hollow Granary", "map": Vector2(33, 16), "unlock": "kilowatt_clear", "level": 9,
	},
	"ochre": {
		"name": "Ochre", "tag": "Mind the glass", "accent": Color("ff8a2a"), "second": Color("4b3bd6"),
		"scene": "res://game/world/cities/ochre.tscn", "dungeon": "res://game/world/dungeons/annealing_works.tscn",
		"dungeon_name": "The Annealing Works", "map": Vector2(65, 17), "unlock": "windrow_clear", "level": 17,
	},
	"undertow": {
		"name": "Undertow", "tag": "High tide at nine. Hold on to something.", "accent": Color("12c8c0"), "second": Color("ff7a66"),
		"scene": "res://game/world/cities/undertow.tscn", "dungeon": "res://game/world/dungeons/drowned_terminal.tscn",
		"dungeon_name": "Drowned Terminal", "map": Vector2(74, 44), "unlock": "ochre_clear", "level": 25,
	},
	"seam": {
		"name": "The Seam", "tag": "Every world, at once", "accent": Color("8a5cff"), "second": Color("ffffff"),
		"scene": "res://game/world/dungeons/the_seam.tscn", "dungeon": "",
		"dungeon_name": "The Seam", "map": Vector2(48, 31), "unlock": "undertow_clear", "level": 33,
	},
}

const WORLD_MAP := "res://game/world/map/world_map.tscn"

const SPEAKERS := {
	"ivo": ["Ivo", Color("ffd400")], "maren": ["Maren", Color("12c8c0")],
	"bram": ["Bram", Color("5fbf3a")], "samira": ["Samira", Color("ff4f5e")],
	"ovi": ["Ovi", Color("8a5cff")], "thole": ["Thole", Color("c9ccd4")], "elin": ["Small voice", Color("cfc2ff")],
	"narrator": ["", Color("ffffff")],
}

## Shown in the corner. First entry whose flag is NOT set is the current objective.
const OBJECTIVES := [
	["intro_done", "Open the parcel"],
	["met_maren", "Ask the diver by the canal about the night shift"],
	["kilowatt_clear", "Find the missing shift in Substation Zero"],
	["met_bram", "Travel to Windrow and find the orchard keeper"],
	["windrow_clear", "Open the Hollow Granary"],
	["met_samira", "Travel to Ochre and find the glassmaker"],
	["ochre_clear", "Shut down the Annealing Works"],
	["met_teo_trail", "Travel to Undertow and ask at the harbour"],
	["undertow_clear", "Board the ferry at the Drowned Terminal"],
	["ovi_clear", "Enter the Seam"],
	["game_clear", "Stop the Partition"],
]
