extends GutTest
## Objectifs (T06) : Contenir l'invasion (compteurs Paix) et Décimer l'ennemi (compteurs Conquête),
## les conditions de victoire du scénario du POC (GDD, Périmètre du POC). Comme dans le scénario, les
## oiseaux (le premier joueur) cherchent la Conquête, et les batraciens (le second) la Paix.

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
## Les seuils du scénario du POC.
const PEACE_THRESHOLD: int = 3
const CONQUEST_THRESHOLD: int = 7
## Le seuil de Conquête du scénario du POC, dans data/scenarios.csv (T34 : 8).
const POC_CONQUEST_THRESHOLD: int = 8
## La Paix se gagne à partir du 2e tour de l'adversaire.
const PEACE_FROM_OPPONENT_TURN: int = 2
## L'adversaire sans créature rapporte la Conquête à partir du 2e tour des oiseaux.
const CONQUEST_FROM_OWN_TURN: int = 2

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState


func before_each() -> void:
	_new_match(PEACE_THRESHOLD, CONQUEST_THRESHOLD)


func test_each_player_has_his_objective() -> void:
	var peace: Objective = game.objective_of(SECOND_PLAYER)
	var conquest: Objective = game.objective_of(FIRST_PLAYER)
	assert_eq(peace.display_name(), "Contenir l'invasion")
	assert_eq(peace.counter_name(), "Paix")
	assert_eq(peace.threshold, PEACE_THRESHOLD)
	assert_eq(conquest.display_name(), "Décimer l'ennemi")
	assert_eq(conquest.counter_name(), "Conquête")
	assert_eq(conquest.threshold, CONQUEST_THRESHOLD)
	assert_null(MatchFixture.new().game.objective_of(FIRST_PLAYER), "un match de test n'a pas d'objectif")


# --- Contenir l'invasion : la Paix ----------------------------------------------------------------


## Critère T06 : aucune Paix au 1er tour adverse.
func test_the_peace_counts_from_the_second_turn_of_the_opponent() -> void:
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var progress: Array[Array] = []
	game.events.objective_progressed.connect(
		func(player_index: int, counter: int, threshold: int) -> void:
			progress.append([player_index, counter, threshold])
	)
	_go_to_bird_turn(1)
	fixture.end_turn()
	assert_eq(_peace(), 0, "pas de Paix au 1er tour adverse")
	fixture.end_turn()
	fixture.end_turn()
	assert_eq(_peace(), 1, "2e tour adverse terminé sans blessure")
	assert_eq_deep(progress, [[SECOND_PLAYER, 1, PEACE_THRESHOLD]])


## Critère T06 : une attaque qui inflige au moins 1 dégât en phase de combat bloque la Paix ce tour.
func test_an_attack_that_wounds_a_creature_blocks_the_peace() -> void:
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var frog := fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	_go_to_bird_turn(2)
	_bird_attacks(bird, frog)
	assert_eq(frog.damage, 1)
	game.end_phase(FIRST_PLAYER)
	assert_eq(_peace(), 0)


func test_an_attack_without_damage_does_not_block_the_peace() -> void:
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var frog := fixture.put(second, MatchFixture.creature(0, 1, 5), FRONT, 0)
	_go_to_bird_turn(2)
	_bird_attacks(bird, frog)
	game.end_phase(FIRST_PLAYER)
	assert_eq(_peace(), 1)


func test_wounding_an_artifact_does_not_block_the_peace() -> void:
	var bird := fixture.put(first, MatchFixture.creature(3, 0, 5, 2), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var eggs := fixture.put(second, MatchFixture.artifact(0, 9), BACK, 0)
	_go_to_bird_turn(2)
	_bird_attacks(bird, eggs)
	assert_eq(eggs.damage, 3)
	game.end_phase(FIRST_PLAYER)
	assert_eq(_peace(), 1)


## Critère T06 : blesser un Têtard bloque la Paix.
func test_wounding_a_tadpole_blocks_the_peace() -> void:
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var tadpole := fixture.tadpole(second, FRONT, 1)
	_go_to_bird_turn(2)
	_bird_attacks(bird, tadpole)
	game.end_phase(FIRST_PLAYER)
	assert_eq(_peace(), 0)


## Critère T06 : un sort de phase principale ne bloque pas la Paix.
func test_a_spell_of_the_main_phase_does_not_block_the_peace() -> void:
	var frog := fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	_go_to_bird_turn(2)
	first.resources = 10
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(frog))
	assert_eq(frog.damage, 2)
	fixture.end_turn()
	assert_eq(_peace(), 1)


## Critère T06 : un sort rapide qui blesse une créature en phase de combat bloque la Paix.
func test_a_fast_spell_that_wounds_a_creature_in_the_combat_phase_blocks_the_peace() -> void:
	var frog := fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	_go_to_bird_turn(2)
	first.resources = 10
	var claws := fixture.fast_spell_to_hand(first, "serres_lacerantes")
	game.end_phase(FIRST_PLAYER)
	assert_true(game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(frog)).ok)
	fixture.pass_all()
	game.end_phase(FIRST_PLAYER)
	assert_eq(_peace(), 0)


## Décision de Gabriel : seules les blessures infligées par l'adversaire bloquent la Paix. Les
## batraciens répondent à une attaque sans dégât par un sort rapide qui blesse l'une de leurs créatures.
func test_your_own_spell_in_the_opponent_combat_phase_does_not_block_the_peace() -> void:
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var frog := fixture.put(second, MatchFixture.creature(0, 1, 9), FRONT, 0)
	var other_frog := fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 1)
	var claws := fixture.fast_spell_to_hand(second, "serres_lacerantes")
	_go_to_bird_turn(2)
	second.resources = 10
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, bird, frog)
	assert_eq(game.awaited_player(), SECOND_PLAYER, "les batraciens peuvent répondre")
	assert_true(game.cast_spell(SECOND_PLAYER, claws, EffectTargets.on(other_frog)).ok)
	assert_eq(other_frog.damage, 2)
	fixture.pass_all()
	game.end_phase(FIRST_PLAYER)
	assert_eq(_peace(), 1)


## Critère T06 : le poison ne bloque pas la Paix.
func test_poison_does_not_block_the_peace() -> void:
	var frog := fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 0)
	frog.poisoned = true
	_go_to_bird_turn(2)
	fixture.end_turn()
	assert_gt(frog.damage, 0)
	assert_eq(_peace(), 1)


func test_no_peace_without_a_creature() -> void:
	fixture.put(second, MatchFixture.artifact(0, 5), BACK, 0)
	_go_to_bird_turn(2)
	fixture.end_turn()
	assert_eq(_peace(), 0, "un artéfact n'est pas une créature")


func test_a_tadpole_is_a_controlled_creature() -> void:
	fixture.tadpole(second, FRONT, 0)
	_go_to_bird_turn(2)
	fixture.end_turn()
	assert_eq(_peace(), 1)


func test_three_peace_counters_win_the_match() -> void:
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var endings: Array[Array] = []
	game.events.match_ended.connect(
		func(outcome: MatchState.Outcome, winner_index: int) -> void: endings.append([outcome, winner_index])
	)
	_go_to_bird_turn(PEACE_FROM_OPPONENT_TURN + PEACE_THRESHOLD - 1)
	assert_eq(_peace(), PEACE_THRESHOLD - 1)
	fixture.end_turn()
	assert_eq(_peace(), PEACE_THRESHOLD)
	assert_eq(game.state.outcome, MatchState.Outcome.VICTORY)
	assert_eq(game.state.winner_index, SECOND_PLAYER)
	assert_eq_deep(endings, [[MatchState.Outcome.VICTORY, SECOND_PLAYER]])
	assert_eq(game.state.phase, MatchState.Phase.COMBAT, "le match s'arrête à la fin de la phase de combat")
	assert_eq(game.awaited_decision(), MatchState.Decision.NONE)
	_assert_refused(game.end_phase(FIRST_PLAYER), "Le match est terminé.")


# --- Décimer l'ennemi : la Conquête ---------------------------------------------------------------


## Dès le 1er tour des oiseaux : le départ au 2e tour ne vaut que pour l'adversaire sans créature.
func test_a_creature_killed_by_an_attack_gives_a_conquest() -> void:
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 1), FRONT, 0)
	_go_to_bird_turn(1)
	_bird_attacks(bird, prey)
	assert_false(second.board.contains(prey))
	assert_eq(_conquest(), 1)


## Quel que soit le tour : la riposte d'un oiseau tue l'attaquant pendant le tour des batraciens.
func test_a_creature_killed_by_a_riposte_gives_a_conquest() -> void:
	var counter_attack: Array[String] = [CardIds.COUNTER_ATTACK_TRAIT]
	var guard := fixture.put(first, MatchFixture.creature(3, 0, 9, 1, "", counter_attack), FRONT, 0)
	var frog := fixture.put(second, MatchFixture.creature(1, 0, 1), FRONT, 0)
	_go_to_bird_turn(1)
	fixture.end_turn()
	game.end_phase(SECOND_PLAYER)
	assert_true(game.attack(SECOND_PLAYER, frog, guard).ok)
	fixture.pass_all()
	assert_false(second.board.contains(frog), "tuée par la riposte")
	assert_eq(_conquest(), 1)


## Critère T06 : les jetons tués ne donnent pas de Conquête.
func test_a_killed_token_gives_no_conquest() -> void:
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var tadpole := fixture.tadpole(second, FRONT, 1)
	_go_to_bird_turn(1)
	_bird_attacks(bird, tadpole)
	assert_false(second.board.contains(tadpole))
	assert_eq(_conquest(), 0)


func test_a_creature_killed_by_a_spell_gives_no_conquest_even_in_the_combat_phase() -> void:
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 2), FRONT, 1)
	_go_to_bird_turn(1)
	first.resources = 10
	var claws := fixture.fast_spell_to_hand(first, "serres_lacerantes")
	game.end_phase(FIRST_PLAYER)
	game.cast_spell(FIRST_PLAYER, claws, EffectTargets.on(prey))
	fixture.pass_all()
	assert_false(second.board.contains(prey))
	assert_eq(_conquest(), 0)


func test_a_creature_killed_by_poison_gives_no_conquest() -> void:
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 1), FRONT, 1)
	prey.poisoned = true
	_go_to_bird_turn(1)
	fixture.end_turn()
	assert_false(second.board.contains(prey))
	assert_eq(_conquest(), 0)


## L'adversaire n'a plus de créature à la fin de la phase de combat : +1 Conquête, à la fin du tour.
## Les batraciens ont un sort rapide jouable : la fenêtre de fin de tour les attend.
func test_an_empty_enemy_board_gives_a_conquest_at_the_end_of_the_turn() -> void:
	fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	_go_to_bird_turn(CONQUEST_FROM_OWN_TURN)
	fixture.fast_spell_to_hand(second, "brume_du_marais")
	second.resources = 2
	game.end_phase(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	assert_eq(game.state.phase, MatchState.Phase.END)
	assert_eq(game.awaited_decision(), MatchState.Decision.PHASE_WINDOW)
	assert_eq(_conquest(), 0, "pas avant la fin du tour")
	game.pass_priority(SECOND_PLAYER)
	assert_eq(game.state.active_player_index, SECOND_PLAYER)
	assert_eq(_conquest(), 1)


## Pas de Conquête gratuite au 1er tour des oiseaux, où les batraciens n'ont pas encore pu jouer de
## créature : l'adversaire sans créature compte à partir de leur 2e tour.
func test_an_empty_enemy_board_counts_from_the_second_bird_turn() -> void:
	var progress: Array[Array] = []
	game.events.objective_progressed.connect(
		func(player_index: int, counter: int, threshold: int) -> void:
			progress.append([player_index, counter, threshold])
	)
	_go_to_bird_turn(1)
	fixture.end_turn()
	assert_eq(_conquest(), 0, "pas de Conquête au 1er tour des oiseaux")
	fixture.end_turn()
	fixture.end_turn()
	assert_eq(_conquest(), 1, "2e tour des oiseaux terminé, les batraciens sans créature")
	assert_eq_deep(progress, [[FIRST_PLAYER, 1, CONQUEST_THRESHOLD]])


func test_no_conquest_bonus_while_the_enemy_controls_a_creature() -> void:
	fixture.put(second, MatchFixture.artifact(0, 5), BACK, 0)
	fixture.tadpole(second, FRONT, 0)
	_go_to_bird_turn(CONQUEST_FROM_OWN_TURN)
	fixture.end_turn()
	assert_eq(_conquest(), 0, "un Têtard est une créature contrôlée")


## Critère T06 : le match se termine dès qu'un compteur atteint son seuil, une fois l'attaque résolue.
func test_the_match_ends_as_soon_as_the_conquest_threshold_is_reached() -> void:
	_new_match(PEACE_THRESHOLD, 1)
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 1)
	var order: Array[String] = []
	game.events.attack_ended.connect(
		func(_p: int, _a: CardInstance, _t: CardInstance) -> void: order.append("attaque terminée")
	)
	game.events.match_ended.connect(
		func(_outcome: MatchState.Outcome, _winner: int) -> void: order.append("match terminé")
	)
	_go_to_bird_turn(1)
	_bird_attacks(bird, prey)
	assert_eq(game.state.outcome, MatchState.Outcome.VICTORY)
	assert_eq(game.state.winner_index, FIRST_PLAYER)
	assert_eq_deep(order, ["attaque terminée", "match terminé"])
	_assert_refused(game.end_phase(FIRST_PLAYER), "Le match est terminé.")


# --- Données du scénario --------------------------------------------------------------------------


## Critère T06 : changer un seuil dans les données du scénario change la condition, sans toucher au
## code.
func test_changing_a_threshold_in_the_scenario_data_changes_the_condition() -> void:
	var text := FileAccess.get_file_as_string("res://data/scenarios.csv")
	var changed := text.replace(",decimer_l_ennemi,%d," % POC_CONQUEST_THRESHOLD, ",decimer_l_ennemi,1,")
	assert_ne(changed, text, "le seuil de Conquête du scénario a changé")
	var loader := ScenarioLoader.new()
	var scenario: ScenarioData = loader.parse(changed, "scenarios.csv")[0]
	assert_eq(scenario.first_player_index(), FIRST_PLAYER, "comme MatchFixture")
	var objectives: Array[ObjectiveData] = []
	for side: ScenarioSide in scenario.sides:
		objectives.append(side.objective)
	_use(MatchFixture.new("", objectives))
	var bird := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 1)
	_go_to_bird_turn(1)
	_bird_attacks(bird, prey)
	assert_eq(game.state.outcome, MatchState.Outcome.VICTORY)
	assert_eq(game.state.winner_index, FIRST_PLAYER)


# --- Outils ---------------------------------------------------------------------------------------


func _new_match(peace_threshold: int, conquest_threshold: int) -> void:
	var objectives: Array[ObjectiveData] = [null, null]
	objectives[SECOND_PLAYER] = _objective(
		CardIds.CONTAIN_INVASION_OBJECTIVE, peace_threshold, PEACE_FROM_OPPONENT_TURN
	)
	objectives[FIRST_PLAYER] = _objective(CardIds.DECIMATE_OBJECTIVE, conquest_threshold, 0, CONQUEST_FROM_OWN_TURN)
	_use(MatchFixture.new("", objectives))


func _use(new_fixture: MatchFixture) -> void:
	fixture = new_fixture
	game = fixture.game
	first = fixture.first
	second = fixture.second


func _objective(type: String, threshold: int, from_opponent_turn: int, from_own_turn: int = 0) -> ObjectiveData:
	var data := ObjectiveData.new()
	data.type = type
	data.threshold = threshold
	data.from_opponent_turn = from_opponent_turn
	data.from_own_turn = from_own_turn
	return data


func _peace() -> int:
	return game.objective_of(SECOND_PLAYER).counter


func _conquest() -> int:
	return game.objective_of(FIRST_PLAYER).counter


## Lance le match et va jusqu'à la phase principale du n-ième tour des oiseaux, qui jouent en premier.
func _go_to_bird_turn(bird_turn: int) -> void:
	game.start()
	fixture.pass_all()
	for _round: int in bird_turn - 1:
		fixture.end_turn()
		fixture.end_turn()
	assert_eq(game.state.active_player_index, FIRST_PLAYER)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


## Passe en phase de combat, et l'oiseau attaque ; personne ne répond.
func _bird_attacks(attacker: CardInstance, target: CardInstance) -> void:
	game.end_phase(FIRST_PLAYER)
	var result := game.attack(FIRST_PLAYER, attacker, target)
	assert_true(result.ok, result.reason)
	fixture.pass_all()


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
