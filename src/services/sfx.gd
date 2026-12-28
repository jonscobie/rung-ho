extends Node
## Autoload. Plays sounds and music by catalog name.

const VOICES := 8

var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music := AudioStreamPlayer.new()
var _music_name := &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music.bus = &"Music"
	add_child(_music)
	for _i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Sfx"
		add_child(voice)
		_voices.append(voice)


func _exit_tree() -> void:
	stop_music()
	for voice in _voices:
		voice.stop()


func play(sound_name: StringName) -> void:
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = Assets.sound(sound_name)
	voice.play()


## Loops a track. Asking for the track already playing changes nothing.
func play_music(sound_name: StringName) -> void:
	if sound_name == _music_name:
		return
	_music_name = sound_name
	_music.stream = _looped(Assets.sound(sound_name))
	_music.play()


func stop_music() -> void:
	_music_name = &""
	_music.stop()


func _looped(stream: AudioStream) -> AudioStream:
	var wav := stream as AudioStreamWAV
	if wav != null and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream
