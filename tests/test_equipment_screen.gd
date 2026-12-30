extends GutTest
## L'écran d'équipement (T50 ; GDD, L'équipement et les maîtrises). Critères :
## - on équipe un héros en deux clics, l'emplacement puis l'objet, à la souris comme au doigt ;
## - un objet déjà porté dit par qui ;
## - en embuscade, l'avant-combat montre l'équipement sans permettre d'en changer ;
## - le match du POC n'a pas de bouton Équipement ;
## - la tenue est gardée d'un combat à l'autre tant que le jeu reste ouvert, pas au-delà.
## Et le périmètre : les maîtrises, les textes qui viennent tous des données, les refus du moteur
## affichés tels quels, le clavier, la mise en page.
##
## Les tests de l'écran seul lui donnent un MatchSetup ; ceux du jeu passent par MatchScreen, posé sur
## un calque au-dessus de la fenêtre de GUT pour que les vrais clics (push_input) arrivent à ses boutons.
## Les animations durent zéro.

const PLAYER: int = 0
const SEED: int = 42
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
const HEROES: Array[String] = [WARRIOR, SCHOLAR]
const LINES: Array[Board.Line] = [Board.Line.FRONT, Board.Line.BACK]
const WOODEN_SWORD: String = "epee_de_bois"
const IRON_SWORD: String = "epee_de_fer"
const IRON_BOW: String = "arc_de_fer"
const WOODEN_SHIELD: String = "bouclier_de_bois"
const SPYGLASS: String = "longue_vue"
const FEINT: String = "feinte"
const HIGH_GUARD: String = "garde_haute"
const KEEN_EYE: String = "oeil_vif"
## Le calque de l'écran, au-dessus de celui de la fenêtre de GUT.
const MOUSE_LAYER: int = 128
const FINGER: int = 0
## Le temps que les conteneurs posent leurs boutons.
const LAYOUT_FRAMES: int = 2

var setup: MatchSetup
var equipment: EquipmentScreen
var closings: int = 0


func before_each() -> void:
	closings = 0


func after_each() -> void:
	TouchGesture.finger_active = false
	ImageLibrary.show_peoples()


# --- Deux clics : l'emplacement, puis l'objet -----------------------------------------------------------


## Critère, à la souris : deux vrais clics posent l'Épée de fer à la place de l'Épée de bois, qui
## redevient disponible, et l'emplacement se lâche.
func test_two_mouse_clicks_equip_a_hero() -> void:
	_open()
	await _equip_in_two_presses(_click)


## Critère, au doigt : les deux mêmes gestes, comme un téléphone les envoie.
func test_two_taps_equip_a_hero() -> void:
	_open()
	await _equip_in_two_presses(_tap)


## Après le premier clic, l'emplacement est choisi : la consigne nomme le héros et la ligne, l'objet qui
## s'y trouve est marqué, et rien n'a changé.
func test_the_first_click_only_chooses_the_slot() -> void:
	_open()
	var worn: Array[String] = _outfit_of(setup)
	equipment.slot_button(WARRIOR, BACK).pressed.emit()
	assert_true(equipment.has_selection())
	assert_eq(_outfit_of(setup), worn)
	assert_string_contains(equipment.notice_text(), "Le guerrier")
	assert_string_contains(equipment.notice_text(), "ligne arrière")
	assert_false(equipment.is_notice_a_refusal())
	for item: EquipmentData in setup.equipment:
		assert_eq(equipment.equipment_row(item.id).is_marked(), item.id == WOODEN_SHIELD, item.id)


## Le même emplacement cliqué deux fois se lâche ; un autre prend sa place.
func test_the_same_slot_twice_lets_it_go() -> void:
	_open()
	equipment.slot_button(WARRIOR, FRONT).pressed.emit()
	equipment.slot_button(SCHOLAR, BACK).pressed.emit()
	assert_string_starts_with(equipment.detail_heading(), "Le lettré, ligne arrière")
	equipment.slot_button(SCHOLAR, BACK).pressed.emit()
	assert_false(equipment.has_selection())
	assert_eq(equipment.detail_heading(), "")
	assert_eq(equipment.detail_text(), "")


# --- Qui porte quoi -------------------------------------------------------------------------------------


## Critère : un objet porté dit par qui et sur quelle ligne, un objet libre ne dit rien ; la note suit les
## changements.
func test_a_worn_item_says_who_wears_it() -> void:
	_open()
	assert_eq(equipment.equipment_row(WOODEN_SWORD).note(), "Le guerrier, ligne de front")
	assert_eq(equipment.equipment_row(WOODEN_SHIELD).note(), "Le guerrier, ligne arrière")
	assert_eq(equipment.equipment_row(SPYGLASS).note(), "Le lettré, ligne de front")
	assert_eq(equipment.equipment_row(IRON_SWORD).note(), "", "libre")
	_put_on(SCHOLAR, BACK, IRON_SWORD)
	assert_eq(equipment.equipment_row(IRON_SWORD).note(), "Le lettré, ligne arrière")
	assert_eq(equipment.equipment_row("trousse_de_simples").note(), "", "redevenue libre")


## Un objet porté ailleurs s'échange avec celui de l'emplacement choisi, d'un héros à l'autre.
func test_an_item_worn_elsewhere_is_swapped() -> void:
	_open()
	_put_on(WARRIOR, FRONT, SPYGLASS)
	assert_eq(_worn_id(setup, WARRIOR, FRONT), SPYGLASS)
	assert_eq(_worn_id(setup, SCHOLAR, FRONT), WOODEN_SWORD)
	assert_eq(equipment.equipment_row(SPYGLASS).note(), "Le guerrier, ligne de front")
	assert_eq(equipment.equipment_row(WOODEN_SWORD).note(), "Le lettré, ligne de front")
	assert_false(equipment.has_selection())
	assert_false(equipment.is_notice_a_refusal())


## Un objet porté va aussi sur un emplacement vide : il change simplement de place.
func test_a_worn_item_moves_to_an_empty_slot() -> void:
	_open()
	setup.unequip(WARRIOR, BACK)
	_put_on(WARRIOR, BACK, WOODEN_SWORD)
	assert_eq(_worn_id(setup, WARRIOR, BACK), WOODEN_SWORD)
	assert_eq(_worn_id(setup, WARRIOR, FRONT), "")


## « Retirer » n'est là que pour un emplacement plein : il le vide, l'objet redevient libre et
## l'emplacement dit qu'il n'a rien.
func test_remove_empties_the_slot() -> void:
	_open()
	assert_false(equipment.remove_button().visible, "aucun emplacement choisi")
	equipment.slot_button(WARRIOR, FRONT).pressed.emit()
	assert_true(equipment.remove_button().visible)
	equipment.remove_button().pressed.emit()
	assert_null(setup.equipment_holder(WOODEN_SWORD))
	assert_eq(equipment.equipment_row(WOODEN_SWORD).note(), "")
	equipment.slot_button(WARRIOR, FRONT).pressed.emit()
	assert_eq(equipment.detail_text(), CommanderData.NO_EQUIPMENT_TEXT)
	assert_false(equipment.remove_button().visible, "plus rien à retirer")


## Sans emplacement choisi : un objet porté choisit le sien ; un objet libre rappelle la consigne, sans
## rien poser.
func test_an_item_clicked_first_chooses_its_slot_or_asks_for_one() -> void:
	_open()
	var worn: Array[String] = _outfit_of(setup)
	equipment.equipment_row(IRON_SWORD).pressed.emit()
	assert_false(equipment.has_selection())
	assert_eq(equipment.notice_text(), EquipmentScreen.PICK_SLOT_FIRST_TEXT)
	assert_true(equipment.is_notice_a_refusal())
	equipment.equipment_row(SPYGLASS).pressed.emit()
	assert_true(equipment.has_selection())
	assert_string_starts_with(equipment.detail_heading(), "Le lettré, ligne de front")
	assert_false(equipment.is_notice_a_refusal(), "la consigne d'avant s'efface")
	assert_eq(_outfit_of(setup), worn, "rien n'a bougé")


## L'objet de l'emplacement choisi, cliqué, y reste : l'emplacement se lâche sans refus.
func test_the_item_already_in_the_slot_stays() -> void:
	_open()
	var worn: Array[String] = _outfit_of(setup)
	_put_on(WARRIOR, FRONT, WOODEN_SWORD)
	assert_false(equipment.has_selection())
	assert_false(equipment.is_notice_a_refusal())
	assert_eq(_outfit_of(setup), worn)


# --- Les textes viennent des données --------------------------------------------------------------------


## Chaque objet des données a son bouton, avec son nom et son effet en toutes lettres.
func test_every_item_shows_its_name_and_effect_from_the_data() -> void:
	_open()
	assert_gt(setup.equipment.size(), 0)
	assert_eq(equipment.choice_rows().size(), setup.equipment.size())
	for item: EquipmentData in setup.equipment:
		assert_eq(equipment.equipment_row(item.id).shown_name(), item.display_name)
		assert_eq(equipment.equipment_row(item.id).body(), item.effect_text)


## L'écran lit les données, il ne les recopie pas : un texte changé dans les données change à l'écran.
func test_a_changed_text_in_the_data_is_shown() -> void:
	setup = _new_setup(MatchFactory.ATTACK_SCENARIO)
	setup.equipment[0].display_name = "Objet d'essai"
	setup.equipment[0].effect_text = "Effet d'essai."
	setup.masteries_for(WARRIOR)[0].effect_text = "Maîtrise d'essai."
	_open(setup)
	assert_eq(equipment.equipment_row(setup.equipment[0].id).full_text().split("\n")[0], "Objet d'essai")
	assert_eq(equipment.equipment_row(setup.equipment[0].id).body(), "Effet d'essai.")
	equipment.select_mastery_slot(WARRIOR)
	assert_eq(equipment.choice_rows()[0].body(), "Maîtrise d'essai.")


## Chaque maîtrise que le héros peut apprendre a son bouton, avec les textes des données ; une technique
## en a un par ligne ; puis « Aucune maîtrise ».
func test_every_offered_mastery_shows_its_name_and_effect_from_the_data() -> void:
	_open()
	for hero: String in HEROES:
		equipment.mastery_slot_button(hero).pressed.emit()
		assert_true(equipment.is_showing_masteries())
		var expected: int = 1
		for mastery: MasteryData in setup.masteries_for(hero):
			var lines: Array[Board.Line] = [FRONT]
			if mastery.is_technique():
				lines = LINES
			var notes: Dictionary[String, bool] = {}
			for line: Board.Line in lines:
				var row: ChoiceRow = equipment.mastery_row(mastery.id, line)
				assert_not_null(row, "%s, %s" % [hero, mastery.id])
				assert_eq(row.shown_name(), mastery.display_name)
				assert_eq(row.body(), mastery.effect_text)
				notes[row.note()] = true
				expected += 1
			assert_eq(notes.size(), lines.size(), "%s : chaque ligne se distingue" % mastery.id)
		assert_eq(equipment.choice_rows().size(), expected, hero)
		assert_same(equipment.choice_rows()[-1], equipment.no_mastery_row())


## L'encadré du bas montre l'effet que le héros aura sur cette ligne, l'amélioration de sa maîtrise
## comprise, et le nom de ce qu'il y porte.
func test_the_detail_shows_the_effect_of_the_line() -> void:
	_open()
	assert_true(setup.set_mastery(WARRIOR, HIGH_GUARD).ok)
	for hero: CommanderData in equipment.heroes():
		for line: Board.Line in LINES:
			equipment.select_slot(hero.id, line)
			assert_eq(equipment.detail_text(), hero.effect_text_on(line))
			assert_string_starts_with(equipment.detail_heading(), hero.display_name)
			assert_string_ends_with(equipment.detail_heading(), hero.equipment_on(line).display_name)
	equipment.select_slot(WARRIOR, FRONT)
	assert_string_contains(equipment.detail_text(), "Garde haute", "l'épée est renforcée")


# --- Les refus du moteur --------------------------------------------------------------------------------


## Critère : poser un objet libre sur la ligne d'une technique est refusé, avec la raison du moteur ;
## l'emplacement reste choisi, et un choix accepté efface la raison.
func test_a_refusal_shows_the_reason_of_the_engine() -> void:
	_open()
	assert_true(setup.set_mastery(WARRIOR, FEINT, FRONT).ok)
	var worn: Array[String] = _outfit_of(setup)
	_put_on(WARRIOR, FRONT, IRON_SWORD)
	var reason: String = setup.why_cannot_equip(WARRIOR, FRONT, IRON_SWORD)
	assert_ne(reason, "")
	assert_eq(equipment.notice_text(), reason)
	assert_true(equipment.is_notice_a_refusal())
	assert_true(equipment.has_selection(), "l'emplacement reste choisi")
	assert_eq(_outfit_of(setup), worn)
	equipment.equipment_row(SPYGLASS).pressed.emit()
	assert_eq(equipment.notice_text(), setup.swap_equipment(WARRIOR, FRONT, SCHOLAR, FRONT).reason, "un échange aussi")
	assert_eq(_outfit_of(setup), worn)
	equipment.select_slot(WARRIOR, BACK)
	assert_false(equipment.is_notice_a_refusal(), "un autre emplacement efface la raison")
	equipment.equipment_row(IRON_SWORD).pressed.emit()
	assert_eq(_worn_id(setup, WARRIOR, BACK), IRON_SWORD)


## Un setup d'embuscade ouvert dans l'écran : la raison du moteur est là dès l'ouverture, et ni poser, ni
## échanger, ni retirer, ni une maîtrise ne change rien.
func test_nothing_changes_in_an_ambush() -> void:
	_open(_new_setup(MatchFactory.AMBUSH_SCENARIO))
	var worn: Array[String] = _outfit_of(setup)
	var reason: String = setup.why_cannot_equip(WARRIOR, FRONT, IRON_SWORD)
	assert_ne(reason, "")
	assert_eq(equipment.notice_text(), reason, "dès l'ouverture")
	for item: String in [IRON_SWORD, SPYGLASS]:
		equipment.select_slot(WARRIOR, BACK)
		equipment.select_slot(WARRIOR, FRONT)
		equipment.equipment_row(item).pressed.emit()
		assert_eq(equipment.notice_text(), reason, item)
		assert_true(equipment.is_notice_a_refusal(), item)
	equipment.remove_button().pressed.emit()
	assert_eq(equipment.notice_text(), reason, "retirer")
	equipment.select_mastery_slot(WARRIOR)
	equipment.mastery_row(HIGH_GUARD).pressed.emit()
	assert_eq(equipment.notice_text(), setup.why_cannot_set_mastery(WARRIOR, HIGH_GUARD))
	assert_eq(_outfit_of(setup), worn)


# --- Les maîtrises --------------------------------------------------------------------------------------


## L'emplacement de la maîtrise, puis la maîtrise : deux clics de souris.
func test_two_mouse_clicks_choose_a_mastery() -> void:
	_open()
	await _learn_in_two_presses(_click)


## Et deux touchers au doigt.
func test_two_taps_choose_a_mastery() -> void:
	_open()
	await _learn_in_two_presses(_tap)


## Une technique va sur la ligne de son bouton : l'objet qui s'y trouvait redevient libre, l'emplacement
## porte son nom ; choisie sur l'autre ligne, elle s'y déplace.
func test_a_technique_takes_the_line_of_its_button() -> void:
	_open()
	var warrior: CommanderData = equipment.heroes()[0]
	equipment.select_mastery_slot(WARRIOR)
	equipment.mastery_row(FEINT, BACK).pressed.emit()
	assert_true(warrior.has_technique_on(BACK))
	assert_null(setup.equipment_holder(WOODEN_SHIELD))
	assert_eq(_worn_id(setup, WARRIOR, FRONT), WOODEN_SWORD, "l'autre ligne garde son objet")
	assert_string_ends_with(equipment.slot_button(WARRIOR, BACK).text, "Feinte")
	equipment.select_mastery_slot(WARRIOR)
	assert_true(equipment.mastery_row(FEINT, BACK).is_marked())
	assert_false(equipment.mastery_row(FEINT, FRONT).is_marked())
	equipment.mastery_row(FEINT, FRONT).pressed.emit()
	assert_true(warrior.has_technique_on(FRONT))
	assert_false(warrior.has_technique_on(BACK))


## « Aucune maîtrise » et « Retirer » enlèvent toutes deux la maîtrise active.
func test_no_mastery_and_remove_clear_the_mastery() -> void:
	_open()
	for way: String in ["aucune", "retirer"]:
		assert_true(setup.set_mastery(WARRIOR, HIGH_GUARD).ok)
		equipment.select_mastery_slot(WARRIOR)
		assert_false(equipment.no_mastery_row().is_marked())
		assert_true(equipment.remove_button().visible)
		var button: Button = equipment.no_mastery_row() if way == "aucune" else equipment.remove_button()
		button.pressed.emit()
		assert_eq(setup.mastery_of(WARRIOR), "", way)
		assert_false(equipment.is_notice_a_refusal(), way)
		assert_false(equipment.has_selection(), way)


## Un héros ne se voit proposer que ce qu'il peut apprendre : pas la Garde haute du guerrier pour le
## lettré, ni l'Œil vif du lettré pour le guerrier.
func test_a_hero_is_not_offered_the_mastery_of_the_other() -> void:
	_open()
	equipment.select_mastery_slot(SCHOLAR)
	assert_null(equipment.mastery_row(HIGH_GUARD))
	assert_not_null(equipment.mastery_row(KEEN_EYE))
	equipment.select_mastery_slot(WARRIOR)
	assert_not_null(equipment.mastery_row(HIGH_GUARD))
	assert_null(equipment.mastery_row(KEEN_EYE))


# --- L'avant-combat -------------------------------------------------------------------------------------


## L'attaque des bandits propose « Équipement », à la souris et au doigt : l'écran s'ouvre sur les héros
## du combat présenté.
func test_the_attack_offers_the_equipment_button() -> void:
	for press: Callable in [_click, _tap]:
		var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
		var pre_combat: PreCombatScreen = screen.pre_combat_screen()
		watch_signals(pre_combat)
		assert_true(pre_combat.is_equipment_offered())
		assert_eq(pre_combat.no_equipment_text(), "")
		await _press(press, pre_combat.equipment_button())
		assert_signal_emit_count(pre_combat, "equipment_requested", 1)
		assert_true(screen.is_equipment_open())
		assert_eq(screen.equipment_screen().heroes().size(), 2)
		assert_null(screen.game, "le combat attend")
		await _press(press, screen.equipment_screen().back_button())
		assert_false(screen.is_equipment_open())
		assert_true(pre_combat.visible)
		screen.get_parent().free()


## Critère : le match du POC n'a pas de bouton Équipement, ni de phrase à sa place ; rien ne l'ouvre par
## l'avant-combat, et ses commandants ne sont pas des héros à équiper.
func test_the_poc_match_has_no_equipment_button() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.POC_SCENARIO)
	var pre_combat: PreCombatScreen = screen.pre_combat_screen()
	assert_true(pre_combat.visible)
	assert_false(pre_combat.is_equipment_offered())
	assert_eq(pre_combat.no_equipment_text(), "")
	pre_combat.request_equipment()
	assert_false(screen.is_equipment_open())
	assert_eq(pre_combat.own_equipment_bearers().size(), 0)
	for found: Node in pre_combat.find_children("*", "Button", true, false):
		var button: Button = found as Button
		assert_false(button.is_visible_in_tree() and button.text == PreCombatScreen.EQUIPMENT_TEXT)


## Critère : en embuscade, l'avant-combat montre ce que porte chaque héros et sa maîtrise, sans bouton ;
## la raison du moteur prend sa place.
func test_an_ambush_shows_the_equipment_without_changing_it() -> void:
	setup = _new_setup(MatchFactory.AMBUSH_SCENARIO)
	var choices: Array[MasteryChoice] = [MasteryChoice.new(WARRIOR, HIGH_GUARD), MasteryChoice.new(SCHOLAR, FEINT, BACK)]
	assert_true(setup.learn(choices).ok)
	var factory := MatchFactory.new()
	factory.create_setup(MatchFactory.AMBUSH_SCENARIO, SEED)
	var pre_combat := PreCombatScreen.new()
	add_child_autofree(pre_combat)
	watch_signals(pre_combat)
	pre_combat.show_setup(setup, factory.scenario, factory.terrain, PLAYER)
	assert_false(pre_combat.is_equipment_offered())
	assert_eq(pre_combat.no_equipment_text(), setup.why_cannot_equip(WARRIOR, FRONT, IRON_SWORD))
	assert_ne(pre_combat.no_equipment_text(), "")
	pre_combat.request_equipment()
	assert_signal_not_emitted(pre_combat, "equipment_requested")
	var texts: Array[String] = pre_combat.own_commander_texts()
	for worn: String in ["Épée de bois", "Bouclier de bois", "Garde haute"]:
		assert_string_contains(texts[0], worn)
	for worn: String in ["Longue-vue", "Feinte"]:
		assert_string_contains(texts[1], worn)
	assert_false(texts[1].contains("Trousse de simples"), "la technique a pris sa place")


## L'avant-combat de chaque combat tient dans l'écran, les phrases de l'embuscade et les maîtrises comprises :
## « Lancer le combat » ne sort pas par le bas.
func test_the_pre_combat_fits_with_heroes_and_masteries() -> void:
	for scenario: String in MatchScreen.PLAYABLE_SCENARIOS:
		var screen: MatchScreen = _new_screen(true, scenario)
		_prepare_from_title(screen)
		screen.start_scenario(scenario, SEED)
		await wait_process_frames(LAYOUT_FRAMES)
		var area := Rect2(Vector2.ZERO, Vector2(ScreenLayout.SCREEN_SIZE))
		for found: Node in screen.pre_combat_screen().find_children("*", "Control", true, false):
			var control: Control = found as Control
			if control.is_visible_in_tree() and (control is Label or control is Button):
				assert_true(area.encloses(control.get_global_rect()), "%s : %s" % [scenario, control.get("text")])
		screen.get_parent().free()


# --- D'un combat à l'autre ------------------------------------------------------------------------------


## Critère : la tenue réglée sur l'avant-combat de l'attaque s'y voit aussitôt, puis se retrouve à la
## nouvelle partie et dans l'embuscade, maîtrises comprises.
func test_the_outfit_is_kept_from_one_match_to_the_next() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	screen.pre_combat_screen().equipment_button().pressed.emit()
	_choose_an_outfit(screen.equipment_screen())
	screen.equipment_screen().back_button().pressed.emit()
	_assert_shows_the_outfit(screen, "l'avant-combat de l'attaque")
	screen.start_new_match(SEED + 1)
	_assert_shows_the_outfit(screen, "une nouvelle partie")
	screen.start_scenario(MatchFactory.AMBUSH_SCENARIO, SEED)
	_assert_shows_the_outfit(screen, "l'embuscade")
	assert_false(screen.pre_combat_screen().is_equipment_offered(), "sans pouvoir en changer")
	screen.launch_combat()
	_assert_fights_with_the_outfit(screen)


## Le match lancé se joue avec ce que les héros portent, et la tenue reste après lui.
func test_the_match_is_played_with_the_outfit() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	screen.open_equipment()
	_choose_an_outfit(screen.equipment_screen())
	screen.equipment_screen().close()
	screen.launch_combat()
	_assert_fights_with_the_outfit(screen)
	screen.open_equipment()
	assert_false(screen.is_equipment_open(), "pas pendant le combat")
	screen.start_new_match(SEED)
	_assert_shows_the_outfit(screen, "après le combat")


## Les héros échangés avant le combat le restent quand on règle leur équipement.
func test_the_swap_of_the_heroes_survives_the_equipment_screen() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	screen.pre_combat_screen().swap_commanders()
	screen.open_equipment()
	assert_eq(screen.equipment_screen().heroes()[0].id, SCHOLAR, "celui de la ligne de front d'abord")
	_choose_an_outfit(screen.equipment_screen())
	screen.equipment_screen().close()
	assert_string_starts_with(screen.pre_combat_screen().own_commander_texts()[0], "Le lettré")
	screen.launch_combat()
	assert_eq(screen.game.state.players[PLAYER].front_commander.data.id, SCHOLAR)


## Depuis l'écran titre, on prépare l'embuscade hors combat, où l'on change librement.
func test_the_title_prepares_the_ambush() -> void:
	var screen: MatchScreen = _new_screen(true)
	screen.title_screen().open_scenarios()
	for press: Callable in [_click, _tap]:
		await _press(press, screen.title_screen().equipment_button())
		assert_true(screen.is_equipment_open())
		assert_false(screen.equipment_screen().is_notice_a_refusal())
		await _press(press, screen.equipment_screen().back_button())
		assert_false(screen.is_equipment_open())
	_prepare_from_title(screen)
	assert_true(screen.title_screen().is_scenario_choice_open(), "le choix du combat attend toujours")
	screen.title_screen().choose_scenario(MatchFactory.AMBUSH_SCENARIO)
	_assert_shows_the_outfit(screen, "l'embuscade")
	screen.open_title()
	screen.title_screen().open_scenarios()
	screen.open_title_equipment()
	assert_eq(screen.equipment_screen().equipment_row(IRON_BOW).note(), "Le lettré, ligne de front", "rouvert sur la même tenue")


## Pas au-delà du jeu ouvert : un nouvel écran repart de l'équipement de départ.
func test_a_new_game_starts_from_the_starting_equipment() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	screen.open_equipment()
	_choose_an_outfit(screen.equipment_screen())
	screen.equipment_screen().close()
	assert_true(screen.hero_outfit().is_known())
	var reopened: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	assert_false(reopened.hero_outfit().is_known())
	assert_eq(_outfit_of(_setup_of(reopened)), _outfit_of(_new_setup(MatchFactory.ATTACK_SCENARIO)))


## Le match du POC ne change pas : une tenue réglée, l'invasion garde ses commandants et leurs effets
## fixes, se lance, et la tenue attend le combat suivant.
func test_the_poc_match_ignores_the_outfit() -> void:
	var screen: MatchScreen = _new_screen(true)
	var plain: MatchScreen = _new_screen(false, MatchFactory.POC_SCENARIO)
	_prepare_from_title(screen)
	screen.start_scenario(MatchFactory.POC_SCENARIO, SEED)
	assert_eq(screen.pre_combat_screen().own_commander_texts(), plain.pre_combat_screen().own_commander_texts())
	screen.launch_combat()
	assert_not_null(screen.game)
	for line: Board.Line in LINES:
		var commander: CommanderData = screen.game.state.players[PLAYER].commander_on(line).data
		assert_false(commander.carries_equipment)
		assert_not_null(commander.effect_on(line))
	screen.start_scenario(MatchFactory.AMBUSH_SCENARIO, SEED)
	_assert_shows_the_outfit(screen, "l'embuscade après l'invasion")


# --- Le clavier -----------------------------------------------------------------------------------------


## Échap referme l'écran d'équipement et rien d'autre : ni menu, ni retour à la fenêtre du titre ; la
## tenue est gardée, et le clavier revient sur « Équipement ».
func test_escape_closes_only_the_equipment_screen() -> void:
	var screen: MatchScreen = _new_screen(true)
	screen.title_screen().open_scenarios()
	screen.open_title_equipment()
	_choose_an_outfit(screen.equipment_screen())
	_press_escape(screen)
	assert_false(screen.is_equipment_open())
	assert_false(screen.is_menu_open())
	assert_true(screen.title_screen().is_scenario_choice_open())
	assert_true(screen.title_screen().equipment_button().has_focus())
	screen.start_scenario(MatchFactory.ATTACK_SCENARIO, SEED)
	_assert_shows_the_outfit(screen, "l'attaque")
	screen.open_equipment()
	_press_escape(screen)
	assert_false(screen.is_equipment_open())
	assert_false(screen.is_menu_open())
	assert_true(screen.pre_combat_screen().visible)


## L'écran seul se referme aussi par Échap ; « Retour » a le clavier à l'ouverture. Fermé deux fois, il ne
## le dit qu'une.
func test_the_screen_alone_closes_once() -> void:
	_open()
	assert_true(equipment.back_button().has_focus())
	_press_escape(equipment)
	assert_false(equipment.is_open())
	equipment.close()
	assert_eq(closings, 1)


## Rouvert, l'écran ne garde ni l'emplacement choisi ni le refus d'avant.
func test_the_screen_reopens_clean() -> void:
	_open()
	setup.set_mastery(WARRIOR, FEINT, FRONT)
	_put_on(WARRIOR, FRONT, IRON_SWORD)
	assert_true(equipment.is_notice_a_refusal())
	equipment.close()
	equipment.open(setup, PLAYER, null)
	assert_false(equipment.has_selection())
	assert_false(equipment.is_notice_a_refusal())


## Tab et les flèches ne sortent pas de l'écran d'équipement : l'avant-combat et l'écran titre, affichés
## dessous, ne reçoivent pas le clavier (Entrée y lancerait le combat).
func test_the_keyboard_stays_in_the_equipment_screen() -> void:
	for on_title: bool in [false, true]:
		for code: Key in [KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			var screen: MatchScreen = _new_screen(on_title, MatchFactory.ATTACK_SCENARIO)
			if on_title:
				_prepare_from_title_open(screen)
			else:
				screen.open_equipment()
			await wait_process_frames(LAYOUT_FRAMES)
			for _step: int in 24:
				_key(code)
				var owner: Control = get_viewport().gui_get_focus_owner()
				if owner == null or not screen.equipment_screen().is_ancestor_of(owner):
					fail_test("le clavier est sorti de l'écran d'équipement (titre : %s, touche %s)" % [
						on_title, OS.get_keycode_string(code)
					])
					break
			assert_true(screen.is_equipment_open())
			assert_null(screen.game, "aucun combat lancé sous l'écran d'équipement")
			screen.get_parent().free()


## Refermé, l'avant-combat reprend le clavier.
func test_the_pre_combat_takes_the_keyboard_back() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	screen.open_equipment()
	screen.equipment_screen().close()
	assert_true(screen.pre_combat_screen().has_launch_focus())


## Le combat ne se lance pas sous l'écran d'équipement, qui règle encore ce match.
func test_the_combat_does_not_launch_under_the_equipment_screen() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	screen.open_equipment()
	screen.launch_combat()
	assert_null(screen.game)
	screen.equipment_screen().close()
	screen.launch_combat()
	assert_not_null(screen.game)


## Au clavier aussi, deux gestes : Entrée sur l'emplacement, puis sur l'objet. Les boutons sont refaits à
## chaque choix : le clavier reste sur celui qu'il tenait.
func test_two_enter_keys_equip_a_hero() -> void:
	var screen: MatchScreen = _new_screen(false, MatchFactory.ATTACK_SCENARIO)
	screen.open_equipment()
	var shown: EquipmentScreen = screen.equipment_screen()
	await wait_process_frames(LAYOUT_FRAMES)
	shown.slot_button(WARRIOR, FRONT).grab_focus()
	_key(KEY_ENTER)
	assert_true(shown.has_selection())
	assert_true(shown.slot_button(WARRIOR, FRONT).has_focus(), "le clavier reste sur l'emplacement choisi")
	shown.equipment_row(IRON_SWORD).grab_focus()
	_key(KEY_ENTER)
	assert_eq(_worn_id(_setup_of(screen), WARRIOR, FRONT), IRON_SWORD)
	assert_true(shown.equipment_row(IRON_SWORD).has_focus(), "le clavier reste sur l'objet posé")


# --- La mise en page ------------------------------------------------------------------------------------


## Tous les boutons tiennent dans l'écran, sans se chevaucher ni recouvrir l'encadré du bas : avec les
## objets, puis avec les maîtrises de chaque héros.
func test_every_button_fits_without_overlap() -> void:
	_open()
	await _assert_layout("les objets")
	for hero: String in HEROES:
		equipment.select_mastery_slot(hero)
		await _assert_layout("les maîtrises de %s" % hero)


## Les textes tiennent aussi : le nom et la note d'un choix sur une ligne, celui de chaque emplacement
## dans son bouton, le refus sur sa ligne, et l'effet renforcé le plus long dans l'encadré du bas.
func test_every_text_fits_its_place() -> void:
	_open()
	for hero: CommanderData in equipment.heroes():
		for item: EquipmentData in setup.equipment:
			for mastery: MasteryData in setup.masteries_for(hero.id):
				assert_true(setup.set_mastery(hero.id, mastery.id, BACK).ok)
				_put_on(hero.id, FRONT, item.id)
				assert_eq(_worn_id(setup, hero.id, FRONT), item.id)
				equipment.select_slot(hero.id, FRONT)
				await wait_process_frames(1)
				var context: String = "%s, %s, %s" % [hero.id, item.id, mastery.id]
				assert_true(_detail_box().encloses(_detail_label().get_global_rect()), context)
				assert_lte(_detail_box().end.y, equipment.remove_button().get_global_rect().position.y, context)
				var slot: Button = equipment.slot_button(hero.id, FRONT)
				assert_lte(PixelTheme.text_width(slot.text), slot.size.x - 8.0, context)
				var row: ChoiceRow = equipment.equipment_row(item.id)
				var width: float = PixelTheme.text_width(row.shown_name()) + PixelTheme.text_width(row.note())
				assert_lt(width, row.size.x - 2.0 * ChoiceRow.MARGIN, context)
				equipment.select_slot(hero.id, FRONT)
	equipment.select_slot(WARRIOR, BACK)
	setup.set_mastery(WARRIOR, FEINT, BACK)
	equipment.equipment_row(WOODEN_SHIELD).pressed.emit()
	assert_true(equipment.is_notice_a_refusal())
	assert_lte(PixelTheme.text_width(equipment.notice_text()), float(ScreenLayout.SCREEN_SIZE.x - 2 * EquipmentScreen.MARGIN))


# --- Outils ---------------------------------------------------------------------------------------------


func _new_setup(scenario: String) -> MatchSetup:
	var factory := MatchFactory.new()
	var created: MatchSetup = factory.create_setup(scenario, SEED)
	assert_not_null(created, ", ".join(factory.errors))
	return created


## L'écran d'équipement seul, ouvert sur ces héros (ceux de l'attaque des bandits, sinon).
func _open(opened_setup: MatchSetup = null) -> void:
	setup = opened_setup if opened_setup != null else _new_setup(MatchFactory.ATTACK_SCENARIO)
	equipment = EquipmentScreen.new()
	_mouse_layer().add_child(equipment)
	equipment.closed.connect(func() -> void: closings += 1)
	equipment.open(setup, PLAYER, null)


func _new_screen(on_title: bool, scenario: String = MatchFactory.POC_SCENARIO) -> MatchScreen:
	var created: MatchScreen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	created.log_directory = ""
	created.settings_path = ""
	created.animation_time_scale = 0.0
	created.opens_on_title = on_title
	created.scenario_id = scenario
	created.quit_game = func() -> void: pass
	_mouse_layer().add_child(created)
	if not on_title:
		created.start_new_match(SEED)
	return created


func _mouse_layer() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = MOUSE_LAYER
	add_child_autofree(layer)
	return layer


## Le combat que présente cet écran, avant qu'il soit lancé.
func _setup_of(screen: MatchScreen) -> MatchSetup:
	return screen.get("_setup")


## Les deux gestes du critère, avec cette façon d'appuyer.
func _equip_in_two_presses(press: Callable) -> void:
	await _press(press, equipment.slot_button(WARRIOR, FRONT))
	assert_true(equipment.has_selection(), "l'emplacement est choisi")
	assert_null(setup.equipment_holder(IRON_SWORD), "rien n'est encore posé")
	await _press(press, equipment.equipment_row(IRON_SWORD))
	var holder: EquipmentPlacement = setup.equipment_holder(IRON_SWORD)
	assert_not_null(holder, "posé au second geste")
	if holder != null:
		assert_eq(holder.commander_id, WARRIOR)
		assert_eq(holder.line, FRONT)
	assert_null(setup.equipment_holder(WOODEN_SWORD), "l'Épée de bois redevient disponible")
	assert_false(equipment.has_selection(), "l'emplacement se lâche")
	assert_string_ends_with(equipment.slot_button(WARRIOR, FRONT).text, "Épée de fer")


func _learn_in_two_presses(press: Callable) -> void:
	await _press(press, equipment.mastery_slot_button(SCHOLAR))
	assert_true(equipment.is_showing_masteries())
	await _press(press, equipment.mastery_row(KEEN_EYE))
	assert_eq(setup.mastery_of(SCHOLAR), KEEN_EYE)
	assert_eq(setup.mastery_of(WARRIOR), "", "l'autre héros n'apprend rien")
	assert_false(equipment.has_selection())
	assert_false(equipment.is_showing_masteries(), "les objets reviennent")
	assert_string_ends_with(equipment.mastery_slot_button(SCHOLAR).text, "Œil vif")


func _put_on(hero: String, line: Board.Line, item: String) -> void:
	equipment.slot_button(hero, line).pressed.emit()
	equipment.equipment_row(item).pressed.emit()


## La tenue des tests « d'un combat à l'autre », choisie par les boutons : le guerrier à l'Épée de fer
## avec la Garde haute, le lettré à l'Arc de fer au front et la Feinte à l'arrière.
func _choose_an_outfit(shown: EquipmentScreen) -> void:
	shown.slot_button(WARRIOR, FRONT).pressed.emit()
	shown.equipment_row(IRON_SWORD).pressed.emit()
	shown.slot_button(SCHOLAR, FRONT).pressed.emit()
	shown.equipment_row(IRON_BOW).pressed.emit()
	shown.mastery_slot_button(WARRIOR).pressed.emit()
	shown.mastery_row(HIGH_GUARD).pressed.emit()
	shown.mastery_slot_button(SCHOLAR).pressed.emit()
	shown.mastery_row(FEINT, BACK).pressed.emit()


## La même tenue, réglée depuis l'écran titre.
func _prepare_from_title(screen: MatchScreen) -> void:
	screen.title_screen().open_scenarios()
	screen.title_screen().equipment_button().pressed.emit()
	assert_true(screen.is_equipment_open())
	_choose_an_outfit(screen.equipment_screen())
	screen.equipment_screen().back_button().pressed.emit()


func _expected_outfit() -> Array[String]:
	return [
		"heros_guerrier/0/epee_de_fer", "heros_guerrier/1/bouclier_de_bois", "heros_lettre/0/arc_de_fer",
		"heros_guerrier:garde_haute", "heros_lettre:feinte/1",
	]


## Tout ce que portent les héros de ce match, et leurs maîtrises (avec la ligne d'une technique).
func _outfit_of(worn_setup: MatchSetup) -> Array[String]:
	var outfit: Array[String] = []
	for placement: EquipmentPlacement in worn_setup.worn_equipment():
		outfit.append("%s/%d/%s" % [placement.commander_id, placement.line, placement.equipment_id])
	for bearer: CommanderData in worn_setup.equipment_bearers():
		if bearer.mastery() != null:
			var line: String = "/%d" % bearer.mastery_line if bearer.mastery().is_technique() else ""
			outfit.append("%s:%s%s" % [bearer.id, bearer.mastery_id, line])
	return outfit


func _worn_id(worn_setup: MatchSetup, hero: String, line: Board.Line) -> String:
	for placement: EquipmentPlacement in worn_setup.worn_equipment():
		if placement.commander_id == hero and placement.line == line:
			return placement.equipment_id
	return ""


## Le combat présenté a la tenue des tests, et l'avant-combat la montre.
func _assert_shows_the_outfit(screen: MatchScreen, context: String) -> void:
	assert_true(screen.pre_combat_screen().visible, context)
	assert_eq(_outfit_of(_setup_of(screen)), _expected_outfit(), context)
	var texts: String = "\n".join(screen.pre_combat_screen().own_commander_texts())
	for worn: String in ["Épée de fer", "Bouclier de bois", "Garde haute", "Arc de fer", "Feinte"]:
		assert_string_contains(texts, worn)
	assert_false(texts.contains("Épée de bois"), context)


## Les commandants du match lancé portent la tenue des tests, et ont les effets qu'elle donne.
func _assert_fights_with_the_outfit(screen: MatchScreen) -> void:
	assert_not_null(screen.game)
	var player: PlayerState = screen.game.state.players[PLAYER]
	var warrior: CommanderData = player.commander_on(FRONT).data
	var scholar: CommanderData = player.commander_on(BACK).data
	assert_eq(warrior.id, WARRIOR)
	assert_eq(warrior.equipment_on(FRONT).id, IRON_SWORD)
	assert_true(warrior.is_improved_on(FRONT), "Garde haute renforce l'épée")
	assert_eq(scholar.id, SCHOLAR)
	assert_eq(scholar.equipment_on(FRONT).id, IRON_BOW)
	assert_true(scholar.has_technique_on(BACK))
	for hero: CommanderData in [warrior, scholar]:
		for line: Board.Line in LINES:
			assert_not_null(hero.effect_on(line), "%s, ligne %d" % [hero.id, line])


## Les rectangles de tous les boutons visibles et de l'encadré du bas : dans l'écran, aucun sur un autre.
func _assert_layout(context: String) -> void:
	await wait_process_frames(LAYOUT_FRAMES)
	var names: Array[String] = ["l'encadré du bas"]
	var rects: Array[Rect2] = [_detail_box()]
	for found: Node in equipment.find_children("*", "Button", true, false):
		var button: Button = found as Button
		if button.is_visible_in_tree():
			names.append((button as ChoiceRow).full_text() if button is ChoiceRow else button.text)
			rects.append(button.get_global_rect())
	assert_gt(rects.size(), equipment.choice_rows().size() + 6, "%s : les six emplacements, les choix, Retour" % context)
	var area := Rect2(Vector2.ZERO, Vector2(ScreenLayout.SCREEN_SIZE))
	for index: int in rects.size():
		assert_true(area.encloses(rects[index]), "%s, dans l'écran : %s" % [context, names[index]])
		for other: int in range(index + 1, rects.size()):
			assert_false(rects[index].intersects(rects[other]), "%s : %s / %s" % [context, names[index], names[other]])


func _detail_label() -> Label:
	return equipment.get("_detail_label")


## L'encadré du bas : le cadre qui contient l'effet de l'emplacement choisi.
func _detail_box() -> Rect2:
	var node: Node = _detail_label()
	while not node is PanelContainer:
		node = node.get_parent()
	return (node as PanelContainer).get_global_rect()


## Appuie de cette façon (_click ou _tap) au milieu de ce bouton, une fois les conteneurs posés.
func _press(press: Callable, button: Button) -> void:
	await wait_process_frames(LAYOUT_FRAMES)
	assert_true(button.is_visible_in_tree(), button.text)
	press.call(button.get_global_rect().get_center())


## Un clic de la vraie souris, appuyé puis relâché.
func _click(where: Vector2) -> void:
	_push(_mouse_button(where, true))
	_push(_mouse_button(where, false))


## Un toucher, comme Godot l'envoie : le clic imité, puis le doigt, à la pose et au lever.
func _tap(where: Vector2) -> void:
	for pressed: bool in [true, false]:
		var emulated: InputEventMouseButton = _mouse_button(where, pressed)
		emulated.device = InputEvent.DEVICE_ID_EMULATION
		_push(emulated)
		var touch := InputEventScreenTouch.new()
		touch.index = FINGER
		touch.position = where
		touch.pressed = pressed
		_push(touch)


static func _mouse_button(where: Vector2, pressed: bool) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = where
	click.global_position = where
	return click


func _press_escape(target: Control) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	target.get_viewport().push_input(key)


func _push(event: InputEvent) -> void:
	get_viewport().push_input(event, true)


## Une touche pressée puis relâchée.
func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		get_viewport().push_input(event)


## L'écran d'équipement ouvert depuis le choix du combat de l'écran titre.
func _prepare_from_title_open(screen: MatchScreen) -> void:
	screen.title_screen().open_scenarios()
	screen.open_title_equipment()
