extends GutTest
## Match : les commandants, l'effet de leur ligne et leur échange (T07).
##
## Le premier joueur a les commandants des Prédateurs Aériens (Eprex, Seigneur des Serres devant, Grand-Duc
## stratège derrière), le second ceux du Grand-Étang (Torita, Shogun Kaeru devant, Prêtresse du
## Grand-Étang derrière), comme dans le scénario du POC. Pour essayer l'effet de l'autre ligne, un
## test échange les commandants avant le premier tour, comme sur l'écran d'avant-combat.

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState


func before_each() -> void:
	fixture = MatchFixture.new("", [], true)
	game = fixture.game
	first = fixture.first
	second = fixture.second


func test_each_player_starts_with_the_commanders_of_the_scenario() -> void:
	game.start()
	assert_eq(first.front_commander.data.id, "seigneur_des_serres")
	assert_eq(first.back_commander.data.id, "grand_duc_stratege")
	assert_eq(second.front_commander.data.id, "general_batracien")
	assert_eq(second.back_commander.data.id, "pretresse_du_grand_etang")
	assert_false(first.front_commander.tapped)
	assert_false(first.back_commander.tapped)


# --- Activation -----------------------------------------------------------------------------------


func test_a_commander_taps_to_produce_its_effect_without_spending_resources() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var resources: int = first.resources
	var activated: Array[String] = []
	game.events.commander_activated.connect(
		func(player_index: int, commander: Commander, line: Board.Line, _targets: EffectTargets) -> void:
			activated.append("%d %s %d" % [player_index, commander.data.id, line])
	)
	assert_true(game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird)).ok)
	assert_eq_deep(activated, ["%d seigneur_des_serres %d" % [FIRST_PLAYER, FRONT]])
	assert_true(first.front_commander.tapped)
	assert_eq(first.resources, resources)
	assert_eq(game.attack_of(bird), 4)


func test_a_commander_produces_only_one_effect_per_turn() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird))
	_assert_refused(
		game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird)),
		"Ce commandant est engagé : il a déjà produit son effet ce tour."
	)
	assert_eq(game.attack_of(bird), 4)
	assert_true(game.valid_commander_targets(FIRST_PLAYER, FRONT).is_empty())


func test_each_commander_produces_its_own_effect_in_the_same_turn() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	assert_true(game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird)).ok)
	assert_true(game.activate_commander(FIRST_PLAYER, BACK, EffectTargets.on(frog)).ok)
	assert_eq(game.attack_of(bird), 4)
	assert_eq(game.defense_of(frog), 1)


func test_commanders_act_only_in_the_main_phase() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird)),
		"Les commandants n'agissent que pendant votre phase principale."
	)
	assert_true(game.valid_commander_targets(FIRST_PLAYER, FRONT).is_empty())


func test_a_commander_does_not_act_during_the_opponent_turn() -> void:
	game.start()
	_assert_refused(game.activate_commander(SECOND_PLAYER, BACK), "Ce n'est pas votre tour.")
	assert_false(second.back_commander.tapped)


func test_commanders_untap_at_the_start_of_their_owner_turn() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird))
	var untapped: Array[String] = []
	game.events.commander_untapped.connect(
		func(player_index: int, commander: Commander) -> void:
			untapped.append("%d %s" % [player_index, commander.data.id])
	)
	fixture.end_turn()
	assert_true(first.front_commander.tapped, "toujours engagé pendant le tour adverse")
	fixture.end_turn()
	assert_false(first.front_commander.tapped)
	assert_eq_deep(untapped, ["%d seigneur_des_serres" % FIRST_PLAYER])


func test_the_opponent_may_cast_a_fast_spell_once_the_effect_is_produced() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 10
	game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird))
	assert_eq(game.attack_of(bird), 4, "l'effet se produit sans réponse possible")
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), SECOND_PLAYER)


func test_the_valid_targets_of_a_commander_are_listed() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var hawk := fixture.put_card(first, "faucon_pelerin", FRONT, 1)
	fixture.put(first, MatchFixture.creature(1, 1, 3), FRONT, 2)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var creatures: Array[CardInstance] = []
	for targets: EffectTargets in game.valid_commander_targets(FIRST_PLAYER, FRONT):
		creatures.append(targets.creature)
	assert_eq(creatures.size(), 2, "le Eprex, Seigneur des Serres ne vise que vos Oiseaux")
	assert_has(creatures, bird)
	assert_has(creatures, hawk)


func test_a_match_without_commanders_refuses_their_actions() -> void:
	var other := MatchFixture.new()
	other.game.start()
	_assert_refused(other.game.activate_commander(FIRST_PLAYER, FRONT), "Vous n'avez pas de commandants.")
	assert_true(other.game.valid_commander_targets(FIRST_PLAYER, FRONT).is_empty())
	other.game.end_phase(FIRST_PLAYER)
	_assert_refused(other.game.swap_commanders(FIRST_PLAYER), "Vous n'avez pas de commandants.")


# --- Échange --------------------------------------------------------------------------------------


func test_commanders_swap_in_the_combat_phase_without_tapping() -> void:
	game.start()
	var lord: Commander = first.front_commander
	var duke: Commander = first.back_commander
	var swaps: Array[String] = []
	game.events.commanders_swapped.connect(
		func(player_index: int, front: Commander, back: Commander) -> void:
			swaps.append("%d %s %s" % [player_index, front.data.id, back.data.id])
	)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.swap_commanders(FIRST_PLAYER).ok)
	assert_same(first.front_commander, duke)
	assert_same(first.back_commander, lord)
	assert_false(duke.tapped)
	assert_false(lord.tapped)
	assert_eq_deep(swaps, ["%d grand_duc_stratege seigneur_des_serres" % FIRST_PLAYER])


func test_commanders_swap_once_per_turn() -> void:
	game.start()
	game.end_phase(FIRST_PLAYER)
	game.swap_commanders(FIRST_PLAYER)
	_assert_refused(game.swap_commanders(FIRST_PLAYER), "Vos commandants ont déjà échangé leur position ce tour.")
	assert_eq(first.front_commander.data.id, "grand_duc_stratege")


func test_commanders_can_swap_again_on_a_later_turn() -> void:
	game.start()
	game.end_phase(FIRST_PLAYER)
	game.swap_commanders(FIRST_PLAYER)
	fixture.end_turn()
	fixture.end_turn()
	game.end_phase(FIRST_PLAYER)
	assert_true(game.swap_commanders(FIRST_PLAYER).ok)
	assert_eq(first.front_commander.data.id, "seigneur_des_serres")


func test_commanders_swap_only_in_the_combat_phase() -> void:
	game.start()
	_assert_refused(
		game.swap_commanders(FIRST_PLAYER),
		"Les commandants n'échangent leur position que pendant votre phase de combat."
	)
	assert_eq(first.front_commander.data.id, "seigneur_des_serres")


func test_commanders_do_not_swap_during_the_opponent_turn() -> void:
	game.start()
	game.end_phase(FIRST_PLAYER)
	_assert_refused(game.swap_commanders(SECOND_PLAYER), "Ce n'est pas votre tour.")


func test_commanders_need_one_of_them_untapped_to_swap() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird))
	game.activate_commander(FIRST_PLAYER, BACK, EffectTargets.on(frog))
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.swap_commanders(FIRST_PLAYER),
		"Vos deux commandants sont engagés : il en faut au moins un dégagé pour les échanger."
	)


func test_a_tapped_commander_can_swap_and_stays_tapped() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var lord: Commander = first.front_commander
	game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird))
	game.end_phase(FIRST_PLAYER)
	assert_true(game.swap_commanders(FIRST_PLAYER).ok, "le Grand-Duc est dégagé")
	assert_same(first.back_commander, lord)
	assert_true(lord.tapped)


func test_the_opponent_cannot_respond_to_a_swap() -> void:
	game.start()
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 10
	game.end_phase(FIRST_PLAYER)
	assert_true(game.swap_commanders(FIRST_PLAYER).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)
	assert_eq(game.awaited_player(), FIRST_PLAYER)


func test_after_a_swap_each_commander_produces_the_effect_of_its_new_line() -> void:
	game.start()
	_to_second_player_main()
	game.end_phase(SECOND_PLAYER)
	game.swap_commanders(SECOND_PLAYER)
	fixture.end_turn()
	fixture.end_turn()
	var salamander := fixture.put_card(second, "salamandre_gardienne", FRONT, 0)
	var hand_size: int = second.hand.size()
	assert_true(game.activate_commander(SECOND_PLAYER, FRONT).ok, "la Prêtresse, devant, fait piocher")
	assert_eq(second.hand.size(), hand_size + 1)
	assert_true(game.discard_for_effect(SECOND_PLAYER, second.hand.back()).ok, "puis défausser")
	fixture.pass_all()
	assert_true(game.activate_commander(SECOND_PLAYER, BACK).ok, "le Shogun, derrière, renforce les Batraciens")
	assert_eq(game.attack_of(salamander), 3)
	assert_eq(game.defense_of(salamander), 4)


# --- Torita, Shogun Kaeru ---------------------------------------------------------------------------------


func test_the_general_at_the_front_summons_a_tadpole() -> void:
	game.start()
	_to_second_player_main()
	var place := BoardPlace.new(FRONT, 1)
	assert_true(game.activate_commander(SECOND_PLAYER, FRONT, EffectTargets.at([place]).in_mode(0)).ok)
	var tadpole: CardInstance = second.board.entity_at(FRONT, 1)
	assert_not_null(tadpole)
	assert_eq(tadpole.data.id, CardIds.TADPOLE_TOKEN)
	assert_true(tadpole.is_token)


func test_the_general_at_the_front_destroys_a_tadpole_to_draw_a_card() -> void:
	game.start()
	_to_second_player_main()
	var tadpole := fixture.tadpole(second, FRONT, 0)
	var hand_size: int = second.hand.size()
	var causes: Array[MatchEvents.DestructionCause] = []
	game.events.entity_destroyed.connect(
		func(_player_index: int, _entity: CardInstance, cause: MatchEvents.DestructionCause) -> void:
			causes.append(cause)
	)
	assert_true(game.activate_commander(SECOND_PLAYER, FRONT, EffectTargets.on(tadpole).in_mode(1)).ok)
	assert_false(second.board.contains(tadpole))
	assert_eq_deep(causes, [MatchEvents.DestructionCause.COST])
	assert_eq(second.hand.size(), hand_size + 1)


func test_the_general_destroys_only_one_of_your_tadpoles() -> void:
	game.start()
	_to_second_player_main()
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	_assert_refused(
		game.activate_commander(SECOND_PLAYER, FRONT, EffectTargets.on(frog).in_mode(1)),
		"Ciblez l'un de vos jetons Têtard."
	)
	var enemy_tadpole := fixture.tadpole(first, FRONT, 0)
	_assert_refused(
		game.activate_commander(SECOND_PLAYER, FRONT, EffectTargets.on(enemy_tadpole).in_mode(1)),
		"Ciblez l'une de vos créatures."
	)
	assert_false(second.front_commander.tapped)


func test_the_general_offers_each_choice_with_its_targets() -> void:
	game.start()
	_to_second_player_main()
	var tadpole := fixture.tadpole(second, FRONT, 0)
	var summons: int = 0
	var destroyed: Array[CardInstance] = []
	for targets: EffectTargets in game.valid_commander_targets(SECOND_PLAYER, FRONT):
		if targets.mode == 0:
			summons += 1
		else:
			destroyed.append(targets.creature)
	assert_eq(summons, 5, "un Têtard sur l'un des 5 emplacements libres")
	assert_eq(destroyed.size(), 1)
	assert_has(destroyed, tadpole)


func test_a_choice_that_does_not_exist_is_refused() -> void:
	game.start()
	_to_second_player_main()
	_assert_refused(
		game.activate_commander(SECOND_PLAYER, FRONT, EffectTargets.at([BoardPlace.new(FRONT, 0)]).in_mode(2)),
		"Choisissez l'un des effets proposés."
	)


func test_the_general_at_the_back_strengthens_your_batrachians_until_your_next_turn() -> void:
	second.swap_commanders()
	game.start()
	_to_second_player_main()
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var tadpole := fixture.tadpole(second, FRONT, 1)
	var stranger := fixture.put(second, MatchFixture.creature(1, 1, 3), FRONT, 2)
	assert_true(game.activate_commander(SECOND_PLAYER, BACK).ok)
	assert_eq(game.attack_of(frog), 2)
	assert_eq(game.defense_of(frog), 3)
	assert_eq(game.defense_of(tadpole), 0, "un Têtard est un Bébé Batracien")
	assert_eq(game.defense_of(stranger), 1)
	var latecomer := fixture.put_card(second, "salamandre_gardienne", BACK, 0)
	assert_eq(game.defense_of(latecomer), 3, "seuls les Batraciens déjà en jeu en profitent")
	fixture.end_turn()
	assert_eq(game.defense_of(frog), 3, "le bonus dure pendant le tour adverse")
	fixture.end_turn()
	assert_eq(game.attack_of(frog), 1)
	assert_eq(game.defense_of(frog), 2)


# --- Litoria, Prêtresse du Grand-Étang ---------------------------------------------------------------------


func test_the_priestess_at_the_back_heals_2_hp_to_one_of_your_creatures() -> void:
	game.start()
	_to_second_player_main()
	var buffalo := fixture.put_card(second, "crapaud_buffle", FRONT, 0)
	buffalo.damage = 3
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	bird.damage = 1
	_assert_refused(
		game.activate_commander(SECOND_PLAYER, BACK, EffectTargets.on(bird)), "Ciblez l'une de vos créatures."
	)
	assert_true(game.activate_commander(SECOND_PLAYER, BACK, EffectTargets.on(buffalo)).ok)
	assert_eq(buffalo.damage, 1)


## T38, GDD, Combat : un soin ne cible qu'une créature blessée. Sans créature blessée, Litoria en ligne
## arrière n'est pas proposée, ni au joueur ni à l'IA (ActionCatalog), et ne s'engage pas pour rien.
func test_the_priestess_at_the_back_is_offered_only_when_one_of_your_creatures_is_wounded() -> void:
	game.start()
	_to_second_player_main()
	var buffalo := fixture.put_card(second, "crapaud_buffle", FRONT, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	bird.damage = 1
	assert_true(game.valid_commander_targets(SECOND_PLAYER, BACK).is_empty())
	assert_false(_offers_back_commander(SECOND_PLAYER))
	_assert_refused(
		game.activate_commander(SECOND_PLAYER, BACK, EffectTargets.on(buffalo)), "Cette créature n'a perdu aucun PV."
	)
	assert_false(second.commander_on(BACK).tapped)
	buffalo.damage = 1
	assert_eq(game.valid_commander_targets(SECOND_PLAYER, BACK).size(), 1)
	assert_true(_offers_back_commander(SECOND_PLAYER))


func test_the_priestess_at_the_front_draws_then_waits_for_the_discard_of_your_choice() -> void:
	second.swap_commanders()
	game.start()
	_to_second_player_main()
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.fast_spell_to_hand(first, "cri_de_chasse")
	first.resources = 10
	var hand_size: int = second.hand.size()
	var decisions: Array[MatchState.Decision] = []
	game.events.decision_required.connect(
		func(_player_index: int, decision: MatchState.Decision) -> void: decisions.append(decision)
	)
	assert_true(game.activate_commander(SECOND_PLAYER, FRONT).ok)
	assert_eq(second.hand.size(), hand_size + 1)
	assert_eq(game.awaited_decision(), MatchState.Decision.EFFECT_DISCARD)
	assert_eq(game.awaited_player(), SECOND_PLAYER)
	var drawn: CardInstance = second.hand.back()
	assert_true(game.discard_for_effect(SECOND_PLAYER, drawn).ok, "la carte piochée peut être défaussée")
	assert_eq(second.hand.size(), hand_size)
	assert_has(second.discard, drawn)
	# L'adversaire n'a la main qu'une fois l'effet terminé.
	assert_eq_deep(decisions, [MatchState.Decision.EFFECT_DISCARD, MatchState.Decision.RESPOND])
	assert_eq(game.awaited_player(), FIRST_PLAYER)


func test_while_the_priestess_waits_for_a_discard_nothing_else_can_be_done() -> void:
	second.swap_commanders()
	game.start()
	_to_second_player_main()
	game.activate_commander(SECOND_PLAYER, FRONT)
	_assert_refused(game.end_phase(SECOND_PLAYER), "Choisissez d'abord la carte à défausser.")
	_assert_refused(game.discard_for_effect(FIRST_PLAYER, first.hand[0]), "Ce n'est pas à vous de défausser.")
	_assert_refused(game.discard_for_effect(SECOND_PLAYER, first.hand[0]), "Cette carte n'est pas dans votre main.")
	assert_eq(game.awaited_decision(), MatchState.Decision.EFFECT_DISCARD)


func test_no_discard_is_awaited_without_an_effect_asking_for_it() -> void:
	game.start()
	_assert_refused(game.discard_for_effect(FIRST_PLAYER, first.hand[0]), "Aucun effet ne vous demande de défausser.")


# --- Eprex, Seigneur des Serres --------------------------------------------------------------------------


func test_the_lord_at_the_front_gives_1_attack_until_the_end_of_the_turn() -> void:
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(bird))
	assert_eq(game.attack_of(bird), 4)
	assert_eq(game.defense_of(bird), 1)
	fixture.end_turn()
	assert_eq(game.attack_of(bird), 3)


func test_the_lord_at_the_front_targets_only_one_of_your_birds() -> void:
	game.start()
	var stranger := fixture.put(first, MatchFixture.creature(1, 1, 3), FRONT, 0)
	_assert_refused(
		game.activate_commander(FIRST_PLAYER, FRONT, EffectTargets.on(stranger)),
		"Cet effet ne cible qu'une créature de race Oiseau."
	)
	assert_false(first.front_commander.tapped)


func test_the_lord_at_the_back_untaps_the_first_bird_that_kills_this_turn() -> void:
	first.swap_commanders()
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var other_bird := fixture.put_card(first, "buse_chasseresse", FRONT, 1)
	var tadpoles: Array[CardInstance] = [
		fixture.tadpole(second, FRONT, 0), fixture.tadpole(second, FRONT, 1), fixture.tadpole(second, FRONT, 2),
	]
	assert_true(game.activate_commander(FIRST_PLAYER, BACK).ok, "en phase principale")
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, bird, tadpoles[0]).ok)
	assert_false(bird.tapped, "tuer un jeton compte")
	assert_true(game.attack(FIRST_PLAYER, other_bird, tadpoles[1]).ok)
	assert_true(other_bird.tapped, "seule la première créature qui tue se dégage")
	assert_true(game.attack(FIRST_PLAYER, bird, tadpoles[2]).ok, "dégagée, elle attaque de nouveau")


func test_the_lord_at_the_back_waits_for_a_bird() -> void:
	first.swap_commanders()
	game.start()
	var stranger := fixture.put(first, MatchFixture.creature(3, 0, 3), FRONT, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 1)
	var tadpole := fixture.tadpole(second, FRONT, 0)
	var other_tadpole := fixture.tadpole(second, FRONT, 1)
	game.activate_commander(FIRST_PLAYER, BACK)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, stranger, tadpole)
	assert_true(stranger.tapped, "ce n'est pas un Oiseau")
	game.attack(FIRST_PLAYER, bird, other_tadpole)
	assert_false(bird.tapped)


func test_the_lord_at_the_back_waits_when_the_royal_eagle_untaps_itself() -> void:
	first.swap_commanders()
	game.start()
	var eagle := fixture.put_card(first, "aigle_royal", FRONT, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 1)
	var tadpole := fixture.tadpole(second, FRONT, 0)
	var other_tadpole := fixture.tadpole(second, FRONT, 1)
	game.activate_commander(FIRST_PLAYER, BACK)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, eagle, tadpole)
	assert_false(eagle.tapped, "l'Aigle Royal s'est dégagé de lui-même")
	game.attack(FIRST_PLAYER, bird, other_tadpole)
	assert_false(bird.tapped, "l'effet du Seigneur a attendu la mort suivante")


func test_the_lord_at_the_back_lasts_only_this_turn() -> void:
	first.swap_commanders()
	game.start()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var tadpole := fixture.tadpole(second, FRONT, 0)
	game.activate_commander(FIRST_PLAYER, BACK)
	fixture.end_turn()
	fixture.end_turn()
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, bird, tadpole)
	assert_true(bird.tapped)


# --- Bubos, Grand-Duc Stratège ---------------------------------------------------------------------------


func test_the_grand_duke_at_the_front_looks_at_3_cards_then_puts_them_back_in_your_order() -> void:
	first.swap_commanders()
	game.start()
	var deck_size: int = first.deck.size()
	var top: Array[CardInstance] = [first.deck[-1], first.deck[-2], first.deck[-3]]
	var looked: Array[int] = []
	game.events.deck_top_looked.connect(
		func(player_index: int, cards: Array[CardInstance]) -> void: looked.append(player_index + 10 * cards.size())
	)
	assert_true(game.activate_commander(FIRST_PLAYER, FRONT).ok)
	assert_eq_deep(looked, [FIRST_PLAYER + 30])
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	assert_eq(game.awaited_player(), FIRST_PLAYER)
	_assert_same_cards(game.cards_to_put_back(), top)
	assert_true(game.put_back_on_deck(FIRST_PLAYER, [top[2], top[0], top[1]]).ok)
	assert_eq(first.deck.size(), deck_size)
	_assert_same_cards([first.deck[-1], first.deck[-2], first.deck[-3]], [top[2], top[0], top[1]])
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func test_the_grand_duke_looks_at_fewer_cards_when_fewer_remain() -> void:
	first.swap_commanders()
	game.start()
	var others: Array[CardInstance] = first.deck.slice(0, first.deck.size() - 2)
	first.deck.assign(first.deck.slice(first.deck.size() - 2))
	first.discard.append_array(others)
	game.activate_commander(FIRST_PLAYER, FRONT)
	assert_eq(game.cards_to_put_back().size(), 2)
	assert_eq(first.discard.size(), others.size(), "la défausse n'est pas remélangée")


func test_the_grand_duke_never_finds_an_empty_deck() -> void:
	first.swap_commanders()
	game.start()
	first.discard.append_array(first.deck)
	first.deck.clear()
	game.activate_commander(FIRST_PLAYER, FRONT)
	assert_eq(game.cards_to_put_back().size(), 3, "la défausse a formé un nouveau deck")
	assert_true(first.discard.is_empty())


func test_the_cards_are_put_back_each_once() -> void:
	first.swap_commanders()
	game.start()
	game.activate_commander(FIRST_PLAYER, FRONT)
	var looked: Array[CardInstance] = game.cards_to_put_back()
	_assert_refused(
		game.put_back_on_deck(FIRST_PLAYER, [looked[0], looked[1]]), "Remettez les 3 cartes regardées, ni plus ni moins."
	)
	_assert_refused(
		game.put_back_on_deck(FIRST_PLAYER, [looked[0], looked[0], looked[1]]),
		"Remettez chacune des cartes regardées, une seule fois."
	)
	_assert_refused(
		game.put_back_on_deck(FIRST_PLAYER, [looked[0], looked[1], first.hand[0]]),
		"Remettez chacune des cartes regardées, une seule fois."
	)
	_assert_refused(game.put_back_on_deck(SECOND_PLAYER, looked), "Ce n'est pas à vous de remettre ces cartes.")
	_assert_refused(
		game.end_phase(FIRST_PLAYER), "Remettez d'abord les cartes regardées sur votre deck, dans l'ordre de votre choix."
	)
	assert_true(game.put_back_on_deck(FIRST_PLAYER, looked).ok)


func test_no_card_is_put_back_without_looking_at_the_deck() -> void:
	game.start()
	_assert_refused(game.put_back_on_deck(FIRST_PLAYER, []), "Vous ne regardez aucune carte de votre deck.")
	assert_true(game.cards_to_put_back().is_empty())


func test_the_grand_duke_at_the_back_gives_an_enemy_creature_minus_1_defense_this_turn() -> void:
	game.start()
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	_assert_refused(game.activate_commander(FIRST_PLAYER, BACK, EffectTargets.on(bird)), "Ciblez une créature adverse.")
	assert_true(game.activate_commander(FIRST_PLAYER, BACK, EffectTargets.on(frog)).ok)
	assert_eq(game.defense_of(frog), 1)
	fixture.end_turn()
	assert_eq(game.defense_of(frog), 2)


func test_the_grand_duke_does_not_lower_a_defense_below_0() -> void:
	game.start()
	var tadpole := fixture.tadpole(second, FRONT, 0)
	assert_true(game.activate_commander(FIRST_PLAYER, BACK, EffectTargets.on(tadpole)).ok)
	assert_eq(game.defense_of(tadpole), 0)


func _to_second_player_main() -> void:
	fixture.end_turn()
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


func _assert_same_cards(actual: Array[CardInstance], expected: Array[CardInstance]) -> void:
	assert_eq(actual.size(), expected.size())
	for index: int in mini(actual.size(), expected.size()):
		assert_same(actual[index], expected[index])


## L'IA et l'écran ne voient que les actions de ActionCatalog : le commandant de ligne arrière y est-il ?
func _offers_back_commander(player_index: int) -> bool:
	for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == BACK:
			return true
	return false


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
