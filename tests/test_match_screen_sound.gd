extends GutTest
## Les sons de l'écran du match (T16) : les boutons, le survol d'une carte, le bandeau de phase, et les
## volumes dans le menu. Les musiques et les jingles de la fin sont essayés avec les parties entières
## (test_match_screen.gd, test_match_screen_ai.gd). L'écran est à deux joueurs : pas de délai d'IA.

const BATRACHIANS: int = 0
const SEED: int = 7
const QUIT_TEXT: String = "Quitter le jeu"
## Garde-fou : les actions qui mènent à la phase suivante.
const MAX_PASSES: int = 10

var screen: MatchScreen
var sound: SoundPlayer
var now_ms: int = 0


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	sound = screen.sound_player()
	now_ms = 1000
	sound.clock = func() -> int: return now_ms
	sound.played.clear()


## À deux joueurs, le combat se lance aussitôt, avec sa musique.
func test_two_players_hear_the_battle_music_at_once() -> void:
	assert_eq(sound.current_music(), SoundMoments.Moment.BATTLE_MUSIC)


## Les réglages des tests ne touchent pas à ceux du joueur.
func test_the_screen_of_the_tests_keeps_no_settings() -> void:
	assert_eq(sound.settings.path, "")


func test_the_buttons_of_the_screen_make_the_button_sound() -> void:
	screen.header().menu_button().pressed.emit()
	assert_eq(sound.played, [SoundMoments.Moment.BUTTON] as Array[SoundMoments.Moment])


## Survoler une carte fait un petit son ; un emplacement vide, non.
func test_hovering_a_card_makes_the_hover_sound() -> void:
	var card: CardView = screen.hand_views(screen.viewer_index)[0]
	assert_eq(card.mode, CardView.Mode.CARD, "la main du joueur qui décide")
	card.hovered.emit(card)
	assert_eq(sound.played, [SoundMoments.Moment.HOVER] as Array[SoundMoments.Moment])
	now_ms += 1000
	var hidden: CardView = screen.hand_views(1 - screen.viewer_index)[0]
	assert_eq(hidden.mode, CardView.Mode.BACK)
	hidden.hovered.emit(hidden)
	var empty: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	assert_eq(empty.mode, CardView.Mode.EMPTY)
	empty.hovered.emit(empty)
	assert_eq(sound.played.size(), 1, "rien à montrer, aucun son")


## Le bandeau de phase sonne quand il change, pas à chaque rafraîchissement de l'écran.
func test_the_phase_sound_plays_when_the_band_changes() -> void:
	var before: String = screen.phase_text()
	screen.cancel_selection()
	var passes: int = 0
	while screen.phase_text() == before and passes < MAX_PASSES:
		assert_false(sound.played.has(SoundMoments.Moment.PHASE), "même bandeau")
		# Ici, la dernière action refuse le Têtard du terrain, puis termine la phase.
		screen.perform(screen.picker.actions[-1])
		passes += 1
	assert_ne(screen.phase_text(), before)
	assert_eq(sound.played.count(SoundMoments.Moment.PHASE), 1)


## Le menu règle les volumes de la musique et des effets, juste avant « Quitter le jeu ».
func test_the_menu_has_the_volumes_before_quitting() -> void:
	screen.open_menu()
	var controls: VolumeControls = screen.volume_controls()
	assert_true(controls.is_visible_in_tree())
	var column: Node = controls.get_parent()
	var last: Button = column.get_child(column.get_child_count() - 1) as Button
	assert_eq(last.text, QUIT_TEXT)
	assert_eq(controls.get_index(), column.get_child_count() - 2)
	assert_eq(controls.level_text(SoundPlayer.Bus.MUSIC), "%d/%d" % [AudioSettings.DEFAULT_MUSIC_LEVEL, AudioSettings.MAX_LEVEL])
	assert_eq(controls.level_text(SoundPlayer.Bus.EFFECTS), "10/10")


func test_the_menu_steppers_change_the_volumes() -> void:
	screen.open_menu()
	var controls: VolumeControls = screen.volume_controls()
	controls.down_button(SoundPlayer.Bus.MUSIC).pressed.emit()
	assert_eq(sound.volume_level(SoundPlayer.Bus.MUSIC), AudioSettings.DEFAULT_MUSIC_LEVEL - 1)
	assert_eq(controls.level_text(SoundPlayer.Bus.MUSIC), "%d/10" % (AudioSettings.DEFAULT_MUSIC_LEVEL - 1))
	assert_almost_eq(sound.bus_volume_db(SoundPlayer.Bus.MUSIC), AudioSettings.level_to_db(AudioSettings.DEFAULT_MUSIC_LEVEL - 1), 0.01)
	assert_true(controls.up_button(SoundPlayer.Bus.EFFECTS).disabled, "les effets sont au maximum")
	controls.down_button(SoundPlayer.Bus.EFFECTS).pressed.emit()
	assert_eq(controls.level_text(SoundPlayer.Bus.EFFECTS), "9/10")
	assert_false(controls.up_button(SoundPlayer.Bus.EFFECTS).disabled)
	assert_true(sound.played.has(SoundMoments.Moment.BUTTON), "les crans font le son du bouton")


## Jusqu'à zéro, le bus est coupé et le bouton « − » grisé.
func test_the_music_can_be_muted_from_the_menu() -> void:
	screen.open_menu()
	var controls: VolumeControls = screen.volume_controls()
	for _step: int in AudioSettings.MAX_LEVEL + 2:
		controls.step(SoundPlayer.Bus.MUSIC, -1)
	assert_eq(controls.level_text(SoundPlayer.Bus.MUSIC), "0/10")
	assert_true(sound.is_bus_muted(SoundPlayer.Bus.MUSIC))
	assert_true(controls.down_button(SoundPlayer.Bus.MUSIC).disabled)

