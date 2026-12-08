extends Node
## SaveManager — persists run progress between sessions (JSON, user://).
## Scope: stage cursor, per-stage evidence counts, unlocked bridges, Kolb
## scores/styles, settings handled separately by GameSettings.
## One slot ("default"). Load early via autoload; Main Menu "LANJUTKAN"
## resumes last unfinished stage. New game wipes the slot.

const SAVE_PATH := "user://save_default.json"

signal save_game_written


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func write_save() -> void:
	var data := {
		version = 1,
		saved_unix = Time.get_unix_time_from_system(),
		current_stage = GameManager.current_stage,
		evidence_analyzed = GameManager.evidence_analyzed,
		unlocked = GameManager._unlocked,
		kolb = {
			stage_modes = KolbManager.stage_modes,
			stage_styles_points = KolbManager.stage_styles_points,
			total_modes = KolbManager.total_modes,
			total_styles_points = KolbManager.total_styles_points,
			first_decision_style = KolbManager.first_decision_style,
		},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("SaveManager: cannot write %s" % SAVE_PATH)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	save_game_written.emit()


func load_into_managers() -> bool:
	if not has_save():
		return false
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary) or int(parsed.get("version", 0)) != 1:
		return false
	GameManager.current_stage = int(parsed.get("current_stage", 1))
	var ea: Dictionary = parsed.get("evidence_analyzed", {})
	GameManager.evidence_analyzed = {
		1: int(ea.get("1", 0)),
		2: int(ea.get("2", 0)),
		3: int(ea.get("3", 0)),
	}
	var ul: Dictionary = parsed.get("unlocked", {})
	GameManager._unlocked = {
		1: bool(ul.get("1", false)),
		2: bool(ul.get("2", false)),
		3: bool(ul.get("3", false)),
	}
	var kb: Dictionary = parsed.get("kolb", {})
	if not kb.is_empty():
		## stage_modes / stage_styles_points keyed by int stage id.
		KolbManager.stage_modes = _stage_keyed(kb.get("stage_modes", {}))
		KolbManager.stage_styles_points = \
			_stage_keyed(kb.get("stage_styles_points", {}))
		## total_modes keyed "CE"/"RO"/"AC"/"AE"; style totals by name.
		KolbManager.total_modes = _str_keyed_int(kb.get("total_modes", {}))
		KolbManager.total_styles_points = \
			_str_keyed_int(kb.get("total_styles_points", {}))
		KolbManager.first_decision_style = \
			str(kb.get("first_decision_style", ""))
	return true


func wipe_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _stage_keyed(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		var v: Variant = d[k]
		if v is Dictionary:
			var sub := {}
			for kk in v:
				sub[str(kk)] = int(v[kk])
			v = sub
		out[int(k)] = v
	return out


func _str_keyed_int(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[str(k)] = int(d[k])
	return out
