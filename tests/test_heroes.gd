extends GutTest
## Les deux héros provisoires du joueur d'une escarmouche (T42 ; GDD, Escarmouche : les bandits) : le
## guerrier et le lettré, des commandants dont trois effets sur quatre coûtent 1 ressource en plus de
## l'engagement.
##
## Comme dans les scénarios, le guerrier commande la ligne de front et le lettré la ligne arrière ;
## pour essayer l'effet de l'autre ligne, un test les échange avant le premier tour, comme sur l'écran
## d'avant-combat. Les bandits, le premier joueur, n'ont pas de commandants.

const BANDITS: int = MatchFixture.FIRST_PLAYER
const HERO: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
const NOT_ENOUGH_RESOURCES: String = "Pas assez de ressources : cet effet coûte 1, vous en avez 0."

var fixture: MatchFixture
var game: Match
var bandits: PlayerState
var hero: PlayerState


func before_each() -> void:
	fixture = MatchFixture.new("", [], false, null, _with_heroes)
	game = fixture.game
	bandits = fixture.first
	hero = fixture.second


# --- Les données ----------------------------------------------------------------------------------


## Avec leur équipement de départ (T47), les deux héros ont exactement leurs effets de T42.
func test_the_heroes_with_their_starting_equipment_have_their_first_effects() -> void:
	var commanders := MatchFixture.commanders()
	var warrior: CommanderData = CommanderLoader.find(commanders, WARRIOR)
	var scholar: CommanderData = CommanderLoader.find(commanders, SCHOLAR)
	assert_eq(warrior.display_name, "Le guerrier", "les héros n'ont pas encore de nom")
	assert_eq(scholar.display_name, "Le lettré")
	assert_eq(
		warrior.effect_text_on(FRONT), "Engager, 1 ressource : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour."
	)
	assert_eq(
		warrior.effect_text_on(BACK),
		"Engager, 1 ressource : l'une de vos créatures gagne +0/+1 jusqu'à votre prochain tour."
	)
	assert_eq(
		scholar.effect_text_on(FRONT),
		"Engager : regardez la carte du dessus de votre deck ; vous pouvez la mettre en dessous."
	)
	assert_eq(scholar.effect_text_on(BACK), "Engager, 1 ressource : soignez 1 PV à l'une de vos créatures.")


## « Engager, 1 ressource : » coûte 1 ressource ; « Engager : », rien. Le texte et l'effet disent la
## même chose.
func test_the_cost_of_each_hero_effect_is_the_one_of_its_text() -> void:
	var commanders := MatchFixture.commanders()
	var warrior: CommanderData = CommanderLoader.find(commanders, WARRIOR)
	var scholar: CommanderData = CommanderLoader.find(commanders, SCHOLAR)
	assert_eq(warrior.effect_cost_on(FRONT), 1)
	assert_eq(warrior.effect_cost_on(BACK), 1)
	assert_eq(scholar.effect_cost_on(FRONT), 0)
	assert_eq(scholar.effect_cost_on(BACK), 1)


func test_the_hero_side_has_the_two_heroes_and_the_bandits_none() -> void:
	_go_to_hero_turn()
	assert_eq(hero.front_commander.data.id, WARRIOR)
	assert_eq(hero.back_commander.data.id, SCHOLAR)
	assert_false(bandits.has_commanders())


# --- Le guerrier, ligne de front ------------------------------------------------------------------


func test_the_warrior_at_the_front_gives_plus_1_attack_until_the_end_of_the_turn_for_1_resource() -> void:
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 2
	assert_true(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)).ok)
	assert_eq(hero.resources, 1, "1 ressource, en plus de l'engagement")
	assert_true(hero.front_commander.tapped)
	assert_eq(game.attack_of(frog), 2)
	assert_eq(game.defense_of(frog), 2, "+1/0 : la Défense ne change pas")
	fixture.end_turn()
	assert_eq(game.attack_of(frog), 1, "jusqu'à la fin du tour")


func test_the_warrior_at_the_front_is_refused_without_resources() -> void:
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)), NOT_ENOUGH_RESOURCES)
	assert_false(hero.front_commander.tapped)
	assert_eq(game.attack_of(frog), 1)
	assert_true(game.valid_commander_targets(HERO, FRONT).is_empty())


## « L'une de vos créatures » : de toute race et de toute allégeance, mais pas une créature adverse.
func test_the_warrior_targets_any_creature_of_yours() -> void:
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var tadpole_like := fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, 1)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 1
	_assert_refused(game.activate_commander(HERO, FRONT, EffectTargets.on(rat)), "Ciblez l'une de vos créatures.")
	assert_eq_deep(_targeted(game.valid_commander_targets(HERO, FRONT)), [frog, tadpole_like])
	assert_eq(hero.resources, 1, "un effet refusé ne coûte rien")


# --- Le guerrier, ligne arrière -------------------------------------------------------------------


func test_the_warrior_at_the_back_gives_plus_1_defense_until_your_next_turn_for_1_resource() -> void:
	hero.swap_commanders()
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	assert_eq(hero.back_commander.data.id, WARRIOR)
	hero.resources = 1
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(frog)).ok)
	assert_eq(hero.resources, 0)
	assert_eq(game.defense_of(frog), 3)
	assert_eq(game.attack_of(frog), 1, "+0/+1 : l'Attaque ne change pas")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_eq(game.defense_of(frog), 3, "il protège pendant le tour adverse")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.defense_of(frog), 2, "jusqu'à votre prochain tour")


func test_the_warrior_at_the_back_is_refused_without_resources() -> void:
	hero.swap_commanders()
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, BACK, EffectTargets.on(frog)), NOT_ENOUGH_RESOURCES)
	assert_eq(game.defense_of(frog), 2)


# --- Le lettré, ligne de front --------------------------------------------------------------------


func test_the_scholar_at_the_front_looks_at_the_top_card_of_your_deck_for_free() -> void:
	hero.swap_commanders()
	_go_to_hero_turn()
	assert_eq(hero.front_commander.data.id, SCHOLAR)
	hero.resources = 0
	var top: CardInstance = hero.deck[-1]
	var looked: Array[Array] = []
	game.events.deck_top_looked.connect(
		func(player_index: int, cards: Array[CardInstance]) -> void: looked.append([player_index, cards])
	)
	assert_true(game.activate_commander(HERO, FRONT).ok, "sans ressource : il ne coûte que l'engagement")
	assert_true(hero.front_commander.tapped)
	assert_eq(looked.size(), 1)
	assert_eq(looked[0][0], HERO)
	assert_eq_deep(looked[0][1], [top] as Array[CardInstance])
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	assert_eq(game.awaited_player(), HERO)
	assert_eq_deep(game.cards_to_put_back(), [top] as Array[CardInstance])
	assert_true(game.can_put_under_deck(), "vous pouvez la mettre en dessous")


func test_the_scholar_can_leave_the_card_on_top() -> void:
	hero.swap_commanders()
	_go_to_hero_turn()
	var deck: Array[CardInstance] = hero.deck.duplicate()
	game.activate_commander(HERO, FRONT)
	assert_true(game.put_back_on_deck(HERO, game.cards_to_put_back()).ok)
	assert_eq_deep(hero.deck, deck)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "l'effet est terminé")
	assert_false(game.can_put_under_deck())


func test_the_scholar_can_put_the_card_under_the_deck() -> void:
	hero.swap_commanders()
	_go_to_hero_turn()
	var deck_size: int = hero.deck.size()
	var top: CardInstance = hero.deck[-1]
	var next: CardInstance = hero.deck[-2]
	var announced: Array[int] = []
	game.events.deck_top_put_under.connect(func(player_index: int) -> void: announced.append(player_index))
	game.activate_commander(HERO, FRONT)
	assert_true(game.put_under_deck(HERO).ok)
	assert_eq(hero.deck.size(), deck_size, "aucune carte n'est perdue")
	assert_eq(hero.deck[0], top, "elle est sous le deck")
	assert_eq(hero.deck[-1], next, "la suivante est maintenant sur le dessus")
	assert_eq_deep(announced, [HERO])
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "l'effet est terminé")
	assert_true(game.cards_to_put_back().is_empty())
	_assert_refused(game.put_under_deck(HERO), "Vous ne regardez aucune carte de votre deck.")


## Le joueur et l'IA trouvent les deux choix dans la liste des actions.
func test_both_choices_of_the_scholar_are_legal_actions() -> void:
	hero.swap_commanders()
	_go_to_hero_turn()
	game.activate_commander(HERO, FRONT)
	var kinds: Array[MatchAction.Kind] = []
	for action: MatchAction in ActionCatalog.legal_actions(game, HERO):
		kinds.append(action.kind)
	assert_eq_deep(kinds, [MatchAction.Kind.PUT_BACK_ON_DECK, MatchAction.Kind.PUT_UNDER_DECK] as Array[MatchAction.Kind])
	assert_true(ActionCatalog.legal_actions(game, BANDITS).is_empty())
	var top: CardInstance = hero.deck[-1]
	assert_true(ActionCatalog.legal_actions(game, HERO)[1].perform(game).ok)
	assert_eq(hero.deck[0], top)


func test_only_the_player_who_looks_puts_the_card_under_the_deck() -> void:
	hero.swap_commanders()
	_go_to_hero_turn()
	_assert_refused(game.put_under_deck(HERO), "Vous ne regardez aucune carte de votre deck.")
	game.activate_commander(HERO, FRONT)
	_assert_refused(game.put_under_deck(BANDITS), "Ce n'est pas à vous de remettre ces cartes.")
	_assert_refused(
		game.end_phase(HERO), "Remettez d'abord les cartes regardées sur votre deck, dans l'ordre de votre choix."
	)
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)


func test_the_scholar_looks_at_nothing_more_with_a_single_card_left() -> void:
	hero.swap_commanders()
	_go_to_hero_turn()
	var last: CardInstance = hero.deck[-1]
	hero.discard.append_array(hero.deck.slice(0, hero.deck.size() - 1))
	hero.deck.assign([last])
	game.activate_commander(HERO, FRONT)
	assert_true(game.put_under_deck(HERO).ok)
	assert_eq_deep(hero.deck, [last] as Array[CardInstance])


## Les cartes que regarde Bubos se remettent sur le deck : seul l'effet du lettré permet le dessous.
func test_the_cards_looked_at_by_the_grand_duke_do_not_go_under_the_deck() -> void:
	var poc := MatchFixture.new("", [], true)
	poc.first.swap_commanders()
	poc.game.start()
	assert_true(poc.game.activate_commander(MatchFixture.FIRST_PLAYER, FRONT).ok)
	assert_eq(poc.game.cards_to_put_back().size(), 3)
	assert_false(poc.game.can_put_under_deck())
	_assert_refused(
		poc.game.put_under_deck(MatchFixture.FIRST_PLAYER), "Ces cartes se remettent sur le deck, pas en dessous."
	)
	for action: MatchAction in ActionCatalog.legal_actions(poc.game, MatchFixture.FIRST_PLAYER):
		assert_eq(action.kind, MatchAction.Kind.PUT_BACK_ON_DECK)


# --- Le lettré, ligne arrière ---------------------------------------------------------------------


func test_the_scholar_at_the_back_heals_1_hp_for_1_resource() -> void:
	var frog := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	_go_to_hero_turn()
	frog.damage = 2
	hero.resources = 1
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(frog)).ok)
	assert_eq(frog.damage, 1, "1 PV, pas plus")
	assert_eq(hero.resources, 0)
	assert_true(hero.back_commander.tapped)


func test_the_scholar_at_the_back_is_refused_without_resources() -> void:
	var frog := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	_go_to_hero_turn()
	frog.damage = 2
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, BACK, EffectTargets.on(frog)), NOT_ENOUGH_RESOURCES)
	assert_eq(frog.damage, 2)


## GDD, Combat : un soin ne cible qu'une créature blessée, et jamais une créature en Hémorragie.
func test_the_scholar_heals_only_a_wounded_creature_that_can_be_healed() -> void:
	var healthy := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	var bleeding := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 1)
	var wounded := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 2)
	_go_to_hero_turn()
	bleeding.damage = 1
	bleeding.hemorrhaging = true
	wounded.damage = 1
	hero.resources = 1
	_assert_refused(
		game.activate_commander(HERO, BACK, EffectTargets.on(healthy)), "Cette créature n'a perdu aucun PV."
	)
	_assert_refused(
		game.activate_commander(HERO, BACK, EffectTargets.on(bleeding)),
		"Cette créature subit Hémorragie : elle ne peut plus être soignée."
	)
	assert_eq_deep(_targeted(game.valid_commander_targets(HERO, BACK)), [wounded])
	assert_eq(hero.resources, 1)


# --- Les règles des commandants valent pour les héros ---------------------------------------------


## Un seul effet par héros et par tour, et seulement pendant sa phase principale ; l'échange se fait en
## phase de combat (GDD, Commandants).
func test_the_heroes_follow_the_rules_of_the_commanders() -> void:
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 3
	assert_true(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)).ok)
	assert_false(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)).ok, "engagé : un effet par tour")
	assert_eq(hero.resources, 2)
	game.end_phase(HERO)
	frog.damage = 1
	assert_false(game.activate_commander(HERO, BACK, EffectTargets.on(frog)).ok, "pas en phase de combat")
	assert_true(game.swap_commanders(HERO).ok)
	assert_eq(hero.front_commander.data.id, SCHOLAR)
	fixture.end_turn()
	fixture.end_turn()
	assert_false(hero.back_commander.tapped, "le guerrier se dégage au début du tour de son joueur")


# --- Outils ---------------------------------------------------------------------------------------


## Le guerrier devant et le lettré derrière pour le héros, aucun commandant pour les bandits.
static func _with_heroes(setup: MatchSetup) -> void:
	var commanders := MatchFixture.commanders()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var has_heroes: bool = player_index == HERO
		setup.front_commanders.append(CommanderLoader.find(commanders, WARRIOR) if has_heroes else null)
		setup.back_commanders.append(CommanderLoader.find(commanders, SCHOLAR) if has_heroes else null)


## Les créatures que visent ces cibles, dans l'ordre.
static func _targeted(all_targets: Array[EffectTargets]) -> Array[CardInstance]:
	var creatures: Array[CardInstance] = []
	for targets: EffectTargets in all_targets:
		creatures.append(targets.creature)
	return creatures


## Lance le match et passe le premier tour des bandits : la phase principale du premier tour du héros.
func _go_to_hero_turn() -> void:
	game.start()
	fixture.end_turn()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
