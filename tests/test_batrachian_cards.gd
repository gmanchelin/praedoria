extends GutTest
## Les effets des cartes du Peuple du Grand-Étang (T05b). Brume du Marais et Repli dans le Grand-Étang sont
## testés avec les sorts et les réponses (T05a).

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
	first.resources = 10
	second.resources = 10


# --- Axolotl Régénérant ---------------------------------------------------------------------------


func test_the_axolotl_heals_1_hp_at_the_end_of_your_turn_only() -> void:
	var axolotl := fixture.put_card(first, "axolotl_regenerant", FRONT, 0)
	axolotl.damage = 2
	fixture.end_turn()
	assert_eq(axolotl.damage, 1, "fin de son tour")
	fixture.end_turn()
	assert_eq(axolotl.damage, 1, "pas à la fin du tour adverse")


## Décision de Gabriel : le poison frappe en premier. À 1 PV, l'Axolotl empoisonné meurt avant de
## récupérer son PV.
func test_the_poison_strikes_before_the_axolotl_heals() -> void:
	var axolotl := fixture.put_card(first, "axolotl_regenerant", FRONT, 0)
	axolotl.damage = 2
	axolotl.poisoned = true
	var causes: Array[MatchEvents.DestructionCause] = []
	game.events.entity_destroyed.connect(
		func(_p: int, _e: CardInstance, cause: MatchEvents.DestructionCause) -> void: causes.append(cause)
	)
	fixture.end_turn()
	assert_true(first.discard.has(axolotl))
	assert_eq_deep(causes, [MatchEvents.DestructionCause.POISON])


func test_a_poisoned_axolotl_with_hp_to_spare_heals_after_the_poison() -> void:
	var axolotl := fixture.put_card(first, "axolotl_regenerant", FRONT, 0)
	axolotl.damage = 1
	axolotl.poisoned = true
	fixture.end_turn()
	assert_eq(axolotl.damage, 1, "1 dégât de poison, puis +1 PV")


func test_the_axolotl_is_summoned_from_the_discard_by_destroying_a_tadpole() -> void:
	var axolotl := _to_discard(first, "axolotl_regenerant")
	var tadpole := fixture.tadpole(first, FRONT, 0)
	first.resources = 0
	var order: Array[String] = []
	game.events.entity_destroyed.connect(
		func(_p: int, _e: CardInstance, cause: MatchEvents.DestructionCause) -> void:
			order.append("Têtard détruit (coût)" if cause == MatchEvents.DestructionCause.COST else "?")
	)
	game.events.card_left_discard.connect(func(_p: int, _c: CardInstance) -> void: order.append("défausse"))
	game.events.entity_summoned.connect(
		func(_p: int, _e: CardInstance, _l: Board.Line, _s: int) -> void: order.append("invoqué")
	)
	var result := game.summon_from_discard(FIRST_PLAYER, axolotl, FRONT, 0, tadpole)
	assert_true(result.ok, result.reason)
	assert_eq(first.board.entity_at(FRONT, 0), axolotl, "sur l'emplacement libéré par le Têtard")
	assert_false(first.discard.has(axolotl))
	assert_eq(first.resources, 0, "sans payer de ressources")
	assert_eq_deep(order, ["Têtard détruit (coût)", "défausse", "invoqué"])


func test_summoning_the_axolotl_from_the_discard_needs_one_of_your_tadpoles() -> void:
	var axolotl := _to_discard(first, "axolotl_regenerant")
	fixture.put_card(first, "grenouille_sentinelle", FRONT, 0)
	var enemy_tadpole := fixture.tadpole(second, FRONT, 0)
	var reason: String = "Pour l'invoquer depuis la défausse, détruisez l'un de vos jetons Têtard en jeu."
	_assert_refused(game.summon_from_discard(FIRST_PLAYER, axolotl, FRONT, 1, null), reason)
	_assert_refused(game.summon_from_discard(FIRST_PLAYER, axolotl, FRONT, 1, enemy_tadpole), reason)


func test_only_the_axolotl_is_summoned_from_the_discard() -> void:
	var frog := _to_discard(first, "grenouille_sentinelle")
	var axolotl_in_hand := fixture.to_hand(first, "axolotl_regenerant")
	var tadpole := fixture.tadpole(first, FRONT, 0)
	_assert_refused(
		game.summon_from_discard(FIRST_PLAYER, frog, FRONT, 0, tadpole), "Cette carte ne s'invoque pas depuis la défausse."
	)
	_assert_refused(
		game.summon_from_discard(FIRST_PLAYER, axolotl_in_hand, FRONT, 0, tadpole),
		"Cette carte n'est pas dans votre défausse."
	)


func test_after_a_summon_from_the_discard_the_opponent_may_cast_a_fast_spell() -> void:
	var axolotl := _to_discard(first, "axolotl_regenerant")
	var tadpole := fixture.tadpole(first, FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.to_hand(second, "repli_dans_le_grand_etang")
	game.summon_from_discard(FIRST_PLAYER, axolotl, FRONT, 0, tadpole)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), SECOND_PLAYER)


func test_the_axolotl_is_summoned_from_the_discard_only_in_the_main_phase() -> void:
	var axolotl := _to_discard(first, "axolotl_regenerant")
	var tadpole := fixture.tadpole(first, FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.summon_from_discard(FIRST_PLAYER, axolotl, FRONT, 0, tadpole), "On n'invoque que pendant sa phase principale."
	)


# --- Troubadour Batracien -------------------------------------------------------------------------


## T39 : « Engager : engagez une créature adverse jusqu'à la fin du prochain tour. » Elle ne coûte plus
## de PV.
func test_the_troubadour_taps_an_enemy_creature_until_the_end_of_the_next_turn() -> void:
	var troubadour := fixture.put_card(first, "troubadour_batracien", FRONT, 0)
	var enemy := fixture.put(second, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var damaged: Array[CardInstance] = []
	game.events.damage_dealt.connect(
		func(_p: int, target: CardInstance, _a: int, _s: CardInstance, _k: MatchEvents.DamageKind, _d: int) -> void:
			damaged.append(target)
	)
	assert_true(game.activate(FIRST_PLAYER, troubadour, EffectTargets.on(enemy)).ok)
	assert_eq(troubadour.damage, 0, "plus de PV à payer")
	assert_true(damaged.is_empty(), "aucun dégât")
	assert_true(troubadour.tapped)
	assert_true(enemy.tapped)
	fixture.end_turn()
	assert_true(enemy.tapped, "engagée pendant tout le tour suivant")
	fixture.end_turn()
	fixture.end_turn()
	assert_false(enemy.tapped)


## T39 : à 1 PV, il s'engage sans mourir.
func test_the_troubadour_at_1_hp_survives_its_ability() -> void:
	var troubadour := fixture.put_card(first, "troubadour_batracien", FRONT, 0)
	troubadour.damage = game.max_hp_of(troubadour) - 1
	var enemy := fixture.put(second, MatchFixture.creature(1, 0, 5), FRONT, 0)
	assert_true(game.activate(FIRST_PLAYER, troubadour, EffectTargets.on(enemy)).ok)
	assert_true(first.board.entities().has(troubadour), "toujours en jeu")
	assert_eq(game.remaining_hp_of(troubadour), 1)
	assert_true(enemy.tapped)


# --- Guérisseuse de la Couveuse ---------------------------------------------------------------------


func test_the_priestess_heals_3_hp_to_one_of_your_creatures() -> void:
	var priestess := fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 0)
	var wounded := fixture.put(first, MatchFixture.creature(0, 0, 9), FRONT, 1)
	wounded.damage = 5
	var healed: Array[int] = []
	game.events.entity_healed.connect(func(_p: int, _e: CardInstance, amount: int) -> void: healed.append(amount))
	assert_true(game.activate(FIRST_PLAYER, priestess, EffectTargets.on(wounded)).ok)
	assert_eq(wounded.damage, 2)
	assert_eq_deep(healed, [3])


func test_healing_never_goes_above_the_hp_of_the_creature() -> void:
	var priestess := fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 0)
	var wounded := fixture.put(first, MatchFixture.creature(0, 0, 9), FRONT, 1)
	wounded.damage = 1
	game.activate(FIRST_PLAYER, priestess, EffectTargets.on(wounded))
	assert_eq(wounded.damage, 0)


func test_the_priestess_heals_only_your_own_creatures() -> void:
	var priestess := fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 0)
	var enemy := fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 0)
	enemy.damage = 1
	_assert_refused(game.activate(FIRST_PLAYER, priestess, EffectTargets.on(enemy)), "Ciblez l'une de vos créatures.")


## T38, GDD, Combat : un soin ne cible qu'une créature blessée. La Guérisseuse ne s'engage pas pour rien.
func test_the_priestess_does_not_heal_a_creature_that_lost_no_hp() -> void:
	var priestess := fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 0)
	var unhurt := fixture.put(first, MatchFixture.creature(0, 0, 9), FRONT, 1)
	_assert_refused(
		game.activate(FIRST_PLAYER, priestess, EffectTargets.on(unhurt)), "Cette créature n'a perdu aucun PV."
	)
	assert_false(priestess.tapped)


## T38 : ses cibles sont vos créatures blessées, elle-même comprise ; sans créature blessée, sa capacité
## n'est pas proposée, ni au joueur ni à l'IA (ActionCatalog).
func test_the_priestess_is_offered_only_when_one_of_your_creatures_is_wounded() -> void:
	var priestess := fixture.put_card(first, "pretresse_de_la_couveuse", FRONT, 0)
	var unhurt := fixture.put(first, MatchFixture.creature(0, 0, 9), FRONT, 1)
	var enemy := fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 0)
	enemy.damage = 2
	assert_true(game.valid_ability_targets(FIRST_PLAYER, priestess).is_empty(), "personne de blessé chez vous")
	assert_false(_offers_ability(priestess))
	unhurt.damage = 1
	var targets: Array[EffectTargets] = game.valid_ability_targets(FIRST_PLAYER, priestess)
	assert_eq(targets.size(), 1)
	assert_same(targets[0].creature, unhurt)
	assert_true(_offers_ability(priestess))
	unhurt.damage = 0
	priestess.damage = 1
	assert_same(game.valid_ability_targets(FIRST_PLAYER, priestess)[0].creature, priestess, "elle-même")


# --- Hoplite Crapaud-Buffle -------------------------------------------------------------------------------


func test_an_attacker_that_can_reach_the_buffalo_toad_must_target_it() -> void:
	var buffalo := fixture.put_card(second, "crapaud_buffle", FRONT, 0)
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, frog), "Hoplite Crapaud-Buffle doit être attaqué en priorité : il est à portée."
	)
	assert_true(game.attack(FIRST_PLAYER, attacker, buffalo).ok)


## GDD : une créature qui peut l'attaquer n'est pas obligée d'attaquer.
func test_the_buffalo_toad_does_not_force_anyone_to_attack() -> void:
	fixture.put_card(second, "crapaud_buffle", FRONT, 0)
	fixture.put(first, MatchFixture.creature(5, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.end_phase(FIRST_PLAYER).ok)


func test_a_buffalo_toad_out_of_range_does_not_constrain_the_attack() -> void:
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	fixture.put_card(second, "crapaud_buffle", BACK, 0)
	var frog := second.board.entity_at(FRONT, 0)
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, attacker, frog).ok, "portée 1 : la ligne arrière est hors d'atteinte")


## Au replay aussi, la nouvelle cible doit être le Hoplite Crapaud-Buffle s'il est à portée.
func test_a_replay_must_target_the_buffalo_toad_brought_on_the_targeted_line() -> void:
	var target := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var buffalo := fixture.put_card(second, "crapaud_buffle", BACK, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	var attacker := fixture.put(first, MatchFixture.creature(9, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, target)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(buffalo, BoardPlace.new(FRONT, 1)))
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)
	_assert_refused(
		game.choose_new_target(FIRST_PLAYER, target), "Hoplite Crapaud-Buffle doit être attaqué en priorité : il est à portée."
	)
	assert_true(game.choose_new_target(FIRST_PLAYER, buffalo).ok)


# --- Salamandre Gardien ---------------------------------------------------------------------------


## T39 : la Salamandre Gardien porte la phrase du Hoplite Crapaud-Buffle.
func test_an_attacker_that_can_reach_the_guardian_salamander_must_target_it() -> void:
	var guardian := fixture.put_card(second, "salamandre_gardienne", FRONT, 0)
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	var attacker := fixture.put(first, MatchFixture.creature(5, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.attack(FIRST_PLAYER, attacker, frog), "Salamandre Gardien doit être attaqué en priorité : il est à portée."
	)
	assert_true(game.attack(FIRST_PLAYER, attacker, guardian).ok)


## Question T39 (option par défaut) : un Hoplite et une Salamandre Gardien à portée, l'attaquant choisit
## lequel il attaque ; les autres créatures restent protégées.
func test_with_the_buffalo_toad_and_the_guardian_in_reach_the_attacker_chooses() -> void:
	var buffalo := fixture.put_card(second, "crapaud_buffle", FRONT, 0)
	var guardian := fixture.put_card(second, "salamandre_gardienne", FRONT, 1)
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 2)
	var attacker := fixture.put(first, MatchFixture.creature(9, 0, 9), FRONT, 0)
	var other := fixture.put(first, MatchFixture.creature(9, 0, 9), FRONT, 1)
	game.end_phase(FIRST_PLAYER)
	assert_false(game.attack(FIRST_PLAYER, attacker, frog).ok, "ni l'un ni l'autre n'est visé")
	assert_true(game.attack(FIRST_PLAYER, attacker, guardian).ok, "la Salamandre Gardien")
	fixture.pass_all()
	assert_true(game.attack(FIRST_PLAYER, other, buffalo).ok, "ou le Hoplite")


## L'IA des Oiseaux suit la même règle : seules les créatures à priorité sont ses cibles.
func test_the_ai_only_sees_the_priority_creatures_in_reach() -> void:
	var buffalo := fixture.put_card(second, "crapaud_buffle", FRONT, 0)
	var guardian := fixture.put_card(second, "salamandre_gardienne", FRONT, 1)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 2)
	var attacker := fixture.put(first, MatchFixture.creature(9, 0, 9), FRONT, 0)
	var view := AiView.new(game, FIRST_PLAYER)
	var targets: Array[CardInstance] = view.reachable_targets(attacker, FRONT)
	assert_eq(targets.size(), 2)
	assert_true(targets.has(buffalo) and targets.has(guardian))


# --- Soldat Salamandre Ancestrale -----------------------------------------------------------------


## T34 : +1/0 au lieu de +0/+1, pour ne plus s'empiler sur la Défense du Hoplite Crapaud-Buffle.
func test_the_ancestral_salamander_gives_1_0_to_your_other_batrachians() -> void:
	var ancestral := fixture.put_card(first, "grande_salamandre_ancestrale", FRONT, 0)
	var frog := fixture.put_card(first, "grenouille_sentinelle", FRONT, 1)
	var tadpole := fixture.tadpole(first, FRONT, 2)
	var enemy_frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	assert_eq(game.attack_of(frog), 2, "1 + 1")
	assert_eq(game.defense_of(frog), 2, "aucune Défense de plus")
	assert_eq(game.attack_of(ancestral), 4, "pas elle-même")
	assert_eq(game.attack_of(tadpole), 0, "un Têtard est un Bébé Batracien")
	assert_eq(game.attack_of(enemy_frog), 1, "pas les Batraciens adverses")


func test_the_ancestral_salamander_announces_the_stat_changes_of_your_other_entities() -> void:
	var frog := fixture.put_card(first, "grenouille_sentinelle", FRONT, 0)
	var ancestral := fixture.to_hand(first, "grande_salamandre_ancestrale")
	var changed: Array[CardInstance] = []
	game.events.entity_stats_changed.connect(func(_p: int, entity: CardInstance) -> void: changed.append(entity))
	assert_true(game.summon(FIRST_PLAYER, ancestral, FRONT, 1).ok)
	assert_eq_deep(changed, [frog])
	ancestral.damage = 5
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(ancestral))
	# À son arrivée, puis à son départ.
	assert_eq_deep(changed, [frog, frog])


func test_the_ancestral_salamander_bonus_ends_when_it_leaves_play() -> void:
	var ancestral := fixture.put_card(first, "grande_salamandre_ancestrale", FRONT, 0)
	var frog := fixture.put_card(first, "grenouille_sentinelle", FRONT, 1)
	ancestral.damage = 5
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(ancestral))
	assert_false(first.board.contains(ancestral))
	assert_eq(game.attack_of(frog), 1)


# --- Grappe d'Œufs du Grand-Étang -----------------------------------------------------------------


func test_the_egg_cluster_taps_to_create_a_tadpole() -> void:
	var cluster := fixture.put_card(first, "grappe_d_oeufs_du_grand_etang", BACK, 0)
	var places: Array[BoardPlace] = [BoardPlace.new(FRONT, 1)]
	assert_true(game.activate(FIRST_PLAYER, cluster, EffectTargets.at(places)).ok)
	var token: CardInstance = first.board.entity_at(FRONT, 1)
	assert_not_null(token)
	assert_eq(token.data.id, CardIds.TADPOLE_TOKEN)
	assert_true(cluster.tapped)


## Critère T05b : la Grappe d'Œufs ne peut pas s'engager si le plateau est plein.
func test_the_egg_cluster_cannot_tap_when_the_board_is_full() -> void:
	var cluster := fixture.put_card(first, "grappe_d_oeufs_du_grand_etang", BACK, 0)
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		fixture.put(first, MatchFixture.creature(0, 0, 1), FRONT, slot)
	for slot: int in [1, 2]:
		fixture.put(first, MatchFixture.creature(0, 0, 1), BACK, slot)
	_assert_refused(
		game.activate(FIRST_PLAYER, cluster, EffectTargets.none()), "Il faut 1 emplacement(s) libre(s) sur votre plateau."
	)
	assert_false(cluster.tapped)
	assert_true(game.valid_ability_targets(FIRST_PLAYER, cluster).is_empty())


# --- Palissade de Roseaux -------------------------------------------------------------------------


func test_the_reed_palisade_gives_0_2_until_the_end_of_the_opponent_turn() -> void:
	var palisade := fixture.put_card(first, "palissade_de_roseaux", BACK, 0)
	var frog := fixture.put_card(first, "grenouille_sentinelle", FRONT, 0)
	assert_true(game.activate(FIRST_PLAYER, palisade, EffectTargets.on(frog)).ok)
	assert_eq(game.defense_of(frog), 4)
	fixture.end_turn()
	assert_eq(game.defense_of(frog), 4, "toujours là pendant le tour adverse")
	fixture.end_turn()
	assert_eq(game.defense_of(frog), 2, "disparu à la fin du tour adverse")


# --- Éclosion -------------------------------------------------------------------------------------


## T34 : Éclosion coûte 1 et n'invoque plus qu'un Têtard, puis pioche.
func test_hatching_costs_1_creates_a_tadpole_then_draws_a_card() -> void:
	var hatching := fixture.to_hand(first, "eclosion")
	assert_eq(hatching.data.cost, 1)
	var hand_size: int = first.hand.size()
	var places: Array[BoardPlace] = [BoardPlace.new(FRONT, 0)]
	var result := game.cast_spell(FIRST_PLAYER, hatching, EffectTargets.at(places))
	assert_true(result.ok, result.reason)
	assert_eq(first.board.entity_at(FRONT, 0).data.id, CardIds.TADPOLE_TOKEN)
	assert_eq(first.board.entities().size(), 1, "un seul Têtard")
	assert_eq(first.hand.size(), hand_size, "Éclosion quitte la main, une carte est piochée")


## Critère T05b : Éclosion n'est jouable qu'avec un emplacement libre pour son Têtard.
func test_hatching_needs_a_free_slot() -> void:
	for line: Board.Line in [FRONT, BACK]:
		for slot: int in RulesConfig.SLOTS_PER_LINE:
			fixture.put(first, MatchFixture.creature(0, 0, 1), line, slot)
	var hatching := fixture.to_hand(first, "eclosion")
	assert_true(game.valid_targets(FIRST_PLAYER, hatching).is_empty())
	first.board.remove(first.board.entity_at(BACK, 2))
	assert_false(game.valid_targets(FIRST_PLAYER, hatching).is_empty(), "un emplacement suffit")
	var places: Array[BoardPlace] = [BoardPlace.new(BACK, 2)]
	assert_true(game.cast_spell(FIRST_PLAYER, hatching, EffectTargets.at(places)).ok)


func test_hatching_cannot_put_a_tadpole_behind_an_empty_front_line() -> void:
	var hatching := fixture.to_hand(first, "eclosion")
	var places: Array[BoardPlace] = [BoardPlace.new(BACK, 0)]
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, hatching, EffectTargets.at(places)),
		"Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	)


# --- Grenouille Sentinelle (T34) ------------------------------------------------------------------


func test_the_sentinel_draws_a_card_when_it_dies_from_an_attack() -> void:
	var sentinel := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var bird := fixture.put(first, MatchFixture.creature(9, 0, 9), FRONT, 0)
	var hand_size: int = second.hand.size()
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, bird, sentinel).ok)
	assert_true(second.discard.has(sentinel))
	assert_eq(second.hand.size(), hand_size + 1, "son propriétaire pioche, pendant le tour adverse")


func test_the_sentinel_draws_a_card_when_it_dies_from_a_spell() -> void:
	var sentinel := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var hand_size: int = second.hand.size()
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(sentinel))
	fixture.pass_all()
	assert_true(second.discard.has(sentinel))
	assert_eq(second.hand.size(), hand_size + 1)


func test_the_sentinel_draws_a_card_when_the_poison_kills_it() -> void:
	var sentinel := fixture.put_card(first, "grenouille_sentinelle", FRONT, 0)
	sentinel.damage = 1
	sentinel.poisoned = true
	var drawn: Array[CardInstance] = []
	game.events.card_drawn.connect(
		func(player_index: int, card: CardInstance) -> void:
			if player_index == FIRST_PLAYER and not first.board.contains(sentinel):
				drawn.append(card)
	)
	fixture.end_turn()
	assert_true(first.discard.has(sentinel), "le poison l'a tuée à la fin du tour")
	assert_eq(drawn.size(), 1, "une carte, juste après sa mort")


## La pioche suit la mort : l'écran montre la carte qui tombe, puis celle qui arrive en main.
func test_the_sentinel_draw_comes_after_its_death() -> void:
	var sentinel := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var order: Array[String] = []
	game.events.entity_destroyed.connect(
		func(_p: int, _e: CardInstance, _c: MatchEvents.DestructionCause) -> void: order.append("mort")
	)
	game.events.card_drawn.connect(func(_p: int, _c: CardInstance) -> void: order.append("pioche"))
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(sentinel))
	fixture.pass_all()
	assert_eq_deep(order, ["mort", "pioche"])


func test_the_sentinel_draws_nothing_while_it_survives_or_when_another_creature_dies() -> void:
	var sentinel := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var other := fixture.put(second, MatchFixture.creature(0, 0, 1), FRONT, 1)
	var hand_size: int = second.hand.size()
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(other))
	fixture.pass_all()
	assert_false(second.board.contains(other))
	sentinel.damage = 0
	var bird := fixture.put(first, MatchFixture.creature(3, 0, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, bird, sentinel)
	assert_true(second.board.contains(sentinel), "3 − 2 = 1 dégât sur 2 PV")
	assert_eq(second.hand.size(), hand_size)


# --- Magicienne Rainette (T34) --------------------------------------------------------------------


## « Engager : infligez 1 dégât à une créature adverse. » Les dégâts d'un effet ignorent la Défense.
func test_the_tree_frog_taps_to_deal_1_damage_ignoring_defense() -> void:
	var tree_frog := fixture.put_card(first, "rainette_lanceuse", BACK, 0)
	fixture.put(first, MatchFixture.creature(0, 0, 1), FRONT, 0)
	var enemy := fixture.put(second, MatchFixture.creature(0, 5, 3), BACK, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 1), FRONT, 0)
	var result := game.activate(FIRST_PLAYER, tree_frog, EffectTargets.on(enemy))
	assert_true(result.ok, result.reason)
	assert_eq(enemy.damage, 1, "5 de Défense ignorés, en ligne arrière")
	assert_true(tree_frog.tapped)


func test_the_tree_frog_kills_a_1_hp_creature() -> void:
	var tree_frog := fixture.put_card(first, "rainette_lanceuse", FRONT, 0)
	var kestrel := fixture.put_card(second, "crecerelle_eclaireuse", FRONT, 0)
	assert_true(game.activate(FIRST_PLAYER, tree_frog, EffectTargets.on(kestrel)).ok)
	assert_false(second.board.contains(kestrel))


## T38 : elle ne vise qu'« une créature adverse », sur l'une ou l'autre ligne ; jamais l'une des siennes.
func test_the_tree_frog_targets_only_an_enemy_creature() -> void:
	var tree_frog := fixture.put_card(first, "rainette_lanceuse", FRONT, 0)
	var own := fixture.put(first, MatchFixture.creature(0, 3, 3), FRONT, 1)
	var enemy_front := fixture.put(second, MatchFixture.creature(0, 3, 3), FRONT, 0)
	var enemy_back := fixture.put(second, MatchFixture.creature(0, 3, 3), BACK, 0)
	var targeted: Array[CardInstance] = []
	for targets: EffectTargets in game.valid_ability_targets(FIRST_PLAYER, tree_frog):
		targeted.append(targets.creature)
	assert_eq(targeted.size(), 2)
	assert_has(targeted, enemy_front)
	assert_has(targeted, enemy_back)
	_assert_refused(game.activate(FIRST_PLAYER, tree_frog, EffectTargets.on(own)), "Ciblez une créature adverse.")
	assert_eq(own.damage, 0)
	assert_false(tree_frog.tapped)


## GDD, Engagement : la capacité « Engager : » d'une créature ne s'active qu'en phase principale.
func test_the_tree_frog_ability_is_for_the_main_phase_only() -> void:
	var tree_frog := fixture.put_card(first, "rainette_lanceuse", FRONT, 0)
	var enemy := fixture.put(second, MatchFixture.creature(0, 0, 3), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	fixture.pass_all()
	_assert_refused(
		game.activate(FIRST_PLAYER, tree_frog, EffectTargets.on(enemy)),
		"Une créature n'active sa capacité « Engager : » que pendant la phase principale."
	)


# --- Outils ---------------------------------------------------------------------------------------


func _to_discard(player: PlayerState, id: String) -> CardInstance:
	var card := CardInstance.new(fixture.card(id))
	player.discard.append(card)
	return card


## L'IA et l'écran ne voient que les actions de ActionCatalog : la capacité de cette carte y est-elle ?
func _offers_ability(source: CardInstance) -> bool:
	for action: MatchAction in ActionCatalog.legal_actions(game, FIRST_PLAYER):
		if action.kind == MatchAction.Kind.ACTIVATE and action.card == source:
			return true
	return false


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)
