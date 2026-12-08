extends RefCounted

const FILE := "user://pearl_quest.cfg"
const SETTINGS := "settings"
const RECORDS := "best_seconds"

var _config := ConfigFile.new()
var _path: String


func _init(path: String = FILE) -> void:
	_path = path


func load_from_disk() -> void:
	_config = ConfigFile.new()
	if FileAccess.file_exists(_path) and _config.load(_path) != OK:
		_config = ConfigFile.new()


func volume(setting: String, fallback: float) -> float:
	var value: Variant = _config.get_value(SETTINGS, setting, fallback)
	if (value is float or value is int) and is_finite(float(value)):
		return clampf(float(value), 0, 100)
	return fallback


func motion_enabled() -> bool:
	var value: Variant = _config.get_value(SETTINGS, "motion", true)
	return value if value is bool else true


func set_setting(setting: String, value: Variant) -> void:
	_config.set_value(SETTINGS, setting, value)
	_save()


func best_time(stage: int) -> float:
	var value: Variant = _config.get_value(RECORDS, str(stage), -1.0)
	if (value is float or value is int) and is_finite(float(value)) and float(value) >= 0.0:
		return float(value)
	return -1.0


func record_clear(stage: int, elapsed: float) -> void:
	if stage <= 0 or not is_finite(elapsed) or elapsed < 0.0:
		return
	var previous := best_time(stage)
	if previous < 0.0 or elapsed < previous:
		_config.set_value(RECORDS, str(stage), elapsed)
		_save()


func _save() -> void:
	var result := _config.save(_path)
	if result != OK:
		push_warning("Could not save Pearl Quest settings or records: %s" % error_string(result))
