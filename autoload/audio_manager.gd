extends Node
## Named buses and runtime-loaded WAVs: first editor import can register this
## autoload before imported resource loaders are ready. No parse-time WAV loads.
## Original audio is reproducible with tools/generate_assets.py.

const SOUNDS: Dictionary = {
	"jump": "res://assets/audio/jump.wav",
	"coin": "res://assets/audio/coin.wav",
	"stomp": "res://assets/audio/stomp.wav",
	"hurt": "res://assets/audio/hurt.wav",
	"win": "res://assets/audio/win.wav",
	"click": "res://assets/audio/click.wav",
}
const MUSIC: String = "res://assets/audio/music_loop.wav"

var _players: Dictionary = {}
var _music_player: AudioStreamPlayer


func _ready() -> void:
	# UI clicks must play even while the gameplay tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for sound_name: String in SOUNDS:
		var player := AudioStreamPlayer.new()
		var stream: AudioStreamWAV = load(str(SOUNDS[sound_name])) as AudioStreamWAV
		if stream == null:
			push_error("Audio import missing: " + str(SOUNDS[sound_name]))
			player.free()
			continue
		player.stream = stream
		player.bus = "SFX"
		player.max_polyphony = 4
		add_child(player)
		_players[sound_name] = player
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	_music_player.volume_db = -6.0
	var source: AudioStreamWAV = load(MUSIC) as AudioStreamWAV
	if source == null:
		push_error("Audio import missing: " + MUSIC)
		add_child(_music_player)
		return
	var music: AudioStreamWAV = source.duplicate() as AudioStreamWAV
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.loop_begin = 0
	music.loop_end = int(music.get_length() * music.mix_rate)
	_music_player.stream = music
	# Music pauses with the gameplay tree; SFX remain available to UI.
	_music_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_music_player)


func play(sound_name: String) -> void:
	if _players.has(sound_name):
		var player: AudioStreamPlayer = _players[sound_name]
		player.pitch_scale = randf_range(0.97, 1.03)
		player.play()


func play_music() -> void:
	if not _music_player.playing:
		_music_player.play()


func stop_music() -> void:
	_music_player.stop()


func stop_all() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()
	if is_instance_valid(_music_player):
		_music_player.stop()


func _exit_tree() -> void:
	stop_all()
