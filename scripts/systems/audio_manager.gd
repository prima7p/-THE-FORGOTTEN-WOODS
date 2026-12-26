extends Node

const AUDIO_DIR := "res://assets/audio/"

var _bgm_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _current_bgm: String = ""

var master_volume: float = 0.85
var bgm_volume: float = 0.70
var sfx_volume: float = 0.85

const SFX_POOL_SIZE := 8

const AUDIO_FILES := {
	"bgm_menu": "bgm_menu.wav",
	"bgm_forest": "bgm_forest.wav",
	"bgm_battle": "bgm_battle.wav",
	"bgm_boss": "bgm_boss.wav",
	"ambient_forest": "ambient_forest.wav",
	"footstep": "footstep.wav",
	"attack": "attack.wav",
	"magic": "magic.wav",
	"damage": "damage.wav",
	"heal": "heal.wav",
	"ui_click": "ui_click.wav",
	"level_up": "level_up.wav",
	"victory": "victory.wav",
	"defeat": "defeat.wav"
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	add_child(_bgm_player)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientPlayer"
	add_child(_ambient_player)

	for i in range(SFX_POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.name = "SFXPlayer_%d" % i
		add_child(sp)
		_sfx_players.append(sp)

	_preload_streams()
	_apply_volumes()

func _exit_tree() -> void:
	stop_all()
	_streams.clear()

func stop_all() -> void:
	if _bgm_player:
		_bgm_player.stop()
		_bgm_player.stream = null
	if _ambient_player:
		_ambient_player.stop()
		_ambient_player.stream = null
	for sp in _sfx_players:
		sp.stop()
		sp.stream = null
	_current_bgm = ""

func _preload_streams() -> void:
	for key in AUDIO_FILES.keys():
		var file_name: String = str(AUDIO_FILES[key])
		var path: String = AUDIO_DIR + file_name
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStream:
				if str(key).begins_with("bgm_") or str(key) == "ambient_forest":
					if stream is AudioStreamWAV:
						var wav: AudioStreamWAV = stream
						wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
						var frame_count: int = int(wav.data.size() / 2)
						if wav.stereo:
							frame_count = int(frame_count / 2)
						wav.loop_begin = 0
						wav.loop_end = frame_count
				_streams[str(key)] = stream

func set_volumes(p_master: float, p_bgm: float, p_sfx: float) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	bgm_volume = clampf(p_bgm, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	_apply_volumes()

func _linear_to_db_safe(val: float) -> float:
	if val <= 0.001:
		return -80.0
	return linear_to_db(val)

func _apply_volumes() -> void:
	if _bgm_player:
		_bgm_player.volume_db = _linear_to_db_safe(master_volume * bgm_volume * 0.55)
	if _ambient_player:
		_ambient_player.volume_db = _linear_to_db_safe(master_volume * bgm_volume * 0.35)
	for sp in _sfx_players:
		sp.volume_db = _linear_to_db_safe(master_volume * sfx_volume * 0.85)

func play_bgm(track_name: String) -> void:
	if _current_bgm == track_name and _bgm_player.playing:
		return
	_current_bgm = track_name
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _streams.get(track_name, null)
	if stream == null:
		return
	_bgm_player.stream = stream
	_apply_volumes()
	_bgm_player.play()

func stop_bgm() -> void:
	_current_bgm = ""
	if _bgm_player:
		_bgm_player.stop()

func play_ambient(enabled: bool) -> void:
	if not enabled:
		if _ambient_player:
			_ambient_player.stop()
		return
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _streams.get("ambient_forest", null)
	if stream == null:
		return
	if _ambient_player.stream != stream:
		_ambient_player.stream = stream
	_apply_volumes()
	if not _ambient_player.playing:
		_ambient_player.play()

func play_sfx(sfx_name: String, pitch_variance: float = 0.04) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _streams.get(sfx_name, null)
	if stream == null:
		return
	for sp in _sfx_players:
		if not sp.playing:
			sp.stream = stream
			sp.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
			sp.volume_db = _linear_to_db_safe(master_volume * sfx_volume * 0.85)
			sp.play()
			return
	var fallback := _sfx_players[0]
	fallback.stream = stream
	fallback.pitch_scale = 1.0
	fallback.play()
