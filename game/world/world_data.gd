class_name WorldData
extends RefCounted
## World facts that are not in game/data: look, dungeon links, speakers and objectives.
## Names, scenes, music and unlocks come from Db.location().

const ORDER: Array[StringName] = [&"kilowatt", &"windrow", &"ochre", &"undertow", &"seam"]
const MAP_SIZE := Vector2(960, 640)

const PLACES := {
	&"kilowatt": {"ambience": &"amb_rain", "tag": "The city that never pays its bill", "accent": Color("ff2f8e"), "second": Color("19e0ff"), "dungeon": &"substation_zero"},
	&"windrow": {"ambience": &"amb_grassland", "tag": "Everyone waves. Nobody asks.", "accent": Color("5fbf3a"), "second": Color("fff2c4"), "dungeon": &"hollow_granary"},
	&"ochre": {"ambience": &"amb_desert", "tag": "Mind the glass", "accent": Color("ff8a2a"), "second": Color("ffe08a"), "dungeon": &"annealing_works"},
	&"undertow": {"ambience": &"amb_sea", "tag": "High tide at nine. Hold on to something.", "accent": Color("12c8c0"), "second": Color("ff9a86"), "dungeon": &"drowned_terminal"},
	&"seam": {"ambience": &"amb_seam", "tag": "Every world, at once", "accent": Color("8a5cff"), "second": Color("ffffff"), "dungeon": &""},
	&"substation_zero": {"ambience": &"amb_machinery", "tag": "Authorised shifts only", "accent": Color("ffd400"), "second": Color("19e0ff"), "city": &"kilowatt"},
	&"hollow_granary": {"tag": "Something is eating well", "accent": Color("d8b44a"), "second": Color("fff2c4"), "city": &"windrow"},
	&"annealing_works": {"ambience": &"amb_machinery", "tag": "No naked flames. Too late.", "accent": Color("ff5a2a"), "second": Color("ffd08a"), "city": &"ochre"},
	&"drowned_terminal": {"tag": "All services delayed", "accent": Color("12c8c0"), "second": Color("d8fff8"), "city": &"undertow"},
}

const SPEAKERS := {
	"ivo": ["Ivo", Color("ffd400")], "maren": ["Maren", Color("12c8c0")],
	"bram": ["Bram", Color("5fbf3a")], "samira": ["Samira", Color("ff4f5e")],
	"ovi": ["Ovi", Color("8a5cff")], "masked": ["Masked courier", Color("8a5cff")],
	"thole": ["Thole", Color("c9ccd4")], "elin": ["Small voice", Color("cfc2ff")],
	"narrator": ["", Color("ffffff")],
}

## Shopkeeper's prompt name -> [shop title, stock]. Their shop opens after they speak.
const SHOPS := {
	"Auntie Fuse": ["Auntie Fuse", [&"potion", &"ether", &"revive", &"remedy", &"volt_flask", &"signal_saber", &"rebar_pike", &"fire_door_axe", &"junction_fists", &"neon_shards", &"insulated_coat", &"spare_fuse", &"running_shoes"]],
	"Widow Pell": ["Pell's Stall", [&"potion", &"hi_potion", &"ether", &"revive", &"remedy", &"wind_flask", &"reedcutter", &"windmill_spear", &"orchard_king", &"millstone_knuckles", &"dew_shards", &"millers_mail", &"seed_locket", &"steel_toecaps"]],
	"the carpet seller": ["Carpets and Glass", [&"hi_potion", &"party_potion", &"ether", &"revive", &"remedy", &"fire_flask", &"glass_katana", &"sunstone_lance", &"obsidian_cleaver", &"kiln_gauntlets", &"desert_rose", &"mirrored_robe", &"glass_bead", &"reading_glasses"]],
	"the fishmonger": ["Catch of the Day", [&"hi_potion", &"full_potion", &"party_potion", &"hi_ether", &"revive", &"remedy", &"ice_flask", &"tideglass_edge", &"leviathan_spine", &"anchor_axe", &"pressure_gauntlets", &"sea_glass", &"hullplate", &"dry_match", &"grip_tape", &"lucky_ticket"]],
}

## The first entry whose flag is not set is the current objective.
const OBJECTIVES := [
	["intro_done", "Open the parcel"],
	["join_maren", "Ask the diver by the canal about the night shift"],
	["kilowatt_clear", "Find the missing shift in Substation Zero"],
	["kw_after_done", "Return to Kilowatt"],
	["join_bram", "Travel to Windrow and find the orchard keeper"],
	["windrow_clear", "Open the Hollow Granary"],
	["wr_after_done", "Return to Windrow"],
	["join_samira", "Travel to Ochre and find the glassmaker"],
	["ochre_clear", "Shut down the Annealing Works"],
	["oc_after_done", "Return to Ochre"],
	["ut_harbour", "Travel to Undertow and ask the harbourmaster"],
	["undertow_clear", "Board the ferry at the Drowned Terminal"],
	["ut_after_done", "Return to Undertow"],
	["ovi_clear", "Enter the Seam"],
	["game_clear", "Stop the Partition"],
]


static func accent(id: StringName) -> Color:
	return PLACES[id]["accent"]
