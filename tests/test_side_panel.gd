extends GutTest
## SidePanel : le panneau de droite (T14). La carte survolée en grand, son texte, et sous lui les
## actions à choisir et le journal. Les deux boîtes se partagent la colonne du gabarit : les actions
## d'abord, le texte ensuite, le journal prend le reste ; aucune ne dépasse de la colonne.

const SEED: int = 7

var screen: MatchScreen
var panel: SidePanel


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	panel = screen.side_panel()


## Sans action à choisir et avec un texte court : les boîtes du gabarit.
func test_the_boxes_follow_the_template_by_default() -> void:
	panel.clear_choices()
	panel.show_text_only("Un texte court.")
	await wait_process_frames(2)
	assert_eq(_rect(panel.text_box()), ScreenLayout.CARD_TEXT_BOX)
	assert_eq(_rect(panel.actions_box()), ScreenLayout.ACTIONS_BOX)


## Un long texte agrandit sa boîte ; le journal rétrécit, jusqu'à la hauteur minimale de sa boîte.
func test_a_long_text_grows_its_box_and_the_log_shrinks() -> void:
	panel.clear_choices()
	panel.show_text_only(_long_text(30))
	await wait_process_frames(2)
	var text: Rect2i = _rect(panel.text_box())
	var actions: Rect2i = _rect(panel.actions_box())
	assert_gt(text.size.y, ScreenLayout.CARD_TEXT_BOX.size.y)
	assert_eq(actions.size.y, ScreenLayout.ACTIONS_BOX_MIN_HEIGHT)
	_assert_in_column(text, actions)
	assert_true(panel.text_box().has_more_below(), "encore plus long : il défile, et le dit")


## Les actions à choisir passent avant le texte : leur boîte grandit pour les montrer, le texte
## garde la hauteur du gabarit.
func test_the_choices_come_before_the_text() -> void:
	var actions: Array[MatchAction] = screen.picker.actions
	assert_gt(actions.size(), 1, "le Marécage propose un Têtard : plusieurs places")
	panel.show_text_only(_long_text(30))
	panel.show_choices(actions.slice(0, 2), screen.game)
	await wait_process_frames(2)
	var text: Rect2i = _rect(panel.text_box())
	var box: Rect2i = _rect(panel.actions_box())
	assert_eq(text.size.y, ScreenLayout.CARD_TEXT_BOX.size.y)
	for button: Button in panel.choice_buttons():
		assert_true(Rect2i(box).encloses(_rect(button)), "« %s » se voit en entier" % button.text)
	_assert_in_column(text, box)


## Trop d'actions pour la boîte : la liste défile, les boîtes restent dans la colonne.
func test_many_choices_scroll_inside_their_box() -> void:
	var actions: Array[MatchAction] = screen.picker.actions
	var many: Array[MatchAction] = []
	for index: int in 12:
		many.append(actions[index % actions.size()])
	panel.show_choices(many, screen.game)
	await wait_process_frames(2)
	assert_eq(panel.choice_buttons().size(), many.size())
	_assert_in_column(_rect(panel.text_box()), _rect(panel.actions_box()))


## Le journal montre des lignes entières, et sa dernière ligne.
func test_the_log_shows_whole_lines() -> void:
	panel.clear_choices()
	for index: int in 30:
		panel.add_log_line("Ligne %d du journal." % index)
	await wait_process_frames(2)
	var log_view: RichTextLabel = panel.log_view()
	assert_true(log_view.visible)
	assert_eq(int(log_view.size.y) % PixelTheme.LINE_HEIGHT, 0)
	assert_true(panel.actions_box().get_global_rect().encloses(log_view.get_global_rect()))


func test_a_new_match_forgets_the_hovered_card() -> void:
	panel.show_text_only("Un texte.")
	panel.reset()
	assert_null(panel.zoom().card)
	assert_eq(panel.details_text(), SidePanel.WELCOME_TEXT)
	assert_eq(panel.log_text(), "")


## Le nom trop long de la carte zoomée défile. L'écran remontre la carte survolée à chaque état du match,
## plus souvent que la pause du début pendant le tour de l'IA : le même nom continue où il en est, au
## lieu de repartir du début sans jamais avoir défilé.
func test_a_long_name_keeps_scrolling_when_the_card_is_shown_again() -> void:
	var line := ScrollingLine.new()
	line.size = Vector2(ScreenLayout.big_name_text(ScreenLayout.CardKind.CARD).size)
	add_child_autofree(line)
	var long_name: String = "Un nom de carte bien trop long pour son bandeau"
	line.show_text(long_name)
	assert_gt(line.overflow(), 0, "le nom dépasse du bandeau")
	line._process(ScrollingLine.PAUSE_SECONDS + 5 * ScrollingLine.STEP_SECONDS)
	var offset: int = line.scroll_offset()
	assert_gt(offset, 0, "le nom a commencé à défiler")
	line.show_text(long_name)
	assert_eq(line.scroll_offset(), offset, "le même nom continue où il en est")
	line.show_text("Un autre nom de carte, lui aussi trop long pour son bandeau")
	assert_eq(line.scroll_offset(), 0, "un autre nom repart du début")


func _assert_in_column(text: Rect2i, actions: Rect2i) -> void:
	var column: Rect2i = ScreenLayout.BOXES_COLUMN
	assert_eq(text.position, column.position, "le texte en haut de la colonne")
	assert_eq(actions.position.y, text.end.y + ScreenLayout.BOXES_GAP, "les actions juste dessous")
	assert_eq(actions.end.y, column.end.y, "les actions jusqu'en bas de la colonne")
	assert_eq(text.size.x, column.size.x)
	assert_eq(actions.size.x, column.size.x)


func _rect(control: Control) -> Rect2i:
	var rect: Rect2 = control.get_global_rect()
	return Rect2i(Vector2i(rect.position), Vector2i(rect.size))


func _long_text(lines: int) -> String:
	var parts: PackedStringArray = []
	for index: int in lines:
		parts.append("Ligne %d du texte de la carte." % (index + 1))
	return "\n".join(parts)
