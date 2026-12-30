# Development log

## 0.2.0 — World II, Gardens of the Seven Arms

- Four courts (two seals and teleports; cages and thorns; hidden walls and fire;
  two realities and anchors) and the Thorn Sovereign, who plants brambles and is
  exposed only when every anchor is broken.
- Frightened hunters are now solid blue with their eyes kept.
- Tested as World I was: the autoplayer finishes the courts without hunters and
  beats the Sovereign while invulnerable. Balance is untested.
- World II uses the existing garden, sanctum and boss music.
- The test script now fails when a check fails.

## 0.1.0 — World I vertical slice

### Done and tested (`tools/test.sh`)
- Rules: buffered turning, pushing, plates/gates, the seven powers, hunters,
  lotus shield, teleports, ice, shifting walls.
- Every campaign, secret and classic stage is finished by an autoplayer through
  the real rules **with hunters removed**. The boss is beaten by the autoplayer
  **while invulnerable**. This proves stages can be completed, not that they are
  balanced.
- 20 endless mazes generate and validate.
- Min-Hapi has seven arms whose hands stay apart while animating; triangle
  budgets measured (Min-Hapi 3840, Khepru 1914, hunters 600–900, King 1504).
- Interface run: menus, slot save/reload, story progression, each mode, editor.
- The exported Linux build loads and runs all eight stages.

### Not yet built
- Worlds III–XII and eleven of the twelve bosses named in the brief. Boss Rush (needs more bosses).
- Ice and teleports exist as mechanics but have no campaign stage. Moving
  platforms and gravity switching do not exist.
- Camera zones are supported by the format but no stage uses them; there is no
  automatic camera turning.
- The editor works only on one 19x15 slot and cannot set camera, lighting beyond
  theme, objectives or dialogue.
- Animation is procedural posing, not skeletal; `.glb` exports are static.
- Hidden cinematics: only the opening and the World I ending exist.

### Not verified
- No person has played it. Difficulty and feel are untested.
- Windows and macOS builds: exported, never run. Steam Deck: never run.
  The macOS app is ad-hoc signed and not notarised.
- Frame rate on real hardware (rendering load measured: up to ~500 draw calls,
  ~33k triangles).
- Physical gamepads and simultaneous keyboard multiplayer (keyboards may ghost).
- Music and effects have not been listened to; they were synthesised and checked
  only to exist and load.

### Known limitations
- Khepru exceeds the brief's 1,500-triangle figure for ordinary characters; the
  Scarab King is below the 2,000 suggested for bosses.
- Godot reports a few leaked objects when the game closes.

### Next
1. Playtest World I and tune speeds, radiance time and the boss.
2. World III (ice already works) with moving platforms.
