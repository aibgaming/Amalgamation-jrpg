# World

- `game/world/kit`: `WorldKit` batches low-poly geometry by material, `CityBase` runs a town, `DungeonBase`
  builds a dungeon from an ASCII plan (legend at the top of the file).
- `game/world/<city>`: each city and its dungeon. Override `_look()`, `_build()`, `_people()`.
- `game/world/map`: the pixel-art overworld. Art, walk mask and hero sprites come from
  `python3 tools/world/make_worldmap.py`; city positions come from `game/data/locations.json`.
- `game/world/story/<city>.json`: dialogue. A line is `{who, text}`; optional `flag`, `bgm`, `if`, `unless`, `choices`.
- `WorldBridge`: story flags and staged party joins. A flag named `join_<hero>` adds that hero once the
  story has started. Without `story_started`, the full party stays, for testing.
- Dungeons use `res://game/combat/player.tscn` and `field_enemy.tscn` when they exist, and simple stand-ins when they don't.
- Townsfolk: a `person()` or `crowd_looks` entry takes the `Townsfolk.make` keys plus `pose`, the clip played while standing.
- Screenshots (`person:3` as a view shows the third person from in front): `godot --path . --fixed-fps 60 res://tools/world/shoot.tscn -- windrow /tmp/w "" 0,50,0,-0.1,6`.

The story is in [story.md](story.md).
