extends RefCounted
## Beta profiles use their own atomic save, falling back to legacy data read-only.
const Story = preload("res://game/campaign/chronicle.gd")
const Supplies = preload("res://game/campaign/supplies.gd")
const SUFFIX := "-campaign-v5b.cfg"
var path := ""
var entries: Array[Dictionary] = []
var saved := true
var selected := 0
var relay_best := 0.0

func _number(value: Variant, limit: float) -> float:
	if value is float or value is int:
		if is_finite(float(value)): return clampf(float(value), 0.0, limit)
	return 0.0

func load_profile(base: String) -> void:
	path = base.get_basename() + SUFFIX
	entries.clear()
	saved = true
	var cfg := ConfigFile.new()
	var demo := base.get_basename() + "-campaign-d2.cfg"
	var v4 := base.get_basename() + "-campaign-v4.cfg"
	var legacy := base.get_basename() + "-campaign-v3.cfg"
	var migrated := false
	for source in [path, path+".prev", demo, demo+".prev", v4, v4+".prev", legacy, legacy+".prev"]:
		if not FileAccess.file_exists(source): continue
		cfg = ConfigFile.new()
		# An empty file parses successfully; it must not eclipse a real backup.
		if cfg.load(source) == OK and cfg.has_section("profile") and cfg.has_section(Story.BOOK[0].id):
			migrated = source == legacy or source == legacy+".prev"
			break
		cfg.clear()
	for chapter in Story.BOOK:
		var part: String = chapter.id
		var flag: Variant = cfg.get_value(part, "done", false)
		var complete: bool = flag is bool and bool(flag)
		var e := {
			"unlocked":entries.is_empty() or entries.size() in [Story.MASTER_START, Story.COAST_START] or bool(entries[-1].completed),
			"completed":complete, "best":_number(cfg.get_value(part, "best", 0.0), 86400.0),
			"stars":int(_number(cfg.get_value(part, "stars", 0), 3.0)),
			"mask":int(_number(cfg.get_value(part, "mask", 0), 7.0)),
			"saved_gate":int(_number(cfg.get_value(part, "gate", 0), 128.0)),
			"seconds":_number(cfg.get_value(part, "time", 0.0), 86400.0),
			"supply":_supply(cfg.get_value(part, "supply", "")),
			"taken":int(_number(cfg.get_value(part, "taken", 0), 65535.0)),
			"falls":int(_number(cfg.get_value(part, "falls", 0), 100000.0))
		}
		if not e.unlocked:
			e.completed = false
			e.saved_gate = 0
		if e.saved_gate == 0:
			e.supply = ""
			e.taken = 0
		entries.append(e)
	relay_best = _number(cfg.get_value("profile", "relay_best", 0.0), 864000.0)
	selected = int(_number(cfg.get_value("profile", "selected", 0), entries.size() - 1))
	while selected > 0 and not entries[selected].unlocked: selected -= 1
	if migrated and entries[Story.RELAY_LENGTH].unlocked and entries[selected].saved_gate == 0:
		selected = Story.RELAY_LENGTH

func _supply(value: Variant) -> String:
	return String(value) if value is String and value in Supplies.ALL else ""

func count(index: int) -> int:
	var m := int(entries[index].mask)
	return (m & 1) + ((m >> 1) & 1) + ((m >> 2) & 1)

func total_clues(limit: int = 99) -> int:
	var n := 0
	for i in range(mini(limit, entries.size())): n += count(i)
	return n

func write() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "version", 6)
	cfg.set_value("profile", "relay_best", relay_best)
	cfg.set_value("profile", "selected", selected)
	for i in range(entries.size()):
		var part: String = Story.BOOK[i].id
		var e := entries[i]
		cfg.set_value(part, "done", bool(e.completed))
		cfg.set_value(part, "best", e.best)
		cfg.set_value(part, "mask", e.mask)
		cfg.set_value(part, "stars", e.stars)
		cfg.set_value(part, "gate", e.saved_gate)
		cfg.set_value(part, "time", e.seconds)
		cfg.set_value(part, "falls", e.falls)
		cfg.set_value(part, "supply", e.supply)
		cfg.set_value(part, "taken", e.taken)
	var temp := path + ".new"
	var previous := path + ".prev"
	saved = false
	if cfg.save(temp) != OK: return false
	if FileAccess.file_exists(path):
		var old := ConfigFile.new()
		if old.load(path) == OK and old.has_section("profile") and old.has_section(Story.BOOK[0].id):
			if FileAccess.file_exists(previous): DirAccess.remove_absolute(previous)
			if DirAccess.rename_absolute(path, previous) != OK: return false
		elif DirAccess.remove_absolute(path) != OK:
			return false
	saved = DirAccess.rename_absolute(temp, path) == OK
	if not saved and FileAccess.file_exists(previous):
		DirAccess.rename_absolute(previous, path)
	return saved
