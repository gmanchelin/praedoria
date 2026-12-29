extends GutTest
## T16 : la table des sons (SoundTable), la bibliothèque qui trouve leurs fichiers (SoundLibrary), les
## réglages (AudioSettings) et le lecteur (SoundPlayer). Les tests regardent le journal des sons lancés
## (played) : sans carte son, ils tournent avec le pilote audio factice.

const MISSING_DIRECTORY: String = "res://tests/sons_introuvables"
## Un fichier de réglages propre aux tests, effacé après chacun.
const TEST_SETTINGS_PATH: String = "user://test_reglages_audio.cfg"
const SFX_DIRECTORY: String = "res://data/audio/sfx"
const BATRACHIANS: int = 0
const BIRDS: int = 1
## Assez pour remplir la réserve plusieurs fois.
const MANY_PLAYS: int = 50
## Deux pioches assez éloignées pour ne jamais faire une rafale (une par tour).
const SPACED_DRAWS_MS: int = 2000
const MILLISECONDS: float = 1000.0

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


static func _moment(moment_name: StringName, player_index: int = BATRACHIANS, amount: int = 0, card: CardInstance = null) -> AnimationMoment:
	var moment := AnimationMoment.new(moment_name, Rect2i(), card, player_index)
	moment.amount = amount
	return moment


static func _creature() -> CardInstance:
	var data := CardData.new()
	data.id = "creature_de_test"
	return CardInstance.new(data)


# --- La table ----------------------------------------------------------------------------------------


## Chaque son a son nom de fichier, et ce fichier existe et se charge.
func test_every_sound_has_a_file() -> void:
	var library := SoundLibrary.new()
	assert_eq(SoundTable.FILE_NAMES.size(), SoundTable.Sound.size(), "un fichier par son")
	for each: SoundTable.Sound in SoundTable.Sound.values():
		var path: String = library.path_of(each)
		assert_true(ResourceLoader.exists(path), "%s : %s manque" % [SoundTable.Sound.keys()[each], path])
		assert_not_null(library.stream_of(each), path)
	assert_eq(library.missing_paths(), [] as Array[String])


## La table relie les 14 effets de data/audio/sfx/ : aucun fichier n'est oublié.
func test_every_effect_file_has_its_sound() -> void:
	var names: Array[String] = []
	names.assign(SoundTable.FILE_NAMES.values())
	var effects: int = 0
	for file: String in DirAccess.get_files_at(SFX_DIRECTORY):
		if file.get_extension() != SoundLibrary.EFFECT_EXTENSION:
			continue
		effects += 1
		assert_has(names, file.get_basename(), "%s n'a pas de son" % file)
	assert_eq(effects, SoundTable.FILE_NAMES.size() - SoundTable.MUSIC_SOUNDS.size())


## Les musiques et les jingles passent par le bus Musique, les autres sons par le bus Effets.
func test_the_music_sounds_are_the_music_and_the_jingles() -> void:
	for each: SoundTable.Sound in [
		SoundTable.Sound.VICTORY, SoundTable.Sound.DEFEAT,
		SoundTable.Sound.PRE_COMBAT_MUSIC, SoundTable.Sound.BATTLE_MUSIC,
	]:
		assert_true(SoundTable.is_music(each))
	assert_false(SoundTable.is_music(SoundTable.Sound.HIT_WOUNDS))
	assert_false(SoundTable.is_music(SoundTable.Sound.BUTTON))


## Chaque moment d'animation (AnimationMoment) a son son, ou est muet par choix : un moment ajouté à la
## file sans décision fait échouer ce test.
func test_every_animation_moment_has_a_sound_or_is_silent_by_choice() -> void:
	var moments: Array[StringName] = []
	for value: Variant in (AnimationMoment as Script).get_script_constant_map().values():
		if value is StringName:
			moments.append(value)
	assert_gt(moments.size(), 15, str(moments))
	for moment: StringName in moments:
		var sounded: bool = SoundTable.MOMENT_SOUNDS.has(moment)
		var silent: bool = SoundTable.SILENT_MOMENTS.has(moment)
		var jingle: bool = moment == AnimationMoment.MATCH_ENDED
		assert_eq(int(sounded) + int(silent) + int(jingle), 1, "%s : un son, ou muet, une seule fois" % moment)
	for moment: StringName in SoundTable.MOMENT_SOUNDS.keys() + SoundTable.SILENT_MOMENTS:
		assert_has(moments, moment, "%s n'est pas un moment d'AnimationMoment" % moment)


## Critère du ticket : le son d'un coup part à l'impact de l'animation, pas au départ de l'attaquant.
func test_the_hit_sound_is_tied_to_the_impact_not_the_lunge() -> void:
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.ATTACK_LUNGE)), [] as Array[SoundTable.Sound])
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.IMPACT, BATRACHIANS, 2, _creature())),
		[SoundTable.Sound.HIT_WOUNDS] as Array[SoundTable.Sound])
	sound.play_moment(_moment(AnimationMoment.ATTACK_LUNGE, BIRDS))
	assert_eq(sound.played, [] as Array[SoundTable.Sound], "le bond est muet")
	sound.play_moment(_moment(AnimationMoment.IMPACT, BATRACHIANS, 2, _creature()))
	assert_eq(sound.played, [SoundTable.Sound.HIT_WOUNDS] as Array[SoundTable.Sound])


## Un coup sans dégât sonne comme un coup arrêté par la Défense.
func test_a_hit_without_damage_sounds_blocked() -> void:
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.BLOCKED, BATRACHIANS, 0, _creature())),
		[SoundTable.Sound.HIT_NO_DAMAGE] as Array[SoundTable.Sound])
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.IMPACT, BATRACHIANS, 0, _creature())),
		[SoundTable.Sound.HIT_NO_DAMAGE] as Array[SoundTable.Sound])


## Un Oiseau blessé perd des plumes, en plus du coup ; un Batracien ou un jeton, non.
func test_a_wounded_bird_sheds_feathers() -> void:
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.IMPACT, BIRDS, 1, _creature())),
		[SoundTable.Sound.HIT_WOUNDS, SoundTable.Sound.FEATHER] as Array[SoundTable.Sound])
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.IMPACT, BATRACHIANS, 1, _creature())),
		[SoundTable.Sound.HIT_WOUNDS] as Array[SoundTable.Sound])
	var token: CardInstance = _creature()
	token.is_token = true
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.IMPACT, BIRDS, 1, token)),
		[SoundTable.Sound.HIT_WOUNDS] as Array[SoundTable.Sound])
	assert_eq(SoundTable.sounds_for(_moment(AnimationMoment.BLOCKED, BIRDS, 0, _creature())),
		[SoundTable.Sound.HIT_NO_DAMAGE] as Array[SoundTable.Sound], "sans blessure, pas de plumes")


## Les sons des moments que le ticket demande.
func test_the_moments_of_the_ticket_have_their_sound() -> void:
	var expected: Dictionary[StringName, SoundTable.Sound] = {
		AnimationMoment.CARD_DRAWN: SoundTable.Sound.CARD_DRAWN,
		AnimationMoment.CARD_PLAYED: SoundTable.Sound.CARD_PLAYED,
		AnimationMoment.SUMMON: SoundTable.Sound.SUMMON,
		AnimationMoment.DEATH_START: SoundTable.Sound.CREATURE_KILLED,
		AnimationMoment.POISON_TICK: SoundTable.Sound.POISON,
		AnimationMoment.COUNTER_PULSE: SoundTable.Sound.OBJECTIVE_COUNTER,
	}
	for moment: StringName in expected:
		assert_eq(SoundTable.sounds_for(_moment(moment, BATRACHIANS, 1)), [expected[moment]] as Array[SoundTable.Sound], moment)


## Le jingle de la fin : contre l'IA, la victoire ou la défaite du joueur ; à deux, la victoire (le
## gagnant est devant l'écran) ; un match nul, aucun.
func test_the_end_jingle() -> void:
	assert_eq(SoundTable.end_jingle(0, 1), SoundTable.Sound.VICTORY)
	assert_eq(SoundTable.end_jingle(1, 1), SoundTable.Sound.DEFEAT)
	assert_eq(SoundTable.end_jingle(0, 0), SoundTable.Sound.DEFEAT)
	assert_eq(SoundTable.end_jingle(1, -1), SoundTable.Sound.VICTORY, "à deux")
	assert_eq(SoundTable.end_jingle(-1, 1), SoundTable.NO_SOUND, "match nul")


# --- Le lecteur ----------------------------------------------------------------------------------------


## Critère du ticket : un son manquant ne bloque rien. Le moment reste muet, avec un seul avertissement
## dans la console ; les autres sons jouent.
func test_a_missing_sound_leaves_its_moment_silent_with_one_warning() -> void:
	sound.library.effects_directory = MISSING_DIRECTORY
	sound.play_moment(_moment(AnimationMoment.CARD_DRAWN))
	assert_push_warning("Son introuvable")
	sound.play_moment(_moment(AnimationMoment.CARD_DRAWN))
	assert_false(sound.play(SoundTable.Sound.CARD_DRAWN), "toujours muet")
	assert_push_warning_count(1, "un seul avertissement par fichier")
	assert_eq(sound.played, [] as Array[SoundTable.Sound])
	assert_true(sound.play(SoundTable.Sound.BATTLE_MUSIC), "les autres sons jouent")
	assert_eq(sound.library.missing_paths(), [MISSING_DIRECTORY.path_join("carte_piochee.wav")] as Array[String])


## Une musique qui manque arrête celle d'avant : le moment reste muet.
func test_a_missing_music_stops_the_previous_one() -> void:
	sound.play_music(SoundTable.Sound.PRE_COMBAT_MUSIC)
	sound.library.music_directory = MISSING_DIRECTORY
	assert_false(sound.play_music(SoundTable.Sound.BATTLE_MUSIC))
	assert_push_warning("Son introuvable")
	assert_false(sound.is_music_playing())
	assert_eq(sound.current_music(), SoundTable.NO_SOUND)


func test_an_effect_is_played_logged_and_announced() -> void:
	var started: Array[StringName] = []
	sound.sound_started.connect(func(_played: SoundTable.Sound, source: StringName) -> void: started.append(source))
	assert_true(sound.play(SoundTable.Sound.HIT_WOUNDS))
	sound.play_moment(_moment(AnimationMoment.DEATH_START))
	assert_eq(sound.played, [SoundTable.Sound.HIT_WOUNDS, SoundTable.Sound.CREATURE_KILLED] as Array[SoundTable.Sound])
	assert_eq(started, [SoundPlayer.SCREEN_SOURCE, AnimationMoment.DEATH_START] as Array[StringName])
	assert_false(sound.is_music_playing(), "un effet ne touche pas à la musique")


## Les effets se superposent : chacun prend un lecteur libre de la réserve.
func test_different_effects_overlap() -> void:
	for each: SoundTable.Sound in [SoundTable.Sound.SUMMON, SoundTable.Sound.SPELL, SoundTable.Sound.HEAL]:
		sound.play(each)
	assert_eq(_playing_effects(), 3)


## Une rafale d'un même effet (des coups au même instant) n'en fait sonner que MAX_VOICES_PER_SOUND à la
## fois : la plus ancienne voix repart sur le nouveau, les autres effets gardent leur place.
func test_a_burst_of_one_effect_is_capped() -> void:
	for _hit: int in 5:
		assert_true(sound.play(SoundTable.Sound.HIT_WOUNDS))
	assert_eq(sound.played.count(SoundTable.Sound.HIT_WOUNDS), 5, "chaque coup a son son")
	assert_eq(sound.voices_playing(SoundTable.Sound.HIT_WOUNDS), AudioSettings.MAX_VOICES_PER_SOUND)
	sound.play(SoundTable.Sound.SUMMON)
	assert_eq(sound.voices_playing(SoundTable.Sound.SUMMON), 1)


## La réserve de lecteurs ne grandit jamais : un lecteur de musique, EFFECT_VOICES lecteurs d'effets.
func test_the_players_never_pile_up() -> void:
	var children: int = sound.get_child_count()
	assert_eq(sound.player_count(), 1 + AudioSettings.EFFECT_VOICES)
	for index: int in MANY_PLAYS:
		sound.play(SoundTable.Sound.values()[index % SoundTable.Sound.size()] as SoundTable.Sound)
		sound.play_moment(_moment(AnimationMoment.IMPACT, BIRDS, 1, _creature()))
	assert_eq(sound.get_child_count(), children)
	assert_lte(_playing_effects(), AudioSettings.EFFECT_VOICES)


## La hauteur d'un effet varie dans sa fourchette ; un effet sans variation garde sa hauteur.
func test_the_pitch_varies_within_its_range() -> void:
	var variation: float = AudioSettings.pitch_variation(SoundTable.Sound.CARD_DRAWN)
	assert_gt(variation, 0.0)
	var pitches: Array[float] = []
	for _card: int in 20:
		# Une pioche par tour : ni trop tôt, ni dans la rafale de la précédente.
		now_ms += SPACED_DRAWS_MS
		sound.play(SoundTable.Sound.CARD_DRAWN)
		pitches.append(_player_of(SoundTable.Sound.CARD_DRAWN).pitch_scale)
	for pitch: float in pitches:
		assert_between(pitch, 1.0 - variation, 1.0 + variation)
	assert_gt(pitches.max() - pitches.min(), 0.0, "la hauteur change")
	sound.play(SoundTable.Sound.BUTTON)
	assert_eq(_player_of(SoundTable.Sound.BUTTON).pitch_scale, 1.0)


## Chaque son a son volume propre (AudioSettings.SOUND_VOLUME_DB), sur la musique comme sur les effets.
func test_each_sound_gets_its_own_volume() -> void:
	sound.play_music(SoundTable.Sound.BATTLE_MUSIC)
	assert_eq(_player_of(SoundTable.Sound.BATTLE_MUSIC).volume_db, AudioSettings.sound_volume_db(SoundTable.Sound.BATTLE_MUSIC))
	sound.play_music(SoundTable.Sound.VICTORY)
	assert_eq(_player_of(SoundTable.Sound.VICTORY).volume_db, AudioSettings.sound_volume_db(SoundTable.Sound.VICTORY))
	sound.play(SoundTable.Sound.CARD_PLAYED)
	assert_eq(_player_of(SoundTable.Sound.CARD_PLAYED).volume_db, 0.0)


## Les réglages du mixage restent raisonnables : ils corrigent, ils ne déforment pas.
func test_the_mix_settings_stay_reasonable() -> void:
	for each: SoundTable.Sound in AudioSettings.SOUND_VOLUME_DB:
		assert_between(AudioSettings.sound_volume_db(each), -12.0, 6.0, SoundTable.file_name(each))
	for each: SoundTable.Sound in AudioSettings.PITCH_VARIATION:
		assert_false(SoundTable.is_music(each), "une musique ne change pas de hauteur")
		assert_between(AudioSettings.pitch_variation(each), 0.0, 0.15, SoundTable.file_name(each))
	assert_between(AudioSettings.MAX_VOICES_PER_SOUND, 1, AudioSettings.EFFECT_VOICES)


## Une musique remplace la précédente ; la même, déjà en cours, ne repart pas du début.
func test_one_music_at_a_time() -> void:
	sound.play_music(SoundTable.Sound.PRE_COMBAT_MUSIC)
	assert_eq(sound.current_music(), SoundTable.Sound.PRE_COMBAT_MUSIC)
	sound.play_music(SoundTable.Sound.BATTLE_MUSIC)
	assert_eq(sound.current_music(), SoundTable.Sound.BATTLE_MUSIC)
	sound.play_music(SoundTable.Sound.BATTLE_MUSIC)
	assert_eq(sound.played.count(SoundTable.Sound.BATTLE_MUSIC), 1, "elle continue")
	assert_true(sound.play(SoundTable.Sound.VICTORY), "un jingle passe par play aussi")
	assert_eq(sound.current_music(), SoundTable.Sound.VICTORY)
	assert_eq(_playing_music(), 1, "jamais deux musiques à la fois")
	sound.stop_music()
	assert_false(sound.is_music_playing())


## La fin du match (moment MATCH_ENDED) : le jingle du joueur coupe la musique de combat ; un match nul
## l'arrête.
func test_the_end_of_the_match_replaces_the_battle_music_by_the_jingle() -> void:
	sound.ai_player_index = BIRDS
	sound.play_music(SoundTable.Sound.BATTLE_MUSIC)
	sound.play_moment(_moment(AnimationMoment.MATCH_ENDED, BIRDS))
	assert_eq(sound.current_music(), SoundTable.Sound.DEFEAT)
	assert_eq(_playing_music(), 1)
	sound.play_music(SoundTable.Sound.BATTLE_MUSIC)
	sound.play_moment(_moment(AnimationMoment.MATCH_ENDED, BATRACHIANS))
	assert_eq(sound.current_music(), SoundTable.Sound.VICTORY)
	sound.play_music(SoundTable.Sound.BATTLE_MUSIC)
	sound.play_moment(_moment(AnimationMoment.MATCH_ENDED, -1))
	assert_false(sound.is_music_playing(), "match nul : plus de musique")


## Balayer la main à la souris ne mitraille pas : le son du survol attend son intervalle minimal.
func test_the_hover_sound_is_throttled() -> void:
	var interval: int = AudioSettings.MIN_INTERVALS_MS[SoundTable.Sound.HOVER]
	assert_true(sound.play(SoundTable.Sound.HOVER))
	now_ms += interval - 1
	assert_false(sound.play(SoundTable.Sound.HOVER), "trop tôt")
	now_ms += 1
	assert_true(sound.play(SoundTable.Sound.HOVER))
	assert_eq(sound.played.count(SoundTable.Sound.HOVER), 2)


## Les autres effets n'ont pas d'intervalle : deux coups au même instant sonnent tous les deux.
func test_other_effects_are_not_throttled() -> void:
	var volumes: Array[float] = _volumes_of(SoundTable.Sound.HIT_WOUNDS)
	assert_true(sound.play(SoundTable.Sound.HIT_WOUNDS))
	assert_true(sound.play(SoundTable.Sound.HIT_WOUNDS))
	assert_eq(volumes, [0.0, 0.0] as Array[float], "ni l'un ni l'autre ne s'adoucit")


# --- La pioche (T28) -------------------------------------------------------------------------------------


## Critère T28 : la pioche de départ (cinq cartes par joueur, distribuées une toutes les DEAL_SECONDS) ne
## lance pas cinq sons de pioche rapprochés à plein volume. Ses sons sont moins nombreux que les cartes
## d'une main, espacés d'au moins MIN_INTERVALS_MS, et chacun plus doux que le précédent ; aucun n'est à
## plein volume, le premier compris (la pioche a son volume propre, plus bas).
func test_the_opening_deal_is_not_a_machine_gun() -> void:
	var started_at: Array[int] = []
	sound.sound_started.connect(
		func(played: SoundTable.Sound, _source: StringName) -> void:
			if played == SoundTable.Sound.CARD_DRAWN:
				started_at.append(now_ms)
	)
	var volumes: Array[float] = _volumes_of(SoundTable.Sound.CARD_DRAWN)
	var deal_ms: int = roundi(AnimationSettings.DEAL_SECONDS * MILLISECONDS)
	for card: int in RulesConfig.STARTING_HAND_SIZE * RulesConfig.PLAYER_COUNT:
		sound.play_moment(_moment(AnimationMoment.CARD_DRAWN, card % RulesConfig.PLAYER_COUNT))
		now_ms += deal_ms
	assert_between(volumes.size(), 2, RulesConfig.STARTING_HAND_SIZE - 1, "quelques sons, pas un par carte : %s" % [volumes])
	for index: int in range(1, started_at.size()):
		assert_gte(started_at[index] - started_at[index - 1], AudioSettings.MIN_INTERVALS_MS[SoundTable.Sound.CARD_DRAWN], "espacés")
	assert_eq(volumes[0], AudioSettings.sound_volume_db(SoundTable.Sound.CARD_DRAWN))
	assert_lt(volumes[0], 0.0, "la pioche est plus basse que les autres effets")
	for index: int in range(1, volumes.size()):
		assert_lt(volumes[index], volumes[index - 1], "chaque son de la donne est plus doux : %s" % [volumes])


## La pioche d'un tour sonne à chaque carte, même deux d'affilée (une carte toutes les DRAW_SECONDS) : la
## seconde, dans la rafale de la première, un peu plus douce. Après un silence, la pioche suivante
## retrouve son volume propre.
func test_each_card_of_a_turn_draw_sounds() -> void:
	var draw_ms: int = roundi(AnimationSettings.DRAW_SECONDS * MILLISECONDS)
	assert_gte(draw_ms, AudioSettings.MIN_INTERVALS_MS[SoundTable.Sound.CARD_DRAWN], "une pioche d'un tour n'est jamais trop tôt")
	var own: float = AudioSettings.sound_volume_db(SoundTable.Sound.CARD_DRAWN)
	var step: float = AudioSettings.BURST_SOFTENING_DB[SoundTable.Sound.CARD_DRAWN]
	var volumes: Array[float] = _volumes_of(SoundTable.Sound.CARD_DRAWN)
	assert_true(sound.play(SoundTable.Sound.CARD_DRAWN))
	now_ms += draw_ms
	assert_true(sound.play(SoundTable.Sound.CARD_DRAWN))
	now_ms += AudioSettings.BURST_GAP_MS[SoundTable.Sound.CARD_DRAWN] + 1
	assert_true(sound.play(SoundTable.Sound.CARD_DRAWN))
	assert_eq(volumes, [own, own - step, own] as Array[float])
	assert_eq(sound.last_volume_db(SoundTable.Sound.CARD_DRAWN), own)


## Une rafale s'adoucit jusqu'à un plancher : BURST_MAX_SOFTENING_DB sous le volume propre, jamais plus.
## Une demande trop tôt ne part pas, mais prolonge la rafale.
func test_a_long_burst_stops_softening_at_its_floor() -> void:
	var interval: int = AudioSettings.MIN_INTERVALS_MS[SoundTable.Sound.CARD_DRAWN]
	var half: int = roundi(interval / 2.0)
	var volumes: Array[float] = _volumes_of(SoundTable.Sound.CARD_DRAWN)
	for _draw: int in 10:
		sound.play(SoundTable.Sound.CARD_DRAWN)
		now_ms += half
		assert_false(sound.play(SoundTable.Sound.CARD_DRAWN), "trop tôt")
		now_ms += interval - half
	assert_eq(volumes.size(), 10)
	var floor_db: float = AudioSettings.sound_volume_db(SoundTable.Sound.CARD_DRAWN) - AudioSettings.BURST_MAX_SOFTENING_DB
	assert_eq(volumes.min(), floor_db)
	assert_eq(volumes[-1], floor_db, "toujours la même rafale")


## Les réglages de la rafale : un son qui s'y adoucit a son intervalle et son écart, et la rafale tient
## la donne entière (une carte toutes les DEAL_SECONDS).
func test_the_burst_settings_hold_the_whole_deal() -> void:
	var deal_ms: int = roundi(AnimationSettings.DEAL_SECONDS * MILLISECONDS)
	for each: SoundTable.Sound in AudioSettings.BURST_SOFTENING_DB:
		assert_true(AudioSettings.softens_in_bursts(each), SoundTable.file_name(each))
		assert_gt(AudioSettings.BURST_GAP_MS[each], deal_ms, "une donne est une seule rafale")
		assert_between(AudioSettings.BURST_SOFTENING_DB[each], 0.0, AudioSettings.BURST_MAX_SOFTENING_DB)
	assert_false(AudioSettings.softens_in_bursts(SoundTable.Sound.HIT_WOUNDS))
	assert_eq(AudioSettings.burst_volume_db(SoundTable.Sound.HIT_WOUNDS, 3), 0.0, "un coup ne s'adoucit pas")


## La trace de débogage est éteinte sans son argument.
func test_the_debug_trace_is_off_by_default() -> void:
	assert_false(OS.get_cmdline_user_args().has(AudioSettings.TRACE_ARGUMENT))
	assert_false(sound.trace)


# --- Les volumes ---------------------------------------------------------------------------------------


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


## Les volumes restent entre 0 et le maximum ; à 0, le bus est coupé. Le réglage s'applique aussitôt.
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


# --- Les boutons ---------------------------------------------------------------------------------------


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
	assert_eq(sound.played, [SoundTable.Sound.BUTTON, SoundTable.Sound.BUTTON] as Array[SoundTable.Sound])


# --- Outils --------------------------------------------------------------------------------------------


func _playing_effects() -> int:
	var playing: int = 0
	for child: Node in sound.get_children():
		var player: AudioStreamPlayer = child as AudioStreamPlayer
		if player != null and player.playing and player.bus == SoundPlayer.BUS_NAMES[SoundPlayer.Bus.EFFECTS]:
			playing += 1
	return playing


func _playing_music() -> int:
	var playing: int = 0
	for child: Node in sound.get_children():
		var player: AudioStreamPlayer = child as AudioStreamPlayer
		if player != null and player.playing and player.bus == SoundPlayer.BUS_NAMES[SoundPlayer.Bus.MUSIC]:
			playing += 1
	return playing


## Les volumes de départ de ce son à partir de maintenant, dans l'ordre où il part : le tableau se
## remplit à chaque départ.
func _volumes_of(played_sound: SoundTable.Sound) -> Array[float]:
	var volumes: Array[float] = []
	sound.sound_started.connect(
		func(played: SoundTable.Sound, _source: StringName) -> void:
			if played == played_sound:
				volumes.append(sound.last_volume_db(played))
	)
	return volumes


## Le dernier lecteur à avoir lancé ce son.
func _player_of(played_sound: SoundTable.Sound) -> AudioStreamPlayer:
	var stream: AudioStream = sound.library.stream_of(played_sound)
	var found: AudioStreamPlayer = null
	for child: Node in sound.get_children():
		var player: AudioStreamPlayer = child as AudioStreamPlayer
		if player != null and player.playing and player.stream == stream:
			found = player
	return found
