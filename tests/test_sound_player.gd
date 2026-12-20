extends GutTest
## T16 : la table des moments sonores (SoundMoments), la bibliothèque qui trouve leurs fichiers
## (SoundLibrary), les volumes (AudioSettings) et le lecteur (SoundPlayer). Les tests regardent le
## journal des moments lancés (played) : sans carte son, ils tournent avec le pilote audio factice.

const MISSING_DIRECTORY: String = "res://tests/sons_introuvables"
## Un fichier de réglages propre aux tests, effacé après chacun.
const TEST_SETTINGS_PATH: String = "user://test_reglages_audio.cfg"
const SFX_DIRECTORY: String = "res://data/audio/sfx"

var sound: SoundPlayer
var now_ms: int = 0


func before_each() -> void:
	now_ms = 1000
	sound = _new_player("")


func after_each() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _new_player(settings_path: String) -> SoundPlayer:
	var player := SoundPlayer.new(settings_path)
	player.clock = func() -> int: return now_ms
	add_child_autofree(player)
	return player


## Chaque moment a son nom de fichier, et ce fichier existe et se charge.
func test_every_moment_has_a_sound_file() -> void:
	var library := SoundLibrary.new()
	assert_eq(SoundMoments.SOUND_NAMES.size(), SoundMoments.Moment.size(), "un nom par moment")
	for moment: SoundMoments.Moment in SoundMoments.Moment.values():
		var path: String = library.path_of(moment)
		assert_true(ResourceLoader.exists(path), "%s : %s manque" % [SoundMoments.Moment.keys()[moment], path])
		assert_not_null(library.stream_of(moment), path)
	assert_eq(library.missing_paths(), [] as Array[String])


## La table relie les 16 sons du jeu (les 14 effets, les 2 jingles) et les 2 musiques : aucun effet de
## data/audio/sfx/ n'est oublié.
func test_every_effect_file_has_its_moment() -> void:
	var names: Array[String] = []
	names.assign(SoundMoments.SOUND_NAMES.values())
	var effects: int = 0
	for file: String in DirAccess.get_files_at(SFX_DIRECTORY):
		if file.get_extension() != SoundLibrary.EFFECT_EXTENSION:
			continue
		effects += 1
		assert_has(names, file.get_basename(), "%s n'a pas de moment" % file)
	assert_eq(effects, 14)
	assert_eq(SoundMoments.SOUND_NAMES.size() - SoundMoments.MUSIC_MOMENTS.size() + 2, 16, "14 effets et 2 jingles")


## Les musiques et les jingles passent par le bus Musique, les autres moments par le bus Effets.
func test_music_moments_are_the_music_and_the_jingles() -> void:
	for moment: SoundMoments.Moment in [
		SoundMoments.Moment.VICTORY, SoundMoments.Moment.DEFEAT,
		SoundMoments.Moment.PRE_COMBAT_MUSIC, SoundMoments.Moment.BATTLE_MUSIC,
	]:
		assert_true(SoundMoments.is_music(moment))
	assert_false(SoundMoments.is_music(SoundMoments.Moment.HIT_WOUNDS))
	assert_false(SoundMoments.is_music(SoundMoments.Moment.BUTTON))


## Un son qui manque laisse son moment muet : un avertissement dans la console, une seule fois, et rien
## ne s'arrête.
func test_a_missing_sound_is_silent_with_one_warning() -> void:
	sound.library.effects_directory = MISSING_DIRECTORY
	assert_false(sound.play(SoundMoments.Moment.CARD_DRAWN))
	assert_push_warning("Son introuvable")
	assert_false(sound.play(SoundMoments.Moment.CARD_DRAWN), "toujours muet")
	assert_push_warning_count(1, "un seul avertissement par fichier")
	assert_eq(sound.played, [] as Array[SoundMoments.Moment])
	assert_true(sound.play(SoundMoments.Moment.BATTLE_MUSIC), "les autres sons jouent")
	assert_eq(sound.library.missing_paths(), [MISSING_DIRECTORY.path_join("carte_piochee.wav")] as Array[String])


## Une musique qui manque arrête celle d'avant : le moment reste muet.
func test_a_missing_music_stops_the_previous_one() -> void:
	sound.play_music(SoundMoments.Moment.PRE_COMBAT_MUSIC)
	sound.library.music_directory = MISSING_DIRECTORY
	assert_false(sound.play_music(SoundMoments.Moment.BATTLE_MUSIC))
	assert_push_warning("Son introuvable")
	assert_false(sound.is_music_playing())
	assert_eq(sound.current_music(), SoundMoments.NO_MOMENT)


func test_an_effect_is_played_and_logged() -> void:
	assert_true(sound.play(SoundMoments.Moment.HIT_WOUNDS))
	assert_true(sound.play(SoundMoments.Moment.FEATHER))
	assert_eq(sound.played, [SoundMoments.Moment.HIT_WOUNDS, SoundMoments.Moment.FEATHER] as Array[SoundMoments.Moment])
	assert_false(sound.is_music_playing(), "un effet ne touche pas à la musique")


## Les effets se superposent : chacun prend le lecteur suivant de la réserve.
func test_effects_overlap() -> void:
	for _index: int in 3:
		sound.play(SoundMoments.Moment.SUMMON)
	var playing: int = 0
	for child: Node in sound.get_children():
		var player: AudioStreamPlayer = child as AudioStreamPlayer
		if player != null and player.playing and player.bus == SoundPlayer.BUS_NAMES[SoundPlayer.Bus.EFFECTS]:
			playing += 1
	assert_eq(playing, 3)


## Une musique remplace la précédente ; la même, déjà en cours, ne repart pas du début.
func test_one_music_at_a_time() -> void:
	sound.play_music(SoundMoments.Moment.PRE_COMBAT_MUSIC)
	assert_eq(sound.current_music(), SoundMoments.Moment.PRE_COMBAT_MUSIC)
	sound.play_music(SoundMoments.Moment.BATTLE_MUSIC)
	assert_eq(sound.current_music(), SoundMoments.Moment.BATTLE_MUSIC)
	sound.play_music(SoundMoments.Moment.BATTLE_MUSIC)
	assert_eq(sound.played.count(SoundMoments.Moment.BATTLE_MUSIC), 1, "elle continue")
	assert_true(sound.play(SoundMoments.Moment.VICTORY), "un jingle passe par play aussi")
	assert_eq(sound.current_music(), SoundMoments.Moment.VICTORY)
	sound.stop_music()
	assert_false(sound.is_music_playing())


## Balayer la main à la souris ne mitraille pas : le son du survol attend son intervalle minimal.
func test_the_hover_sound_is_throttled() -> void:
	var interval: int = SoundMoments.MIN_INTERVALS_MS[SoundMoments.Moment.HOVER]
	assert_true(sound.play(SoundMoments.Moment.HOVER))
	now_ms += interval - 1
	assert_false(sound.play(SoundMoments.Moment.HOVER), "trop tôt")
	now_ms += 1
	assert_true(sound.play(SoundMoments.Moment.HOVER))
	assert_eq(sound.played.count(SoundMoments.Moment.HOVER), 2)


## Les autres effets n'ont pas d'intervalle : deux coups au même instant sonnent tous les deux.
func test_other_effects_are_not_throttled() -> void:
	assert_true(sound.play(SoundMoments.Moment.HIT_WOUNDS))
	assert_true(sound.play(SoundMoments.Moment.HIT_WOUNDS))


## Les bus Musique et Effets existent (default_bus_layout.tres) et envoient vers Master.
func test_the_two_buses_exist() -> void:
	for bus: SoundPlayer.Bus in SoundPlayer.BUS_NAMES:
		var index: int = AudioServer.get_bus_index(SoundPlayer.BUS_NAMES[bus])
		assert_ne(index, -1, SoundPlayer.BUS_NAMES[bus])
		assert_eq(AudioServer.get_bus_send(index), SoundPlayer.MASTER_BUS)


## Par défaut, la musique est environ 6 dB sous les effets.
func test_the_music_is_about_6_db_below_the_effects_by_default() -> void:
	assert_eq(sound.volume_level(SoundPlayer.Bus.MUSIC), AudioSettings.DEFAULT_MUSIC_LEVEL)
	assert_eq(sound.volume_level(SoundPlayer.Bus.EFFECTS), AudioSettings.MAX_LEVEL)
	assert_almost_eq(sound.bus_volume_db(SoundPlayer.Bus.EFFECTS), 0.0, 0.01)
	assert_almost_eq(sound.bus_volume_db(SoundPlayer.Bus.MUSIC), -6.0, 0.5)
	assert_false(sound.is_bus_muted(SoundPlayer.Bus.MUSIC))


## Les volumes restent entre 0 et le maximum ; à 0, le bus est coupé.
func test_volumes_are_clamped_and_zero_mutes() -> void:
	sound.set_volume_level(SoundPlayer.Bus.EFFECTS, 99)
	assert_eq(sound.volume_level(SoundPlayer.Bus.EFFECTS), AudioSettings.MAX_LEVEL)
	sound.set_volume_level(SoundPlayer.Bus.MUSIC, -3)
	assert_eq(sound.volume_level(SoundPlayer.Bus.MUSIC), 0)
	assert_true(sound.is_bus_muted(SoundPlayer.Bus.MUSIC))
	sound.step_volume(SoundPlayer.Bus.MUSIC, 1)
	assert_eq(sound.volume_level(SoundPlayer.Bus.MUSIC), 1)
	assert_false(sound.is_bus_muted(SoundPlayer.Bus.MUSIC))
	assert_almost_eq(sound.bus_volume_db(SoundPlayer.Bus.MUSIC), AudioSettings.level_to_db(1), 0.01)
	sound.step_volume(SoundPlayer.Bus.EFFECTS, -2)
	assert_eq(sound.volume_level(SoundPlayer.Bus.EFFECTS), AudioSettings.MAX_LEVEL - 2)
	assert_lt(sound.bus_volume_db(SoundPlayer.Bus.EFFECTS), 0.0)


## Chaque cran baisse le gain : la courbe des niveaux descend sans palier.
func test_each_level_is_quieter_than_the_next() -> void:
	for level: int in range(1, AudioSettings.MAX_LEVEL):
		assert_lt(AudioSettings.level_to_db(level), AudioSettings.level_to_db(level + 1))
	assert_almost_eq(AudioSettings.level_to_db(AudioSettings.MAX_LEVEL), 0.0, 0.001)


## Les volumes réglés sont gardés : un nouveau lecteur les retrouve dans le fichier des réglages.
func test_volumes_persist_in_the_settings_file() -> void:
	var first: SoundPlayer = _new_player(TEST_SETTINGS_PATH)
	first.set_volume_level(SoundPlayer.Bus.MUSIC, 3)
	first.set_volume_level(SoundPlayer.Bus.EFFECTS, 8)
	assert_true(FileAccess.file_exists(TEST_SETTINGS_PATH))
	var second: SoundPlayer = _new_player(TEST_SETTINGS_PATH)
	assert_eq(second.volume_level(SoundPlayer.Bus.MUSIC), 3)
	assert_eq(second.volume_level(SoundPlayer.Bus.EFFECTS), 8)
	assert_almost_eq(second.bus_volume_db(SoundPlayer.Bus.MUSIC), AudioSettings.level_to_db(3), 0.01)


## Une valeur hors bornes dans le fichier est bornée ; les autres sections du fichier sont gardées.
func test_the_settings_file_is_read_with_care() -> void:
	var config := ConfigFile.new()
	config.set_value(AudioSettings.SECTION, AudioSettings.MUSIC_KEY, 42)
	config.set_value("affichage", "plein_ecran", true)
	config.save(TEST_SETTINGS_PATH)
	var settings := AudioSettings.new(TEST_SETTINGS_PATH)
	settings.load_file()
	assert_eq(settings.music_level, AudioSettings.MAX_LEVEL)
	assert_eq(settings.effects_level, AudioSettings.DEFAULT_EFFECTS_LEVEL, "absente : la valeur par défaut")
	settings.effects_level = 4
	settings.save_file()
	var saved := ConfigFile.new()
	saved.load(TEST_SETTINGS_PATH)
	assert_eq(saved.get_value("affichage", "plein_ecran", false), true)
	assert_eq(saved.get_value(AudioSettings.SECTION, AudioSettings.EFFECTS_KEY, 0), 4)


## Sans chemin, rien n'est lu ni écrit : les tests ne touchent pas aux réglages du joueur.
func test_without_a_path_nothing_is_written() -> void:
	sound.set_volume_level(SoundPlayer.Bus.MUSIC, 2)
	assert_eq(sound.settings.path, "")
	assert_false(FileAccess.file_exists(TEST_SETTINGS_PATH))


## Les boutons surveillés font le son du bouton, ceux ajoutés plus tard compris, une fois par clic.
func test_watched_buttons_make_the_button_sound() -> void:
	var root := Control.new()
	add_child_autofree(root)
	var early := Button.new()
	root.add_child(early)
	sound.watch_buttons(root)
	sound.watch_buttons(root)
	var late := Button.new()
	root.add_child(late)
	var outside := Button.new()
	add_child_autofree(outside)
	early.pressed.emit()
	late.pressed.emit()
	outside.pressed.emit()
	assert_eq(sound.played, [SoundMoments.Moment.BUTTON, SoundMoments.Moment.BUTTON] as Array[SoundMoments.Moment])


## Le jingle de la fin : contre l'IA, la victoire ou la défaite du joueur ; à deux, la victoire (le
## gagnant est devant l'écran) ; un match nul, aucun.
func test_the_end_jingle() -> void:
	var victory: MatchState.Outcome = MatchState.Outcome.VICTORY
	assert_eq(SoundMoments.end_jingle(victory, 0, 1), SoundMoments.Moment.VICTORY)
	assert_eq(SoundMoments.end_jingle(victory, 1, 1), SoundMoments.Moment.DEFEAT)
	assert_eq(SoundMoments.end_jingle(victory, 0, 0), SoundMoments.Moment.DEFEAT)
	assert_eq(SoundMoments.end_jingle(victory, 1, -1), SoundMoments.Moment.VICTORY, "à deux")
	assert_eq(SoundMoments.end_jingle(MatchState.Outcome.TIE, 0, 1), SoundMoments.NO_MOMENT)
	assert_eq(SoundMoments.end_jingle(MatchState.Outcome.IN_PROGRESS, -1, 1), SoundMoments.NO_MOMENT)
