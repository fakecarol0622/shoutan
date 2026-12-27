extends Node
# 音效与音乐（autoload 名：Audio）。WAV 由 tools/sfx_gen.gd 合成，缺文件时静默跳过。

const DIR := "res://assets/gen/audio/"
const SFX_NAMES := [
	"sfx_shot", "sfx_slash", "sfx_thrust", "sfx_lob", "sfx_zap", "sfx_boom", "sfx_hit", "sfx_crit",
	"sfx_die", "sfx_die_big", "sfx_hurt", "sfx_xp", "sfx_coin", "sfx_heal", "sfx_levelup", "sfx_buy",
	"sfx_click", "sfx_reroll", "sfx_wave_start", "sfx_wave_end", "sfx_boss", "sfx_throw", "sfx_ok",
	"sfx_win", "sfx_lose",
]
const BGM_NAMES := ["bgm_battle", "bgm_shop", "bgm_boss"]
const SFX_GAIN := {
	"sfx_xp": -11.0, "sfx_coin": -8.0, "sfx_hit": -4.0, "sfx_slash": -5.0, "sfx_thrust": -5.0,
	"sfx_shot": -6.0, "sfx_boom": -3.0, "sfx_crit": -5.0, "sfx_die": -6.0, "sfx_click": -6.0,
	"sfx_wave_start": -2.0, "sfx_wave_end": -4.0, "sfx_boss": -1.0, "sfx_hurt": -2.0,
	"sfx_levelup": -3.0, "sfx_buy": -4.0, "sfx_heal": -5.0, "sfx_ok": -6.0, "sfx_reroll": -5.0,
	"sfx_die_big": -1.0, "sfx_throw": -7.0, "sfx_lob": -6.0, "sfx_zap": -6.0,
}
const BGM_GAIN := -9.0
const POOL_SIZE := 18

var _sfx := {}
var _bgm := {}
var _pool: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music: AudioStreamPlayer
var _music_name := ""
var _muted := false
var _last_frame := {}
var _frame_id := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in SFX_NAMES:
		var s := _load_wav(n)
		if s != null:
			_sfx[n] = s
	for n in BGM_NAMES:
		var s := _load_wav(n)
		if s != null:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
			_bgm[n] = s
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = BGM_GAIN
	add_child(_music)

func _load_wav(name: String) -> AudioStreamWAV:
	var path := DIR + name + ".wav"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStreamWAV

func play(name: String, pitch: float = 1.0, extra_db: float = 0.0) -> void:
	if _muted or not _sfx.has(name):
		return
	# 同一帧里同一个音效不重复叠（比如一帧打死三只老鼠）
	if _last_frame.get(name, -1) == _frame_id and name in ["sfx_die", "sfx_hit", "sfx_xp", "sfx_coin"]:
		return
	_last_frame[name] = _frame_id
	var p: AudioStreamPlayer = null
	for i in POOL_SIZE:
		var cand := _pool[(_next_player + i) % POOL_SIZE]
		if not cand.playing:
			p = cand
			_next_player = (_next_player + i + 1) % POOL_SIZE
			break
	if p == null:
		p = _pool[_next_player]
		_next_player = (_next_player + 1) % POOL_SIZE
	p.stream = _sfx[name]
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = float(SFX_GAIN.get(name, -5.0)) + extra_db
	p.play()

func play_music(name: String) -> void:
	if _music_name == name and _music.playing:
		return
	_music_name = name
	if _muted or not _bgm.has(name):
		_music.stop()
		return
	_music.stream = _bgm[name]
	_music.volume_db = BGM_GAIN
	_music.play()

func stop_music() -> void:
	_music_name = ""
	_music.stop()

func toggle_mute() -> bool:
	_muted = not _muted
	AudioServer.set_bus_mute(0, _muted)
	return _muted

func _process(_delta: float) -> void:
	_frame_id += 1

func _exit_tree() -> void:
	# 退出前停掉正在播放的流，避免 Godot 报 “resources still in use at exit”
	_music.stop()
	_music.stream = null
	for p in _pool:
		p.stop()
		p.stream = null
	_sfx.clear()
	_bgm.clear()

