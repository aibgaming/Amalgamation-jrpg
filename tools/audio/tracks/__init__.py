from . import battles as b, places as p

SONGS = {f.__name__: f for f in (
    b.battle, b.combat, b.battle_advantage, b.boss, b.boss_ovi, b.boss_partition, b.victory, b.game_over,
    p.title, p.menu, p.world_map, p.city_kilowatt, p.city_windrow, p.city_ochre, p.city_undertow,
    p.dungeon_kilowatt, p.dungeon_windrow, p.dungeon_ochre, p.dungeon_undertow, p.dungeon_seam,
    p.story_epilogue, p.story_tender, p.story_tension)}
