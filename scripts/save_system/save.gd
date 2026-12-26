extends Node
## Three save slots plus shared high-score tables, all local JSON.

const VERSION := 1
var slot := 0
var data: Dictionary = blank()

static func blank() -> Dictionary:
	return {"version": VERSION, "difficulty": "guardian", "stages": {}, "scarabs": {},
		"lore": [], "crystals": 0, "skin": 0, "ng_plus": 0, "played": 0.0, "total_score": 0,
		"seen": []}

func path(i: int) -> String:
	return "user://save%d.json" % (i + 1)

func read_slot(i: int) -> Dictionary:
	var f := FileAccess.open(path(i), FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not d is Dictionary:
		return {}
	var out := blank()
	for k in out:
		if d.has(k):
			out[k] = d[k]
	return out

func use_slot(i: int) -> void:
	slot = i
	var d := read_slot(i)
	data = d if not d.is_empty() else blank()

func write() -> void:
	var tmp := path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp, path(slot))

func erase(i: int) -> void:
	if FileAccess.file_exists(path(i)):
		DirAccess.remove_absolute(path(i))

## Returns the rating (1-3 ankhs) for a finished stage and stores the best.
func record(id: String, time: float, score: int, deaths: int, par: float, scarab: bool) -> int:
	var rating := 1
	if deaths == 0:
		rating += 1
	if time <= par:
		rating += 1
	var old: Dictionary = data.stages.get(id, {})
	data.stages[id] = {
		"rating": maxi(rating, int(old.get("rating", 0))),
		"score": maxi(score, int(old.get("score", 0))),
		"time": minf(time, float(old.get("time", 1e9))),
	}
	if scarab:
		data.scarabs[id] = true
	data.total_score = int(data.total_score) + score
	write()
	return rating

func done(id: String) -> bool:
	return data.stages.has(id)

func scores(table: String) -> Array:
	var f := FileAccess.open("user://scores.json", FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d.get(table, []) if d is Dictionary else []

func add_score(table: String, name: String, value: float, low_wins := false) -> void:
	var all := {}
	var f := FileAccess.open("user://scores.json", FileAccess.READ)
	if f != null:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			all = d
		f.close()
	var list: Array = all.get(table, [])
	list.append({"name": name, "value": value})
	list.sort_custom(func(a, b): return a.value < b.value if low_wins else a.value > b.value)
	all[table] = list.slice(0, 8)
	var out := FileAccess.open("user://scores.json", FileAccess.WRITE)
	if out != null:
		out.store_string(JSON.stringify(all, "\t"))
