# World

- `game/world/kit`: `WorldKit` batches low-poly geometry by material, `CityBase` runs a town, `DungeonBase`
  builds a dungeon from an ASCII plan (legend at the top of the file).
- `game/world/<city>`: each city and its dungeon. Override `_look()`, `_build()`, `_people()`.
- `game/world/map`: the pixel-art overworld. Art, walk mask and road mask come from
  `python3 tools/world/make_worldmap.py`, hero sprites from `make_map_heroes.py`; city positions come from `game/data/locations.json`.
- Fast travel: `WorldMap.ask_travel(id)` confirms, `travel(id)` sprints the party there along the roads, `enter(id)` zooms in.
  From a city, `WorldBridge.travel_map(here, target)` opens the map and sets off at once. Use `WorldBridge.travel` to change
  place behind the loading curtain; `go` swaps at once and is for tests.
- `game/world/story/<city>.json`: dialogue. A line is `{who, text}`; optional `flag`, `bgm`, `if`, `unless`, `choices`.
- `WorldBridge`: story flags and staged party joins. A flag named `join_<hero>` adds that hero once the
  story has started. Without `story_started`, the full party stays, for testing.
- Talking to a townsperson opens `TalkCamera`, a chest-up view that picks the side with nothing in the way. `SightLines` holds the city's
  drawn triangles for that test, since many props have no collider. People with a live portrait (heroes, Elin) keep the normal view.
- Dungeon rooms: `DungeonBase` gives every dungeon halftone walls (`hall.gdshader`), beams, a ceiling seen only from below,
  hanging lamps with a pool of light, and `motes()` and `spray()` for particles. Each dungeon sets `wall_color`, `shade_color` and
  `beam_color`, and builds its landmark in `_arena()`. Keep floors lighter than walls so fighters stand out.
- Dungeon walls are solid to 30 m. `_keep_inside()` puts the hero, and any enemy, back if they end up outside the rooms.
- Dungeons use `res://game/combat/player.tscn` and `field_enemy.tscn` when they exist, and simple stand-ins when they don't.
- Townsfolk: a `person()` or `crowd_looks` entry takes the `Townsfolk.make` keys plus `pose`, the clip played while standing.
- Screenshots (`person:3` as a view shows the third person from in front): `godot --path . --fixed-fps 60 res://tools/world/shoot.tscn -- windrow /tmp/w "" 0,50,0,-0.1,6`.

The story is in [story.md](story.md).

## Ending

`game/world/ending/ending.tscn` plays after the last boss (`Seam.after_clear`). It shows each city
as a `postcard` (a `CityBase` with no party, travel points or story), then supper in Windrow
(`sm_table` in `seam.json`), then the credits in `ending_credits.gd`. Confirm moves on and cancel
twice skips to the world map.

## Prologue

New game opens `game/world/prologue/prologue.tscn` (`MenuFlow.new_game`), then Kilowatt. It and the
ending extend `StoryReel` (`game/world/kit/story_reel.gd`), which has the camera, captions, name cards,
confirm to move on and cancel twice to skip. A town's `face_scene` is the automatic scene that plays
with the camera on the leader's face.
