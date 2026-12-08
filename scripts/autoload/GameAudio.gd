extends Node
## GameAudio — central SFX/BGM/ambient playback (P8).
## BUS LAYOUT (created on ready): Master -> Music, Ambience, SFX.
## All streams preloaded. Missing WAVs are skipped with one warning.

const SND := "res://assets/audio/"

const _SFX := {
	click = SND + "click.wav",
	page_next = SND + "page_next.wav",
	hover = SND + "hover.wav",
	collect = SND + "collect.wav",
	success = SND + "success.wav",
	wrong = SND + "wrong.wav",
	popup_open = SND + "popup_open.wav",
	gate_open = SND + "gate_open.wav",
	okegas = SND + "okegas.wav",
	voice_blip = SND + "voice_blip.wav",
	voice_blip_npc = SND + "voice_blip_npc.wav",
	footstep_1 = SND + "footstep_1.wav",
	footstep_2 = SND + "footstep_2.wav",
	footstep_3 = SND + "footstep_3.wav",
	footstep_4 = SND + "footstep_4.wav",
	footstep_grass_1 = SND + "footstep_grass_1.wav",
	footstep_grass_2 = SND + "footstep_grass_2.wav",
	footstep_grass_3 = SND + "footstep_grass_3.wav",
	footstep_grass_4 = SND + "footstep_grass_4.wav",
	footstep_dirt_1 = SND + "footstep_dirt_1.wav",
	footstep_dirt_2 = SND + "footstep_dirt_2.wav",
	footstep_dirt_3 = SND + "footstep_dirt_3.wav",
	footstep_dirt_4 = SND + "footstep_dirt_4.wav",
	footstep_stone_1 = SND + "footstep_stone_1.wav",
	footstep_stone_2 = SND + "footstep_stone_2.wav",
	footstep_stone_3 = SND + "footstep_stone_3.wav",
	footstep_stone_4 = SND + "footstep_stone_4.wav",
}

const _LOOPS := {
	music_forest = SND + "bgm_forest.wav",
	bgm_untitled = SND + "bgm_untitled.mp3",
	bgm_warm_arpeggio = SND + "bgm_warm_arpeggio.mp3",
	bgm_warm_arpeggio_rich = SND + "bgm_warm_arpeggio_rich.mp3",
	amb_birds = SND + "birds_loop.wav",
	amb_crickets = SND + "crickets_loop.wav",
	amb_rain = SND + "rain_loop.wav",
	amb_water = SND + "water_loop.wav",
	fire_loop = SND + "fire_loop.wav",
}

const _LOOP_TAG := "LOOP:"
## WAV import preset tag -> no musical BPM loop points; rely on Godot wav
## importer "loop_mode". Godot 4 wav import: edit .import files? No — keep
## simple: set stream.loop_mode at runtime (AudioStreamWAV property exists).

var _streams := {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer   ## crossfade partner
var _active_music: AudioStreamPlayer
var _players := {}                ## loop tag -> AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_i := 0
var _foot_i := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_bus(&"Music")
	_make_bus(&"Ambience")
	_make_bus(&"SFX")
	for key in _SFX:
		_load_stream(key, _SFX[key])
	for key in _LOOPS:
		_load_stream(key, _LOOPS[key])
	_music_a = _new_player(&"Music")
	_music_b = _new_player(&"Music")
	_active_music = _music_a
	for i in 10:
		_sfx_pool.append(_new_player(&"SFX"))
	for key in _LOOPS:
		var p := _new_player(&"Music")
		p.bus = &"Music" if (key.begins_with("music") or key.begins_with("bgm")) else &"Ambience"
		p.stream = _streams.get(key)
		if p.stream != null:
			_players[key] = p

	# Ensure buses reflect current/saved volume settings immediately
	var gs = get_node_or_null("/root/GameSettings")
	if gs != null:
		if "vol_master" in gs and gs.has_method("set_volume_master"):
			gs.set_volume_master(gs.vol_master)
		if "vol_music" in gs and gs.has_method("set_volume_music"):
			gs.set_volume_music(gs.vol_music)
		if "vol_sfx" in gs and gs.has_method("set_volume_sfx"):
			gs.set_volume_sfx(gs.vol_sfx)


func _load_stream(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		var s: AudioStream = load(path)
		if s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			if key.begins_with("music_") or key.begins_with("bgm_") or _LOOPS.has(key):
				w.loop_mode = AudioStreamWAV.LOOP_FORWARD
				w.loop_begin = 0
				w.loop_end = 0
		elif s is AudioStreamMP3:
			var m := s as AudioStreamMP3
			if key.begins_with("music_") or key.begins_with("bgm_") or _LOOPS.has(key):
				m.loop = true
				m.loop_offset = 0.0
		_streams[key] = s
	else:
		push_warning("GameAudio: missing %s" % path)


func _new_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


static func _make_bus(name_: StringName) -> void:
	if AudioServer.get_bus_index(name_) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, name_)
		var send_to := &"Master"
		if name_ == &"Ambience":
			send_to = &"SFX"
		AudioServer.set_bus_send(AudioServer.bus_count - 1, send_to)


## --- public API -------------------------------------------------------------

func play_sfx(name_: String, volume_db := 0.0, pitch_var := 0.0) -> void:
	var s: AudioStream = _streams.get(name_)
	if s == null:
		return
	var p := _sfx_pool[_pool_i]
	_pool_i = (_pool_i + 1) % _sfx_pool.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + (_rng.randf_range(-pitch_var, pitch_var)
		if pitch_var > 0.0 else 0.0)
	p.play()


func click() -> void: play_sfx("click", -4.0)
func page_next() -> void: play_sfx("page_next", -2.0, 0.05)
func hover() -> void: play_sfx("hover", -8.0)


func footstep(surface: String = "") -> void:
	_foot_i = (_foot_i + 1) % 4
	# Area hutan/rumput dan jalan tanah memakai bank dirt alami
	var bank := "dirt"
	if surface == "stone":
		bank = "stone"
	elif surface in ["dirt", "grass"]:
		bank = "dirt"

	var key := "footstep_%s_%d" % [bank, _foot_i + 1]
	if not _streams.has(key):
		key = "footstep_%d" % (_foot_i + 1)
	# Volume disesuaikan agar lembut dan natural di telinga
	var vol_db := -4.0 if bank == "stone" else -5.5
	play_sfx(key, vol_db, 0.06)


func collect() -> void: play_sfx("collect")
func success() -> void: play_sfx("success")
func wrong() -> void: play_sfx("wrong")
func popup_open() -> void: play_sfx("popup_open")
func gate_open() -> void: play_sfx("gate_open")
func okegas() -> void: play_sfx("okegas", -1.5)


func voice_blip(is_npc: bool = false, pitch_var: float = 0.08) -> void:
	var snd := "voice_blip_npc" if is_npc else "voice_blip"
	# Gentle, soft vocal syllable blip (clean retro RPG tone)
	play_sfx(snd, -13.0, pitch_var)


## BGM: active looping tracks crossfaded via Music bus.
const FADE := 1.2

var _current_track := ""

func play_music(track: String, vol_db := -6.0) -> void:
	if track == _current_track and _active_music != null and _active_music.playing:
		return
	var stream: AudioStream = _streams.get(track)
	if stream == null:
		var path := track
		if not path.begins_with("res://"):
			path = SND + track
			if not path.ends_with(".mp3") and not path.ends_with(".wav"):
				path += ".mp3"
		if ResourceLoader.exists(path):
			_load_stream(track, path)
			stream = _streams.get(track)
	if stream == null:
		push_warning("GameAudio: music track not found: %s" % track)
		return
	
	_current_track = track
	var next := _music_b if _active_music == _music_a else _music_a
	var prev := _active_music
	
	next.stream = stream
	next.volume_db = -36.0
	next.play()
	
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(next, "volume_db", vol_db, FADE)
	if prev != null and prev.playing:
		tw.tween_property(prev, "volume_db", -40.0, FADE)
		tw.chain().tween_callback(func() -> void: prev.stop())
	
	_active_music = next


func stop_music() -> void:
	_current_track = ""
	if _active_music == null or not _active_music.playing:
		return
	var cur := _active_music
	var tw := create_tween()
	tw.tween_property(cur, "volume_db", -40.0, FADE)
	tw.tween_callback(func() -> void: cur.stop())


func ambience(_on: bool) -> void:
	for key in _players:
		if _players[key] != null and _players[key].playing:
			(_players[key] as AudioStreamPlayer).stop()


func set_loop_volume(key: String, vol_db: float) -> void:
	var p: AudioStreamPlayer = _players.get(key)
	if p == null:
		return
	if vol_db <= -45.0:
		if p.playing:
			p.stop()
		return
	p.volume_db = vol_db
	if not p.playing:
		p.play()
	p.volume_db = vol_db
	if not p.playing:
		p.play()
