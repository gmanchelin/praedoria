extends GutTest
## L'équipement des commandants (T47 ; GDD, L'équipement et les maîtrises). Un héros porte deux
## équipements, un par ligne : celui d'une ligne donne son effet quand il s'y tient. Un emplacement
## vide ne donne aucun effet. Un objet est unique. Le choix se fait avant le match (MatchSetup) : poser,
## retirer, échanger ; une embuscade le refuse. Les commandants du POC gardent leurs effets fixes.
##
## Les bandits, le premier joueur, n'ont pas de commandants ; le héros essayé se tient sur la ligne
## essayée, l'autre héros sur l'autre ligne, sans rien porter.

const BANDITS: int = MatchFixture.FIRST_PLAYER
const HERO: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const LINES: Array[Board.Line] = [Board.Line.FRONT, Board.Line.BACK]
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
const HEROES: Array[String] = ["heros_guerrier", "heros_lettre"]
const TORITA: String = "general_batracien"
## Les huit équipements du GDD : id, nom, texte de l'effet, coût en ressources.
const EQUIPMENT: Array[Array] = [
	["epee_de_bois", "Épée de bois", "Engager, 1 ressource : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour.", 1],
	["bouclier_de_bois", "Bouclier de bois", "Engager, 1 ressource : l'une de vos créatures gagne +0/+1 jusqu'à votre prochain tour.", 1],
	["longue_vue", "Longue-vue", "Engager : regardez la carte du dessus de votre deck ; vous pouvez la mettre en dessous.", 0],
	["trousse_de_simples", "Trousse de simples", "Engager, 1 ressource : soignez 1 PV à l'une de vos créatures.", 1],
	["arc_de_bois", "Arc de bois", "Engager : l'une de vos créatures gagne +1 de portée jusqu'à la fin du tour.", 0],
	["epee_de_fer", "Épée de fer", "Engager, 1 ressource : l'une de vos créatures gagne +2/0 jusqu'à la fin du tour.", 1],
	["bouclier_de_fer", "Bouclier de fer", "Engager, 1 ressource : l'une de vos créatures gagne +0/+2 jusqu'à votre prochain tour.", 1],
	["arc_de_fer", "Arc de fer", "Engager : l'une de vos créatures gagne +1/0 et +1 de portée jusqu'à la fin du tour.", 0],
]
## L'équipement de départ : id, commandant, ligne.
const STARTING: Array[Array] = [
	["epee_de_bois", "heros_guerrier", Board.Line.FRONT],
	["bouclier_de_bois", "heros_guerrier", Board.Line.BACK],
	["longue_vue", "heros_lettre", Board.Line.FRONT],
	["trousse_de_simples", "heros_lettre", Board.Line.BACK],
]
const NOT_ENOUGH_RESOURCES: String = "Pas assez de ressources : cet effet coûte 1, vous en avez 0."
const EMPTY_PLACE_REFUSAL: String = "Ce commandant ne porte aucun équipement sur cette ligne : il n'a aucun effet."

## Le match de l'équipement essayé (voir _wearing).
var fixture: MatchFixture
var game: Match
var hero: PlayerState


# --- Les données ----------------------------------------------------------------------------------


func test_the_eight_items_of_the_gdd_are_in_data() -> void:
	var loader := EquipmentLoader.new()
	var equipment := loader.load_file(MatchFixture.EQUIPMENT_PATH)
	assert_eq_deep(loader.errors, [] as Array[String])
	assert_eq(equipment.size(), EQUIPMENT.size())
	for index: int in EQUIPMENT.size():
		var expected: Array = EQUIPMENT[index]
		assert_eq(equipment[index].id, expected[0])
		assert_eq(equipment[index].display_name, expected[1], expected[0])
		assert_eq(equipment[index].effect_text, expected[2], expected[0])


## « Engager, 1 ressource : » coûte 1 ressource ; « Engager : », rien. Le texte et l'effet disent la
## même chose.
func test_every_item_has_a_programmed_effect_with_the_cost_of_its_text() -> void:
	for item: EquipmentData in _all_equipment():
		assert_not_null(item.effect(), item.id)
		if item.effect() != null:
			var cost_in_text: int = 1 if item.effect_text.begins_with("Engager, 1 ressource :") else 0
			assert_eq(item.effect().activation_resource_cost(), cost_in_text, item.id)
	for expected: Array in EQUIPMENT:
		assert_eq(EffectRegistry.equipment_effect_of(expected[0]).activation_resource_cost(), expected[3], expected[0])


func test_the_starting_equipment_is_the_one_of_the_gdd() -> void:
	var commanders := CommanderLoader.new().load_file(MatchFixture.COMMANDERS_PATH)
	var starting: Array[Array] = []
	for item: EquipmentData in _all_equipment():
		if not item.has_starting_place():
			continue
		starting.append([item.id, item.starting_commander_id, item.starting_line])
		var commander: CommanderData = CommanderLoader.find(commanders, item.starting_commander_id)
		assert_not_null(commander, "%s : son commandant de départ existe" % item.id)
		if commander != null:
			assert_true(commander.carries_equipment, "%s : son commandant de départ porte des équipements" % item.id)
	assert_eq_deep(starting, STARTING)


## Seuls les deux héros portent des équipements : les commandants du POC gardent leurs effets fixes.
func test_only_the_two_heroes_carry_equipment() -> void:
	for commander: CommanderData in CommanderLoader.new().load_file(MatchFixture.COMMANDERS_PATH):
		assert_eq(commander.carries_equipment, HEROES.has(commander.id), commander.id)
		if not commander.carries_equipment:
			for line: Board.Line in LINES:
				assert_ne(commander.effect_text_on(line), "", commander.id)
				assert_eq(commander.effect_on(line), EffectRegistry.fixed_commander_effect_of(commander.id, line))
				assert_null(commander.equipment_on(line))


func test_a_commander_with_no_effect_text_carries_equipment() -> void:
	var loader := CommanderLoader.new()
	var commanders := loader.parse("id,people,name,front_effect,back_effect\nheros,Peuple,Héros,,\n", "test.csv")
	assert_eq_deep(loader.errors, [] as Array[String])
	assert_true(commanders[0].carries_equipment)
	loader.parse("id,people,name,front_effect,back_effect\nheros,Peuple,Héros,,Engager : soignez.\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (heros) : l'effet de front est vide."])


# --- Chaque équipement, sur les deux lignes et sur les deux héros ---------------------------------


func test_the_wooden_sword_gives_plus_1_attack_until_the_end_of_the_turn_for_1_resource() -> void:
	for place: Array in _every_place():
		_check_sword(place[0], place[1], "epee_de_bois", 1)


func test_the_iron_sword_gives_plus_2_attack_until_the_end_of_the_turn_for_1_resource() -> void:
	for place: Array in _every_place():
		_check_sword(place[0], place[1], "epee_de_fer", 2)


func test_the_wooden_shield_gives_plus_1_defense_until_your_next_turn_for_1_resource() -> void:
	for place: Array in _every_place():
		_check_shield(place[0], place[1], "bouclier_de_bois", 1)


func test_the_iron_shield_gives_plus_2_defense_until_your_next_turn_for_1_resource() -> void:
	for place: Array in _every_place():
		_check_shield(place[0], place[1], "bouclier_de_fer", 2)


func test_the_wooden_bow_gives_plus_1_range_until_the_end_of_the_turn_for_free() -> void:
	for place: Array in _every_place():
		_check_bow(place[0], place[1], "arc_de_bois", 0)


func test_the_iron_bow_gives_plus_1_attack_and_plus_1_range_until_the_end_of_the_turn_for_free() -> void:
	for place: Array in _every_place():
		_check_bow(place[0], place[1], "arc_de_fer", 1)


func test_the_spyglass_looks_at_the_top_card_which_may_go_under_the_deck_for_free() -> void:
	for place: Array in _every_place():
		var label: String = _wearing(place[0], place[1], "longue_vue")
		hero.resources = 0
		var top: CardInstance = hero.deck[-1]
		assert_true(game.activate_commander(HERO, place[1]).ok, label)
		assert_true(hero.commander_on(place[1]).tapped, label)
		assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER, label)
		assert_eq_deep(game.cards_to_put_back(), [top] as Array[CardInstance])
		assert_true(game.can_put_under_deck(), label)
		assert_true(game.put_under_deck(HERO).ok, label)
		assert_eq(hero.deck[0], top, label)


func test_the_herb_kit_heals_1_hp_for_1_resource() -> void:
	for place: Array in _every_place():
		var label: String = _wearing(place[0], place[1], "trousse_de_simples")
		var toad := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
		toad.damage = 2
		hero.resources = 0
		_assert_refused(game.activate_commander(HERO, place[1], EffectTargets.on(toad)), NOT_ENOUGH_RESOURCES)
		hero.resources = 1
		assert_true(game.activate_commander(HERO, place[1], EffectTargets.on(toad)).ok, label)
		assert_eq(toad.damage, 1, label + " : 1 PV, pas plus")
		assert_eq(hero.resources, 0, label)
		assert_true(hero.commander_on(place[1]).tapped, label)


## L'effet suit l'équipement, pas le héros : après l'échange des commandants en match, chacun a l'effet
## de ce qu'il porte sur sa nouvelle ligne.
func test_after_the_swap_in_the_match_a_hero_has_the_effect_of_his_other_line() -> void:
	fixture = MatchFixture.new("", [], false, null, func(setup: MatchSetup) -> void:
		_add_heroes(setup, WARRIOR, SCHOLAR)
		assert_true(setup.equip(WARRIOR, FRONT, "epee_de_fer").ok)
		assert_true(setup.equip(WARRIOR, BACK, "trousse_de_simples").ok)
	)
	_start(fixture)
	var toad := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	toad.damage = 2
	hero.resources = 2
	assert_true(game.valid_commander_targets(HERO, BACK).is_empty(), "le lettré ne porte rien")
	game.end_phase(HERO)
	assert_true(game.swap_commanders(HERO).ok)
	fixture.end_turn()
	fixture.end_turn()
	hero.resources = 2
	assert_eq(hero.back_commander.data.id, WARRIOR)
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(toad)).ok)
	assert_eq(toad.damage, 1, "le guerrier, derrière, soigne avec la Trousse")
	assert_eq(game.attack_of(toad), fixture.card("crapaud_a_peau_toxique").attack, "pas l'épée de sa ligne de front")


# --- Un emplacement vide --------------------------------------------------------------------------


func test_an_empty_place_gives_no_effect_and_says_so() -> void:
	for place: Array in _every_place():
		var label: String = _wearing(place[0], place[1], "")
		var line: Board.Line = place[1]
		var data: CommanderData = hero.commander_on(line).data
		assert_null(data.equipment_on(line), label)
		assert_null(data.effect_on(line), label)
		assert_eq(data.effect_cost_on(line), 0, label)
		assert_eq(data.effect_text_on(line), "Aucun équipement, aucun effet.", label)
		var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
		hero.resources = 3
		_assert_refused(game.activate_commander(HERO, line, EffectTargets.on(frog)), EMPTY_PLACE_REFUSAL)
		_assert_refused(game.activate_commander(HERO, line), EMPTY_PLACE_REFUSAL)
		assert_false(hero.commander_on(line).tapped, label)
		assert_eq(hero.resources, 3, label)
		assert_true(game.valid_commander_targets(HERO, line).is_empty(), label)
		for action: MatchAction in ActionCatalog.legal_actions(game, HERO):
			assert_ne(action.kind, MatchAction.Kind.ACTIVATE_COMMANDER, label)


## L'écran lit le même accès : le panneau de droite, l'avant-combat (CardText.commander_line_text) et
## la case du coût (CardText.commander_cost).
func test_the_screen_shows_what_a_hero_wears() -> void:
	var setup := _setup_with_heroes()
	var warrior: CommanderData = setup.front_commanders[HERO]
	assert_eq(CardText.commander_line_text(warrior, FRONT), "Ligne de front : Aucun équipement, aucun effet.")
	assert_eq(CardText.commander_cost(warrior, FRONT), 0)
	setup.equip(WARRIOR, FRONT, "arc_de_fer")
	setup.equip(WARRIOR, BACK, "epee_de_fer")
	assert_eq(
		CardText.commander_line_text(warrior, FRONT),
		"Ligne de front : Engager : l'une de vos créatures gagne +1/0 et +1 de portée jusqu'à la fin du tour."
	)
	assert_eq(CardText.commander_cost(warrior, FRONT), 0)
	assert_eq(CardText.commander_cost(warrior, BACK), 1)
	var shown: String = CardText.plain(CardText.of_commander(Commander.new(warrior), BACK))
	assert_string_contains(shown, "Ligne de front : Engager : l'une de vos créatures gagne +1/0 et +1 de portée")
	assert_string_contains(shown, "Ligne arrière : Engager, 1 ressource : l'une de vos créatures gagne +2/0")


## L'IA lit le même accès : avec des emplacements vides, elle joue son tour sans erreur et n'active rien.
func test_the_ai_plays_with_empty_places() -> void:
	_wearing(WARRIOR, FRONT, "")
	fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	hero.resources = 3
	var ai := AiPlayer.new(HERO)
	for _step: int in MatchFixture.MAX_STEPS:
		if game.state.active_player_index != HERO:
			break
		var action: MatchAction = ai.choose_action(game)
		assert_ne(action.kind, MatchAction.Kind.ACTIVATE_COMMANDER)
		assert_true(action.perform(game).ok)
	assert_eq(game.state.active_player_index, BANDITS, "son tour est fini")


# --- Poser, retirer, échanger ---------------------------------------------------------------------


func test_a_scenario_gives_the_heroes_their_starting_equipment() -> void:
	var setup := _factory_setup(MatchFactory.ATTACK_SCENARIO)
	assert_eq(setup.equipment.size(), EQUIPMENT.size())
	assert_eq_deep(_ids(setup.equipment_bearers()), HEROES)
	assert_eq_deep(_placements(setup.worn_equipment()), STARTING)
	assert_eq_deep(_placements(setup.starting_equipment()), STARTING)
	assert_eq_deep(_item_ids(setup.available_equipment()), ["arc_de_bois", "epee_de_fer", "bouclier_de_fer", "arc_de_fer"])
	var holder: EquipmentPlacement = setup.equipment_holder("bouclier_de_bois")
	assert_eq(holder.commander_id, WARRIOR)
	assert_eq(holder.line, BACK)
	assert_null(setup.equipment_holder("arc_de_fer"), "disponible")
	assert_null(setup.equipment_holder("inconnu"))


func test_an_item_is_put_on_an_empty_place() -> void:
	var setup := _setup_with_heroes()
	assert_eq(setup.why_cannot_equip(SCHOLAR, BACK, "epee_de_fer"), "")
	assert_true(setup.equip(SCHOLAR, BACK, "epee_de_fer").ok)
	assert_eq(setup.back_commanders[HERO].equipment_on(BACK).id, "epee_de_fer")
	assert_null(setup.back_commanders[HERO].equipment_on(FRONT), "l'autre ligne reste vide")
	assert_does_not_have(_item_ids(setup.available_equipment()), "epee_de_fer")
	assert_eq_deep(_placements(setup.worn_equipment()), [["epee_de_fer", SCHOLAR, BACK]])


## Critère : le même objet ne peut pas être posé deux fois, ni sur un autre commandant, ni sur l'autre
## ligne du même.
func test_the_same_item_cannot_be_put_twice() -> void:
	var setup := _setup_with_heroes()
	assert_true(setup.equip(WARRIOR, FRONT, "epee_de_fer").ok)
	var refusal: String = "Le guerrier porte déjà cet équipement (ligne de front)."
	assert_eq(setup.why_cannot_equip(SCHOLAR, BACK, "epee_de_fer"), refusal)
	_assert_refused(setup.equip(SCHOLAR, BACK, "epee_de_fer"), refusal)
	_assert_refused(setup.equip(WARRIOR, BACK, "epee_de_fer"), refusal)
	_assert_refused(setup.equip(WARRIOR, FRONT, "epee_de_fer"), refusal)
	assert_eq_deep(_placements(setup.worn_equipment()), [["epee_de_fer", WARRIOR, FRONT]])  # rien n'a bougé
	assert_null(setup.back_commanders[HERO].equipment_on(BACK))


func test_an_item_put_on_a_taken_place_replaces_the_former_one() -> void:
	var setup := _setup_with_heroes()
	setup.equip(WARRIOR, FRONT, "epee_de_bois")
	assert_true(setup.equip(WARRIOR, FRONT, "epee_de_fer").ok)
	assert_eq(setup.front_commanders[HERO].equipment_on(FRONT).id, "epee_de_fer")
	assert_has(_item_ids(setup.available_equipment()), "epee_de_bois", "l'ancien redevient disponible")
	assert_true(setup.equip(SCHOLAR, FRONT, "epee_de_bois").ok)


func test_an_item_taken_off_is_available_again() -> void:
	var setup := _setup_with_heroes()
	setup.equip(WARRIOR, FRONT, "epee_de_fer")
	assert_true(setup.unequip(WARRIOR, FRONT).ok)
	assert_null(setup.front_commanders[HERO].equipment_on(FRONT))
	assert_eq(setup.available_equipment().size(), EQUIPMENT.size())
	assert_true(setup.equip(SCHOLAR, BACK, "epee_de_fer").ok)
	_assert_refused(setup.unequip(WARRIOR, FRONT), "Cet emplacement est déjà vide.")


func test_two_places_swap_their_items() -> void:
	var setup := _factory_setup(MatchFactory.ATTACK_SCENARIO)
	assert_true(setup.swap_equipment(WARRIOR, FRONT, SCHOLAR, BACK).ok, "entre deux héros")
	assert_eq(setup.front_commanders[HERO].equipment_on(FRONT).id, "trousse_de_simples")
	assert_eq(setup.back_commanders[HERO].equipment_on(BACK).id, "epee_de_bois")
	assert_true(setup.swap_equipment(SCHOLAR, FRONT, SCHOLAR, BACK).ok, "entre les deux lignes d'un héros")
	assert_eq(setup.back_commanders[HERO].equipment_on(FRONT).id, "epee_de_bois")
	assert_eq(setup.back_commanders[HERO].equipment_on(BACK).id, "longue_vue")
	assert_eq(setup.worn_equipment().size(), 4, "rien n'est perdu")
	assert_eq(setup.available_equipment().size(), 4)


func test_a_swap_with_an_empty_place_moves_the_item() -> void:
	var setup := _setup_with_heroes()
	setup.equip(WARRIOR, FRONT, "arc_de_bois")
	assert_true(setup.swap_equipment(WARRIOR, FRONT, SCHOLAR, FRONT).ok)
	assert_eq_deep(_placements(setup.worn_equipment()), [["arc_de_bois", SCHOLAR, FRONT]])
	_assert_refused(
		setup.swap_equipment(WARRIOR, FRONT, WARRIOR, BACK), "Ces deux emplacements sont vides : il n'y a rien à échanger."
	)
	_assert_refused(setup.swap_equipment(SCHOLAR, FRONT, SCHOLAR, FRONT), "Choisissez deux emplacements différents.")


func test_unknown_items_and_commanders_are_refused() -> void:
	var setup := _setup_with_heroes()
	_assert_refused(setup.equip(WARRIOR, FRONT, "hallebarde"), "Cet équipement n'existe pas.")
	_assert_refused(setup.equip(TORITA, FRONT, "epee_de_fer"), "Ce commandant ne prend pas part à ce combat.")
	_assert_refused(setup.unequip(TORITA, FRONT), "Ce commandant ne prend pas part à ce combat.")
	_assert_refused(
		setup.swap_equipment(WARRIOR, FRONT, TORITA, FRONT), "Ce commandant ne prend pas part à ce combat."
	)
	assert_true(setup.worn_equipment().is_empty())


## Les commandants du POC gardent leurs effets fixes : aucun équipement ne se pose sur eux.
func test_a_poc_commander_carries_no_equipment() -> void:
	var setup := _factory_setup(MatchFactory.POC_SCENARIO)
	assert_true(setup.equipment_bearers().is_empty())
	assert_true(setup.worn_equipment().is_empty())
	assert_true(setup.can_change_equipment())
	var refusal: String = "Torita, Shogun Kaeru ne porte pas d'équipement : ses effets sont fixes."
	_assert_refused(setup.equip(TORITA, FRONT, "epee_de_fer"), refusal)
	_assert_refused(setup.unequip(TORITA, FRONT), refusal)
	_assert_refused(setup.wear([EquipmentPlacement.new(TORITA, FRONT, "epee_de_fer")] as Array[EquipmentPlacement]), refusal)
	var torita: CommanderData = setup.front_commanders[HERO]
	assert_eq(torita.id, TORITA)
	assert_string_contains(torita.effect_text_on(FRONT), "invoquez un jeton Têtard")
	assert_true(torita.effect_on(FRONT) is ChooseOneEffect)
	assert_true(torita.effect_on(BACK) is RaceBoostEffect)


# --- La tenue, hors combat ------------------------------------------------------------------------


func test_a_whole_outfit_is_worn_at_once() -> void:
	var setup := _factory_setup(MatchFactory.ATTACK_SCENARIO)
	var outfit: Array[EquipmentPlacement] = [
		EquipmentPlacement.new(SCHOLAR, BACK, "epee_de_fer"), EquipmentPlacement.new(WARRIOR, FRONT, "arc_de_fer"),
	]
	assert_true(setup.wear(outfit).ok)
	assert_eq_deep(
		_placements(setup.worn_equipment()), [["arc_de_fer", WARRIOR, FRONT], ["epee_de_fer", SCHOLAR, BACK]]
	)
	assert_true(setup.wear(setup.worn_equipment()).ok, "la tenue lue se remet telle quelle")
	assert_eq(setup.worn_equipment().size(), 2)
	setup.wear_starting_equipment()
	assert_eq_deep(_placements(setup.worn_equipment()), STARTING)


func test_an_invalid_outfit_is_refused_and_changes_nothing() -> void:
	var setup := _factory_setup(MatchFactory.ATTACK_SCENARIO)
	var twice: Array[EquipmentPlacement] = [
		EquipmentPlacement.new(WARRIOR, FRONT, "epee_de_fer"), EquipmentPlacement.new(SCHOLAR, FRONT, "epee_de_fer"),
	]
	_assert_refused(setup.wear(twice), "Épée de fer ne peut pas être posé deux fois : c'est un objet unique.")
	var same_place: Array[EquipmentPlacement] = [
		EquipmentPlacement.new(WARRIOR, FRONT, "epee_de_fer"), EquipmentPlacement.new(WARRIOR, FRONT, "arc_de_fer"),
	]
	_assert_refused(setup.wear(same_place), "Un emplacement ne reçoit qu'un équipement.")
	_assert_refused(
		setup.wear([EquipmentPlacement.new(WARRIOR, FRONT, "hallebarde")] as Array[EquipmentPlacement]),
		"Cet équipement n'existe pas."
	)
	_assert_refused(
		setup.wear([EquipmentPlacement.new("inconnu", FRONT, "epee_de_fer")] as Array[EquipmentPlacement]),
		"Ce commandant ne prend pas part à ce combat."
	)
	assert_eq_deep(_placements(setup.worn_equipment()), STARTING)  # rien n'a bougé


# --- L'embuscade ----------------------------------------------------------------------------------


## Critère : en embuscade, un changement est refusé, avec sa raison, et rien ne bouge.
func test_an_ambush_refuses_any_change_of_equipment() -> void:
	var setup := _factory_setup(MatchFactory.AMBUSH_SCENARIO)
	var refusal: String = "C'est une embuscade : vous vous battez avec ce que vous portiez."
	assert_false(setup.can_change_equipment())
	assert_eq(setup.why_cannot_equip(WARRIOR, FRONT, "epee_de_fer"), refusal)
	_assert_refused(setup.equip(WARRIOR, FRONT, "epee_de_fer"), refusal)
	_assert_refused(setup.unequip(WARRIOR, FRONT), refusal)
	_assert_refused(setup.swap_equipment(WARRIOR, FRONT, SCHOLAR, BACK), refusal)
	assert_eq_deep(_placements(setup.worn_equipment()), STARTING)  # rien n'a bougé
	var player: PlayerState = Match.new(setup).state.players[HERO]
	assert_eq(player.front_commander.data.equipment_on(FRONT).id, "epee_de_bois")
	assert_eq(player.back_commander.data.equipment_on(BACK).id, "trousse_de_simples")


func test_the_attack_of_the_player_allows_changing_equipment() -> void:
	var setup := _factory_setup(MatchFactory.ATTACK_SCENARIO)
	assert_true(setup.can_change_equipment())
	assert_true(setup.equip(WARRIOR, FRONT, "epee_de_fer").ok)
	var player: PlayerState = Match.new(setup).state.players[HERO]
	assert_eq(player.front_commander.data.equipment_on(FRONT).id, "epee_de_fer")
	assert_eq(player.front_commander.data.effect_cost_on(FRONT), 1)


## Hors combat, on change librement : on arrive à l'embuscade avec ce qu'on portait (GDD, Quand
## changer). La tenue portée avant le combat se remet donc même là.
func test_the_outfit_worn_before_an_ambush_is_kept() -> void:
	var setup := _factory_setup(MatchFactory.AMBUSH_SCENARIO)
	assert_true(setup.wear([EquipmentPlacement.new(WARRIOR, FRONT, "epee_de_fer")] as Array[EquipmentPlacement]).ok)
	assert_eq_deep(_placements(setup.worn_equipment()), [["epee_de_fer", WARRIOR, FRONT]])
	assert_false(setup.can_change_equipment(), "l'avant-combat reste fermé")


## L'écran titre et la simulation préparent une embuscade objet par objet, par les mêmes fonctions.
func test_out_of_combat_the_equipment_changes_even_before_an_ambush() -> void:
	var setup := _factory_setup(MatchFactory.AMBUSH_SCENARIO)
	assert_eq(setup.why_cannot_equip(WARRIOR, FRONT, "epee_de_fer", true), "")
	assert_true(setup.equip(WARRIOR, FRONT, "epee_de_fer", true).ok)
	assert_true(setup.unequip(WARRIOR, BACK, true).ok)
	assert_true(setup.swap_equipment(SCHOLAR, FRONT, SCHOLAR, BACK, true).ok)
	assert_eq_deep(
		_placements(setup.worn_equipment()),
		[["epee_de_fer", WARRIOR, FRONT], ["trousse_de_simples", SCHOLAR, FRONT], ["longue_vue", SCHOLAR, BACK]]
	)
	_assert_refused(
		setup.equip(SCHOLAR, FRONT, "epee_de_fer", true), "Le guerrier porte déjà cet équipement (ligne de front)."
	)
	_assert_refused(setup.equip(WARRIOR, BACK, "arc_de_fer"), MatchSetup.AMBUSH_REFUSAL)


## L'équipement va avec le héros : échangés avant le combat, chacun garde ses deux emplacements, et
## c'est celui de sa nouvelle ligne qui sert.
func test_swapping_the_heroes_before_the_combat_keeps_what_each_one_wears() -> void:
	var setup := _factory_setup(MatchFactory.ATTACK_SCENARIO)
	assert_true(setup.swap_starting_commanders(HERO))
	assert_eq_deep(
		_placements(setup.worn_equipment()), [STARTING[2], STARTING[3], STARTING[0], STARTING[1]]
	)  # le lettré d'abord : il est devant
	var player: PlayerState = Match.new(setup).state.players[HERO]
	assert_eq(player.front_commander.data.id, SCHOLAR)
	assert_true(player.front_commander.data.effect_on(FRONT) is LookAtTopOfDeckEffect, "la Longue-vue")
	assert_eq(player.back_commander.data.equipment_on(BACK).id, "bouclier_de_bois")


## Le match garde la tenue de sa création : changer le MatchSetup ensuite ne le touche pas.
func test_a_match_keeps_the_equipment_it_was_created_with() -> void:
	var setup := _factory_setup(MatchFactory.ATTACK_SCENARIO)
	var player: PlayerState = Match.new(setup).state.players[HERO]
	assert_true(setup.equip(WARRIOR, FRONT, "epee_de_fer").ok)
	assert_true(setup.unequip(SCHOLAR, BACK).ok)
	assert_eq(player.front_commander.data.equipment_on(FRONT).id, "epee_de_bois")
	assert_eq(player.back_commander.data.equipment_on(BACK).id, "trousse_de_simples")
	assert_eq(Match.new(setup).state.players[HERO].front_commander.data.equipment_on(FRONT).id, "epee_de_fer")


## Un équipement de départ dont le commandant n'existe pas, ou a des effets fixes, est une erreur de
## données : le match ne se monte pas.
func test_a_starting_item_needs_a_commander_who_carries_equipment() -> void:
	var factory := MatchFactory.new()
	var commanders := CommanderLoader.new().load_file(MatchFixture.COMMANDERS_PATH)
	var lost := EquipmentData.new()
	lost.id = "epee_perdue"
	lost.starting_commander_id = "heros_inconnu"
	var fixed := EquipmentData.new()
	fixed.id = "epee_de_torita"
	fixed.starting_commander_id = TORITA
	factory._check_starting_equipment([lost, fixed] as Array[EquipmentData], commanders)
	assert_eq_deep(factory.errors, [
		"res://data/equipment.csv (epee_perdue) : pas de commandant « heros_inconnu » dans res://data/commanders.csv.",
		"res://data/equipment.csv (epee_de_torita) : Torita, Shogun Kaeru a des effets fixes, il ne porte pas d'équipement.",
	])
	factory.errors.clear()
	factory._check_starting_equipment(_all_equipment(), commanders)
	assert_eq_deep(factory.errors, [] as Array[String])


# --- Outils ---------------------------------------------------------------------------------------


## Chaque héros sur chaque ligne : [id du héros, ligne].
static func _every_place() -> Array[Array]:
	var places: Array[Array] = []
	for hero_id: String in HEROES:
		for line: Board.Line in LINES:
			places.append([hero_id, line])
	return places


## Un match où ce héros se tient sur cette ligne et n'y porte que cet équipement (rien si l'id est
## vide), l'autre héros sur l'autre ligne sans rien ; à la phase principale du premier tour du joueur.
## Renvoie de quoi nommer le cas dans un message.
func _wearing(hero_id: String, line: Board.Line, equipment_id: String) -> String:
	var other_id: String = SCHOLAR if hero_id == WARRIOR else WARRIOR
	fixture = MatchFixture.new("", [], false, null, func(setup: MatchSetup) -> void:
		if line == FRONT:
			_add_heroes(setup, hero_id, other_id)
		else:
			_add_heroes(setup, other_id, hero_id)
		if equipment_id != "":
			var result: ActionResult = setup.equip(hero_id, line, equipment_id)
			assert(result.ok, result.reason)
	)
	_start(fixture)
	assert_eq(hero.commander_on(line).data.id, hero_id)
	return "%s, %s, %s" % [equipment_id, hero_id, MatchSetup.EQUIPMENT_LINE_NAMES[line]]


## Lance le match et passe le premier tour des bandits.
func _start(started: MatchFixture) -> void:
	game = started.game
	hero = started.second
	game.start()
	started.end_turn()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


## Les deux héros pour le joueur, sans rien porter, et tous les équipements à disposition ; aucun
## commandant pour les bandits.
static func _add_heroes(setup: MatchSetup, front_id: String, back_id: String) -> void:
	var commanders := CommanderLoader.new().load_file(MatchFixture.COMMANDERS_PATH)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var has_heroes: bool = player_index == HERO
		setup.front_commanders.append(CommanderLoader.find(commanders, front_id) if has_heroes else null)
		setup.back_commanders.append(CommanderLoader.find(commanders, back_id) if has_heroes else null)
	setup.equipment = _all_equipment()


static func _setup_with_heroes() -> MatchSetup:
	var setup := MatchSetup.new()
	_add_heroes(setup, WARRIOR, SCHOLAR)
	return setup


func _factory_setup(scenario_id: String) -> MatchSetup:
	var factory := MatchFactory.new()
	var setup: MatchSetup = factory.create_setup(scenario_id, 1)
	assert_eq_deep(factory.errors, [] as Array[String])
	return setup


static func _all_equipment() -> Array[EquipmentData]:
	return EquipmentLoader.new().load_file(MatchFixture.EQUIPMENT_PATH)


func _check_sword(hero_id: String, line: Board.Line, equipment_id: String, bonus: int) -> void:
	var label: String = _wearing(hero_id, line, equipment_id)
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var attack: int = game.attack_of(frog)
	var defense: int = game.defense_of(frog)
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, line, EffectTargets.on(frog)), NOT_ENOUGH_RESOURCES)
	hero.resources = 2
	assert_true(game.activate_commander(HERO, line, EffectTargets.on(frog)).ok, label)
	assert_eq(hero.resources, 1, label + " : 1 ressource, en plus de l'engagement")
	assert_true(hero.commander_on(line).tapped, label)
	assert_eq(game.attack_of(frog), attack + bonus, label)
	assert_eq(game.defense_of(frog), defense, label + " : la Défense ne change pas")
	fixture.end_turn()
	assert_eq(game.attack_of(frog), attack, label + " : jusqu'à la fin du tour")


func _check_shield(hero_id: String, line: Board.Line, equipment_id: String, bonus: int) -> void:
	var label: String = _wearing(hero_id, line, equipment_id)
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var attack: int = game.attack_of(frog)
	var defense: int = game.defense_of(frog)
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, line, EffectTargets.on(frog)), NOT_ENOUGH_RESOURCES)
	hero.resources = 1
	assert_true(game.activate_commander(HERO, line, EffectTargets.on(frog)).ok, label)
	assert_eq(hero.resources, 0, label)
	assert_eq(game.defense_of(frog), defense + bonus, label)
	assert_eq(game.attack_of(frog), attack, label + " : l'Attaque ne change pas")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_eq(game.defense_of(frog), defense + bonus, label + " : il protège pendant le tour adverse")
	fixture.end_turn()
	assert_eq(game.defense_of(frog), defense, label + " : jusqu'à votre prochain tour")


func _check_bow(hero_id: String, line: Board.Line, equipment_id: String, attack_bonus: int) -> void:
	var label: String = _wearing(hero_id, line, equipment_id)
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var rat := fixture.put_card(fixture.first, "rat_chapardeur", FRONT, 0)
	var attack: int = game.attack_of(frog)
	var defense: int = game.defense_of(frog)
	var attack_range: int = game.range_of(frog)
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, line, EffectTargets.on(rat)), "Ciblez l'une de vos créatures.")
	assert_true(game.activate_commander(HERO, line, EffectTargets.on(frog)).ok, label + " : gratuit")
	assert_true(hero.commander_on(line).tapped, label)
	assert_eq(game.range_of(frog), attack_range + 1, label)
	assert_eq(game.attack_of(frog), attack + attack_bonus, label)
	assert_eq(game.defense_of(frog), defense, label)
	fixture.end_turn()
	assert_eq(game.range_of(frog), attack_range, label + " : jusqu'à la fin du tour")
	assert_eq(game.attack_of(frog), attack, label + " : jusqu'à la fin du tour")


static func _ids(commanders: Array[CommanderData]) -> Array[String]:
	var ids: Array[String] = []
	for commander: CommanderData in commanders:
		ids.append(commander.id)
	return ids


static func _item_ids(equipment: Array[EquipmentData]) -> Array[String]:
	var ids: Array[String] = []
	for item: EquipmentData in equipment:
		ids.append(item.id)
	return ids


## Chaque placement en [id de l'équipement, id du commandant, ligne], comme STARTING.
static func _placements(placements: Array[EquipmentPlacement]) -> Array[Array]:
	var result: Array[Array] = []
	for placement: EquipmentPlacement in placements:
		result.append([placement.equipment_id, placement.commander_id, placement.line])
	return result


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
