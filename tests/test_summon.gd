extends GutTest
## Match : invocation, artéfacts, engagement, jetons Têtard et Batramorphose (T03).

## Comme dans le scénario du POC, c'est le second joueur de la liste qui commence.
const FIRST_PLAYER: int = 1
const SECOND_PLAYER: int = 0
const TOKENS_PATH: String = "res://data/tokens.csv"
const RACES_PATH: String = "res://data/races.csv"
## Sa race donne Batramorphose (data/races.csv).
const BATRACHIAN_RACE: String = "Batracien"

var game: Match
var first: PlayerState


func before_each() -> void:
	var setup := MatchSetup.new()
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var filler := _card_data("pioche_%d" % player_index, CardData.CardType.CREATURE, 1)
		filler.copies = RulesConfig.DECK_SIZE
		setup.decks.append(DeckBuilder.build([filler]))
	setup.tokens = TokenLoader.new().load_file(TOKENS_PATH)
	setup.races = RaceLoader.new().load_file(RACES_PATH)
	setup.first_player_index = FIRST_PLAYER
	game = Match.new(setup)
	game.start()
	first = game.state.players[FIRST_PLAYER]
	first.resources = 5


# --- Invocation -----------------------------------------------------------------------------------


func test_summoning_a_creature_pays_its_cost_and_puts_it_on_the_board() -> void:
	var summoned: Array[Array] = []
	game.events.entity_summoned.connect(
		func(player_index: int, entity: CardInstance, line: Board.Line, slot: int) -> void:
			summoned.append([player_index, entity, line, slot])
	)
	var frog := _creature_in_hand(2)
	var result := game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 1)
	assert_true(result.ok, result.reason)
	assert_eq(first.resources, 3)
	assert_false(first.hand.has(frog))
	assert_eq(first.board.entity_at(Board.Line.FRONT, 1), frog)
	assert_false(frog.tapped, "une créature arrive en jeu dégagée")
	var expected: Array[Array] = [[FIRST_PLAYER, frog, Board.Line.FRONT, 1]]
	assert_eq_deep(summoned, expected)


func test_cannot_summon_without_enough_resources() -> void:
	first.resources = 1
	var frog := _creature_in_hand(2)
	_assert_refused(
		game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 0),
		"Pas assez de ressources : cette carte coûte 2, vous en avez 1."
	)
	assert_eq(first.resources, 1)
	assert_true(first.hand.has(frog))
	assert_true(first.board.entities().is_empty())


func test_cannot_summon_on_an_occupied_slot() -> void:
	game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0)
	var toad := _creature_in_hand(1)
	_assert_refused(game.summon(FIRST_PLAYER, toad, Board.Line.FRONT, 0), "Cet emplacement est occupé.")
	assert_true(first.hand.has(toad))
	assert_eq(first.resources, 4, "seule la première invocation a été payée")


func test_cannot_summon_in_the_back_line_without_a_creature_in_front() -> void:
	_assert_refused(
		game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.BACK, 0),
		"Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	)


func test_can_summon_in_the_back_line_with_a_creature_in_front() -> void:
	game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0)
	var frog := _creature_in_hand(1)
	assert_true(game.summon(FIRST_PLAYER, frog, Board.Line.BACK, 2).ok)
	assert_eq(first.board.entity_at(Board.Line.BACK, 2), frog)


func test_summoning_is_only_possible_in_the_main_phase() -> void:
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0),
		"On n'invoque que pendant sa phase principale."
	)


func test_cannot_summon_during_the_opponent_turn() -> void:
	var opponent: PlayerState = game.state.players[SECOND_PLAYER]
	var bird := _card_in_hand(opponent, CardData.CardType.CREATURE, 0)
	_assert_refused(game.summon(SECOND_PLAYER, bird, Board.Line.FRONT, 0), "Ce n'est pas votre tour.")


func test_cannot_summon_a_card_that_is_not_in_hand() -> void:
	var frog := CardInstance.new(_card_data("grenouille", CardData.CardType.CREATURE, 1))
	_assert_refused(
		game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 0), "Cette carte n'est pas dans votre main."
	)


func test_a_spell_cannot_be_summoned() -> void:
	var spell := _card_in_hand(first, CardData.CardType.SPELL, 1)
	_assert_refused(
		game.summon(FIRST_PLAYER, spell, Board.Line.FRONT, 0), "Un sort ne s'invoque pas : il se lance."
	)


func test_cannot_summon_on_a_slot_that_does_not_exist() -> void:
	var frog := _creature_in_hand(1)
	_assert_refused(
		game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, RulesConfig.SLOTS_PER_LINE),
		"Cet emplacement n'existe pas."
	)
	_assert_refused(game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, -1), "Cet emplacement n'existe pas.")


# --- Artéfacts ------------------------------------------------------------------------------------


func test_cannot_put_an_artifact_in_the_front_line() -> void:
	var eggs := _card_in_hand(first, CardData.CardType.ARTIFACT, 1)
	_assert_refused(game.summon(FIRST_PLAYER, eggs, Board.Line.FRONT, 0), "Un artéfact se pose en ligne arrière.")
	assert_true(first.hand.has(eggs))


func test_an_artifact_can_go_in_the_back_line_without_a_creature_in_front() -> void:
	var eggs := _card_in_hand(first, CardData.CardType.ARTIFACT, 1)
	assert_true(game.summon(FIRST_PLAYER, eggs, Board.Line.BACK, 0).ok, "la règle ne vise que les créatures")


func test_an_artifact_goes_in_the_back_line() -> void:
	game.summon(FIRST_PLAYER, _creature_in_hand(1), Board.Line.FRONT, 0)
	var eggs := _card_in_hand(first, CardData.CardType.ARTIFACT, 2)
	assert_true(game.summon(FIRST_PLAYER, eggs, Board.Line.BACK, 1).ok)
	assert_eq(first.board.entity_at(Board.Line.BACK, 1), eggs)
	assert_eq(first.resources, 2)


# --- Engagement -----------------------------------------------------------------------------------


func test_tapped_entities_untap_at_the_start_of_their_owner_turn_not_before() -> void:
	var untapped: Array[Array] = []
	game.events.entity_untapped.connect(
		func(player_index: int, entity: CardInstance) -> void: untapped.append([player_index, entity])
	)
	var frog := _creature_in_hand(1)
	game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 0)
	frog.tapped = true  # elle a attaqué (T04)
	_end_turn()
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_true(frog.tapped, "le tour adverse ne la dégage pas")
	assert_true(untapped.is_empty())
	_end_turn()
	assert_eq(game.state.active_player_index, FIRST_PLAYER)
	assert_false(frog.tapped, "dégagée au début du tour de son propriétaire")
	var expected: Array[Array] = [[FIRST_PLAYER, frog]]
	assert_eq_deep(untapped, expected)


# --- Jetons Têtard --------------------------------------------------------------------------------


func test_create_token_puts_an_untapped_tadpole_on_the_board() -> void:
	var created: Array[Array] = []
	game.events.token_created.connect(
		func(player_index: int, token: CardInstance, line: Board.Line, slot: int) -> void:
			created.append([player_index, token, line, slot])
	)
	assert_true(game.create_token(FIRST_PLAYER, CardIds.TADPOLE_TOKEN, Board.Line.FRONT, 2).ok)
	var tadpole: CardInstance = first.board.entity_at(Board.Line.FRONT, 2)
	assert_true(tadpole.is_token)
	assert_eq(tadpole.data.id, CardIds.TADPOLE_TOKEN)
	assert_false(tadpole.tapped)
	var expected: Array[Array] = [[FIRST_PLAYER, tadpole, Board.Line.FRONT, 2]]
	assert_eq_deep(created, expected)


func test_a_tadpole_does_not_count_as_a_batrachian() -> void:
	var tadpole := _tadpole(Board.Line.FRONT, 0)
	assert_eq(tadpole.data.race, "Bébé Batracien")
	assert_ne(tadpole.data.race, "Batracien")


func test_a_token_follows_the_placement_rules_of_a_summon() -> void:
	_assert_refused(
		game.create_token(FIRST_PLAYER, CardIds.TADPOLE_TOKEN, Board.Line.BACK, 0),
		"Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	)
	_tadpole(Board.Line.FRONT, 0)
	_assert_refused(
		game.create_token(FIRST_PLAYER, CardIds.TADPOLE_TOKEN, Board.Line.FRONT, 0),
		"Cet emplacement est occupé."
	)
	assert_true(game.create_token(FIRST_PLAYER, CardIds.TADPOLE_TOKEN, Board.Line.BACK, 0).ok)


func test_an_unknown_token_is_refused() -> void:
	_assert_refused(
		game.create_token(FIRST_PLAYER, "dragon", Board.Line.FRONT, 0), "Jeton inconnu : « dragon »."
	)


func test_a_token_for_an_unknown_player_is_refused() -> void:
	for player_index: int in [-1, RulesConfig.PLAYER_COUNT]:
		_assert_refused(
			game.create_token(player_index, CardIds.TADPOLE_TOKEN, Board.Line.FRONT, 0),
			"Joueur inconnu : %d." % player_index
		)


func test_the_board_counts_its_free_slots() -> void:
	assert_eq(first.board.free_slot_count(), 2 * RulesConfig.SLOTS_PER_LINE)
	_tadpole(Board.Line.FRONT, 0)
	_tadpole(Board.Line.BACK, 1)
	assert_eq(first.board.free_slot_count(), 2 * RulesConfig.SLOTS_PER_LINE - 2)


# --- Batramorphose --------------------------------------------------------------------------------


func test_batramorphosis_reduces_the_cost_by_one_and_destroys_exactly_one_tadpole() -> void:
	var destroyed: Array[Array] = []
	game.events.entity_destroyed.connect(
		func(player_index: int, entity: CardInstance, cause: MatchEvents.DestructionCause) -> void:
			destroyed.append([player_index, entity, cause])
	)
	var kept := _tadpole(Board.Line.FRONT, 0)
	var sacrificed := _tadpole(Board.Line.FRONT, 1)
	var frog := _batrachian_in_hand(2)
	assert_true(game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 2, sacrificed).ok)
	assert_eq(first.resources, 4, "coût 2 - 1")
	assert_true(first.board.contains(kept))
	assert_false(first.board.contains(sacrificed))
	assert_false(first.discard.has(sacrificed), "un jeton détruit disparaît")
	assert_eq(first.board.entity_at(Board.Line.FRONT, 2), frog)
	var expected: Array[Array] = [[FIRST_PLAYER, sacrificed, MatchEvents.DestructionCause.COST]]
	assert_eq_deep(destroyed, expected)


func test_batramorphosis_never_brings_the_cost_below_zero() -> void:
	var tadpole := _tadpole(Board.Line.FRONT, 0)
	first.resources = 0
	var frog := _batrachian_in_hand(0)
	assert_true(game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 1, tadpole).ok)
	assert_eq(first.resources, 0)


func test_the_creature_can_take_the_slot_of_the_destroyed_tadpole() -> void:
	var tadpoles: Array[CardInstance] = []
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		tadpoles.append(_tadpole(Board.Line.FRONT, slot))
	var frog := _batrachian_in_hand(2)
	_assert_refused(game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 1), "Cet emplacement est occupé.")
	assert_true(game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 1, tadpoles[1]).ok)
	assert_eq(first.board.entity_at(Board.Line.FRONT, 1), frog)


## Le scénario du GDD (Coûts) : un seul Têtard devant, une créature derrière. Le Têtard détruit par
## Batramorphose vide la ligne de front : la créature y est forcément invoquée, et la créature arrière
## n'avance pas, puisque la ligne de front n'est plus vide à la fin de l'invocation.
func test_when_the_destroyed_tadpole_was_the_only_front_creature_the_creature_goes_in_front() -> void:
	var tadpole := _tadpole(Board.Line.FRONT, 0)
	var guard := _creature_in_hand(1)
	assert_true(game.summon(FIRST_PLAYER, guard, Board.Line.BACK, 0).ok, "le Têtard compte comme créature de front")
	var frog := _batrachian_in_hand(2)
	_assert_refused(
		game.summon(FIRST_PLAYER, frog, Board.Line.BACK, 1, tadpole),
		"Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	)
	assert_true(first.board.contains(tadpole), "une invocation refusée ne détruit rien")
	assert_true(game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 1, tadpole).ok)
	assert_eq(first.board.entity_at(Board.Line.FRONT, 1), frog)
	assert_eq(first.board.entity_at(Board.Line.BACK, 0), guard)


func test_batramorphosis_needs_the_trait() -> void:
	var tadpole := _tadpole(Board.Line.FRONT, 0)
	_assert_refused(
		game.summon(FIRST_PLAYER, _creature_in_hand(2), Board.Line.FRONT, 1, tadpole),
		"Cette créature n'a pas Batramorphose."
	)


func test_batramorphosis_needs_one_of_your_own_tadpoles() -> void:
	var guard := _creature_in_hand(1)
	game.summon(FIRST_PLAYER, guard, Board.Line.FRONT, 0)
	game.create_token(SECOND_PLAYER, CardIds.TADPOLE_TOKEN, Board.Line.FRONT, 0)
	var opponent_tadpole: CardInstance = game.state.players[SECOND_PLAYER].board.entity_at(Board.Line.FRONT, 0)
	var frog := _batrachian_in_hand(2)
	for not_my_tadpole: CardInstance in [guard, opponent_tadpole]:
		_assert_refused(
			game.summon(FIRST_PLAYER, frog, Board.Line.FRONT, 1, not_my_tadpole),
			"Batramorphose demande de détruire l'un de vos jetons Têtard en jeu."
		)


func test_a_refused_batramorphosis_summon_destroys_nothing() -> void:
	var tadpole := _tadpole(Board.Line.FRONT, 0)
	first.resources = 0
	_assert_refused(
		game.summon(FIRST_PLAYER, _batrachian_in_hand(2), Board.Line.FRONT, 1, tadpole),
		"Pas assez de ressources : cette carte coûte 1, vous en avez 0."
	)
	assert_true(first.board.contains(tadpole))


# --- Outils ---------------------------------------------------------------------------------------


func _tadpole(line: Board.Line, slot: int) -> CardInstance:
	var result := game.create_token(FIRST_PLAYER, CardIds.TADPOLE_TOKEN, line, slot)
	assert_true(result.ok, result.reason)
	return first.board.entity_at(line, slot)


## Une créature de race Batracien : Batramorphose lui vient de sa race, pas de sa carte.
func _batrachian_in_hand(cost: int) -> CardInstance:
	var frog := _creature_in_hand(cost)
	frog.data.race = BATRACHIAN_RACE
	return frog



func _card_data(id: String, card_type: CardData.CardType, cost: int) -> CardData:
	var data := CardData.new()
	data.id = id
	data.card_type = card_type
	data.cost = cost
	data.copies = 1
	return data


func _card_in_hand(player: PlayerState, card_type: CardData.CardType, cost: int) -> CardInstance:
	var card := CardInstance.new(_card_data("carte_testee", card_type, cost))
	player.hand.append(card)
	return card


func _creature_in_hand(cost: int) -> CardInstance:
	return _card_in_hand(first, CardData.CardType.CREATURE, cost)


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)


func _end_turn() -> void:
	var player_index: int = game.state.active_player_index
	game.end_phase(player_index)
	game.end_phase(player_index)
