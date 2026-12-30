# Stage format

JSON: `id`, `name`, `theme` (nile, temple, garden, sanctum, throne, grove, moon), `music`
(title, sanctuary, temple, garden, sanctum, boss), `par` seconds, `rows`
(equal-length strings, at most 64x64). Optional: `intro`/`outro`
(`[{"who","text"}]`), `mode` ("classic"/"multi"), `boss_ankhs` (`[[x,y]]`), `boss_anchors` (one `[[x,y]]` list per later phase),
`cameras` (`[{"rect":[x,y,w,h],"pitch":1.1,"dist":14}]`).

Open edges wrap to the opposite side.

| Char | Meaning | Char | Meaning |
|---|---|---|---|
| `#` | wall | `.` | Logos Spark |
| space | floor | `K` | start (up to four) |
| `E` | exit | `A` | Radiant Ankh |
| `L` | lotus | `S` | scarab |
| `C` | crystal | `F` | Black Cube fragment |
| `X` | block | `P`/`G` | plate / gate, pair A |
| `Q`/`H` | plate / gate, pair B | `O` | teleport (two or more) |
| `W` | illusory wall | `T` | thorns |
| `~` | sacred fire | `_` | ice |
| `V` | shifting wall | `a`/`b` | walls of reality A / B |
| `Z` | cage | `N` | black anchor |
| `Y` | sun obelisk | `k` / `t` | Scarab King / Thorn Sovereign |
| `c z v m` | Crimson, Azure, Violet, Amber | `g s e w` | Guard, Sphere, Echo, Watcher |
| `1`–`7` | the hand granting that power | | |

The validator rejects unreachable collectibles or exits, gates without plates,
plates no block can reach, sealed or crowding enemy spawns, and lone teleports.
It treats moving walls as passable.
