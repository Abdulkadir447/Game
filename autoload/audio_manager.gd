extends Node
## godot-audio skill: named buses, preloaded WAVs, overlapping SFX.
## Original audio is reproducible with tools/generate_assets.py.

const SOUNDS: Dictionary = {
	"jump": preload("res://assets/audio/jump.wav"),
	"coin": preload("res://assets/audio/coin.wav"),
	"stomp": preload("res://assets/audio/stomp.wav"),
	"hurt": preload("res://assets/audio/hurt.wav"),
	"win": preload("res://assets/audio/win.wav"),
	"click": preload("res://assets/audio/click.wav"),
}
const MUSIC: AudioStreamWAV = preload("res://assets/audio/music_loop.wav")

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
		player.stream = SOUNDS[sound_name]
		player.bus = "SFX"
		player.max_polyphony = 4
		add_child(player)
		_players[sound_name] = player
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	_music_player.volume_db = -6.0
	var music: AudioStreamWAV = MUSIC.duplicate() as AudioStreamWAV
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
