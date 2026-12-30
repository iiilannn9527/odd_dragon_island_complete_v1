extends Node
## Alpha-0.05 RC2 ASMR Audio Manager (loads real WAV files from res://assets/audio/)

var manifest: Dictionary = {}
var desk_pet_muted: bool = false
var master_muted: bool = false
var _player: AudioStreamPlayer = null

func _ready() -> void:
    _player = AudioStreamPlayer.new()
    add_child(_player)
    if FileAccess.file_exists("res://config/audio_sfx_manifest.json"):
        var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://config/audio_sfx_manifest.json"))
        if typeof(parsed) == TYPE_DICTIONARY:
            manifest = parsed

func play_sfx(sfx_id: String, is_desktop_pet: bool = false) -> bool:
    if master_muted or (is_desktop_pet and desk_pet_muted):
        return false
    var wav_path := "res://assets/audio/%s.wav" % sfx_id
    if ResourceLoader.exists(wav_path) and _player:
        _player.stream = load(wav_path)
        _player.play()
        return true
    return false
