# MIN-HAPI: Labyrinths of the Multiverse

*The Pleiadian Wars — Adventures of the Wandering Spark*

A 3D arcade maze adventure in the manner of a turn-of-the-century console game,
made with Godot 4.7 (Compatibility renderer). You are Khepru, a small emanation
of the seven-armed Goddess Min-Hapi.

## Download

| Windows (64-bit) | macOS (Intel and Apple silicon) | Linux (x86_64) |
|:---:|:---:|:---:|
| [**Download .zip**](https://github.com/Lucifer1888616/min-hapi-labyrinths/raw/main/downloads/min-hapi-labyrinths-0.1.0-windows.zip) | [**Download .zip**](https://github.com/Lucifer1888616/min-hapi-labyrinths/raw/main/downloads/min-hapi-labyrinths-0.1.0-macos.zip) | [**Download .tar.gz**](https://github.com/Lucifer1888616/min-hapi-labyrinths/raw/main/downloads/min-hapi-labyrinths-0.1.0-linux.tar.gz) |

[How to start each one](downloads/README.md). The Windows and macOS builds have not been tested yet.

**Source version 0.2.0:** Worlds I and II are built; Worlds III–XII are not.
The downloads above are still 0.1.0 (World I only). See `documentation/DEVLOG.md` for exactly what exists.

## In this version

- World I, *Sanctuary of the Emerald Nile*: four stages, the Corrupted Scarab
  King, and a secret stage (find three Sacred Scarabs).
- World II, *Gardens of the Seven Arms*: four courts and the Thorn Sovereign.
- All seven powers of the Goddess, eight kinds of hunter, plates, blocks, gates,
  hidden walls, teleports, ice and overlapping realities.
- Classic Labyrinth, Endless Multiverse, Time Trial, Scarab Challenge, and local
  multiplayer for 2–4 (co-op, versus, chase).
- A labyrinth maker with validation, encyclopedia, gallery, high scores, three
  save slots, three difficulties, New Game+.
- Original generated models, textures, music and sound. No third-party game assets.

## Play

**[Watch the trailer](trailer/min-hapi-trailer.mp4)** (45 seconds).


| Action | Keyboard | Gamepad |
|---|---|---|
| Move | Arrows / WASD | D-pad / left stick |
| Shift reality (with the sixth hand) | Space / Enter | A |
| Turn camera | Q / E | Shoulders |
| Pause | Esc / P | Start |

Press a direction before a junction and Khepru takes the turn on arrival.
Saves are in Godot's user folder under `min_hapi_labyrinths`.

## From source

Open `project.godot` in Godot 4.7 and press F5.

```bash
python3 tools/build_stages.py   # regenerate stage JSON
python3 tools/make_audio.py     # regenerate music and effects (numpy, ffmpeg)
godot --headless --path . -s tools/export_models.gd   # .glb for Blender
tools/test.sh                   # rules, stages, models, interface
godot --headless --path . --export-release Linux      # or Windows, macOS
```

## Layout

| Path | Contents |
|---|---|
| `scripts/core/sim.gd` | Every game rule, with no rendering |
| `scripts/core/validator.gd` | Finds unfinishable stages |
| `scripts/core/` | Models, maze view, screens, editor |
| `scripts/ai/`, `camera/`, `save_system/` | Autoplayer and hunter models, camera, saves |
| `resources/stages/` | Stage definitions (JSON) |
| `documentation/` | Development log, canon notes, stage format |

## Box art

Front and back covers with a two-page print PDF are in `box-art/` (300 dpi, no
bleed; front 121 x 120 mm, back 151 x 118 mm with spines). To rebuild them
(needs a display, and Pillow):

```bash
godot --path . -s tools/box_renders.gd -- /tmp/box
godot --path . -s tools/box_shots.gd -- /tmp/box
python3 tools/box_art.py /tmp/box box-art
```
