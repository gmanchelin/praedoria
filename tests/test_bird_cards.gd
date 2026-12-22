extends GutTest
## Les effets des cartes du Peuple des Prédateurs Aériens (T05b). Serres Lacérantes est testé avec les
## sorts (T05a).

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const BIRD: String = "Oiseau"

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


# --- Pie-grièche Assassine -----------------------------------------------------------------------


func test_the_shrike_draws_a_card_when_it_kills_a_creature_in_combat() -> void:
	var shrike := fixture.put_card(first, "pie_grieche_ecorcheuse", FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 2), FRONT, 0)
	var hand_size: int = first.hand.size()
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, shrike, prey)
	assert_false(second.board.contains(prey))
	assert_eq(first.hand.size(), hand_size + 1)


func test_the_shrike_draws_nothing_when_its_target_survives() -> void:
	var shrike := fixture.put_card(first, "pie_grieche_ecorcheuse", FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var hand_size: int = first.hand.size()
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, shrike, prey)
	assert_eq(first.hand.size(), hand_size)


## Elle tue une créature, pas un artéfact. Le Nid de Guet lui donne la portée de l'atteindre.
func test_the_shrike_draws_nothing_when_it_destroys_an_artifact() -> void:
	var shrike := fixture.put_card(first, "pie_grieche_ecorcheuse", FRONT, 0)
	var nest := fixture.put_card(first, "nid_de_guet", BACK, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 0)
	var artifact := fixture.put(second, MatchFixture.artifact(0, 1), BACK, 0)
	game.activate(FIRST_PLAYER, nest, EffectTargets.on(shrike))
	var hand_size: int = first.hand.size()
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, shrike, artifact).ok)
	assert_false(second.board.contains(artifact))
	assert_eq(first.hand.size(), hand_size)


## Une créature à effet de mort au combat qui tue par sa riposte : c'est son propriétaire, le
## défenseur, qui pioche. Aucune carte du POC ne le fait : une Pie-grièche avec Contre-attaque,
## fabriquée pour le test.
func test_a_kill_by_riposte_triggers_the_effect_of_the_defender() -> void:
	var traits: Array[String] = [CardIds.COUNTER_ATTACK_TRAIT]
	var shrike_data := MatchFixture.creature(2, 0, 5, 1, "Oiseau", traits)
	shrike_data.id = "pie_grieche_ecorcheuse"
	var shrike := fixture.put(second, shrike_data, FRONT, 0)
	var attacker := fixture.put(first, MatchFixture.creature(1, 0, 1), FRONT, 0)
	var second_hand: int = second.hand.size()
	var first_hand: int = first.hand.size()
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, shrike)
	assert_false(first.board.contains(attacker), "tuée par la riposte")
	assert_eq(second.hand.size(), second_hand + 1)
	assert_eq(first.hand.size(), first_hand)


# --- Chevalier Faucon Pèlerin -------------------------------------------------------------------------------


func test_the_falcon_gets_2_0_for_an_attack_after_changing_line() -> void:
	var falcon := fixture.put_card(first, "faucon_pelerin", BACK, 0)
	fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var target := fixture.put(second, MatchFixture.creature(0, 3, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	assert_true(game.change_line(FIRST_PLAYER, falcon, 1).ok)
	assert_true(game.attack(FIRST_PLAYER, falcon, target).ok, "Vol : il attaque après avoir changé de ligne")
	assert_eq(target.damage, 2, "3 + 2 − 3")
	assert_eq(game.attack_of(falcon), 3, "le bonus ne vaut que pour cette attaque")


func test_the_falcon_has_no_bonus_without_changing_line() -> void:
	var falcon := fixture.put_card(first, "faucon_pelerin", FRONT, 0)
	var target := fixture.put(second, MatchFixture.creature(0, 3, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, falcon, target)
	assert_eq(target.damage, 0)


# --- Grand Balbuzard Pêcheur ----------------------------------------------------------------------------


## T34 : +1/0 au lieu de +2/0.
func test_the_osprey_has_1_0_on_the_swamp_only() -> void:
	var swamp := MatchFixture.new(CardIds.SWAMP_TERRAIN)
	var osprey_on_swamp := swamp.put_card(swamp.first, "balbuzard_pecheur", FRONT, 0)
	assert_eq(swamp.game.attack_of(osprey_on_swamp), 4)
	var osprey := fixture.put_card(first, "balbuzard_pecheur", FRONT, 0)
	assert_eq(game.attack_of(osprey), 3, "sans terrain Marécage")


# --- Chouette Tacticienne -------------------------------------------------------------------------


func test_the_owl_taps_to_move_an_enemy_creature_to_its_other_line() -> void:
	var owl := fixture.put_card(first, "chouette_tacticienne", FRONT, 0)
	fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	var enemy := fixture.put_card(second, "rainette_lanceuse", BACK, 1)
	var result := game.activate(FIRST_PLAYER, owl, EffectTargets.moving(enemy, BoardPlace.new(FRONT, 1)))
	assert_true(result.ok, result.reason)
	assert_eq(second.board.entity_at(FRONT, 1), enemy)
	assert_true(owl.tapped)
	assert_false(enemy.tapped, "déplacée par un effet, elle ne s'engage pas")


func test_the_owl_moves_only_an_enemy_creature() -> void:
	var owl := fixture.put_card(first, "chouette_tacticienne", FRONT, 0)
	var mine := fixture.put_card(first, "buse_chasseresse", FRONT, 1)
	_assert_refused(
		game.activate(FIRST_PLAYER, owl, EffectTargets.moving(mine, BoardPlace.new(BACK, 0))),
		"Ciblez une créature adverse."
	)


# --- Saigneur Milan -------------------------------------------------------------------------------


## Serres coupantes : la créature attaquée par le Milan subit Hémorragie. L'Axolotl ne récupère plus de
## PV, et la Prêtresse ne peut plus le soigner.
func test_a_creature_attacked_by_the_kite_bleeds_and_can_no_longer_be_healed() -> void:
	var kite := fixture.put_card(first, "milan_depeceur", FRONT, 0)
	var axolotl := fixture.put_card(second, "axolotl_regenerant", FRONT, 0)
	var priestess := fixture.put_card(second, "pretresse_de_la_couveuse", FRONT, 1)
	var bleeding: Array[CardInstance] = []
	game.events.entity_hemorrhaging.connect(func(_p: int, entity: CardInstance) -> void: bleeding.append(entity))
	assert_true(game.has_trait(kite, CardIds.SHARP_TALONS_TRAIT))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, kite, axolotl)
	assert_eq(axolotl.damage, 2, "3 − 1")
	assert_true(axolotl.hemorrhaging)
	assert_eq_deep(bleeding, [axolotl])
	fixture.end_turn()
	_assert_refused(
		game.activate(SECOND_PLAYER, priestess, EffectTargets.on(axolotl)),
		"Cette créature subit Hémorragie : elle ne peut plus être soignée."
	)
	fixture.end_turn()
	assert_eq(axolotl.damage, 2, "pas de PV récupéré à la fin de son tour")


## Comme Peau toxique, Serres coupantes agit même si l'attaque ne fait aucun dégât.
func test_the_kite_inflicts_hemorrhage_even_without_damage() -> void:
	var kite := fixture.put_card(first, "milan_depeceur", FRONT, 0)
	var salamander := fixture.put_card(second, "salamandre_gardienne", FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, kite, salamander)
	assert_eq(salamander.damage, 0, "3 − 3")
	assert_true(salamander.hemorrhaging)


func test_the_kite_inflicts_nothing_on_a_creature_it_kills() -> void:
	var kite := fixture.put_card(first, "milan_depeceur", FRONT, 0)
	var prey := fixture.put(second, MatchFixture.creature(0, 1, 2), FRONT, 0)
	var bleeding: Array[CardInstance] = []
	game.events.entity_hemorrhaging.connect(func(_p: int, entity: CardInstance) -> void: bleeding.append(entity))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, kite, prey)
	assert_false(second.board.contains(prey))
	assert_eq_deep(bleeding, [] as Array[CardInstance])


## La créature attaquée seulement : le Milan attaqué n'inflige rien à son attaquant.
func test_the_kite_inflicts_nothing_on_its_attacker() -> void:
	var kite := fixture.put_card(second, "milan_depeceur", FRONT, 0)
	var attacker := fixture.put(first, MatchFixture.creature(1, 0, 5), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, attacker, kite)
	assert_false(attacker.hemorrhaging)


# --- Aigle Royal ----------------------------------------------------------------------------------


## Critère T05b : l'Aigle Royal ne se dégage qu'une fois par tour en tuant une créature.
func test_the_royal_eagle_untaps_only_once_per_turn_when_it_kills() -> void:
	fixture.put(first, MatchFixture.creature(0, 0, 9), FRONT, 0)
	var eagle := fixture.put_card(first, "aigle_royal", BACK, 0)
	var preys: Array[CardInstance] = []
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		preys.append(fixture.put(second, MatchFixture.creature(0, 0, 1), FRONT, slot))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, eagle, preys[0])
	assert_false(eagle.tapped, "il a tué : il se dégage")
	assert_true(game.attack(FIRST_PLAYER, eagle, preys[1]).ok, "dégagé, il attaque de nouveau")
	assert_true(eagle.tapped, "pas une deuxième fois ce tour")
	_assert_refused(game.attack(FIRST_PLAYER, eagle, preys[2]), "Cette créature a déjà attaqué.")
	fixture.end_turn()
	fixture.end_turn()
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, eagle, preys[2])
	assert_false(eagle.tapped, "un nouveau tour : il se dégage de nouveau")


# --- Nid de Guet ----------------------------------------------------------------------------------


func test_the_watch_nest_gives_1_range_until_the_end_of_the_turn() -> void:
	var nest := fixture.put_card(first, "nid_de_guet", BACK, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var front := fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 0)
	var behind := fixture.put(second, MatchFixture.creature(0, 0, 9), BACK, 0)
	assert_true(game.activate(FIRST_PLAYER, nest, EffectTargets.on(bird)).ok)
	assert_eq(game.range_of(bird), 2)
	game.end_phase(FIRST_PLAYER)
	_assert_refused(
		game.attack(FIRST_PLAYER, bird, front), "Cible hors de portée : elle est à distance 1, la portée est de 2."
	)
	assert_true(game.attack(FIRST_PLAYER, bird, behind).ok, "la ligne arrière adverse est à distance 2")
	fixture.end_turn()
	assert_eq(game.range_of(bird), 1)


# --- Autel des Serres Lacérantes ------------------------------------------------------------------


func test_the_altar_gives_1_0_until_the_end_of_the_turn() -> void:
	var altar := fixture.put_card(first, "autel_des_serres_lacerantes", BACK, 0)
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	game.activate(FIRST_PLAYER, altar, EffectTargets.on(bird))
	assert_eq(game.attack_of(bird), 4)
	fixture.end_turn()
	assert_eq(game.attack_of(bird), 3)


# --- Cri de Chasse --------------------------------------------------------------------------------


func test_the_hunting_cry_gives_2_0_to_one_of_your_birds_until_the_end_of_the_turn() -> void:
	var bird := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var frog := fixture.put_card(first, "grenouille_sentinelle", FRONT, 1)
	var cry := fixture.to_hand(first, "cri_de_chasse")
	_assert_refused(
		game.cast_spell(FIRST_PLAYER, cry, EffectTargets.on(frog)), "Ce sort ne cible qu'une créature de race Oiseau."
	)
	assert_true(game.cast_spell(FIRST_PLAYER, cry, EffectTargets.on(bird)).ok)
	assert_eq(game.attack_of(bird), 5)
	fixture.end_turn()
	assert_eq(game.attack_of(bird), 3)


# --- Curée (T34) ---------------------------------------------------------------------------------


## « Jusqu'à la fin du tour, quand l'attaque de l'une de vos créatures inflige des dégâts, elle en
## inflige 1 de plus. » Contre une créature blessée ou intacte.
func test_the_quarry_adds_1_damage_to_each_attack_that_wounds_this_turn() -> void:
	var quarry := fixture.to_hand(first, "curee")
	assert_eq(quarry.data.cost, 2)
	var hunter := fixture.put(first, MatchFixture.creature(3, 0, 9, 1, BIRD), FRONT, 0)
	var other_hunter := fixture.put(first, MatchFixture.creature(3, 0, 9, 1, BIRD), FRONT, 1)
	var wounded := fixture.put(second, MatchFixture.creature(0, 2, 9), FRONT, 0)
	var healthy := fixture.put(second, MatchFixture.creature(0, 2, 9), FRONT, 1)
	wounded.damage = 1
	assert_true(game.cast_spell(FIRST_PLAYER, quarry).ok)
	assert_eq(game.bonus_attack_damage_by(hunter), 1)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, hunter, wounded)
	game.attack(FIRST_PLAYER, other_hunter, healthy)
	assert_eq(wounded.damage, 1 + (3 - 2) + 1)
	assert_eq(healthy.damage, (3 - 2) + 1, "intacte avant l'attaque : le bonus aussi")
	fixture.end_turn()
	assert_eq(game.bonus_attack_damage_by(hunter), 0, "jusqu'à la fin du tour seulement")


## GDD, Combat : une attaque inférieure ou égale à la Défense ne fait aucun dégât, Curée ou pas.
func test_the_quarry_adds_nothing_to_an_attack_that_deals_no_damage() -> void:
	var hunter := fixture.put(first, MatchFixture.creature(1, 0, 9, 1, BIRD), FRONT, 0)
	var target := fixture.put(second, MatchFixture.creature(0, 3, 9), FRONT, 0)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, hunter, target)
	assert_eq(target.damage, 0)


## Le bonus vaut pour les attaques, pas pour les ripostes.
func test_the_quarry_adds_nothing_to_a_riposte() -> void:
	var hunter := fixture.put(first, MatchFixture.creature(3, 0, 9, 1, BIRD), FRONT, 0)
	var target := fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 0)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	assert_eq(game.extra_combat_damage(hunter, target, 1, MatchEvents.DamageKind.ATTACK), 1)
	assert_eq(game.extra_combat_damage(hunter, target, 1, MatchEvents.DamageKind.RIPOSTE), 0)


## Une attaque contre un artéfact profite aussi du bonus.
func test_the_quarry_adds_1_damage_against_an_artifact() -> void:
	var hunter := fixture.put(first, MatchFixture.creature(3, 0, 9, 2, BIRD), FRONT, 0)
	fixture.put(second, MatchFixture.creature(0, 0, 9), FRONT, 0)
	var artifact := fixture.put(second, MatchFixture.artifact(1, 9), BACK, 0)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	game.end_phase(FIRST_PLAYER)
	assert_true(game.attack(FIRST_PLAYER, hunter, artifact).ok)
	assert_eq(artifact.damage, (3 - 1) + 1)


## « Vos créatures » : un Oiseau invoqué après le sort en profite aussi, ce tour-ci.
func test_the_quarry_also_helps_a_bird_summoned_after_it() -> void:
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	var late := fixture.put(first, MatchFixture.creature(3, 0, 9, 1, BIRD), FRONT, 0)
	assert_eq(game.bonus_attack_damage_by(late), 1)


func test_two_quarries_in_the_same_turn_add_up() -> void:
	var hunter := fixture.put(first, MatchFixture.creature(3, 0, 9, 1, BIRD), FRONT, 0)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	assert_eq(game.bonus_attack_damage_by(hunter), 2)


## Décision de Gabriel : Curée est un sort de race Oiseau, son bonus ne profite qu'aux Oiseaux.
func test_the_quarry_only_helps_the_birds() -> void:
	var ally := fixture.put(first, MatchFixture.creature(3, 0, 9, 1, "Batracien"), FRONT, 0)
	var target := fixture.put(second, MatchFixture.creature(0, 2, 9), FRONT, 0)
	assert_eq(fixture.card("curee").race, BIRD)
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	assert_eq(game.bonus_attack_damage_by(ally), 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, ally, target)
	assert_eq(target.damage, 3 - 2, "pas de bonus pour un Batracien")


# --- Buse Chasseresse (T34) -----------------------------------------------------------------------


## « Cette créature inflige 1 dégât de plus aux créatures déjà blessées. »
func test_the_buzzard_deals_1_more_damage_to_an_already_wounded_creature() -> void:
	var buzzard := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var wounded := fixture.put(second, MatchFixture.creature(0, 1, 9), FRONT, 0)
	wounded.damage = 1
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, buzzard, wounded)
	assert_eq(wounded.damage, 1 + (3 - 1) + 1)


func test_the_buzzard_adds_nothing_against_an_intact_creature() -> void:
	var buzzard := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var healthy := fixture.put(second, MatchFixture.creature(0, 1, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, buzzard, healthy)
	assert_eq(healthy.damage, 3 - 1)


func test_the_buzzard_adds_nothing_to_a_blow_that_deals_no_damage() -> void:
	var buzzard := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var wounded := fixture.put(second, MatchFixture.creature(0, 3, 9), FRONT, 0)
	wounded.damage = 1
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, buzzard, wounded)
	assert_eq(wounded.damage, 1)


## « Aux créatures » : un artéfact déjà abîmé ne subit rien de plus.
func test_the_buzzard_adds_nothing_against_a_damaged_artifact() -> void:
	var buzzard := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var artifact := fixture.put(second, MatchFixture.artifact(1, 9), BACK, 0)
	var creature := fixture.put(second, MatchFixture.creature(0, 1, 9), FRONT, 0)
	artifact.damage = 1
	creature.damage = 1
	assert_eq(game.extra_combat_damage(buzzard, artifact, 3 - 1, MatchEvents.DamageKind.ATTACK), 0)
	assert_eq(game.extra_combat_damage(buzzard, creature, 3 - 1, MatchEvents.DamageKind.ATTACK), 1)


## Son bonus vaut pour tous ses coups, riposte comprise (si un effet lui donnait Contre-attaque), au
## contraire de celui de Curée.
func test_the_buzzard_bonus_also_counts_for_a_riposte() -> void:
	var buzzard := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var wounded := fixture.put(second, MatchFixture.creature(3, 0, 9), FRONT, 0)
	wounded.damage = 1
	assert_eq(game.extra_combat_damage(buzzard, wounded, 1, MatchEvents.DamageKind.RIPOSTE), 1)
	assert_eq(game.extra_combat_damage(buzzard, wounded, 0, MatchEvents.DamageKind.RIPOSTE), 0, "un coup sans dégât")


func test_the_buzzard_bonus_adds_up_with_the_quarry() -> void:
	var buzzard := fixture.put_card(first, "buse_chasseresse", FRONT, 0)
	var wounded := fixture.put(second, MatchFixture.creature(0, 1, 9), FRONT, 0)
	wounded.damage = 1
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "curee"))
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, buzzard, wounded)
	assert_eq(wounded.damage, 1 + (3 - 1) + 1 + 1)


# --- Crécerelle Éclaireuse (T34) ------------------------------------------------------------------


## « Engager : une créature adverse a −1 de Défense jusqu'à la fin du tour. »
func test_the_kestrel_taps_to_give_minus_1_defense_to_an_enemy_creature_this_turn() -> void:
	var kestrel := fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 0)
	var enemy := fixture.put(second, MatchFixture.creature(0, 4, 9), FRONT, 0)
	var result := game.activate(FIRST_PLAYER, kestrel, EffectTargets.on(enemy))
	assert_true(result.ok, result.reason)
	assert_true(kestrel.tapped, "elle s'engage : elle n'attaquera pas ce tour")
	assert_eq(game.defense_of(enemy), 3)
	fixture.end_turn()
	assert_eq(game.defense_of(enemy), 4, "jusqu'à la fin du tour")


func test_the_kestrel_only_targets_an_enemy_creature() -> void:
	var kestrel := fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 0)
	var own := fixture.put(first, MatchFixture.creature(0, 4, 9), FRONT, 1)
	assert_false(game.activate(FIRST_PLAYER, kestrel, EffectTargets.on(own)).ok)
	assert_eq(game.defense_of(own), 4)


## Trois Crécerelles retirent 3 de Défense à la même créature : les malus se cumulent.
func test_kestrel_maluses_add_up() -> void:
	var enemy := fixture.put(second, MatchFixture.creature(0, 4, 9), FRONT, 0)
	for slot: int in 3:
		var kestrel := fixture.put_card(first, "crecerelle_eclaireuse", FRONT, slot)
		assert_true(game.activate(FIRST_PLAYER, kestrel, EffectTargets.on(enemy)).ok)
	assert_eq(game.defense_of(enemy), 1)


func test_the_kestrel_ability_is_for_the_main_phase_only() -> void:
	var kestrel := fixture.put_card(first, "crecerelle_eclaireuse", FRONT, 0)
	var enemy := fixture.put(second, MatchFixture.creature(0, 4, 9), FRONT, 0)
	game.end_phase(FIRST_PLAYER)
	fixture.pass_all()
	_assert_refused(
		game.activate(FIRST_PLAYER, kestrel, EffectTargets.on(enemy)),
		"Une créature n'active sa capacité « Engager : » que pendant la phase principale."
	)


# --- Hibou Grand-Duc (T34) ------------------------------------------------------------------------


## Trait Contre-attaque : le Hibou qui survit riposte.
func test_the_eagle_owl_has_counter_attack() -> void:
	var owl := fixture.put_card(first, "hibou_grand_duc", FRONT, 0)
	assert_true(game.has_trait(owl, CardIds.COUNTER_ATTACK_TRAIT))
	var frog := fixture.put(second, MatchFixture.creature(3, 0, 9), FRONT, 0)
	fixture.end_turn()
	game.end_phase(SECOND_PLAYER)
	fixture.pass_all()
	assert_true(game.attack(SECOND_PLAYER, frog, owl).ok)
	fixture.pass_all()
	assert_eq(owl.damage, 3 - 2)
	assert_eq(frog.damage, 4 - 0, "la riposte : 4 − 0")


# --- Outils ---------------------------------------------------------------------------------------


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok, "l'action aurait dû être refusée : " + reason)
	assert_eq(result.reason, reason)
