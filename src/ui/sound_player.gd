class_name SoundPlayer
extends Node
## Joue les sons du jeu (T16) : on lui demande un son (SoundTable), ou on lui annonce un moment
## d'animation (play_moment, branché sur AnimationQueue.moment_reached) ; il trouve le fichier
## (SoundLibrary) et le joue sur son bus. Un son qui manque laisse son moment muet, sans rien bloquer.
##
## Deux bus (default_bus_layout.tres) : Musique (une musique ou un jingle à la fois, le suivant coupe
## le précédent) et Effets (une réserve fixe de lecteurs, créée une fois pour toutes : les effets se
## superposent, un même effet au plus AudioSettings.MAX_VOICES_PER_SOUND fois). Leurs volumes se
## règlent séparément (AudioSettings), s'appliquent aussitôt et sont gardés d'une partie à l'autre. Un
## effet en rafale (la pioche de la donne, T28) part au plus tous les AudioSettings.MIN_INTERVALS_MS, et
## de plus en plus doux (AudioSettings.BURST_*).
##
## Les boutons pressés sous le nœud surveillé (watch_buttons) font le son du bouton, ceux créés plus
## tard compris. Le survol d'une carte (play_hover) et les musiques viennent de l'écran.
##
## `played` garde, dans l'ordre, les sons effectivement lancés, et sound_started les annonce (avec
## last_volume_db, le volume de chacun) : les tests les examinent au lieu d'écouter (sans carte son, ils
## tournent avec le pilote audio factice). Avec l'argument AudioSettings.TRACE_ARGUMENT, chaque moment et
## chaque son (et son volume propre) s'écrivent dans la console.

## Un son vient de partir. `source` : ce qui l'a déclenché (le nom du moment d'animation, ou
## BUTTON_SOURCE, HOVER_SOURCE, SCREEN_SOURCE).
signal sound_started(sound: SoundTable.Sound, source: StringName)

enum Bus { MUSIC, EFFECTS }

const BUS_NAMES: Dictionary[Bus, StringName] = {Bus.MUSIC: &"Musique", Bus.EFFECTS: &"Effets"}
const MASTER_BUS: StringName = &"Master"
## Le journal des sons lancés garde les derniers seulement.
const MAX_PLAYED_ENTRIES: int = 200
## Les sources des sons qui n'accompagnent aucune animation.
const BUTTON_SOURCE: StringName = &"bouton"
const HOVER_SOURCE: StringName = &"survol"
const SCREEN_SOURCE: StringName = &"ecran"

var library: SoundLibrary = SoundLibrary.new()
var settings: AudioSettings
## Le joueur que joue l'IA, ou -1 à deux joueurs : le jingle de la fin se choisit du point de vue du
## joueur humain (SoundTable.end_jingle).
var ai_player_index: int = -1
## Les sons lancés, du plus ancien au plus récent.
var played: Array[SoundTable.Sound] = []
## L'horloge des intervalles minimaux, en millisecondes : un test la remplace.
var clock: Callable = Time.get_ticks_msec
## Écrit chaque moment et chaque son dans la console (AudioSettings.TRACE_ARGUMENT).
var trace: bool = false

var _music_player: AudioStreamPlayer
var _effect_players: Array[AudioStreamPlayer] = []
## Pour chaque lecteur d'effet : le son qu'il a lancé en dernier (SoundTable.NO_SOUND : aucun), et son
## numéro de départ (le plus petit est le plus ancien).
var _voice_sounds: Array[int] = []
var _voice_starts: Array[int] = []
var _starts: int = 0
var _music_sound: int = SoundTable.NO_SOUND
var _last_start_ms: Dictionary[SoundTable.Sound, int] = {}
## Les rafales (AudioSettings.BURST_GAP_MS) : pour chaque effet qui s'y adoucit, l'heure de sa dernière
## demande (lancée ou non), et le nombre de fois qu'il est parti depuis le début de sa rafale.
var _burst_last_ms: Dictionary[SoundTable.Sound, int] = {}
var _burst_starts: Dictionary[SoundTable.Sound, int] = {}
## Le volume propre (en dB) de chaque son à son dernier départ.
var _last_volume_db: Dictionary[SoundTable.Sound, float] = {}
var _watched_root: Node = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## `settings_path` : le fichier des réglages (AudioSettings.DEFAULT_PATH), ou vide pour n'en lire ni
## écrire aucun.
func _init(settings_path: String = AudioSettings.DEFAULT_PATH) -> void:
	settings = AudioSettings.new(settings_path)
	trace = OS.get_cmdline_user_args().has(AudioSettings.TRACE_ARGUMENT)
	_rng.randomize()
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	for _voice: int in AudioSettings.EFFECT_VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_effect_players.append(player)
		_voice_sounds.append(SoundTable.NO_SOUND)
		_voice_starts.append(0)


func _ready() -> void:
	_ensure_buses()
	_music_player.bus = BUS_NAMES[Bus.MUSIC]
	for player: AudioStreamPlayer in _effect_players:
		player.bus = BUS_NAMES[Bus.EFFECTS]
	settings.load_file()
	_apply_volume(Bus.MUSIC)
	_apply_volume(Bus.EFFECTS)


## Un moment d'animation (AnimationQueue.moment_reached) : joue ses sons (SoundTable.sounds_for), ou,
## à la fin du match, le jingle du joueur.
func play_moment(moment: AnimationMoment) -> void:
	if moment.name == AnimationMoment.MATCH_ENDED:
		_play_end_jingle(moment)
		return
	var sounds: Array[SoundTable.Sound] = SoundTable.sounds_for(moment)
	if sounds.is_empty():
		_trace(_describe(moment), "(muet)")
	for sound: SoundTable.Sound in sounds:
		play(sound, moment.name, _describe(moment))


## La souris passe sur cet élément : une carte ou un commandant font un petit son ; un emplacement
## vide, un dos de carte, une pile ou des compteurs, non.
func play_hover(view: Control) -> bool:
	if not _shows_a_card(view):
		return false
	return play(SoundTable.Sound.HOVER, HOVER_SOURCE)


## Joue ce son. Renvoie faux s'il n'a pas été lancé : son fichier manque, ou le même effet vient de
## partir (AudioSettings.MIN_INTERVALS_MS). Dans une rafale, il part plus doux (AudioSettings.BURST_*).
## `detail` ne sert qu'à la trace.
func play(sound: SoundTable.Sound, source: StringName = SCREEN_SOURCE, detail: String = "") -> bool:
	if SoundTable.is_music(sound):
		return play_music(sound, source, detail)
	var shown_source: String = detail if detail != "" else String(source)
	var now: int = clock.call()
	var rank: int = _burst_rank(sound, now)
	if _too_soon(sound, now):
		_trace(shown_source, "%s (trop tôt)" % SoundTable.file_name(sound))
		return false
	var stream: AudioStream = library.stream_of(sound)
	if stream == null:
		_trace(shown_source, "%s (fichier manquant : muet)" % SoundTable.file_name(sound))
		return false
	var voice: int = _voice_for(sound)
	var player: AudioStreamPlayer = _effect_players[voice]
	var volume_db: float = AudioSettings.burst_volume_db(sound, rank)
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = _pitch_scale(sound)
	player.play()
	_voice_sounds[voice] = sound
	_starts += 1
	_voice_starts[voice] = _starts
	_last_start_ms[sound] = now
	if _burst_starts.has(sound):
		_burst_starts[sound] += 1
	_note_played(sound, source, shown_source, volume_db)
	return true


## Remplace la musique en cours par celle de ce son (une musique de fond ou un jingle) : jamais deux
## à la fois. Si elle joue déjà, elle continue sans repartir du début. Si son fichier manque, la
## musique en cours s'arrête quand même : le moment reste muet. `detail` ne sert qu'à la trace.
func play_music(sound: SoundTable.Sound, source: StringName = SCREEN_SOURCE, detail: String = "") -> bool:
	if _music_sound == sound and _music_player.playing:
		return true
	var shown_source: String = detail if detail != "" else String(source)
	var stream: AudioStream = library.stream_of(sound)
	if stream == null:
		stop_music()
		_trace(shown_source, "%s (fichier manquant : muet)" % SoundTable.file_name(sound))
		return false
	var volume_db: float = AudioSettings.sound_volume_db(sound)
	_music_player.stream = stream
	_music_player.volume_db = volume_db
	_music_player.play()
	_music_sound = sound
	_note_played(sound, source, shown_source, volume_db)
	return true


func stop_music() -> void:
	_music_player.stop()
	_music_sound = SoundTable.NO_SOUND


## La musique en cours (un son de SoundTable), ou SoundTable.NO_SOUND.
func current_music() -> int:
	return _music_sound if _music_player.playing else SoundTable.NO_SOUND


func is_music_playing() -> bool:
	return _music_player.playing


## Le volume propre de ce son à son dernier départ, en dB (AudioSettings : son volume, adouci dans une
## rafale) ; 0 s'il n'est jamais parti. À lire quand sound_started l'annonce.
func last_volume_db(sound: SoundTable.Sound) -> float:
	return _last_volume_db.get(sound, 0.0)


## Les lecteurs d'effets qui jouent ce son en ce moment.
func voices_playing(sound: SoundTable.Sound) -> int:
	return _voices_of(sound).size()


## Les lecteurs de ce SoundPlayer : la musique et la réserve des effets. Leur nombre ne change jamais.
func player_count() -> int:
	return 1 + _effect_players.size()


## Le volume de ce bus, de 0 (muet) à AudioSettings.MAX_LEVEL.
func volume_level(bus: Bus) -> int:
	return settings.music_level if bus == Bus.MUSIC else settings.effects_level


## Règle le volume de ce bus (borné à 0…MAX_LEVEL), l'applique aussitôt et le garde dans les réglages.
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
	play(SoundTable.Sound.BUTTON, BUTTON_SOURCE)


## La fin du match : le jingle de la victoire ou de la défaite coupe la musique de combat ; un match nul
## l'arrête.
func _play_end_jingle(moment: AnimationMoment) -> void:
	var jingle: int = SoundTable.end_jingle(moment.player_index, ai_player_index)
	if jingle == SoundTable.NO_SOUND:
		stop_music()
		_trace(_describe(moment), "musique arrêtée (match nul)")
		return
	play_music(jingle as SoundTable.Sound, moment.name, _describe(moment))


## Le lecteur qui jouera ce son : si ce son sonne déjà MAX_VOICES_PER_SOUND fois, sa voix la plus
## ancienne ; sinon un lecteur libre ; sinon le plus ancien de tous.
func _voice_for(sound: SoundTable.Sound) -> int:
	var same: Array[int] = _voices_of(sound)
	if same.size() >= AudioSettings.MAX_VOICES_PER_SOUND:
		return _oldest(same)
	var all: Array[int] = []
	for voice: int in _effect_players.size():
		if not _effect_players[voice].playing:
			return voice
		all.append(voice)
	return _oldest(all)


func _voices_of(sound: SoundTable.Sound) -> Array[int]:
	var voices: Array[int] = []
	for voice: int in _effect_players.size():
		if _effect_players[voice].playing and _voice_sounds[voice] == sound:
			voices.append(voice)
	return voices


func _oldest(voices: Array[int]) -> int:
	var oldest: int = voices[0]
	for voice: int in voices:
		if _voice_starts[voice] < _voice_starts[oldest]:
			oldest = voice
	return oldest


func _pitch_scale(sound: SoundTable.Sound) -> float:
	var variation: float = AudioSettings.pitch_variation(sound)
	return 1.0 + _rng.randf_range(-variation, variation) if variation > 0.0 else 1.0


func _too_soon(sound: SoundTable.Sound, now: int) -> bool:
	if not AudioSettings.MIN_INTERVALS_MS.has(sound) or not _last_start_ms.has(sound):
		return false
	return now - _last_start_ms[sound] < AudioSettings.MIN_INTERVALS_MS[sound]


## Une demande de ce son, à cette heure : son rang dans sa rafale (le nombre de fois qu'il est déjà parti
## depuis qu'elle a commencé), 0 s'il ne s'adoucit pas en rafale ou si la demande en ouvre une nouvelle
## (la précédente date de plus de BURST_GAP_MS). Chaque demande prolonge la rafale, même celle qui ne
## partira pas (trop tôt).
func _burst_rank(sound: SoundTable.Sound, now: int) -> int:
	if not AudioSettings.softens_in_bursts(sound):
		return 0
	var continues: bool = _burst_last_ms.has(sound) and now - _burst_last_ms[sound] <= AudioSettings.BURST_GAP_MS[sound]
	_burst_last_ms[sound] = now
	if not continues:
		_burst_starts[sound] = 0
	return _burst_starts[sound]


func _note_played(sound: SoundTable.Sound, source: StringName, shown_source: String, volume_db: float) -> void:
	played.append(sound)
	if played.size() > MAX_PLAYED_ENTRIES:
		played.remove_at(0)
	_last_volume_db[sound] = volume_db
	_trace(shown_source, _traced_name(sound, volume_db))
	sound_started.emit(sound, source)


## Le son pour la trace : son fichier, et son volume propre s'il en a un.
static func _traced_name(sound: SoundTable.Sound, volume_db: float) -> String:
	if is_zero_approx(volume_db):
		return SoundTable.file_name(sound)
	return "%s (%+.0f dB)" % [SoundTable.file_name(sound), volume_db]


## Une ligne de la trace : l'heure, ce qui a déclenché, ce qui sonne.
func _trace(source: String, what: String) -> void:
	if trace:
		print("%s %9.3f s  %-34s -> %s" % [AudioSettings.TRACE_PREFIX, Time.get_ticks_usec() / 1000000.0, source, what])


## Le moment pour la trace : son nom, son joueur et son montant.
static func _describe(moment: AnimationMoment) -> String:
	return "%s j%d m%d" % [moment.name, moment.player_index, moment.amount]


static func _shows_a_card(view: Control) -> bool:
	var card_view: CardView = view as CardView
	if card_view != null:
		return card_view.mode in [CardView.Mode.CARD, CardView.Mode.COMMANDER]
	var big: BigCardView = view as BigCardView
	return big != null and big.card != null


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
