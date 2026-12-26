#!/usr/bin/env python3
"""Writes resources/stages/*.json. Edit this file, not the JSON."""
import json, pathlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "resources" / "stages"

def say(who, text):
    return {"who": who, "text": text}

STAGES = [
 {"id": "w1s1", "name": "The Lotus Causeway", "theme": "nile", "music": "sanctuary", "par": 75,
  "power_note": "Radiance", "rows": [
  "###################",
  "#A.......#.......C#",
  "#.##.###.#.###.##.#",
  "#.................#",
  "#.##.#.#####.#.##.#",
  "#....#...#...#....#",
  "####.###.#.###.####",
  " ....#..c z..#.... ",
  "####.#.#####.#.####",
  "#........#........#",
  "#.##.###.#.###.##.#",
  "#..#.....K.....#..#",
  "##.#.#.#####.#.#.##",
  "#....#...#...#....#",
  "#A.......S.......E#",
  "###################"],
  "intro": [
   say("Min-Hapi", "Little spark, you are awake. The Nile Sanctuary has been folded into a labyrinth."),
   say("Min-Hapi", "Its Logos Sparks were scattered to hold it shut. Gather every one and the way opens."),
   say("Min-Hapi", "A Radiant Ankh turns the hunters to your mercy for a short while. Hold a turn early; Khepru will take it.")],
  "outro": [say("Min-Hapi", "One causeway remembers it is a road, and not a cage.")]},

 {"id": "w1s2", "name": "Hall of the River Stones", "theme": "temple", "music": "sanctuary", "par": 100,
  "power_note": "Plates and gates", "rows": [
  "###################",
  "#K....#.....#....A#",
  "#.###.#.###.#.###.#",
  "#.#.............#.#",
  "#.#.##.#####.##.#.#",
  "#......#...#......#",
  "###.##.#.S.#.##.###",
  "#...##.##G##.##...#",
  "#.#.....   .....#.#",
  "#.####.#X#.#.####.#",
  "#......#P#.#......#",
  "#.###.##.#.##.###.#",
  "#L....z..c..m....E#",
  "###################"],
  "intro": [
   say("Min-Hapi", "River stones still answer the old seals. Push one onto a seal and its gate will yield."),
   say("Min-Hapi", "An Emerald Lotus will take a blow in your place.")],
  "outro": [say("Min-Hapi", "You moved what seemed immovable. It was only resting on conditions.")]},

 {"id": "w1s3", "name": "Garden of the Captive Ibis", "theme": "garden", "music": "garden", "par": 110,
  "power_note": "Compassion and Transformation", "rows": [
  "###################",
  "#C.....#...#.....A#",
  "#.####.#.#.#.####.#",
  "#.#Z.#...3...#.Z#.#",
  "#.##.#.#####.#.##.#",
  "#.....z.....c.....#",
  "#.###.##.#.##.###.#",
  " ...#....K....#... ",
  "#.#.#.##.#.##.#.#.#",
  "#.#...#..4..#...#.#",
  "#.###.#.###.#.###.#",
  "#.....T..v..T.....#",
  "#.###T###T###T###.#",
  "#A..#.S.#E#.F.#..L#",
  "###################"],
  "intro": [
   say("Min-Hapi", "Three of my hands open for you in this garden. Take the Hand of Compassion and the cages will answer."),
   say("Min-Hapi", "Take the Hand of Transformation and the choking reeds become a path.")],
  "outro": [say("Ibis", "We had forgotten the cage had a door."),
            say("Min-Hapi", "Compassion does not ask who deserves the key.")]},

 {"id": "w1s4", "name": "Sanctum of the Hidden Flame", "theme": "sanctum", "music": "sanctum", "par": 130,
  "power_note": "Discernment and Equilibrium", "rows": [
  "###################",
  "#K...#.....#.....A#",
  "#.##.#.###.#.###.##",
  "#.........2.......#",
  "#.##.##.###.##.##.#",
  "#..#.#...m...#.#..#",
  "##.#.#.##W##.#.#.##",
  "#....#.#SCF#.#....#",
  "#.##...#####...##.#",
  "#.#..#...c...#..#.#",
  "#.#.##.#.#.#.##.#.#",
  "#......#.5.#......#",
  "#~####.##.##.####~#",
  "#A~~~...z#v...~~~E#",
  "###################"],
  "intro": [
   say("Min-Hapi", "Not every wall here is a wall. The Eye of Discernment shows which."),
   say("Min-Hapi", "Sacred fire burns below. Take the Hand of Equilibrium before you walk in it.")],
  "outro": [say("Min-Hapi", "The Sanctum is quiet. Something beneath it is not. Go gently, Khepru.")]},

 {"id": "w1boss", "name": "The Corrupted Scarab King", "theme": "throne", "music": "boss", "par": 120,
  "power_note": "Boss", "boss_ankhs": [[1, 1], [17, 1]], "rows": [
  "####Y####Y####Y####",
  "YA...............AY",
  "#.##.##.#.#.##.##.#",
  "#.##.##.#.#.##.##.#",
  "Y........k........Y",
  "#.##.#.#####.#.##.#",
  "#....#...#...#....#",
  "#.##.###.#.###.##.#",
  "Y.................Y",
  "#.##.#.#.#.#.#.##.#",
  "#....#...#...#....#",
  "#.####.#.#.#.####.#",
  "YL.......K.......LY",
  "####Y####Y####Y####"],
  "intro": [
   say("Scarab King", "I ROLLED THE SUN. NOW I ROLL ONLY THE SAME DAY, AGAIN AND AGAIN."),
   say("Min-Hapi", "The Black Cube has bound him. Do not hate him. Sun obelisks stand in the outer wall. Draw his charge down a road that ends in one, then step aside."),
   say("Min-Hapi", "While he is dazed, touch him. Three times will break the seal.")],
  "outro": [
   say("Scarab King", "...Morning? It is a different morning."),
   say("Min-Hapi", "The seal was made, and so it could be unmade. Keep this Fragment of the Logos, little one."),
   say("Khepru", "( a bright sun-glyph )  ...Mo-ther?"),
   say("Min-Hapi", "Not quite. You arose with me, as a song arises with a singer. That is enough to love you.")]},

 {"id": "w1secret", "name": "The Twofold Court", "theme": "sanctum", "music": "sanctum", "par": 110,
  "power_note": "Continuity and Liberation (press Action to change realities)", "secret": True, "rows": [
  "###################",
  "#K.......6.......A#",
  "#.###.###.###.###.#",
  "#.....#.....#.....#",
  "#aaaaa#.###.#bbbbb#",
  "#.....#..7..#.....#",
  "#.###.##a#b##.###.#",
  "#...a....c....b...#",
  "#.#.###.#.#.###.#.#",
  "#N#.#S..bza..S#.#N#",
  "#.#.#.###.###.#.#.#",
  "#.......a.b.......#",
  "#.#####.###.#####.#",
  "#C.......E.......F#",
  "###################"],
  "intro": [
   say("Min-Hapi", "Two courts occupy one place. Take the Hand of Continuity, then press Action to pass between them."),
   say("Min-Hapi", "Black anchors pin this labyrinth. Only the Hand of Liberation can break them.")],
  "outro": [say("Min-Hapi", "Seven hands, and none of them holds you.")]},

 {"id": "classic1", "name": "Classic Labyrinth I", "theme": "nile", "music": "sanctuary", "par": 90,
  "mode": "classic", "rows": [
  "###################",
  "#........#........#",
  "#A##.###.#.###.##A#",
  "#.................#",
  "#.##.#.#####.#.##.#",
  "#....#...#...#....#",
  "####.### # ###.####",
  "####.#   c   #.####",
  "    .  #z m#  .    ",
  "####.# ##### #.####",
  "#........#........#",
  "#.##.###.#.###.##.#",
  "#A.#.....K.....#.A#",
  "##.#.#.#####.#.#.##",
  "#....#...#...#....#",
  "#.######.#.######.#",
  "#.................#",
  "###################"]},

 {"id": "arena1", "name": "Court of Four Lotuses", "theme": "garden", "music": "garden", "par": 90,
  "mode": "multi", "rows": [
  "###################",
  "#K.......#.......K#",
  "#.##.###.#.###.##.#",
  "#.....A.....A.....#",
  "#.##.#.##.##.#.##.#",
  "#....#...c...#....#",
  " .##...##.##...##. ",
  "#....#...z...#....#",
  "#.##.#.##.##.#.##.#",
  "#.....A..m..A.....#",
  "#.##.###.#.###.##.#",
  "#K.......#.......K#",
  "###################"]},
]

OUT.mkdir(parents=True, exist_ok=True)
for s in STAGES:
    widths = {len(r) for r in s["rows"]}
    assert len(widths) == 1, (s["id"], [len(r) for r in s["rows"]])
    (OUT / f"{s['id']}.json").write_text(json.dumps(s, indent=1) + "\n")
    print(s["id"], widths.pop(), len(s["rows"]))
