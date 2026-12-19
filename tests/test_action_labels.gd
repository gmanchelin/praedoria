extends GutTest
## ActionLabels : le texte des actions dans la liste des choix (T08a).

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState


func before_each() -> void:
	fixture = MatchFixture.new()
	game = fixture.game
	first = fixture.first
	second = fixture.second
	game.start()
	first.hand.clear()
	first.resources = 10


func test_a_summon_names_the_card_and_its_place() -> void:
	fixture.to_hand(first, "faucon_pelerin")
	assert_has(_labels(), "Invoquer Chevalier Faucon Pèlerin en front 1")


func test_batramorphosis_names_the_tadpole_destroyed() -> void:
	fixture.to_hand(first, "grenouille_sentinelle")
	fixture.tadpole(first, FRONT, 1)
	assert_has(_labels(), "Invoquer Grenouille Sentinelle en front 2, par Batramorphose : détruire Têtard (front 2)")


func test_a_spell_names_its_target_and_its_side() -> void:
	fixture.put_card(second, "grenouille_sentinelle", BACK, 2)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.to_hand(first, "serres_lacerantes")
	assert_has(_labels(), "Lancer Serres Lacérantes sur Grenouille Sentinelle (adverse, arrière 3)")


func test_the_owl_moves_an_enemy_creature_to_a_place_of_its_owner() -> void:
	fixture.put_card(first, "chouette_tacticienne", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	assert_has(
		_labels(),
		"Activer Chouette Tacticienne (front 1) : Grenouille Sentinelle (adverse, front 1) vers arrière 2 adverse"
	)


func test_combat_actions_name_both_creatures() -> void:
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put_card(first, "buse_chasseresse", FRONT, 1)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	var labels := _labels()
	assert_has(labels, "Buse Chasseresse (front 1) attaque Grenouille Sentinelle (adverse, front 1)")
	assert_has(labels, "Buse Chasseresse (front 1) passe en arrière 2")
	assert_has(labels, "Terminer la phase de combat")


func test_giving_up_a_replay_is_named() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(3, 0, 9), FRONT, 0)
	second.resources = 10
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(target, BoardPlace.new(BACK, 0)))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	assert_has(_labels(), "Renoncer à l'attaque")


func test_a_deck_order_lists_the_cards_from_the_top() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	with_commanders.first.swap_commanders()
	with_commanders.game.start()
	with_commanders.game.activate_commander(FIRST_PLAYER, FRONT)
	var action: MatchAction = ActionCatalog.legal_actions(with_commanders.game, FIRST_PLAYER)[0]
	var names: Array[String] = []
	for card: CardInstance in action.order:
		names.append(card.data.display_name)
	var expected: String = "Remettre sur le deck, du dessus vers le dessous : %s" % ", ".join(names)
	assert_eq(ActionLabels.of(action, with_commanders.game), expected)


func _labels() -> Array[String]:
	var labels: Array[String] = []
	for action: MatchAction in ActionCatalog.legal_actions(game, FIRST_PLAYER):
		labels.append(ActionLabels.of(action, game))
	return labels


## Le journal, lu par les deux joueurs, nomme une entité en jeu avec sa place, sans dire à qui elle est.
func test_the_board_name_gives_the_place_without_the_side() -> void:
	var frog := fixture.put_card(second, "grenouille_sentinelle", BACK, 2)
	assert_eq(ActionLabels.board_name(game, frog), "Grenouille Sentinelle (arrière 3)")
	assert_eq(ActionLabels.entity_name(game, frog, FIRST_PLAYER), "Grenouille Sentinelle (adverse, arrière 3)")
	second.board.remove(frog)
	assert_eq(ActionLabels.board_name(game, frog), "Grenouille Sentinelle", "hors du plateau, son nom seul")
