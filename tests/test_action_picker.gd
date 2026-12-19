extends GutTest
## ActionPicker : choisir une action légale clic après clic, sans connaître les règles (T08a).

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


func test_nothing_is_selected_at_first_and_every_source_is_clickable() -> void:
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	var picker := _picker()
	assert_true(picker.selected.is_empty())
	assert_eq_deep(picker.clickable_keys().keys(), [ActionKeys.card(falcon), ActionKeys.END_PHASE_BUTTON])


func test_a_creature_then_a_free_place_summons_it_there() -> void:
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	var picker := _picker()
	assert_null(picker.click(ActionKeys.card(falcon)))
	assert_eq_deep(picker.selected, [ActionKeys.card(falcon)])
	assert_true(picker.clickable_keys().has(ActionKeys.place(FIRST_PLAYER, FRONT, 2)))
	var action: MatchAction = picker.click(ActionKeys.place(FIRST_PLAYER, FRONT, 2))
	assert_not_null(action)
	assert_eq(action.kind, MatchAction.Kind.SUMMON)
	assert_eq(action.place.slot, 2)
	assert_true(action.perform(game).ok)


func test_a_click_outside_the_choices_does_nothing() -> void:
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	var picker := _picker()
	assert_null(picker.click(ActionKeys.place(FIRST_PLAYER, BACK, 0)), "rien à invoquer encore")
	assert_true(picker.selected.is_empty())
	picker.click(ActionKeys.card(falcon))
	assert_null(picker.click(ActionKeys.place(FIRST_PLAYER, BACK, 0)), "pas en arrière : le front est vide")
	assert_eq_deep(picker.selected, [ActionKeys.card(falcon)])


func test_clicking_the_source_again_cancels_when_a_target_is_needed() -> void:
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	var picker := _picker()
	picker.click(ActionKeys.card(falcon))
	assert_null(picker.click(ActionKeys.card(falcon)))
	assert_true(picker.selected.is_empty())


func test_another_source_replaces_the_selection() -> void:
	var falcon := fixture.to_hand(first, "faucon_pelerin")
	var hawk := fixture.to_hand(first, "buse_chasseresse")
	var picker := _picker()
	picker.click(ActionKeys.card(falcon))
	picker.click(ActionKeys.card(hawk))
	assert_eq_deep(picker.selected, [ActionKeys.card(hawk)])


## La carte choisie pour agir n'est jamais prise pour la cible d'une autre : cliquer ensuite un sort
## qui pourrait la viser choisit ce sort, sans rien lancer.
func test_a_card_clicked_after_the_source_becomes_the_new_source() -> void:
	var owl := fixture.put_card(first, "chouette_tacticienne", FRONT, 0)
	var claws := fixture.to_hand(first, "serres_lacerantes")
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var picker := _picker()
	picker.click(ActionKeys.card(owl))
	assert_null(picker.click(ActionKeys.card(claws)), "les Serres ne visent pas la Chouette d'office")
	assert_eq_deep(picker.selected, [ActionKeys.card(claws)])
	var action: MatchAction = picker.click(ActionKeys.card(owl))
	assert_not_null(action, "choisies d'abord, les Serres peuvent viser la Chouette")
	assert_same(action.targets.creature, owl)


## Une capacité qui vise l'entité qui l'active se joue en recliquant cette entité.
func test_an_ability_on_its_own_source_is_played_by_clicking_it_twice() -> void:
	var priestess := fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 0)
	priestess.damage = 1
	var picker := _picker()
	assert_null(picker.click(ActionKeys.card(priestess)))
	var action: MatchAction = picker.click(ActionKeys.card(priestess))
	assert_not_null(action)
	assert_eq(action.kind, MatchAction.Kind.ACTIVATE)
	assert_same(action.targets.creature, priestess)


## Une créature qui peut attaquer une cible, ou viser la même avec sa capacité : les mêmes clics
## désignent les deux actions, et aucun clic ne peut plus les départager.
func test_an_attack_and_an_ability_on_the_same_target_are_left_undecided() -> void:
	fixture.put_card(first, "grenouille_sentinelle", FRONT, 0)
	var troubadour := fixture.put_card(first, "troubadour_batracien", BACK, 1)
	var hawk := fixture.put_card(second, "buse_chasseresse", FRONT, 1)
	game.end_phase(FIRST_PLAYER)
	var actions := ActionCatalog.legal_actions(game, FIRST_PLAYER)
	actions.append(_combat_ability(troubadour, hawk))
	var picker := ActionPicker.new(actions, game)
	picker.click(ActionKeys.card(troubadour))
	assert_true(picker.undecided_actions().is_empty(), "la cible n'est pas encore choisie")
	assert_null(picker.click(ActionKeys.card(hawk)))
	var kinds: Array[MatchAction.Kind] = []
	for action: MatchAction in picker.undecided_actions():
		kinds.append(action.kind)
	kinds.sort()
	assert_eq_deep(kinds, [MatchAction.Kind.ACTIVATE, MatchAction.Kind.ATTACK])


## Tant qu'un clic peut encore départager les actions, rien n'est demandé ; recliquer la cible demande
## entre celles qu'elle complète. Ici, la même capacité existe aussi avec un emplacement en plus.
func test_the_choice_waits_until_no_click_can_decide() -> void:
	fixture.put_card(first, "grenouille_sentinelle", FRONT, 0)
	var troubadour := fixture.put_card(first, "troubadour_batracien", BACK, 1)
	var hawk := fixture.put_card(second, "buse_chasseresse", FRONT, 1)
	game.end_phase(FIRST_PLAYER)
	var actions := ActionCatalog.legal_actions(game, FIRST_PLAYER)
	actions.append(_combat_ability(troubadour, hawk))
	var wider := _combat_ability(troubadour, hawk)
	wider.targets.places.append(BoardPlace.new(BACK, 0))
	wider.targets_places_owner = SECOND_PLAYER
	actions.append(wider)
	var picker := ActionPicker.new(actions, game)
	picker.click(ActionKeys.card(troubadour))
	assert_null(picker.click(ActionKeys.card(hawk)))
	assert_true(picker.undecided_actions().is_empty(), "cliquer l'emplacement choisirait encore")
	assert_null(picker.click(ActionKeys.card(hawk)))
	var kinds: Array[MatchAction.Kind] = []
	for action: MatchAction in picker.undecided_actions():
		kinds.append(action.kind)
		assert_ne(action, wider, "seulement les actions que la cible complète")
	kinds.sort()
	assert_eq_deep(kinds, [MatchAction.Kind.ACTIVATE, MatchAction.Kind.ATTACK])


## Bubos, Grand-Duc Stratège : l'ordre des cartes à remettre sur le deck ne se clique pas, il se choisit dans
## la liste. Un clic ailleurs ne demande rien.
func test_a_decision_that_is_not_clicked_is_never_undecided() -> void:
	fixture = MatchFixture.new("", [], true)
	game = fixture.game
	first = fixture.first
	first.swap_commanders()
	game.start()
	var falcon := fixture.put_card(first, "faucon_pelerin", FRONT, 0)
	game.activate_commander(FIRST_PLAYER, FRONT)
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	var picker := _picker()
	assert_true(picker.undecided_actions().is_empty())
	assert_null(picker.click(ActionKeys.card(falcon)))
	assert_true(picker.undecided_actions().is_empty())


## Un clic seul ne lance rien par mégarde : un sort sans cible attend un second clic.
func test_a_spell_without_target_is_cast_on_a_second_click() -> void:
	var quarry := fixture.to_hand(first, "curee")
	var picker := _picker()
	assert_null(picker.click(ActionKeys.card(quarry)))
	var action: MatchAction = picker.click(ActionKeys.card(quarry))
	assert_not_null(action)
	assert_eq(action.kind, MatchAction.Kind.CAST_SPELL)


func test_a_spell_is_cast_on_the_clicked_target() -> void:
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var claws := fixture.to_hand(first, "serres_lacerantes")
	var picker := _picker()
	picker.click(ActionKeys.card(claws))
	var action: MatchAction = picker.click(ActionKeys.card(frog))
	assert_not_null(action)
	assert_same(action.targets.creature, frog)


## GDD, Batramorphose : sans cliquer de Têtard, on invoque sans lui ; en cliquant un Têtard, on le
## détruit, et la créature peut prendre sa place.
func test_batramorphosis_is_chosen_by_clicking_a_tadpole() -> void:
	var frog := fixture.to_hand(first, "grenouille_sentinelle")
	var tadpole := fixture.tadpole(first, FRONT, 1)
	var picker := _picker()
	picker.click(ActionKeys.card(frog))
	assert_null(picker.click(ActionKeys.card(tadpole)), "à sa place, ou sur un autre emplacement")
	var instead: MatchAction = picker.click(ActionKeys.card(tadpole))
	assert_not_null(instead, "recliquer le Têtard : à sa place")
	assert_same(instead.tadpole, tadpole)
	assert_eq(instead.place.slot, 1)
	picker.cancel()
	picker.click(ActionKeys.card(frog))
	assert_null(picker.click(ActionKeys.place(FIRST_PLAYER, FRONT, 2)), "avec ou sans Batramorphose")
	var without: MatchAction = picker.click(ActionKeys.place(FIRST_PLAYER, FRONT, 2))
	assert_not_null(without, "recliquer l'emplacement : sans Batramorphose")
	assert_null(without.tadpole)


func test_a_button_plays_at_once() -> void:
	var action: MatchAction = _picker().click(ActionKeys.END_PHASE_BUTTON)
	assert_not_null(action)
	assert_eq(action.kind, MatchAction.Kind.END_PHASE)


func test_an_imposed_decision_plays_at_once() -> void:
	var swamp := MatchFixture.new(CardIds.SWAMP_TERRAIN)
	swamp.game.start()
	var picker := ActionPicker.new(ActionCatalog.legal_actions(swamp.game, FIRST_PLAYER), swamp.game)
	var action: MatchAction = picker.click(ActionKeys.place(FIRST_PLAYER, FRONT, 0))
	assert_not_null(action)
	assert_eq(action.kind, MatchAction.Kind.SUMMON_TERRAIN_TOKEN)


## Critère T08a : toute action légale se joue à la souris, en cliquant ses éléments, ou dans la liste
## des choix quand plusieurs actions désignent les mêmes éléments.
func test_every_action_of_a_busy_board_can_be_reached_by_clicks() -> void:
	_use_busy_board()
	var actions := ActionCatalog.legal_actions(game, FIRST_PLAYER)
	for action: MatchAction in actions:
		var picker := ActionPicker.new(actions, game)
		var keys: Array[String] = picker.keys_of(action)
		var chosen: MatchAction = null
		for key: String in keys:
			chosen = picker.click(key)
		if chosen == null and not keys.is_empty():
			chosen = picker.click(keys[-1])
		var listed: bool = chosen == null and picker.candidates().has(action)
		assert_true(chosen == action or listed, ActionLabels.of(action, game))


func _picker() -> ActionPicker:
	return ActionPicker.new(ActionCatalog.legal_actions(game, FIRST_PLAYER), game)


## Une capacité de créature qui, par son texte, se jouerait en phase de combat : aucune dans le POC,
## l'action est construite à la main (le sélecteur ne connaît pas les règles).
func _combat_ability(source: CardInstance, target: CardInstance) -> MatchAction:
	var action := MatchAction.new(MatchAction.Kind.ACTIVATE, FIRST_PLAYER)
	action.card = source
	action.targets = EffectTargets.on(target)
	return action


func _use_busy_board() -> void:
	fixture = MatchFixture.new("", [], true)
	game = fixture.game
	first = fixture.first
	second = fixture.second
	game.start()
	first.resources = 6
	for id: String in ["faucon_pelerin", "nid_de_guet", "serres_lacerantes", "repli_dans_le_grand_etang", "eclosion"]:
		fixture.to_hand(first, id)
	fixture.to_hand(first, "grenouille_sentinelle")
	first.discard.append(CardInstance.new(fixture.card("axolotl_regenerant")))
	fixture.put_card(first, "chouette_tacticienne", FRONT, 0)
	fixture.put_card(first, "salamandre_gardienne", FRONT, 1)
	fixture.tadpole(first, BACK, 2)
	fixture.put_card(first, "grappe_d_oeufs_du_grand_etang", BACK, 0)
	fixture.put_card(second, "crapaud_a_peau_toxique", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", BACK, 2)
