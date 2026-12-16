extends RefCounted

const FILE := "user://pearl_quest.cfg"
const SETTINGS := "settings"
const RECORDS := "best_seconds"

var _config := ConfigFile.new()
var _path: String
const STAGES := 4
var cleared_in_order := 0
var last_save_ok := true


func _init(path: String = FILE) -> void:
	_path = path


func load_from_disk() -> void:
	_config = ConfigFile.new()
	if FileAccess.file_exists(_path) and _config.load(_path) != OK:
		_config = ConfigFile.new()

	# Migrate existing personal bests only up to the first unfinished stage.
	cleared_in_order = 0
	var limit: Variant = _config.get_value("campaign", "cleared", STAGES)
	if not limit is int:
		limit = STAGES
	while cleared_in_order < mini(limit, STAGES) and best_time(cleared_in_order + 1) >= 0.0:
		cleared_in_order += 1


func volume(setting: String, fallback: float) -> float:
	var value: Variant = _config.get_value(SETTINGS, setting, fallback)
	if (value is float or value is int) and is_finite(float(value)):
		return clampf(float(value), 0, 100)
	return fallback


func motion_enabled() -> bool:
	var value: Variant = _config.get_value(SETTINGS, "motion", true)
	return value if value is bool else true


func set_setting(setting: String, value: Variant) -> void:
	if last_save_ok:
		load_from_disk()
	_config.set_value(SETTINGS, setting, value)
	_save()


func best_time(stage: int) -> float:
	var value: Variant = _config.get_value(RECORDS, str(stage), -1.0)
	if (value is float or value is int) and is_finite(float(value)) and float(value) >= 0.0:
		return float(value)
	return -1.0


func can_enter(stage: int) -> bool:
	return stage >= 1 and stage <= mini(STAGES, cleared_in_order + 1)


func record_clear(stage: int, elapsed: float, orange := -1, blue := -1) -> void:
	if stage < 1 or stage > STAGES or not is_finite(elapsed) or elapsed < 0.0:
		return
	# Another instance on this PC might have set a faster record.
	if last_save_ok:
		load_from_disk()
	if not can_enter(stage):
		return
	var previous := best_time(stage)
	if previous < 0.0 or elapsed < previous:
		_config.set_value(RECORDS, str(stage), elapsed)
	var section := "stage_%d" % stage
	_config.set_value(section, "last", elapsed)
	if orange >= 0 and blue >= 0 and orange + blue == Constants.PEARLS_REQUIRED:
		_config.set_value(section, "orange", orange)
		_config.set_value(section, "blue", blue)
	if stage == cleared_in_order + 1:
		cleared_in_order = stage
	_config.set_value("campaign", "cleared", cleared_in_order)
	_save()


func campaign() -> Dictionary:
	# The room caps this count at the shared progress. Preferences stay local.
	var result := {"cleared": cleared_in_order, "scores": []}
	for id in range(1, STAGES + 1):
		var section := "stage_%d" % id
		var best := best_time(id)
		var row := {"best": best, "last": best, "orange": -1, "blue": -1}
		var last: Variant = _config.get_value(section, "last", best)
		if (last is float or last is int) and is_finite(float(last)) and last >= 0:
			row.last = float(last)
		var a: Variant = _config.get_value(section, "orange", -1)
		var b: Variant = _config.get_value(section, "blue", -1)
		if a is int and b is int and a >= 0 and b >= 0 and a + b == Constants.PEARLS_REQUIRED:
			row.orange = a
			row.blue = b
		result.scores.append(row)
	return result


func _save() -> void:
	var result := _config.save(_path)
	last_save_ok = result == OK
	if not last_save_ok:
		push_warning("Could not save Pearl Quest settings or records: %s" % error_string(result))
