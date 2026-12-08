extends Node

## Kolb learning-style scoring autoload.
## Modes: CE (Concrete Experience), RO (Reflective Observation),
## AC (Abstract Conceptualization), AE (Active Experimentation).
## Styles: Diverger=CE+RO, Assimilator=AC+RO, Converger=AC+AE, Accommodator=CE+AE.

const STYLE_FROM_PAIR := {
	"CE+RO": "Diverger",
	"AC+RO": "Assimilator",
	"AC+AE": "Converger",
	"CE+AE": "Accommodator",
}
const MODES := ["CE", "RO", "AC", "AE"]
const STYLES := ["Diverger", "Assimilator", "Converger", "Accommodator"]

var stage_modes := {}
var stage_styles_points := {}
var total_modes := {}
var total_styles_points := {}
var first_decision_style := ""


func _ready() -> void:
	reset()


func reset() -> void:
	stage_modes = {}
	stage_styles_points = {}
	total_modes = _zero_modes()
	total_styles_points = _zero_styles()
	first_decision_style = ""


func _zero_modes() -> Dictionary:
	return {"CE": 0, "RO": 0, "AC": 0, "AE": 0}


func _zero_styles() -> Dictionary:
	return {"Diverger": 0, "Assimilator": 0, "Converger": 0, "Accommodator": 0}


## weights: Dictionary like {"AC": 8, "RO": 4}
func record_decision(stage_id: int, _option: String, weights: Dictionary) -> void:
	if not stage_modes.has(stage_id):
		stage_modes[stage_id] = _zero_modes()
		stage_styles_points[stage_id] = _zero_styles()
	for mode in MODES:
		if weights.has(mode):
			var w: int = int(weights[mode])
			stage_modes[stage_id][mode] += w
			total_modes[mode] += w
	if first_decision_style == "":
		first_decision_style = style_for_scores(stage_modes[stage_id])


func record_style_points(stage_id: int, style_name: String) -> void:
	if not stage_styles_points.has(stage_id):
		stage_styles_points[stage_id] = _zero_styles()
	if stage_styles_points[stage_id].has(style_name):
		stage_styles_points[stage_id][style_name] += 2
		total_styles_points[style_name] += 2


## scores: {"CE":x,"RO":x,"AC":x,"AE":x} -> dominant style name.
func style_for_scores(scores: Dictionary) -> String:
	var style_scores := _zero_styles()
	for pair in STYLE_FROM_PAIR.keys():
		var parts: PackedStringArray = pair.split("+")
		style_scores[STYLE_FROM_PAIR[pair]] = int(scores.get(parts[0], 0)) + int(scores.get(parts[1], 0))
	var max_v: int = style_scores.values().max()
	var min_v: int = style_scores.values().min()
	if max_v - min_v <= 4:
		return "Balanced"
	var tied := STYLES.filter(func(s): return style_scores[s] == max_v)
	if tied.size() == 1:
		return tied[0]
	if first_decision_style != "" and first_decision_style in tied:
		return first_decision_style
	return tied[0]


func get_stage_style(stage_id: int) -> String:
	if not stage_modes.has(stage_id):
		return "Balanced"
	var scores := _zero_modes()
	for mode in MODES:
		scores[mode] = int(stage_modes[stage_id].get(mode, 0))
	# Fold style bonus points back into the pair scores via the pair that owns the style.
	var style_scores := _zero_styles()
	for pair in STYLE_FROM_PAIR.keys():
		var parts: PackedStringArray = pair.split("+")
		style_scores[STYLE_FROM_PAIR[pair]] = scores[parts[0]] + scores[parts[1]]
	var bonus: Dictionary = stage_styles_points[stage_id]
	for style in bonus.keys():
		style_scores[style] += int(bonus[style])
	var max_v: int = style_scores.values().max()
	var min_v: int = style_scores.values().min()
	if max_v - min_v <= 4:
		return "Balanced"
	var tied := STYLES.filter(func(s): return style_scores[s] == max_v)
	if tied.size() == 1:
		return tied[0]
	if first_decision_style != "" and first_decision_style in tied:
		return first_decision_style
	return tied[0]


func get_final_style() -> String:
	if not stage_modes.size():
		return "Balanced"
	var style_scores := _zero_styles()
	for pair in STYLE_FROM_PAIR.keys():
		var parts: PackedStringArray = pair.split("+")
		style_scores[STYLE_FROM_PAIR[pair]] = int(total_modes.get(parts[0], 0)) + int(total_modes.get(parts[1], 0))
	for style in total_styles_points.keys():
		style_scores[style] += int(total_styles_points[style])
	var max_v: int = style_scores.values().max()
	var min_v: int = style_scores.values().min()
	if max_v - min_v <= 4:
		return "Balanced"
	var tied := STYLES.filter(func(s): return style_scores[s] == max_v)
	if tied.size() == 1:
		return tied[0]
	if first_decision_style != "" and first_decision_style in tied:
		return first_decision_style
	return tied[0]


func get_stage_modes(stage_id: int) -> Dictionary:
	return stage_modes.get(stage_id, _zero_modes())


func get_total_modes() -> Dictionary:
	return total_modes


func get_first_decision_style() -> String:
	return first_decision_style
