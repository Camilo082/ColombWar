extends RefCounted

const COUNT := 3
const VERSION := 1


static func read(path: String) -> Dictionary:
	for candidate in [path, path + ".bak", path + ".legacy"]:
		var config := ConfigFile.new()
		if config.load(candidate) != OK or not config.has_section("progress"):
			continue
		if not config.has_section("slots"):
			return {"config": config, "source": candidate, "legacy": true}
		var version: Variant = config.get_value("slots", "version", 0)
		if version is int and version > VERSION:
			return {"unsupported": true}
		if version == VERSION and _valid_slots(config):
			return {"config": config, "source": candidate}
	return {}


static func _valid_slots(config: ConfigFile) -> bool:
	var active: Variant = config.get_value("slots", "active", -1)
	var others: Variant = config.get_value("slots", "others", {})
	if not active is int or active < 0 or active >= COUNT or not others is Dictionary:
		return false
	if not config.has_section_key("slots", "others") or not config.has_section_key("progress", "unlocked_level"):
		return false
	if not _valid_state(snapshot(config)):
		return false
	for index: Variant in others:
		if not index is int or index < 0 or index >= COUNT or index == active:
			return false
		var record: Variant = others[index]
		if not record is Dictionary or not _valid_state(record):
			return false
	return true


static func _valid_state(state: Dictionary) -> bool:
	var progress: Variant = state.get("progress")
	var market: Variant = state.get("market")
	if not progress is Dictionary or not market is Dictionary or not state.get("difficulty") is int:
		return false
	var level: Variant = progress.get("unlocked_level")
	var elapsed: Variant = progress.get("play_seconds", -1.0)
	return level is int and level >= 1 and progress.get("profile", -1) is int \
		and progress.get("best_score", 0) is int and progress.get("saved_run", {}) is Dictionary \
		and market.get("points", 0) is int and market.get("spent", 0) is int \
		and (elapsed is int or elapsed is float) and is_finite(float(elapsed))


static func write(path: String, config: ConfigFile) -> bool:
	var previous := read(path)
	if previous.get("unsupported", false):
		return false
	if previous.is_empty() and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")):
		return false
	var temp := path + ".tmp"
	if config.save(temp) != OK:
		return false
	var source: String = previous.get("source", "")
	var legacy := path + ".legacy"
	if previous.get("legacy", false) and not FileAccess.file_exists(legacy):
		if not _archive(source, legacy):
			return false
	if source == path and not _archive(path, path + ".bak"):
		return false
	if source != path and FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".corrupt"):
		if not _archive(path, path + ".corrupt"):
			return false
	return DirAccess.rename_absolute(temp, path) == OK


static func _archive(source: String, target: String) -> bool:
	var temp := target + ".tmp"
	return DirAccess.copy_absolute(source, temp) == OK and DirAccess.rename_absolute(temp, target) == OK


static func snapshot(config: ConfigFile) -> Dictionary:
	var state := {"progress": {}, "market": {}, "difficulty": config.get_value("options", "difficulty", 0)}
	for section in ["progress", "market"]:
		if config.has_section(section):
			for key in config.get_section_keys(section):
				state[section][key] = config.get_value(section, key)
	return state


static func from_snapshot(state: Dictionary) -> ConfigFile:
	var config := ConfigFile.new()
	for section in ["progress", "market"]:
		var values: Dictionary = state[section]
		for key in values:
			config.set_value(section, key, values[key])
	config.set_value("options", "difficulty", state["difficulty"])
	return config
