# Balloon Rivals — Exported Models

53 models exported from Balloon Rivals v2.20.0 using the game's own Luau builders.

## Formats

- `rbxmx/` — XML models (readable text, opens in Studio)
- `rbxm/` — binary models (smaller, standard Roblox model format)

Both folders contain the same 53 models. Use whichever you prefer; Studio opens both.

## Contents

| Folder | Count | Models |
| --- | --- | --- |
| `Maps` | 19 | Garden, Sakura, Fjord, Ruins, Volcano, Docks, Mines, Sands, Basalt, Glade, Dino, Wall, ReefRelay, Stormbreak, NeonSwitchyard, RooftopRally, Emberworks, Moonwell, ArenaTemplate |
| `Towers` | 11 | Bolt, Boom, Chill, Sniper, Tesla, Venom, Blaster, Farm, Idol, Tide, Skywing (Classic skin) |
| `Heroes` | 6 | Ember, Glacier, Nyx, Orbit, Terra, Volt |
| `Balloons` | 17 | Red through DDT, one per enemy tier |

Map models total 12,429 parts. Towers are 713 parts, heroes 391 parts, balloons 92 parts.

## How to import

1. Open Roblox Studio.
2. **Insert** tab → **Model from File…** (or drag the file into the 3D viewport).
3. For a map, move it to the origin if needed; map models are already positioned around their arena centers.

## Notes

- Models are made of anchored, non-colliding `Part` instances — no scripts, meshes, or external assets.
- Runtime models (towers, heroes, balloons) are exported at the origin.
- The `.rbxm` files keep custom attributes (`Kind`, `Side`, `TowerId`, `Hero`, etc.). XML builds have the `AttributesSerialize` blob removed because XML 1.0 cannot represent its control characters.
- Names and gameplay are inspired by Bloons TD; treat the models as fan project assets.
- Source place: `../01 Latest Build - Balloon Rivals v2.20/BalloonRivals/BalloonRivals.rbxlx`
