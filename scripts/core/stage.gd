class_name Stage
extends RefCounted
## Loads and saves stage definitions (JSON). See documentation/STAGE_FORMAT.md.

enum T { FLOOR, WALL, ILLUSORY, THORN, HAZARD, GATE_A, GATE_B, PHASE_A, PHASE_B, ICE, OBELISK, SHIFT }

const TERRAIN := {
	"#": T.WALL, "W": T.ILLUSORY, "T": T.THORN, "~": T.HAZARD, "G": T.GATE_A, "H": T.GATE_B,
	"a": T.PHASE_A, "b": T.PHASE_B, "_": T.ICE, "Y": T.OBELISK, "V": T.SHIFT,
}
const ITEMS := {
	".": "spark", "A": "ankh", "S": "scarab", "L": "lotus", "C": "crystal", "F": "fragment",
	"Z": "cage", "N": "anchor",
	"1": "shrine1", "2": "shrine2", "3": "shrine3", "4": "shrine4",
	"5": "shrine5", "6": "shrine6", "7": "shrine7",
}
## Enemy spawn characters.
const ENEMIES := {
	"c": "crimson", "z": "azure", "v": "violet", "m": "amber",
	"g": "guard", "s": "sphere", "e": "echo", "w": "watcher",
}
const OTHER := " KEXPQOkt"
const POWER_NAMES := ["", "Radiance", "Discernment", "Compassion", "Transformation",
	"Equilibrium", "Continuity", "Liberation"]

var data: Dictionary = {}
var w := 0
var h := 0

static func legal_chars() -> String:
	var s := OTHER
	for k in TERRAIN: s += k
	for k in ITEMS: s += k
	for k in ENEMIES: s += k
	return s

static func from_dict(d: Dictionary) -> Stage:
	if not d.has("rows") or typeof(d.rows) != TYPE_ARRAY or d.rows.is_empty():
		return null
	var s := Stage.new()
	s.data = d
	s.h = d.rows.size()
	for r in d.rows:
		s.w = maxi(s.w, String(r).length())
	if s.w > 64 or s.h > 64:
		return null
	return s

static func load_file(path: String) -> Stage:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return Stage.from_dict(parsed)

func save_file(path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	return OK

func char_at(x: int, y: int) -> String:
	var r: String = data.rows[y]
	return r[x] if x < r.length() else "#"
