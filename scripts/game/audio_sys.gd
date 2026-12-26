extends Node
## AudioSys autoload. Every sound in Aether Isle is synthesised in code as
## 16-bit PCM AudioStreamWAVs — the repository ships zero audio files and the
## game needs no import step for sound. Music loops are seamless by
## construction (frequencies fitted to whole cycles of the loop length).

const SAMPLE_RATE: int = 22050

var _sfx_streams: Dictionary = {}
var _music_streams: Dictionary = {}
var _sfx_players: Array = []
var _sfx_next: int = 0
var _music_player: AudioStreamPlayer = null
var _current_music: String = ""
var music_volume: float = 0.6
var sfx_volume: float = 0.8
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 987654321
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for i in 8:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)
	apply_volumes()

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")

func apply_volumes() -> void:
	var mi: int = AudioServer.get_bus_index("Music")
	var si: int = AudioServer.get_bus_index("SFX")
	if mi != -1:
		AudioServer.set_bus_volume_db(mi, linear_to_db(clampf(music_volume, 0.001, 1.0)))
	if si != -1:
		AudioServer.set_bus_volume_db(si, linear_to_db(clampf(sfx_volume, 0.001, 1.0)))

func set_volumes(p_music: float, p_sfx: float) -> void:
	music_volume = clampf(p_music, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	apply_volumes()

# ---------------------------------------------------------------------------
# PCM helpers
# ---------------------------------------------------------------------------
func _make_stream(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var n: int = samples.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	var i: int = 0
	while i < n:
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		bytes.encode_s16(i * 2, v)
		i += 1
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = n
	return stream

func _fit_freq(freq: float, dur: float) -> float:
	## Nearest frequency that completes whole cycles in dur (seamless loops).
	var cycles: float = maxf(roundf(freq * dur), 1.0)
	return cycles / dur

func _sine(t: float, freq: float) -> float:
	return sin(TAU * freq * t)

func _env(t: float, dur: float, attack: float, release: float) -> float:
	var a: float = clampf(t / maxf(attack, 0.0001), 0.0, 1.0)
	var r: float = clampf((dur - t) / maxf(release, 0.0001), 0.0, 1.0)
	return minf(a, r)

func _synth_tone(dur: float, freq_from: float, freq_to: float, wave: String,
		vol: float, attack: float = 0.005, release: float = 0.05) -> PackedFloat32Array:
	var n: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var i: int = 0
	while i < n:
		var t: float = float(i) / float(SAMPLE_RATE)
		var k: float = t / dur
		var freq: float = lerpf(freq_from, freq_to, k)
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = 0.0
		match wave:
			"sine":
				s = sin(phase)
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
				s *= 0.6
			"tri":
				s = asin(sin(phase)) * (2.0 / PI)
			_:
				s = sin(phase)
		out[i] = s * vol * _env(t, dur, attack, release)
		i += 1
	return out

func _synth_noise(dur: float, vol: float, smooth_passes: int, attack: float = 0.003, release: float = 0.03) -> PackedFloat32Array:
	var n: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var i: int = 0
	while i < n:
		out[i] = (_rng.randf() * 2.0 - 1.0) * vol
		i += 1
	for _p in smooth_passes:
		var prev: float = 0.0
		i = 0
		while i < n:
			var cur: float = out[i]
			out[i] = (prev + cur) * 0.5
			prev = cur
			i += 1
	i = 0
	while i < n:
		var t: float = float(i) / float(SAMPLE_RATE)
		out[i] *= _env(t, dur, attack, release)
		i += 1
	return out

func _mix(a: PackedFloat32Array, b: PackedFloat32Array, offset_seconds: float = 0.0) -> PackedFloat32Array:
	var offset: int = int(offset_seconds * float(SAMPLE_RATE))
	var n: int = maxi(a.size(), offset + b.size())
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var i: int = 0
	while i < n:
		var v: float = 0.0
		if i < a.size():
			v += a[i]
		if i >= offset and i - offset < b.size():
			v += b[i - offset]
		out[i] = clampf(v, -1.0, 1.0)
		i += 1
	return out

# ---------------------------------------------------------------------------
# SFX library — built on first use, then cached.
# ---------------------------------------------------------------------------
func _build_sfx(sfx_name: String) -> PackedFloat32Array:
	match sfx_name:
		"ui_click":
			return _synth_tone(0.06, 820.0, 620.0, "square", 0.25)
		"ui_open":
			return _mix(_synth_tone(0.07, 520.0, 520.0, "tri", 0.3), _synth_tone(0.09, 780.0, 780.0, "tri", 0.3), 0.06)
		"ui_close":
			return _mix(_synth_tone(0.07, 660.0, 660.0, "tri", 0.3), _synth_tone(0.09, 440.0, 440.0, "tri", 0.3), 0.06)
		"error":
			return _synth_tone(0.16, 160.0, 120.0, "square", 0.3)
		"swing":
			return _synth_noise(0.16, 0.5, 3, 0.02, 0.08)
		"hit":
			return _mix(_synth_noise(0.1, 0.55, 1), _synth_tone(0.1, 150.0, 90.0, "sine", 0.6))
		"hit_crit":
			var base: PackedFloat32Array = _mix(_synth_noise(0.14, 0.6, 1), _synth_tone(0.16, 120.0, 60.0, "sine", 0.7))
			return _mix(base, _synth_tone(0.12, 1500.0, 1900.0, "sine", 0.25), 0.02)
		"block":
			return _mix(_synth_tone(0.09, 1100.0, 1000.0, "tri", 0.35), _synth_noise(0.05, 0.3, 2))
		"parry":
			var ping: PackedFloat32Array = _mix(_synth_tone(0.16, 1750.0, 1750.0, "sine", 0.4), _synth_tone(0.2, 2300.0, 2300.0, "sine", 0.25), 0.03)
			return _mix(ping, _synth_noise(0.04, 0.3, 1))
		"dodge":
			return _synth_noise(0.14, 0.4, 4, 0.03, 0.08)
		"footstep":
			return _synth_noise(0.05, 0.22, 2, 0.002, 0.03)
		"jump":
			return _synth_tone(0.11, 300.0, 480.0, "tri", 0.25)
		"land":
			return _mix(_synth_noise(0.08, 0.3, 2), _synth_tone(0.08, 120.0, 80.0, "sine", 0.35))
		"pickup":
			return _mix(_synth_tone(0.07, 880.0, 880.0, "sine", 0.3), _synth_tone(0.09, 1320.0, 1320.0, "sine", 0.3), 0.07)
		"coin":
			return _mix(_synth_tone(0.05, 1100.0, 1100.0, "sine", 0.3), _synth_tone(0.07, 1650.0, 1650.0, "sine", 0.3), 0.05)
		"potion":
			return _mix(_synth_tone(0.12, 340.0, 520.0, "sine", 0.35), _synth_tone(0.14, 420.0, 640.0, "sine", 0.3), 0.1)
		"levelup":
			var arp: PackedFloat32Array = _synth_tone(0.1, 523.25, 523.25, "tri", 0.35)
			arp = _mix(arp, _synth_tone(0.1, 659.25, 659.25, "tri", 0.35), 0.1)
			arp = _mix(arp, _synth_tone(0.1, 783.99, 783.99, "tri", 0.35), 0.2)
			return _mix(arp, _synth_tone(0.28, 1046.5, 1046.5, "tri", 0.4), 0.3)
		"quest":
			return _mix(_synth_tone(0.14, 660.0, 660.0, "sine", 0.35), _synth_tone(0.2, 880.0, 880.0, "sine", 0.35), 0.12)
		"quest_done":
			var q: PackedFloat32Array = _synth_tone(0.12, 523.25, 523.25, "tri", 0.35)
			q = _mix(q, _synth_tone(0.12, 659.25, 659.25, "tri", 0.35), 0.12)
			q = _mix(q, _synth_tone(0.12, 783.99, 783.99, "tri", 0.35), 0.24)
			return _mix(q, _synth_tone(0.3, 1046.5, 1046.5, "tri", 0.4), 0.36)
		"arrow":
			return _mix(_synth_noise(0.08, 0.4, 2), _synth_tone(0.1, 320.0, 180.0, "tri", 0.3))
		"fireball":
			return _mix(_synth_noise(0.3, 0.6, 4, 0.05, 0.2), _synth_tone(0.25, 140.0, 70.0, "sine", 0.5))
		"frost":
			return _mix(_synth_noise(0.25, 0.3, 1), _synth_tone(0.3, 1800.0, 2400.0, "sine", 0.2))
		"zap":
			return _mix(_synth_tone(0.14, 900.0, 200.0, "square", 0.35), _synth_noise(0.12, 0.4, 1))
		"heal":
			var h: PackedFloat32Array = _synth_tone(0.16, 440.0, 440.0, "sine", 0.3)
			h = _mix(h, _synth_tone(0.16, 554.37, 554.37, "sine", 0.3), 0.1)
			return _mix(h, _synth_tone(0.22, 659.25, 659.25, "sine", 0.35), 0.2)
		"buff":
			return _mix(_synth_tone(0.2, 392.0, 392.0, "tri", 0.3), _synth_tone(0.25, 587.33, 587.33, "tri", 0.3), 0.08)
		"taunt":
			return _synth_tone(0.25, 220.0, 196.0, "square", 0.4)
		"growl":
			return _mix(_synth_tone(0.18, 120.0, 90.0, "square", 0.35), _synth_noise(0.18, 0.3, 3))
		"enemy_death":
			return _mix(_synth_tone(0.3, 300.0, 90.0, "tri", 0.4), _synth_noise(0.2, 0.3, 2))
		"player_hurt":
			return _mix(_synth_tone(0.14, 220.0, 140.0, "square", 0.4), _synth_noise(0.1, 0.4, 1))
		"player_death":
			var d: PackedFloat32Array = _synth_tone(0.3, 440.0, 415.3, "tri", 0.35)
			d = _mix(d, _synth_tone(0.3, 349.23, 329.63, "tri", 0.35), 0.28)
			return _mix(d, _synth_tone(0.5, 261.63, 246.94, "tri", 0.4), 0.56)
		"waystone":
			return _mix(_synth_tone(0.4, 330.0, 330.0, "sine", 0.3), _synth_tone(0.5, 495.0, 495.0, "sine", 0.25), 0.15)
		"discover":
			return _mix(_synth_tone(0.25, 587.33, 587.33, "sine", 0.25), _synth_tone(0.35, 880.0, 880.0, "sine", 0.25), 0.18)
		"smith":
			return _mix(_synth_tone(0.14, 2000.0, 1900.0, "sine", 0.4), _synth_noise(0.06, 0.4, 1))
		"mine":
			return _mix(_synth_tone(0.1, 700.0, 500.0, "square", 0.35), _synth_noise(0.08, 0.4, 1))
		"fish":
			return _mix(_synth_noise(0.25, 0.5, 2, 0.01, 0.15), _synth_tone(0.15, 500.0, 900.0, "sine", 0.2))
		"chest":
			return _mix(_synth_tone(0.12, 260.0, 200.0, "square", 0.3), _synth_tone(0.14, 390.0, 320.0, "square", 0.25), 0.1)
		_:
			push_error("AudioSys: unknown sfx '%s'" % sfx_name)
			return _synth_tone(0.05, 440.0, 440.0, "sine", 0.2)

func play_sfx(sfx_name: String, volume: float = 1.0, pitch: float = 1.0) -> void:
	if not _sfx_streams.has(sfx_name):
		_sfx_streams[sfx_name] = _make_stream(_build_sfx(sfx_name), false)
	var player: AudioStreamPlayer = _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	player.stream = _sfx_streams[sfx_name]
	player.volume_db = linear_to_db(clampf(volume, 0.02, 1.0))
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	player.play()

# ---------------------------------------------------------------------------
# Music — short seamless loops, synthesised the same way.
# ---------------------------------------------------------------------------
func _pad_chord(dur: float, freqs: Array, vol: float) -> PackedFloat32Array:
	var n: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var fitted: Array = []
	for f in freqs:
		fitted.append(_fit_freq(float(f), dur))
	var i: int = 0
	while i < n:
		var t: float = float(i) / float(SAMPLE_RATE)
		var v: float = 0.0
		for f in fitted:
			v += _sine(t, float(f))
		var lfo: float = 0.75 + 0.25 * _sine(t, _fit_freq(0.25, dur))
		out[i] = (v / float(fitted.size())) * vol * lfo
		i += 1
	return out

func _plucks(dur: float, notes: Array, note_dur: float, vol: float) -> PackedFloat32Array:
	var n: int = int(dur * float(SAMPLE_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var count: int = notes.size()
	var i: int = 0
	while i < n:
		var t: float = float(i) / float(SAMPLE_RATE)
		var idx: int = int(t / note_dur) % count
		var local: float = fmod(t, note_dur)
		var f: float = _fit_freq(float(notes[idx]), dur)
		var env: float = exp(-local * 6.0 / note_dur)
		out[i] = sin(TAU * f * t) * vol * env
		i += 1
	return out

func _build_music(track: String) -> PackedFloat32Array:
	var dur: float = 8.0
	match track:
		"music_title":
			var pad: PackedFloat32Array = _pad_chord(dur, [220.0, 261.63, 329.63], 0.22)
			var mel: PackedFloat32Array = _plucks(dur, [440.0, 523.25, 659.25, 523.25, 440.0, 392.0, 329.63, 392.0], 1.0, 0.16)
			return _mix(pad, mel)
		"music_day":
			var pad2: PackedFloat32Array = _pad_chord(dur, [196.0, 246.94, 293.66], 0.14)
			var arp: PackedFloat32Array = _plucks(dur, [523.25, 587.33, 659.25, 783.99, 659.25, 587.33, 523.25, 440.0], 0.5, 0.2)
			return _mix(pad2, arp)
		"music_night":
			var pad3: PackedFloat32Array = _pad_chord(dur, [164.81, 196.0, 246.94], 0.2)
			var bells: PackedFloat32Array = _plucks(dur, [659.25, 0.0, 523.25, 0.0, 440.0, 0.0, 392.0, 0.0], 1.0, 0.12)
			return _mix(pad3, bells)
		"music_boss":
			var dur_b: float = 8.0
			var n: int = int(dur_b * float(SAMPLE_RATE))
			var out: PackedFloat32Array = PackedFloat32Array()
			out.resize(n)
			var i: int = 0
			while i < n:
				var t: float = float(i) / float(SAMPLE_RATE)
				var beat: float = fmod(t, 0.5)
				var thump: float = exp(-beat * 18.0) * sin(TAU * 70.0 * t) * 0.5
				var riff_f: float = _fit_freq(110.0 if int(t * 2.0) % 2 == 0 else 130.81, dur_b)
				var riff: float = (1.0 if sin(TAU * riff_f * t) >= 0.0 else -1.0) * 0.12
				out[i] = clampf(thump + riff, -1.0, 1.0)
				i += 1
			return out
		_:
			push_error("AudioSys: unknown music '%s'" % track)
			return _pad_chord(dur, [220.0], 0.1)

func play_music(track: String) -> void:
	if _current_music == track and _music_player.playing:
		return
	if not _music_streams.has(track):
		_music_streams[track] = _make_stream(_build_music(track), true)
	_current_music = track
	_music_player.stream = _music_streams[track]
	_music_player.volume_db = linear_to_db(clampf(music_volume, 0.001, 1.0))
	_music_player.play()

func stop_music() -> void:
	_current_music = ""
	_music_player.stop()

func pregenerate_all() -> void:
	## Called during the loading screen so combat never hitches on synthesis.
	for track in ["music_title", "music_day", "music_night", "music_boss"]:
		if not _music_streams.has(track):
			_music_streams[track] = _make_stream(_build_music(track), true)
	for sfx_name in ["hit", "swing", "footstep", "pickup", "coin", "levelup", "player_hurt", "enemy_death", "quest", "ui_click"]:
		if not _sfx_streams.has(sfx_name):
			_sfx_streams[sfx_name] = _make_stream(_build_sfx(sfx_name), false)
