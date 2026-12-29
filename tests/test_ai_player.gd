extends GutTest
## L'IA adverse (T09) : elle ne joue que des actions légales, mène un match à son terme, et suit une
## stratégie simple guidée par son objectif.
##
## Comme dans le scénario du POC, les oiseaux sont le premier joueur et les batraciens le second. Les
## mains de départ (des cartes de remplissage) sont vidées : chaque test donne à l'IA ce qu'il veut lui
## voir jouer.

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
## Des parties entières du POC, IA contre IA.
const MATCH_SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
## T43 : le vainqueur et le nombre de tours de chacune de ces parties avant que l'IA apprenne
## l'escarmouche. L'IA du POC ne doit pas changer : mêmes résultats à graines égales.
const MATCH_RESULTS: Array[Array] = [[0, 29], [0, 35], [0, 25], [0, 11], [1, 21], [1, 23], [0, 27], [0, 27]]
## T34 : la seule partie nulle de la relecture, sur le Marécage.
const DRAWN_SEED: int = 5291
## T40 : les parties du Marécage bloquées par la boucle des soins après T39 (71241 : un nul).
const HEALING_LOOP_SEEDS: Array[int] = [1573, 862, 1403, 70633, 70854, 71241, 80730, 81788]
const PEACE_THRESHOLD: int = 3
const CONQUEST_THRESHOLD: int = 7
const PEACE_FROM_OPPONENT_TURN: int = 2

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState
var birds_ai: AiPlayer = AiPlayer.new(FIRST_PLAYER)
var frogs_ai: AiPlayer = AiPlayer.new(SECOND_PLAYER)


func before_each() -> void:
	_use(MatchFixture.new())


# --- Critères du ticket ---------------------------------------------------------------------------


## Critères T09 : l'IA ne fait jamais d'action illégale, et un match IA contre IA se termine toujours.
## Chaque action que choisit l'IA est acceptée par le moteur (sinon play_to_the_end le dit).
## Critère T43 : l'IA du POC ne change pas, ces parties ont le même vainqueur au même tour qu'avant
## (les 1 000 parties de la non-régression se comparent par la simulation).
func test_ai_against_ai_matches_of_the_poc_end_without_any_illegal_action() -> void:
	for index: int in MATCH_SEEDS.size():
		var seed_value: int = MATCH_SEEDS[index]
		var poc: Match = MatchFactory.new().create_poc(seed_value)
		poc.start()
		assert_eq(MatchSimulation.play_to_the_end(poc), "", "graine %d" % seed_value)
		assert_true(poc.state.is_over(), "graine %d : la partie se termine" % seed_value)
		assert_eq_deep(
			[poc.state.winner_index, poc.state.turn_number], MATCH_RESULTS[index]
		)


## T34 : la graine 5291 du Marécage finissait en match nul, à la limite de 200 tours. Les Batraciens
## avaient rempli leur plateau de créatures de portée 1 en ligne arrière, d'où elles n'attaquent pas.
func test_the_poc_match_of_seed_5291_has_a_winner() -> void:
	var poc: Match = MatchFactory.new().create_poc(DRAWN_SEED)
	poc.start()
	assert_eq(MatchSimulation.play_to_the_end(poc), "")
	assert_eq(poc.state.outcome, MatchState.Outcome.VICTORY)


## T40 : les parties bloquées du Marécage après T39, la plus longue un nul à 200 tours (71241). Elles
## finissent en moins de 60 tours, avec un vainqueur.
func test_the_poc_matches_once_blocked_by_the_healing_loop_end_within_60_turns() -> void:
	for seed_value: int in HEALING_LOOP_SEEDS:
		var poc: Match = MatchFactory.new().create_poc(seed_value)
		poc.start()
		assert_eq(MatchSimulation.play_to_the_end(poc), "", "graine %d" % seed_value)
		assert_eq(poc.state.outcome, MatchState.Outcome.VICTORY, "graine %d : un vainqueur" % seed_value)
		assert_lt(poc.state.turn_number, SimulationReport.LONG_GAME_TURNS, "graine %d : moins de 60 tours" % seed_value)


func test_the_ai_only_chooses_among_the_actions_the_engine_offers() -> void:
	var poc: Match = MatchFactory.new().create_poc(MATCH_SEEDS[0])
	poc.start()
	var players: Array[AiPlayer] = [AiPlayer.new(0), AiPlayer.new(1)]
	for _step: int in 200:
		if poc.state.is_over():
			break
		var player_index: int = poc.awaited_player()
		var labels: Array[String] = []
		for action: MatchAction in ActionCatalog.legal_actions(poc, player_index):
			labels.append(ActionLabels.of(action, poc))
		var chosen: MatchAction = players[player_index].choose_action(poc)
		assert_has(labels, ActionLabels.of(chosen, poc))
		assert_null(players[1 - player_index].choose_action(poc), "l'IA qui n'a pas la main ne joue pas")
		assert_true(chosen.perform(poc).ok)


func test_the_ai_plays_nothing_once_the_match_is_over() -> void:
	var poc: Match = MatchFactory.new().create_poc(MATCH_SEEDS[0])
	poc.start()
	MatchSimulation.play_to_the_end(poc)
	assert_null(AiPlayer.new(0).choose_action(poc))
	assert_null(AiPlayer.new(1).choose_action(poc))


## GDD : l'IA ne se sert pas de ce que le moteur révèle de la main du joueur. Deux matchs identiques,
## sauf la main et les ressources de l'adversaire : l'IA joue tout son tour de la même façon.
func test_the_ai_plays_the_same_whatever_the_opponent_holds() -> void:
	var without_answer: Array[String] = _bird_turn_choices(false)
	var with_answers: Array[String] = _bird_turn_choices(true)
	assert_gt(without_answer.size(), 2, "l'IA a joué son tour")
	assert_eq_deep(with_answers, without_answer)


# --- Phase principale -----------------------------------------------------------------------------


func test_the_ai_summons_what_it_can_pay_for_the_most_expensive_first() -> void:
	fixture.to_hand(first, "crecerelle_eclaireuse")
	fixture.to_hand(first, "buse_chasseresse")
	fixture.to_hand(first, "aigle_royal")
	first.resources = 3
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.card.data.id, "buse_chasseresse")
	assert_eq(chosen.place.line, FRONT, "portée 1 : en ligne de front")


func test_the_ai_summons_a_creature_before_an_artifact_of_the_same_cost() -> void:
	fixture.to_hand(first, "autel_des_serres_lacerantes")
	fixture.to_hand(first, "buse_chasseresse")
	first.resources = 3
	assert_eq(birds_ai.choose_action(game).card.data.id, "buse_chasseresse")


func test_the_ai_summons_a_ranged_creature_on_the_back_line() -> void:
	fixture.put(first, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.to_hand(first, "hibou_grand_duc")
	first.resources = 5
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.card.data.id, "hibou_grand_duc")
	assert_eq(chosen.place.line, BACK, "portée 2 : en ligne arrière")


## T34, la graine 5291 : une créature de portée 1 n'attaque jamais depuis la ligne arrière. L'IA ne lui
## donne pas le dernier emplacement libre du plateau, qui resterait plein tant que rien ne meurt.
func test_a_melee_creature_does_not_take_the_last_free_slot_on_the_back_line() -> void:
	_frogs_wall(1)
	fixture.to_hand(first, "axolotl_regenerant")
	first.resources = 4
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE, "l'Axolotl reste en main")


func test_a_melee_creature_still_waits_on_the_back_line_while_the_board_has_room() -> void:
	_frogs_wall(2)
	fixture.to_hand(first, "axolotl_regenerant")
	first.resources = 4
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.place.line, BACK)


## La Rainette coûte moins que l'Axolotl, mais elle attaquera depuis la ligne arrière : la dernière
## place est pour elle.
func test_a_ranged_creature_takes_the_last_free_slot_it_attacks_from() -> void:
	_frogs_wall(1)
	fixture.to_hand(first, "axolotl_regenerant")
	fixture.to_hand(first, "rainette_lanceuse")
	first.resources = 4
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.card.data.id, "rainette_lanceuse", "portée 2 : elle tirera depuis la ligne arrière")


## Détruire un Têtard pour invoquer l'Axolotl depuis la défausse libère l'emplacement qu'il prend.
func test_a_melee_creature_summoned_over_a_tadpole_does_not_fill_the_board() -> void:
	_frogs_wall(2)
	fixture.tadpole(first, BACK, 1)
	_axolotl_in_discard()
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON_FROM_DISCARD)
	assert_true(chosen.perform(game).ok)
	assert_eq(first.board.free_slot_count(), 1, "un emplacement reste libre après l'invocation")


## La règle ne vaut que pour la ligne arrière : en ligne de front, la créature de portée 1 attaque, et
## la dernière place libre du plateau est pour elle.
func test_a_melee_creature_takes_the_last_free_slot_on_the_front_line() -> void:
	_frogs_wall(0)
	first.board.remove(first.board.entity_at(FRONT, 2))
	fixture.to_hand(first, "axolotl_regenerant")
	first.resources = 4
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.place.line, FRONT)


## Le second Axolotl de la graine 5291 : le plateau est plein, un Têtard en ligne arrière. L'Axolotl
## de la défausse ne le remplace pas : le plateau resterait plein, d'une créature de plus qui n'attaque
## pas, et le Têtard ne paierait plus la Batramorphose d'une créature qui tire de loin.
func test_a_melee_creature_does_not_replace_a_tadpole_on_a_full_back_line() -> void:
	_frogs_wall(1)
	fixture.tadpole(first, BACK, 2)
	_axolotl_in_discard()
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE, "l'Axolotl reste en défausse")


## Le même plateau plein, le Têtard en ligne de front : l'Axolotl y attaquera, il le remplace.
func test_a_melee_creature_replaces_a_tadpole_on_a_full_front_line() -> void:
	_frogs_wall(0)
	first.board.remove(first.board.entity_at(FRONT, 2))
	fixture.tadpole(first, FRONT, 2)
	_axolotl_in_discard()
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON_FROM_DISCARD)
	assert_eq(chosen.place.line, FRONT)


## T40, la boucle des soins (graine 71241, un nul à 200 tours) : plateau plein, main pleine, le Hoplite
## de la ligne arrière, d'où il n'attaque pas, est blessé à chaque tour et soigné à chaque tour. La
## Guérisseuse ne le soigne plus : il finira par mourir, et sa place ira à une carte de la main.
func test_with_a_full_board_and_hand_the_ai_does_not_heal_a_creature_that_cannot_attack() -> void:
	var idle_hoplite: CardInstance = _healing_loop(RulesConfig.MAX_HAND_SIZE)
	idle_hoplite.damage = 3
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE, "le Hoplite de derrière reste blessé")


## La même position, une carte de moins en main : la partie n'est pas bloquée, la Guérisseuse soigne.
func test_with_room_in_its_hand_the_ai_heals_the_back_line_hoplite() -> void:
	var idle_hoplite: CardInstance = _healing_loop(RulesConfig.MAX_HAND_SIZE - 1)
	idle_hoplite.damage = 3
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.card.data.id, "pretresse_de_la_couveuse")
	assert_eq(chosen.targets.creature, idle_hoplite)


## Plateau et main pleins, la Guérisseuse soigne encore le Hoplite de la ligne de front, qui attaque.
func test_with_a_full_board_and_hand_the_ai_still_heals_the_front_line_hoplite() -> void:
	var idle_hoplite: CardInstance = _healing_loop(RulesConfig.MAX_HAND_SIZE)
	idle_hoplite.damage = 3
	var front_hoplite: CardInstance = first.board.entity_at(FRONT, 0)
	front_hoplite.damage = 2
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.targets.creature, front_hoplite)


func test_the_ai_ends_its_main_phase_when_nothing_is_worth_playing() -> void:
	fixture.to_hand(first, "aigle_royal")
	first.resources = 1
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


## Une capacité qui engage la créature : elle n'attaquera pas. La Chouette Tacticienne n'amène pas une
## proie à sa propre portée, puisqu'elle ne pourra plus l'attaquer ; elle le fait pour une autre
## créature qui, elle, le pourra.
func test_a_creature_does_not_tap_to_bring_a_target_within_its_own_reach() -> void:
	fixture.put_card(first, "chouette_tacticienne", BACK, 0)
	fixture.put(first, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 5, 5), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 1), BACK, 0)
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


func test_a_creature_taps_to_bring_a_target_within_another_creature_reach() -> void:
	var owl := fixture.put_card(first, "chouette_tacticienne", BACK, 0)
	fixture.put(first, MatchFixture.creature(3, 0, 1), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 5, 5), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 1), BACK, 0)
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.card, owl)
	assert_eq(chosen.targets.creature, prey)


## Seule en ligne de front, la créature adverse que la Chouette ferait reculer reviendrait aussitôt
## (avancée automatique) : l'IA ne s'engage pas pour rien.
func test_a_creature_does_not_move_back_the_only_enemy_front_creature() -> void:
	fixture.put_card(first, "chouette_tacticienne", BACK, 0)
	fixture.put(first, MatchFixture.creature(3, 0, 1, 2), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 2, 1), FRONT, 0)
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


# --- Combat ---------------------------------------------------------------------------------------


func test_the_ai_attacks_the_target_it_can_kill() -> void:
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 1, 2), FRONT, 1)
	_to_combat(FIRST_PLAYER)
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ATTACK)
	assert_eq(chosen.card, bird)
	assert_eq(chosen.target, prey)


func test_the_ai_does_not_attack_when_the_attack_deals_no_damage() -> void:
	fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 3, 5), FRONT, 0)
	_to_combat(FIRST_PLAYER)
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


## Bloquer la Paix adverse : blesser une créature passe avant détruire un artéfact, qui ne compte
## pas pour la Paix. Sans objectif, l'IA préfère l'artéfact.
func test_the_ai_wounds_a_creature_to_break_the_opponent_peace() -> void:
	_use(MatchFixture.new("", _poc_objectives()))
	var wounder := _peace_board()
	_to_combat(FIRST_PLAYER)
	assert_eq(birds_ai.choose_action(game).card, wounder)


func test_without_peace_to_break_the_ai_destroys_the_artifact() -> void:
	var wounder := _peace_board()
	_to_combat(FIRST_PLAYER)
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ATTACK)
	assert_ne(chosen.card, wounder)
	assert_true(chosen.target.data.is_artifact())


## Vol et Piqué : le Chevalier Faucon Pèlerin, en ligne arrière, ne peut rien attaquer ; il passe en ligne de
## front, gagne +2/0, et tue.
func test_a_flyer_changes_line_then_attacks() -> void:
	var falcon := fixture.put_card(first, "faucon_pelerin", BACK, 0)
	fixture.put(first, MatchFixture.creature(0, 0, 1), FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 3, 2), FRONT, 0)
	_to_combat(FIRST_PLAYER)
	var move: MatchAction = birds_ai.choose_action(game)
	assert_eq(move.kind, MatchAction.Kind.CHANGE_LINE)
	assert_eq(move.card, falcon)
	assert_true(move.perform(game).ok)
	fixture.pass_all()
	var attack: MatchAction = birds_ai.choose_action(game)
	assert_eq(attack.kind, MatchAction.Kind.ATTACK)
	assert_eq(attack.card, falcon)
	assert_eq(attack.target, prey)


## Repli dans le Grand-Étang : la créature attaquée, qui serait blessée, recule hors de portée ;
## l'attaque rejouée ne blesserait pas la Salamandre restée devant.
func test_the_ai_answers_an_attack_with_a_retreat_when_its_creature_would_be_wounded() -> void:
	var frog := _attacked_frog("grenouille_sentinelle")
	assert_eq(game.awaited_player(), SECOND_PLAYER, "le défenseur peut répondre")
	var chosen: MatchAction = frogs_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.CAST_SPELL)
	assert_eq(chosen.card.data.id, "repli_dans_le_grand_etang")
	assert_eq(chosen.targets.creature, frog)
	assert_eq(chosen.targets.places[0].line, BACK)


func test_the_ai_keeps_its_retreat_when_the_attack_does_no_harm() -> void:
	_attacked_frog("salamandre_gardienne")
	assert_eq(frogs_ai.choose_action(game).kind, MatchAction.Kind.PASS)


## Hors de portée, la créature n'est plus visée : l'attaque est rejouée sur l'autre Grenouille, qui
## serait blessée tout autant. Reculer ne sauve rien.
func test_the_ai_keeps_its_retreat_when_the_replay_would_wound_another_creature() -> void:
	_attacked_frog("grenouille_sentinelle", "grenouille_sentinelle")
	assert_eq(frogs_ai.choose_action(game).kind, MatchAction.Kind.PASS)


## Seule en ligne de front, la créature qui recule y revient aussitôt (avancée automatique), mais
## garde +0/+2 : l'attaque ne la blesse plus.
func test_the_last_front_creature_retreats_for_the_defense_it_gains() -> void:
	var frog := _attacked_frog("grenouille_sentinelle", "")
	var chosen: MatchAction = frogs_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.CAST_SPELL)
	assert_eq(chosen.targets.creature, frog)
	assert_true(chosen.perform(game).ok)
	fixture.pass_all()
	assert_eq(second.board.line_of(frog), FRONT, "elle est revenue en ligne de front")
	assert_eq(frog.damage, 0, "l'attaque ne l'a pas blessée")


## La ligne arrière avance avec elle : l'attaque rejouée blesserait la Grenouille arrivée devant.
func test_the_last_front_creature_keeps_its_retreat_when_a_creature_behind_would_be_wounded() -> void:
	_attacked_frog("grenouille_sentinelle", "")
	fixture.put_card(second, "grenouille_sentinelle", BACK, 1)
	assert_eq(frogs_ai.choose_action(game).kind, MatchAction.Kind.PASS)


# --- Décisions ------------------------------------------------------------------------------------


## Replay (GDD, Cible qui change pendant une attaque) : le Hibou Grand-Duc, en ligne arrière, visait une
## Grenouille Sentinelle repliée hors de portée. L'IA rejoue l'attaque sur la Grenouille restée devant.
func test_the_ai_replays_its_attack_on_a_creature_it_can_wound() -> void:
	var remaining := _owl_attack_replayed(fixture.card("grenouille_sentinelle"))
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.CHOOSE_NEW_TARGET)
	assert_eq(chosen.target, remaining)


## GDD, Renoncer : la créature restée devant a autant de Défense que le Hibou a d'Attaque. L'attaque
## rejouée ne lui ferait rien : l'IA y renonce.
func test_the_ai_gives_up_a_replay_that_would_wound_nothing() -> void:
	_owl_attack_replayed(MatchFixture.creature(0, 4, 3))
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.PASS)


## L'IA qui veut Contenir l'invasion prend le Têtard du terrain tant qu'elle a de la place. Ici, le
## premier joueur, celui qui a la main au début du match.
func test_the_ai_takes_the_terrain_tadpole_while_its_board_has_room() -> void:
	_use(MatchFixture.new(CardIds.SWAMP_TERRAIN, _first_player_contains()), false)
	game.start()
	assert_eq(game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_eq(AiPlayer.new(FIRST_PLAYER).choose_action(game).kind, MatchAction.Kind.SUMMON_TERRAIN_TOKEN)


## T34 : pour l'envahisseur (Décimer l'ennemi), le Têtard du terrain est une créature inutile (GDD,
## Terrain) : il encombrerait sa ligne arrière. L'IA des Oiseaux le refuse, même plateau vide.
func test_the_invader_ai_refuses_the_terrain_tadpole() -> void:
	_use(MatchFixture.new(CardIds.SWAMP_TERRAIN, _poc_objectives()), false)
	game.start()
	assert_eq(game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.PASS)


func test_the_ai_refuses_the_terrain_tadpole_when_it_would_crowd_its_board() -> void:
	_use(MatchFixture.new(CardIds.SWAMP_TERRAIN, _first_player_contains()), false)
	var free_slots: int = AiWeights.FREE_SLOTS_KEPT
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		fixture.put(first, MatchFixture.creature(0, 0, 1), FRONT, slot)
	for slot: int in RulesConfig.SLOTS_PER_LINE - free_slots:
		fixture.put(first, MatchFixture.creature(0, 0, 1), BACK, slot)
	game.start()
	assert_eq(game.awaited_decision(), MatchState.Decision.TERRAIN_TOKEN)
	assert_eq(AiPlayer.new(FIRST_PLAYER).choose_action(game).kind, MatchAction.Kind.PASS)


func test_the_ai_discards_its_cheapest_card_down_to_the_hand_limit() -> void:
	for _index: int in RulesConfig.MAX_HAND_SIZE:
		fixture.to_hand(first, "aigle_royal")
	var cheapest := fixture.to_hand(first, "crecerelle_eclaireuse")
	_to_combat(FIRST_PLAYER)
	game.end_phase(FIRST_PLAYER)
	fixture.pass_all()
	assert_eq(game.awaited_decision(), MatchState.Decision.HAND_DISCARD)
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.DISCARD_FOR_HAND_LIMIT)
	assert_eq(chosen.card, cheapest)


## Bubos, Grand-Duc Stratège : les cartes que l'IA pourra payer à son prochain tour sur le dessus, la plus
## chère d'abord, puis celle qu'elle ne pourra pas payer.
func test_the_ai_puts_back_on_top_the_cards_it_can_pay_for_next_turn() -> void:
	_use(MatchFixture.new("", [], true), false)
	first.swap_commanders()
	game.start()
	_clear_hands()
	var top_three: Array[CardInstance] = []
	for id: String in ["aigle_royal", "crecerelle_eclaireuse", "buse_chasseresse"]:
		var card := CardInstance.new(fixture.card(id))
		first.deck.append(card)
		top_three.append(card)
	first.max_resources = 3
	var no_target: EffectTargets = game.valid_commander_targets(FIRST_PLAYER, FRONT)[0]
	assert_true(game.activate_commander(FIRST_PLAYER, FRONT, no_target).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.PUT_BACK_ON_DECK)
	var expected: Array[CardInstance] = [top_three[2], top_three[1], top_three[0]]
	assert_eq_deep(chosen.order, expected)


# --- Commandants ----------------------------------------------------------------------------------


## Torita, Shogun Kaeru en ligne arrière renforce les Batraciens en jeu : avec des Batraciens, les
## batraciens échangent leurs commandants.
func test_the_frogs_swap_their_commanders_to_boost_their_batrachians() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	fixture.end_turn()
	_clear_hands()
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	_to_combat(SECOND_PLAYER)
	assert_eq(frogs_ai.choose_action(game).kind, MatchAction.Kind.SWAP_COMMANDERS)


## Activer ses deux commandants en phase principale les engagerait tous les deux : ils ne pourraient
## plus échanger leur position en combat. Les batraciens activent le Shogun, mais gardent la
## Prêtresse dégagée pour envoyer le Shogun à l'arrière (T11).
func test_the_frogs_keep_a_commander_untapped_to_swap_them_in_combat() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	fixture.end_turn()
	_clear_hands()
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		fixture.put_card(second, "grenouille_sentinelle", FRONT, slot)
	var activations: int = _play_main_phase(frogs_ai, SECOND_PLAYER)
	assert_eq(activations, 1, "un seul commandant engagé")
	assert_true(second.front_commander.tapped, "le Shogun a créé son Têtard")
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	assert_eq(frogs_ai.choose_action(game).kind, MatchAction.Kind.SWAP_COMMANDERS)


## Les oiseaux ne gagnent rien à échanger leurs commandants : ils activent les deux.
func test_the_birds_use_both_commanders_when_a_swap_would_gain_nothing() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	_clear_hands()
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 3, 4), FRONT, 0)
	assert_eq(_play_main_phase(birds_ai, FIRST_PLAYER), 2)
	assert_true(first.front_commander.tapped and first.back_commander.tapped)


## Un échange qui ne vaut rien ne rend pas utile l'activation d'un commandant : le Eprex, Seigneur des Serres
## suffit pour tuer, le Grand-Duc reste dégagé.
func test_a_bad_swap_does_not_make_a_useless_commander_worth_activating() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	_clear_hands()
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 4), FRONT, 0)
	assert_eq(_play_main_phase(birds_ai, FIRST_PLAYER), 1)
	assert_true(first.front_commander.tapped, "Eprex, Seigneur des Serres : +1/0, de quoi tuer")
	assert_false(first.back_commander.tapped)


func test_the_birds_keep_their_commanders_in_place() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	_clear_hands()
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	_to_combat(FIRST_PLAYER)
	for _step: int in MatchFixture.MAX_STEPS:
		if game.state.phase != MatchState.Phase.COMBAT:
			break
		var chosen: MatchAction = birds_ai.choose_action(game)
		assert_ne(chosen.kind, MatchAction.Kind.SWAP_COMMANDERS)
		chosen.perform(game)
		fixture.pass_all()


func test_the_ai_activates_a_commander_that_helps_an_attack() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	_clear_hands()
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 4), FRONT, 0)
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE_COMMANDER)
	assert_eq(chosen.commander_line, FRONT, "Eprex, Seigneur des Serres : +1/0, de quoi tuer")
	assert_eq(chosen.targets.creature, bird)


# --- Cartes et IA de T34 --------------------------------------------------------------------------


## T34 : l'IA cumule ses bonus. Face à un mur à 6 de Défense, l'Attaque 5 de son Oiseau ne blesse pas ;
## Eprex (+1) seul ne suffit pas, Bubos (−1 de Défense) seul non plus, mais les deux ensemble, si.
func test_the_birds_combine_eprex_and_bubos_to_wound_a_6_defense_wall() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	_clear_hands()
	var bird := fixture.put(first, MatchFixture.creature(5, 0, 9, 1, "Oiseau"), FRONT, 0)
	var wall := fixture.put(second, MatchFixture.creature(0, 6, 9), FRONT, 0)
	assert_eq(_play_main_phase(birds_ai, FIRST_PLAYER), 2, "les deux commandants")
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	var attack: MatchAction = birds_ai.choose_action(game)
	assert_eq(attack.kind, MatchAction.Kind.ATTACK)
	assert_eq(attack.card, bird)
	assert_true(attack.perform(game).ok)
	fixture.pass_all()
	assert_eq(wall.damage, (5 + 1) - (6 - 1))


## Un bonus que rien ne peut compléter ce tour ne vaut toujours rien : l'IA ne l'engage pas.
func test_the_birds_keep_their_bonuses_when_even_all_together_would_not_wound() -> void:
	_use(MatchFixture.new("", [], true), false)
	game.start()
	_clear_hands()
	fixture.put(first, MatchFixture.creature(4, 0, 9, 1, "Oiseau"), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 6, 9), FRONT, 0)
	assert_eq(_play_main_phase(birds_ai, FIRST_PLAYER), 0)


## Curée : l'IA la lance dès que l'un de ses Oiseaux peut blesser ce tour.
func test_the_ai_casts_the_quarry_when_a_bird_can_wound() -> void:
	fixture.put(first, MatchFixture.creature(3, 0, 9, 1, "Oiseau"), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 1, 9), FRONT, 0)
	var quarry := fixture.to_hand(first, "curee")
	first.resources = quarry.data.cost
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.CAST_SPELL)
	assert_eq(chosen.card, quarry)


func test_the_ai_keeps_the_quarry_when_no_bird_can_wound() -> void:
	fixture.put(first, MatchFixture.creature(1, 0, 9, 1, "Oiseau"), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 3, 9), FRONT, 0)
	var quarry := fixture.to_hand(first, "curee")
	first.resources = quarry.data.cost
	assert_eq(birds_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


## Curée et Buse Chasseresse : l'IA compte leurs dégâts de plus dans ses attaques.
func test_the_ai_counts_the_extra_damage_of_the_quarry_and_the_buzzard() -> void:
	var buzzard := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var wounded := fixture.put(second, MatchFixture.creature(0, 1, 9), FRONT, 0)
	wounded.damage = 1
	var view := AiView.new(game, FIRST_PLAYER)
	assert_eq(view.attack_damage(buzzard, wounded), (3 - 1) + 1, "la Buse")
	first.resources = RulesConfig.MAX_RESOURCES
	assert_true(game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee")).ok)
	fixture.pass_all()
	assert_eq(view.attack_damage(buzzard, wounded), (3 - 1) + 1 + 1, "la Buse et Curée")


## Crécerelle Éclaireuse : elle s'engage pour qu'un autre Oiseau blesse la créature visée.
func test_the_kestrel_taps_so_that_another_bird_wounds() -> void:
	var kestrel := fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 0)
	fixture.put(first, MatchFixture.creature(4, 0, 9, 1, "Oiseau"), FRONT, 1)
	var target := fixture.put(second, MatchFixture.creature(0, 4, 9), FRONT, 0)
	var chosen: MatchAction = birds_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.card, kestrel)
	assert_eq(chosen.targets.creature, target)


## Magicienne Rainette : elle s'engage pour tuer un Oiseau à 1 PV que son attaque (2) ne blesserait pas.
func test_the_tree_frog_taps_to_kill_a_1_hp_bird_its_attack_would_not_wound() -> void:
	fixture.end_turn()
	_clear_hands()
	var tree_frog := fixture.put_card(second, "rainette_lanceuse", BACK, 0)
	fixture.put(second, MatchFixture.creature(0, 3, 3), FRONT, 0)
	var bird := fixture.put(first, MatchFixture.creature(2, 3, 1, 1, "Oiseau"), FRONT, 0)
	var chosen: MatchAction = frogs_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.card, tree_frog)
	assert_eq(chosen.targets.creature, bird)


## Si son attaque tue aussi bien, elle garde sa capacité et attaquera.
func test_the_tree_frog_attacks_rather_than_taps_when_its_attack_kills_as_well() -> void:
	fixture.end_turn()
	_clear_hands()
	fixture.put_card(second, "rainette_lanceuse", BACK, 0)
	fixture.put(second, MatchFixture.creature(0, 3, 3), FRONT, 0)
	fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 0)
	assert_eq(frogs_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


# --- Outils ---------------------------------------------------------------------------------------


## Le plateau de la graine 5291 (T34), au premier joueur : deux Guérisseuses et un Hoplite devant, un
## Hoplite derrière, puis des Salamandres Gardien jusqu'à ne laisser que `free_back_slots` emplacements
## libres en ligne arrière.
func _frogs_wall(free_back_slots: int) -> void:
	fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 0)
	fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 1)
	fixture.put_card(first, "crapaud_buffle", FRONT, 2)
	for slot: int in RulesConfig.SLOTS_PER_LINE - free_back_slots:
		fixture.put_card(first, "crapaud_buffle" if slot == 0 else "salamandre_gardienne", BACK, slot)


## Le plateau de la graine 71241 (T40), au premier joueur, plein : un Hoplite et deux Guérisseuses devant,
## un Troubadour, un Hoplite et une Grappe d'Œufs derrière ; `hand_size` cartes en main, toutes des
## créatures, et de quoi les payer. Renvoie le Hoplite de la ligne arrière.
func _healing_loop(hand_size: int) -> CardInstance:
	fixture.put_card(first, "crapaud_buffle", FRONT, 0)
	fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 1)
	fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 2)
	fixture.put_card(first, "troubadour_batracien", BACK, 0)
	var idle_hoplite: CardInstance = fixture.put_card(first, "crapaud_buffle", BACK, 1)
	fixture.put_card(first, "grappe_d_oeufs_du_grand_etang", BACK, 2)
	var hand: Array[String] = [
		"dendrobate", "salamandre_gardienne", "grande_salamandre_ancestrale", "axolotl_regenerant"
	]
	for index: int in hand_size:
		fixture.to_hand(first, hand[index % hand.size()])
	first.resources = RulesConfig.MAX_RESOURCES
	return idle_hoplite


## Un Axolotl Régénérant dans la défausse du premier joueur : il s'invoque en détruisant un Têtard,
## sans payer de ressources.
func _axolotl_in_discard() -> void:
	first.discard.append(CardInstance.new(fixture.card("axolotl_regenerant")))


## `started` : le match commence (les oiseaux en phase principale) et les mains sont vidées.
func _use(match_fixture: MatchFixture, started: bool = true) -> void:
	fixture = match_fixture
	game = fixture.game
	first = fixture.first
	second = fixture.second
	if started:
		game.start()
		_clear_hands()


func _clear_hands() -> void:
	first.hand.clear()
	second.hand.clear()


## L'IA joue sa phase principale jusqu'au combat ; l'adversaire passe. Renvoie le nombre de
## commandants qu'elle a activés.
func _play_main_phase(ai: AiPlayer, player_index: int) -> int:
	var activations: int = 0
	for _step: int in MatchFixture.MAX_STEPS:
		if game.state.phase != MatchState.Phase.MAIN or game.state.is_over():
			break
		if game.awaited_player() != player_index:
			game.pass_priority(game.awaited_player())
			continue
		var chosen: MatchAction = ai.choose_action(game)
		if chosen.kind == MatchAction.Kind.ACTIVATE_COMMANDER:
			activations += 1
		assert_true(chosen.perform(game).ok)
	fixture.pass_all()
	return activations


## Le joueur actif termine sa phase principale ; les fenêtres de phase sont passées.
func _to_combat(player_index: int) -> void:
	assert_true(game.end_phase(player_index).ok)
	fixture.pass_all()


func _poc_objectives() -> Array[ObjectiveData]:
	var objectives: Array[ObjectiveData] = [null, null]
	objectives[SECOND_PLAYER] = _objective(
		CardIds.CONTAIN_INVASION_OBJECTIVE, PEACE_THRESHOLD, PEACE_FROM_OPPONENT_TURN
	)
	objectives[FIRST_PLAYER] = _objective(CardIds.DECIMATE_OBJECTIVE, CONQUEST_THRESHOLD, 0)
	return objectives


## Les objectifs du POC, inversés : le premier joueur veut Contenir l'invasion.
func _first_player_contains() -> Array[ObjectiveData]:
	var objectives: Array[ObjectiveData] = [null, null]
	objectives[FIRST_PLAYER] = _objective(
		CardIds.CONTAIN_INVASION_OBJECTIVE, PEACE_THRESHOLD, PEACE_FROM_OPPONENT_TURN
	)
	objectives[SECOND_PLAYER] = _objective(CardIds.DECIMATE_OBJECTIVE, CONQUEST_THRESHOLD, 0)
	return objectives


func _objective(type: String, threshold: int, from_opponent_turn: int) -> ObjectiveData:
	var data := ObjectiveData.new()
	data.type = type
	data.threshold = threshold
	data.from_opponent_turn = from_opponent_turn
	return data


## Un oiseau de front peut blesser une créature sans la tuer ; un oiseau de portée 2 peut détruire un
## artéfact de la ligne arrière. Renvoie le premier.
func _peace_board() -> CardInstance:
	var wounder := fixture.put(first, MatchFixture.creature(3, 0, 5), FRONT, 0)
	fixture.put(first, MatchFixture.creature(3, 0, 5, 2), FRONT, 1)
	fixture.put(second, MatchFixture.creature(0, 2, 5), FRONT, 0)
	fixture.put(second, MatchFixture.artifact(0, 1), BACK, 0)
	return wounder


## Une Buse attaque la créature `id` des batraciens, en ligne de front avec la créature `beside`
## (aucune si vide) ; ils ont Repli dans le Grand-Étang en main, et de quoi le lancer. Renvoie la
## créature attaquée. Par défaut, à côté : le Soldat Salamandre Ancestrale, que la Buse (Attaque 3) ne
## blesse pas (Défense 3) et qui ne doit pas être attaqué en priorité (T39 : la Salamandre Gardien, si).
func _attacked_frog(id: String, beside: String = "grande_salamandre_ancestrale") -> CardInstance:
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var frog := fixture.put_card(second, id, FRONT, 0)
	if beside != "":
		fixture.put_card(second, beside, FRONT, 1)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	second.resources = 1
	_to_combat(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, bird, frog).ok)
	return frog


## Le Hibou Grand-Duc (Attaque 4, portée 2), en arrière 2, attaque une Grenouille Sentinelle en front 3,
## qui se replie en arrière 3 ; `remaining` reste en front 1, à portée. Renvoie cette créature.
func _owl_attack_replayed(remaining: CardData) -> CardInstance:
	var owl := fixture.put_card(first, "hibou_grand_duc", BACK, 1)
	var other := fixture.put(second, remaining, FRONT, 0)
	var target := fixture.put_card(second, "grenouille_sentinelle", FRONT, 2)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	second.resources = 2
	_to_combat(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, owl, target).ok)
	assert_true(game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(target, BoardPlace.new(BACK, 2))).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	return other


## Les actions que l'IA des oiseaux choisit pendant tout son premier tour, sur un plateau fixe. Avec
## `opponent_has_answers`, les batraciens ont une main pleine de sorts rapides et de quoi les lancer :
## le moteur les attend après chaque action, et ils passent.
func _bird_turn_choices(opponent_has_answers: bool) -> Array[String]:
	_use(MatchFixture.new())
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	fixture.to_hand(first, "crecerelle_eclaireuse")
	fixture.to_hand(first, "cri_de_chasse")
	first.resources = 2
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "crapaud_a_peau_toxique", FRONT, 1)
	if opponent_has_answers:
		for _index: int in RulesConfig.MAX_HAND_SIZE:
			fixture.to_hand(second, "repli_dans_le_grand_etang")
		second.resources = RulesConfig.MAX_RESOURCES
	var choices: Array[String] = []
	for _step: int in MatchFixture.MAX_STEPS:
		if game.state.active_player_index != FIRST_PLAYER or game.state.is_over():
			break
		if game.awaited_player() != FIRST_PLAYER:
			game.pass_priority(game.awaited_player())
			continue
		var chosen: MatchAction = birds_ai.choose_action(game)
		choices.append(ActionLabels.of(chosen, game))
		assert_true(chosen.perform(game).ok)
	return choices
