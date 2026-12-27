extends SceneTree
# 音效与 BGM 合成器：把方波/三角波/噪声直接写成 WAV（22050Hz 单声道 16bit）。
# 运行： godot --headless --path . --script res://tools/sfx_gen.gd

const OUT := "res://assets/gen/audio/"
const SR := 22050

var _rng := RandomNumberGenerator.new()

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_rng.seed = 90210
	build_sfx()
	build_jingles()
	build_bgm()
	print("[sfx_gen] audio written to ", ProjectSettings.globalize_path(OUT))
	quit()

# ─────────────────────────── 基础合成 ───────────────────────────

func make_buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(dur * SR))
	b.fill(0.0)
	return b

func midi_freq(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)

func wave_at(w: String, phase: float, duty: float) -> float:
	var p := fposmod(phase, 1.0)
	match w:
		"sq":
			return 1.0 if p < duty else -1.0
		"tri":
			return 4.0 * absf(p - 0.5) - 1.0
		"saw":
			return 2.0 * p - 1.0
		_:
			return sin(TAU * p)

# 单音：f0→f1（按 pitch_curve 指数滑音），decay 越大衰减越快
func tone(buf: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float, wave: String, vol: float,
		attack := 0.004, decay := 1.5, duty := 0.5, pitch_curve := 1.0, vib := 0.0, vib_hz := 22.0) -> void:
	var s0 := int(t0 * SR)
	var n := maxi(int(dur * SR), 1)
	var phase := 0.0
	for i in n:
		var idx := s0 + i
		if idx >= buf.size():
			break
		var k := float(i) / float(n)
		var f := f0 * pow(f1 / f0, pow(k, pitch_curve))
		if vib > 0.0:
			f *= 1.0 + sin(TAU * vib_hz * float(i) / SR) * vib
		phase += f / float(SR)
		var t := float(i) / float(SR)
		var env := pow(1.0 - k, decay)
		if t < attack:
			env *= t / attack
		buf[idx] += wave_at(wave, phase, duty) * vol * env

# 噪声：lp→lp_end 一阶低通系数（越大越亮）
func noise(buf: PackedFloat32Array, t0: float, dur: float, vol: float, decay := 1.5, lp := 0.8, lp_end := 0.2) -> void:
	var s0 := int(t0 * SR)
	var n := maxi(int(dur * SR), 1)
	var y := 0.0
	for i in n:
		var idx := s0 + i
		if idx >= buf.size():
			break
		var k := float(i) / float(n)
		var a := lerpf(lp, lp_end, k)
		y += a * (_rng.randf_range(-1.0, 1.0) - y)
		buf[idx] += y * vol * pow(1.0 - k, decay)

func kick(buf: PackedFloat32Array, t0: float, vol := 0.5) -> void:
	tone(buf, t0, 0.12, 150.0, 42.0, "sine", vol, 0.001, 1.3, 0.5, 0.7)

func snare(buf: PackedFloat32Array, t0: float, vol := 0.2) -> void:
	noise(buf, t0, 0.09, vol, 2.6, 0.75, 0.25)
	tone(buf, t0, 0.05, 190.0, 120.0, "tri", vol * 0.5, 0.001, 2.0)

func hat(buf: PackedFloat32Array, t0: float, vol := 0.08, dur := 0.025) -> void:
	noise(buf, t0, dur, vol, 3.0, 0.95, 0.6)

func seq(buf: PackedFloat32Array, step_dur: float, notes: Array, wave: String, vol: float, opts := {}) -> void:
	var duty: float = opts.get("duty", 0.5)
	var decay: float = opts.get("decay", 1.4)
	var attack: float = opts.get("attack", 0.004)
	var bend: float = opts.get("bend", 1.0)
	for n in notes:
		var step: int = n[0]
		var f := midi_freq(float(n[1]))
		var length: float = float(n[2]) * step_dur
		tone(buf, float(step) * step_dur, length, f, f * bend, wave, vol, attack, decay, duty)

func write_wav(name: String, buf: PackedFloat32Array, gain := 1.0) -> void:
	var n := buf.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := clampf(buf[i] * gain, -0.98, 0.98)
		data.encode_s16(i * 2, int(v * 32767.0))
	var hdr := PackedByteArray()
	hdr.resize(44)
	hdr.encode_s32(0, 0x46464952)          # RIFF
	hdr.encode_s32(4, 36 + n * 2)
	hdr.encode_s32(8, 0x45564157)          # WAVE
	hdr.encode_s32(12, 0x20746d66)         # fmt
	hdr.encode_s32(16, 16)
	hdr.encode_s16(20, 1)                  # PCM
	hdr.encode_s16(22, 1)                  # mono
	hdr.encode_s32(24, SR)
	hdr.encode_s32(28, SR * 2)
	hdr.encode_s16(32, 2)
	hdr.encode_s16(34, 16)
	hdr.encode_s32(36, 0x61746164)         # data
	hdr.encode_s32(40, n * 2)
	var out := hdr + data
	var abs_path := ProjectSettings.globalize_path(OUT + name + ".wav")
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	f.store_buffer(out)
	f.close()

func soft_clip(buf: PackedFloat32Array) -> void:
	for i in buf.size():
		buf[i] = tanh(buf[i] * 1.4) * 0.82

# ─────────────────────────── 音效 ───────────────────────────

func build_sfx() -> void:
	# 弹弓：短促的“啾”
	var b := make_buf(0.12)
	noise(b, 0.0, 0.05, 0.42, 2.2, 0.85, 0.4)
	tone(b, 0.0, 0.09, 760.0, 300.0, "sq", 0.2, 0.002, 2.4, 0.35)
	write_wav("sfx_shot", b)

	# 挥砍：风声
	b = make_buf(0.14)
	noise(b, 0.0, 0.10, 0.55, 1.6, 0.45, 0.08)
	tone(b, 0.0, 0.08, 320.0, 180.0, "tri", 0.18, 0.004, 2.0)
	write_wav("sfx_slash", b)

	# 戳刺：利落的“唰”
	b = make_buf(0.1)
	noise(b, 0.0, 0.06, 0.5, 2.4, 0.95, 0.3)
	tone(b, 0.0, 0.05, 1300.0, 520.0, "tri", 0.22, 0.001, 2.6)
	write_wav("sfx_thrust", b)

	# 抛掷鞭炮：闷闷的“咚”
	b = make_buf(0.12)
	tone(b, 0.0, 0.08, 240.0, 430.0, "sine", 0.4, 0.002, 1.8)
	noise(b, 0.0, 0.04, 0.15, 2.5, 0.3, 0.1)
	write_wav("sfx_lob", b)

	# 电蚊拍：滋滋
	b = make_buf(0.16)
	tone(b, 0.0, 0.10, 1900.0, 520.0, "sq", 0.2, 0.001, 2.0, 0.2, 0.8, 0.06, 60.0)
	noise(b, 0.0, 0.08, 0.3, 2.2, 0.95, 0.5)
	write_wav("sfx_zap", b)

	# 爆炸：鞭炮 / 臭鸡蛋
	b = make_buf(0.42)
	noise(b, 0.0, 0.36, 0.85, 1.6, 0.5, 0.03)
	tone(b, 0.0, 0.3, 170.0, 38.0, "sine", 0.65, 0.001, 1.4, 0.5, 0.7)
	write_wav("sfx_boom", b)

	# 命中：实心“噗”
	b = make_buf(0.09)
	tone(b, 0.0, 0.06, 230.0, 95.0, "sq", 0.26, 0.001, 2.4, 0.4)
	noise(b, 0.0, 0.04, 0.24, 2.6, 0.65, 0.2)
	write_wav("sfx_hit", b)

	# 暴击：清脆的“叮”
	b = make_buf(0.14)
	tone(b, 0.0, 0.08, 1500.0, 950.0, "sq", 0.2, 0.001, 2.2, 0.25)
	tone(b, 0.0, 0.10, 2250.0, 1600.0, "sq", 0.12, 0.001, 2.6, 0.25)
	write_wav("sfx_crit", b)

	# 小怪倒下：泄气
	b = make_buf(0.18)
	noise(b, 0.0, 0.14, 0.42, 1.9, 0.7, 0.08)
	tone(b, 0.0, 0.14, 520.0, 130.0, "tri", 0.28, 0.002, 1.7)
	write_wav("sfx_die", b)

	# 精英 / Boss 倒下：长爆炸 + 下行音阶
	b = make_buf(0.9)
	noise(b, 0.0, 0.55, 0.8, 1.5, 0.45, 0.03)
	tone(b, 0.0, 0.4, 160.0, 36.0, "sine", 0.6, 0.001, 1.3)
	for i in 5:
		tone(b, 0.12 + i * 0.09, 0.12, midi_freq(72 - i * 4), midi_freq(70 - i * 4), "sq", 0.14, 0.002, 1.6, 0.3)
	write_wav("sfx_die_big", b)

	# 玩家受伤
	b = make_buf(0.22)
	tone(b, 0.0, 0.16, 190.0, 65.0, "saw", 0.32, 0.001, 1.8, 0.6)
	noise(b, 0.0, 0.09, 0.3, 2.3, 0.4, 0.1)
	write_wav("sfx_hurt", b)

	# 拾取经验：小水滴
	b = make_buf(0.08)
	tone(b, 0.0, 0.06, 880.0, 1320.0, "sine", 0.22, 0.002, 2.2)
	write_wav("sfx_xp", b)

	# 钢镚
	b = make_buf(0.2)
	tone(b, 0.0, 0.06, 988.0, 988.0, "sq", 0.16, 0.001, 1.6, 0.3)
	tone(b, 0.06, 0.12, 1319.0, 1319.0, "sq", 0.16, 0.001, 2.0, 0.3)
	write_wav("sfx_coin", b)

	# 喝汤：上行三连音
	b = make_buf(0.34)
	tone(b, 0.0, 0.12, 523.0, 523.0, "sine", 0.22, 0.004, 1.8)
	tone(b, 0.09, 0.12, 659.0, 659.0, "sine", 0.22, 0.004, 1.8)
	tone(b, 0.18, 0.16, 784.0, 784.0, "sine", 0.24, 0.004, 1.6)
	write_wav("sfx_heal", b)

	# 升级
	b = make_buf(0.62)
	var arp := [523, 659, 784, 1047, 1319]
	for i in arp.size():
		tone(b, i * 0.07, 0.2, float(arp[i]), float(arp[i]), "sq", 0.16, 0.002, 1.6, 0.25)
		tone(b, i * 0.07, 0.2, float(arp[i]) * 0.5, float(arp[i]) * 0.5, "tri", 0.12, 0.002, 1.6)
	noise(b, 0.3, 0.25, 0.1, 2.0, 0.95, 0.5)
	write_wav("sfx_levelup", b)

	# 购买
	b = make_buf(0.28)
	tone(b, 0.0, 0.05, 180.0, 140.0, "tri", 0.25, 0.001, 2.0)
	tone(b, 0.04, 0.06, 1175.0, 1175.0, "sq", 0.14, 0.001, 1.5, 0.3)
	tone(b, 0.10, 0.14, 1568.0, 1568.0, "sq", 0.14, 0.001, 2.0, 0.3)
	write_wav("sfx_buy", b)

	# 按钮
	b = make_buf(0.06)
	tone(b, 0.0, 0.04, 620.0, 520.0, "sq", 0.18, 0.001, 2.0, 0.35)
	write_wav("sfx_click", b)

	# 刷新商店：骰子滚动
	b = make_buf(0.3)
	for i in 5:
		noise(b, i * 0.045, 0.03, 0.32, 2.5, 0.8, 0.4)
	write_wav("sfx_reroll", b)

	# 波次开始：敲锣
	b = make_buf(0.9)
	tone(b, 0.0, 0.8, 392.0, 388.0, "tri", 0.34, 0.004, 1.4, 0.5, 1.0, 0.004, 6.0)
	tone(b, 0.0, 0.6, 196.0, 194.0, "sq", 0.14, 0.004, 1.6, 0.3)
	noise(b, 0.0, 0.1, 0.35, 2.0, 0.7, 0.2)
	write_wav("sfx_wave_start", b)

	# 波次结束：收摊铃
	b = make_buf(0.8)
	tone(b, 0.0, 0.7, 1047.0, 1047.0, "sine", 0.22, 0.002, 1.8)
	tone(b, 0.0, 0.7, 1568.0, 1568.0, "sine", 0.14, 0.002, 2.2)
	tone(b, 0.09, 0.6, 1319.0, 1319.0, "sine", 0.16, 0.002, 2.0)
	write_wav("sfx_wave_end", b)

	# Boss 咆哮
	b = make_buf(0.95)
	tone(b, 0.0, 0.8, 150.0, 48.0, "saw", 0.36, 0.02, 1.3, 0.55, 1.0, 0.07, 16.0)
	noise(b, 0.0, 0.7, 0.35, 1.4, 0.28, 0.05)
	write_wav("sfx_boss", b)

	# 回旋镖
	b = make_buf(0.2)
	noise(b, 0.0, 0.16, 0.4, 1.5, 0.3, 0.25)
	tone(b, 0.0, 0.16, 240.0, 480.0, "tri", 0.14, 0.01, 1.6)
	write_wav("sfx_throw", b)

	# 小提示音
	b = make_buf(0.16)
	tone(b, 0.0, 0.05, 784.0, 784.0, "tri", 0.2, 0.002, 1.6)
	tone(b, 0.05, 0.08, 988.0, 988.0, "tri", 0.2, 0.002, 1.8)
	write_wav("sfx_ok", b)

func build_jingles() -> void:
	# 通关：欢快的收摊小调
	var b := make_buf(2.4)
	var lead := [[0, 72], [2, 76], [4, 79], [6, 84], [8, 79], [10, 84], [12, 88]]
	for n in lead:
		tone(b, n[0] * 0.09, 0.26, midi_freq(n[1]), midi_freq(n[1]), "sq", 0.18, 0.002, 1.4, 0.25)
		tone(b, n[0] * 0.09, 0.26, midi_freq(n[1]) * 0.5, midi_freq(n[1]) * 0.5, "tri", 0.14, 0.002, 1.4)
	for n in [[16, 72], [16, 76], [16, 79], [16, 84], [18, 76], [18, 79], [18, 84], [20, 79], [20, 84], [20, 88]]:
		tone(b, n[0] * 0.09, 0.6, midi_freq(n[1]), midi_freq(n[1]), "sq", 0.12, 0.002, 1.0, 0.3)
		tone(b, n[0] * 0.09, 0.6, midi_freq(n[1]) * 0.5, midi_freq(n[1]) * 0.5, "tri", 0.12, 0.002, 1.2)
	for i in 5:
		kick(b, i * 0.36, 0.35)
	noise(b, 0.0, 0.05, 0.2, 2.5, 0.9, 0.5)
	write_wav("sfx_win", b, 0.8)

	# 失败：垂头丧气
	b = make_buf(1.9)
	var sad := [[0, 76], [3, 72], [6, 69], [9, 67], [12, 64], [16, 62], [20, 57]]
	for n in sad:
		tone(b, n[0] * 0.085, 0.3, midi_freq(n[1]), midi_freq(n[1]), "sq", 0.16, 0.004, 1.3, 0.4)
		tone(b, n[0] * 0.085, 0.36, midi_freq(n[1] - 12), midi_freq(n[1] - 12), "tri", 0.16, 0.004, 1.3)
	write_wav("sfx_lose", b, 0.8)

# ─────────────────────────── BGM ───────────────────────────

func build_bgm() -> void:
	_build_battle()
	_build_shop()
	_build_boss()

# 战斗曲：128BPM，Am-F-C-G 的 16 小节循环
func _build_battle() -> void:
	var bpm := 128.0
	var beat := 60.0 / bpm
	var step := beat / 4.0
	var bars := 16
	var total := bars * 16 * step
	var buf := make_buf(total)
	var roots := [45, 45, 41, 41, 48, 48, 43, 43]
	var chord_tones := [[57, 60, 64], [57, 60, 64], [53, 57, 60], [53, 57, 60], [48, 52, 55], [48, 52, 55], [55, 59, 62], [55, 59, 62]]
	for bar in bars:
		var root: int = roots[bar % 8]
		var tones: Array = chord_tones[bar % 8]
		var base := bar * 16
		var bass := [[0, root, 2], [3, root, 1], [6, root + 12, 1], [8, root, 2], [10, root + 7, 2], [12, root + 12, 1], [14, root + 7, 1]]
		var bn: Array = []
		for n in bass:
			bn.append([base + n[0], n[1], n[2]])
		seq(buf, step, bn, "tri", 0.30, {"decay": 1.9})
		kick(buf, (base + 0) * step, 0.5)
		kick(buf, (base + 8) * step, 0.45)
		if bar % 2 == 1:
			kick(buf, (base + 10) * step, 0.35)
		snare(buf, (base + 4) * step, 0.2)
		snare(buf, (base + 12) * step, 0.2)
		for s in range(0, 16, 2):
			hat(buf, (base + s) * step, 0.06 if s % 4 == 0 else 0.045)
		var arp: Array = []
		for s in range(0, 16, 2):
			var t: int = tones[(s / 2) % tones.size()]
			arp.append([base + s, t + 12, 1])
		seq(buf, step, arp, "tri", 0.055, {"decay": 1.6})
	var motifs := [
		[[0, 76, 1], [2, 74, 1], [4, 72, 1], [6, 69, 2], [10, 72, 1], [12, 74, 1], [14, 76, 2],
		 [16, 79, 1], [18, 76, 1], [20, 74, 2], [24, 72, 1], [26, 69, 2], [30, 67, 2]],
		[[0, 72, 1], [2, 69, 1], [4, 65, 1], [6, 69, 2], [10, 72, 1], [12, 74, 1], [14, 72, 2],
		 [16, 69, 1], [18, 72, 1], [20, 74, 2], [24, 72, 2], [28, 69, 2]],
		[[0, 76, 1], [2, 79, 1], [4, 76, 1], [6, 72, 2], [10, 74, 1], [12, 76, 2], [14, 72, 1],
		 [16, 74, 1], [18, 76, 1], [20, 79, 2], [24, 76, 2], [28, 72, 2]],
		[[0, 74, 1], [2, 71, 1], [4, 67, 1], [6, 71, 2], [10, 74, 1], [12, 76, 1], [14, 74, 2],
		 [16, 71, 1], [18, 74, 1], [20, 76, 2], [24, 74, 2], [28, 71, 1], [29, 74, 1]],
	]
	for m in 8:
		var motif: Array = motifs[m % 4]
		var base_step := m * 32
		var ns: Array = []
		for n in motif:
			ns.append([base_step + n[0], n[1], n[2]])
		seq(buf, step, ns, "sq", 0.105, {"duty": 0.25, "decay": 1.25})
	soft_clip(buf)
	write_wav("bgm_battle", buf, 1.0)

# 商店 / 标题：96BPM 的松弛小调
func _build_shop() -> void:
	var bpm := 96.0
	var beat := 60.0 / bpm
	var step := beat / 4.0
	var bars := 8
	var total := bars * 16 * step + 0.6
	var buf := make_buf(total)
	var roots := [48, 45, 41, 43]
	var chords := [[60, 64, 67, 71], [57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 65]]
	for bar in bars:
		var root: int = roots[bar % 4]
		var ch: Array = chords[bar % 4]
		var base := bar * 16
		seq(buf, step, [[base + 0, root, 5], [base + 8, root + 7, 3], [base + 11, root + 12, 1], [base + 12, root, 4]], "tri", 0.28, {"decay": 1.3, "attack": 0.02})
		var stab: Array = []
		for t in ch:
			stab.append([base + 0, t, 7])
		seq(buf, step, stab, "sq", 0.045, {"duty": 0.5, "decay": 2.2, "attack": 0.02})
		var stab2: Array = []
		for t in ch:
			stab2.append([base + 10, t, 4])
		seq(buf, step, stab2, "sq", 0.035, {"duty": 0.5, "decay": 2.4, "attack": 0.02})
		for s in [2, 6, 10, 14]:
			hat(buf, (base + s) * step, 0.045, 0.035)
		noise(buf, (base + 4) * step, 0.03, 0.11, 2.6, 0.6, 0.3)
		noise(buf, (base + 12) * step, 0.03, 0.11, 2.6, 0.6, 0.3)
		kick(buf, (base + 0) * step, 0.28)
		if bar % 2 == 1:
			kick(buf, (base + 8) * step, 0.22)
	var lead := [
		[[0, 76, 2], [2, 79, 2], [4, 83, 2], [6, 79, 2], [8, 76, 2], [10, 74, 2], [12, 72, 4]],
		[[16, 72, 2], [18, 76, 2], [20, 79, 2], [22, 76, 2], [24, 72, 2], [26, 69, 2], [28, 67, 4]],
		[[32, 69, 2], [34, 72, 2], [36, 76, 2], [38, 72, 2], [40, 69, 2], [42, 72, 2], [44, 74, 4]],
		[[48, 74, 2], [50, 76, 2], [52, 79, 2], [54, 76, 2], [56, 74, 4], [60, 71, 4]],
		[[64, 79, 2], [66, 83, 2], [68, 84, 4], [72, 83, 2], [74, 79, 2], [76, 76, 4]],
		[[80, 76, 2], [82, 79, 2], [84, 76, 4], [88, 72, 2], [90, 74, 2], [92, 76, 4]],
		[[96, 69, 2], [98, 72, 2], [100, 76, 2], [102, 72, 2], [104, 69, 4], [108, 67, 4]],
		[[112, 67, 2], [114, 71, 2], [116, 74, 2], [118, 71, 2], [120, 74, 4], [124, 76, 4]],
	]
	for phrase in lead:
		seq(buf, step, phrase, "sq", 0.085, {"duty": 0.5, "decay": 1.5, "attack": 0.012})
	soft_clip(buf)
	write_wav("bgm_shop", buf, 1.0)

# Boss 曲：150BPM，Dm - Bb - A 的 8 小节循环
func _build_boss() -> void:
	var bpm := 150.0
	var beat := 60.0 / bpm
	var step := beat / 4.0
	var bars := 8
	var total := bars * 16 * step
	var buf := make_buf(total)
	var roots := [38, 38, 34, 33, 38, 38, 34, 33]
	for bar in bars:
		var root: int = roots[bar]
		var base := bar * 16
		var bn: Array = []
		for s in 16:
			var note := root + (12 if s % 4 == 2 else 0)
			bn.append([base + s, note, 1])
		seq(buf, step, bn, "sq", 0.16, {"duty": 0.3, "decay": 1.6})
		kick(buf, (base + 0) * step, 0.5)
		kick(buf, (base + 4) * step, 0.4)
		kick(buf, (base + 8) * step, 0.5)
		kick(buf, (base + 11) * step, 0.35)
		snare(buf, (base + 4) * step, 0.22)
		snare(buf, (base + 12) * step, 0.22)
		snare(buf, (base + 14) * step, 0.1)
		for s in 16:
			hat(buf, (base + s) * step, 0.05 if s % 2 == 0 else 0.03, 0.02)
	var riff := [
		[0, 74, 1], [1, 74, 1], [2, 77, 2], [4, 76, 1], [6, 74, 2], [8, 69, 2], [10, 72, 2], [12, 74, 4],
		[16, 74, 1], [17, 74, 1], [18, 77, 2], [20, 79, 1], [22, 81, 2], [24, 79, 2], [26, 77, 2], [28, 76, 4],
		[32, 70, 1], [33, 70, 1], [34, 74, 2], [36, 77, 1], [38, 74, 2], [40, 72, 2], [42, 70, 2], [44, 69, 4],
		[48, 69, 1], [49, 69, 1], [50, 73, 2], [52, 76, 1], [54, 73, 2], [56, 69, 2], [58, 72, 2], [60, 73, 4],
	]
	seq(buf, step, riff, "sq", 0.13, {"duty": 0.25, "decay": 1.15})
	var riff2: Array = []
	for n in riff:
		riff2.append([n[0] + 64, n[1] + 12, n[2]])
	seq(buf, step, riff2, "sq", 0.08, {"duty": 0.25, "decay": 1.25})
	kick(buf, 0.0, 0.6)
	kick(buf, 64.0 * step, 0.6)
	soft_clip(buf)
	write_wav("bgm_boss", buf, 1.0)
