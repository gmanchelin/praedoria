class_name SoundPlayer
extends Node
## Joue les sons du jeu (T16) : on lui demande un moment (SoundMoments), il trouve le son
## (SoundLibrary) et le joue sur son bus. Un son qui manque laisse le moment muet, sans rien bloquer.
##
## Deux bus (default_bus_layout.tres) : Musique (une musique ou un jingle à la fois, la suivante
## remplace la précédente) et Effets (une petite réserve de lecteurs, les effets se superposent). Leurs
## volumes se règlent séparément (AudioSettings) et sont gardés d'une partie à l'autre.
##
## Les boutons pressés sous le nœud surveillé (watch_buttons) font le son du bouton, ceux créés plus
## tard compris. Les autres moments viennent de l'écran : survol d'une carte, bandeau de phase,
## musiques et jingles, et les moments du combat, que la file d'animations (T15) déclenche au bon
## instant de chaque animation.
##
## `played` garde, dans l'ordre, les moments effectivement lancés : les tests l'examinent au lieu
## d'écouter (sans carte son, ils tournent avec le pilote audio factice).

enum Bus { MUSIC, EFFECTS }

const BUS_NAMES: Dictionary[Bus, StringName] = {Bus.MUSIC: &"Musique", Bus.EFFECTS: &"Effets"}
const MASTER_BUS: StringName = &"Master"
## Les effets qui peuvent sonner en même temps ; au-delà, le plus ancien laisse sa place.
const EFFECT_VOICES: int = 8
## Le journal des moments lancés garde les derniers seulement.
const MAX_PLAYED_ENTRIES: int = 200

var library: SoundLibrary = SoundLibrary.new()
var settings: AudioSettings
## Les moments lancés, du plus ancien au plus récent.
var played: Array[SoundMoments.Moment] = []
## L'horloge des intervalles minimaux, en millisecondes : un test la remplace.
var clock: Callable = Time.get_ticks_msec

var _music_player: AudioStreamPlayer
var _effect_players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _music_moment: int = SoundMoments.NO_MOMENT
var _last_start_ms: Dictionary[SoundMoments.Moment, int] = {}
var _watched_root: Node = null


## `settings_path` : le fichier des réglages (AudioSettings.DEFAULT_PATH), ou vide pour n'en lire ni
## écrire aucun.
func _init(settings_path: String = AudioSettings.DEFAULT_PATH) -> void:
	settings = AudioSettings.new(settings_path)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	for _voice: int in EFFECT_VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_effect_players.append(player)


func _ready() -> void:
	_ensure_buses()
	_music_player.bus = BUS_NAMES[Bus.MUSIC]
	for player: AudioStreamPlayer in _effect_players:
		player.bus = BUS_NAMES[Bus.EFFECTS]
	settings.load_file()
	_apply_volume(Bus.MUSIC)
	_apply_volume(Bus.EFFECTS)


## Joue le son de ce moment. Renvoie faux s'il n'a pas été lancé : son fichier manque, ou le même
## effet vient de partir (SoundMoments.MIN_INTERVALS_MS).
func play(moment: SoundMoments.Moment) -> bool:
	if SoundMoments.is_music(moment):
		return play_music(moment)
	var now: int = clock.call()
	if _too_soon(moment, now):
		return false
	var stream: AudioStream = library.stream_of(moment)
	if stream == null:
		return false
	var player: AudioStreamPlayer = _effect_players[_next_voice]
	_next_voice = (_next_voice + 1) % _effect_players.size()
	player.stream = stream
	player.play()
	_last_start_ms[moment] = now
	_note_played(moment)
	return true


## Remplace la musique en cours par celle de ce moment (une musique de fond ou un jingle). Si elle
## joue déjà, elle continue sans repartir du début. Si son fichier manque, la musique en cours
## s'arrête quand même : le moment reste muet.
func play_music(moment: SoundMoments.Moment) -> bool:
	if _music_moment == moment and _music_player.playing:
		return true
	var stream: AudioStream = library.stream_of(moment)
	if stream == null:
		stop_music()
		return false
	_music_player.stream = stream
	_music_player.play()
	_music_moment = moment
	_note_played(moment)
	return true


func stop_music() -> void:
	_music_player.stop()
	_music_moment = SoundMoments.NO_MOMENT


## La musique en cours (un moment de SoundMoments), ou SoundMoments.NO_MOMENT.
func current_music() -> int:
	return _music_moment if _music_player.playing else SoundMoments.NO_MOMENT


func is_music_playing() -> bool:
	return _music_player.playing


## Le volume de ce bus, de 0 (muet) à AudioSettings.MAX_LEVEL.
func volume_level(bus: Bus) -> int:
	return settings.music_level if bus == Bus.MUSIC else settings.effects_level


## Règle le volume de ce bus (borné à 0…MAX_LEVEL), l'applique et le garde dans les réglages.
func set_volume_level(bus: Bus, level: int) -> void:
	var clamped: int = AudioSettings.clamp_level(level)
	if bus == Bus.MUSIC:
		settings.music_level = clamped
	else:
		settings.effects_level = clamped
	_apply_volume(bus)
	settings.save_file()


func step_volume(bus: Bus, steps: int) -> void:
	set_volume_level(bus, volume_level(bus) + steps)


## Le gain appliqué au bus, en dB, et s'il est coupé.
func bus_volume_db(bus: Bus) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(BUS_NAMES[bus]))


func is_bus_muted(bus: Bus) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(BUS_NAMES[bus]))


## Chaque bouton sous `root`, présent ou ajouté plus tard, fait le son du bouton quand on le presse.
func watch_buttons(root: Node) -> void:
	_watched_root = root
	_watch_subtree(root)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _watch_subtree(node: Node) -> void:
	_watch_node(node)
	for child: Node in node.get_children():
		_watch_subtree(child)


func _on_node_added(node: Node) -> void:
	if _watched_root != null and is_instance_valid(_watched_root) and _watched_root.is_ancestor_of(node):
		_watch_node(node)


func _watch_node(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button != null and not button.pressed.is_connected(_on_button_pressed):
		button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	play(SoundMoments.Moment.BUTTON)


func _too_soon(moment: SoundMoments.Moment, now: int) -> bool:
	if not SoundMoments.MIN_INTERVALS_MS.has(moment) or not _last_start_ms.has(moment):
		return false
	return now - _last_start_ms[moment] < SoundMoments.MIN_INTERVALS_MS[moment]


func _note_played(moment: SoundMoments.Moment) -> void:
	played.append(moment)
	if played.size() > MAX_PLAYED_ENTRIES:
		played.remove_at(0)


func _apply_volume(bus: Bus) -> void:
	var index: int = AudioServer.get_bus_index(BUS_NAMES[bus])
	var level: int = volume_level(bus)
	AudioServer.set_bus_mute(index, level == 0)
	AudioServer.set_bus_volume_db(index, AudioSettings.level_to_db(level) if level > 0 else 0.0)


## Les bus viennent de default_bus_layout.tres ; s'il manquait, ils sont créés ici, envoyés vers
## Master, pour que les volumes se règlent quand même.
static func _ensure_buses() -> void:
	for bus: Bus in BUS_NAMES:
		if AudioServer.get_bus_index(BUS_NAMES[bus]) != -1:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, BUS_NAMES[bus])
		AudioServer.set_bus_send(index, MASTER_BUS)
