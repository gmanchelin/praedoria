extends GutTest
## L'escarmouche (T41 ; GDD, Escarmouche : les bandits) : les objectifs Mettre en fuite (compteurs
## Déroute) et Détrousser (compteurs Butin), la fin du match dès qu'un compteur atteint son seuil, les
## ressources du premier tour, un camp sans commandants, et un effet de commandant qui coûte des
## ressources.
##
## Comme dans une embuscade, les bandits (le premier joueur) cherchent le Butin, et le joueur (le
## second, « le héros » de ces tests) la Déroute.

const BANDITS: int = MatchFixture.FIRST_PLAYER
const HERO: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
## Les seuils de l'escarmouche (GDD).
const ROUT_THRESHOLD: int = 5
const LOOT_THRESHOLD: int = 5
## Les ressources du premier tour d'une escarmouche (GDD).
const SKIRMISH_STARTING_RESOURCES: int = 3
## Serres Lacérantes : « Infligez 2 dégâts à une créature. », 3 ressources.
const DAMAGE_SPELL: String = "serres_lacerantes"
const DAMAGE_SPELL_COST: int = 3
## Brume du Marais : « Engagez une créature adverse… », 2 ressources.
const TAP_SPELL: String = "brume_du_marais"
const TAP_SPELL_COST: int = 2
const COUNTER_ATTACK: Array[String] = [CardIds.COUNTER_ATTACK_TRAIT]

var fixture: MatchFixture
var game: Match
## Les bandits, qui jouent en premier, et le héros.
var bandits: PlayerState
var hero: PlayerState
## Les événements du match dans l'ordre, par leur nom (voir _watch).
var order: Array[String] = []


## Un match dont le commandant de front coûte 1 ressource, en plus de l'engagement : « Engager, 1
## ressource : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour. » (le guerrier du GDD). Les
## héros n'existent pas encore dans data/ (T42) : le test remplace l'effet, sans rien enregistrer dans
## le jeu.
class PaidCommanderMatch extends Match:
	const COST: int = 1

	func _init(setup: MatchSetup) -> void:
		super(setup)

	func _commander_effect(player: PlayerState, line: Board.Line) -> CardEffect:
		if line != Board.Line.FRONT or player.commander_on(line) == null:
			return super(player, line)
		return ResourceCostEffect.new(BuffCreatureEffect.new(1, 0, 0, BuffCreatureEffect.Duration.THIS_TURN), COST)


func before_each() -> void:
	_new_match()


func test_each_player_has_his_objective() -> void:
	var rout: Objective = game.objective_of(HERO)
	var loot: Objective = game.objective_of(BANDITS)
	assert_true(rout is RoutObjective)
	assert_eq(rout.display_name(), "Mettre en fuite")
	assert_eq(rout.counter_name(), "Déroute")
	assert_eq(rout.threshold, ROUT_THRESHOLD)
	assert_true(loot is LootObjective)
	assert_eq(loot.display_name(), "Détrousser")
	assert_eq(loot.counter_name(), "Butin")
	assert_eq(loot.threshold, LOOT_THRESHOLD)


# --- Mettre en fuite : la Déroute -----------------------------------------------------------------


## Critère T41 : +1 pour une mort au combat.
func test_a_creature_killed_by_an_attack_gives_a_rout() -> void:
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), FRONT, 0)
	_go_to_hero_turn()
	_attack(HERO, attacker, prey)
	assert_eq(_rout(), 1)


## Critère T41 : +1 pour une mort par riposte, quel que soit le tour (ici, celui des bandits).
func test_a_creature_killed_by_a_riposte_gives_a_rout() -> void:
	var attacker := fixture.put(bandits, MatchFixture.creature(1, 0, 1), FRONT, 0)
	var guard := fixture.put(hero, MatchFixture.creature(2, 0, 5, 1, "", COUNTER_ATTACK), FRONT, 0)
	_start()
	_attack(BANDITS, attacker, guard)
	assert_false(bandits.board.contains(attacker), "tué par la riposte")
	assert_eq(_rout(), 1)


## Critère T41 : +1 pour une mort par sort.
func test_a_creature_killed_by_a_spell_gives_a_rout() -> void:
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
	_go_to_hero_turn()
	_cast(hero, fixture.to_hand(hero, DAMAGE_SPELL), DAMAGE_SPELL_COST, prey)
	assert_false(bandits.board.contains(prey))
	assert_eq(_rout(), 1)


## Une capacité « Engager : » tue comme un sort (Magicienne Rainette : 1 dégât à une créature adverse).
func test_a_creature_killed_by_an_ability_gives_a_rout() -> void:
	var frog := fixture.put_card(hero, "rainette_lanceuse", FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), FRONT, 0)
	_go_to_hero_turn()
	assert_true(game.activate(HERO, frog, EffectTargets.on(prey)).ok)
	assert_eq(_rout(), 1)


## Critère T41 : +1 pour une mort par le poison, à la fin du tour de n'importe quel joueur.
func test_a_creature_killed_by_poison_gives_a_rout() -> void:
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), BACK, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 5), FRONT, 0)
	prey.poisoned = true
	_start()
	fixture.end_turn()
	assert_eq(_rout(), 0, "il lui reste 1 PV")
	fixture.end_turn()
	assert_false(bandits.board.contains(prey), "le poison l'a tuée à la fin du tour du héros")
	assert_eq(_rout(), 1)


## Critère T41 : rien pour un jeton.
func test_a_killed_token_gives_no_rout() -> void:
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var token := fixture.tadpole(bandits, FRONT, 0)
	_go_to_hero_turn()
	_attack(HERO, attacker, token)
	assert_false(bandits.board.contains(token))
	assert_eq(_rout(), 0)


func test_a_destroyed_artifact_gives_no_rout() -> void:
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5, 2), FRONT, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var artifact := fixture.put(bandits, MatchFixture.artifact(0, 1), BACK, 0)
	_go_to_hero_turn()
	_attack(HERO, attacker, artifact)
	assert_false(bandits.board.contains(artifact))
	assert_eq(_rout(), 0)


## Critère T41 : rien pour une créature du joueur lui-même, tuée au combat ou par son propre sort.
func test_the_death_of_your_own_creature_gives_no_rout() -> void:
	var attacker := fixture.put(bandits, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var own := fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, 0)
	var other := fixture.put(hero, MatchFixture.creature(0, 0, 2), FRONT, 1)
	_start()
	_attack(BANDITS, attacker, own)
	assert_false(hero.board.contains(own))
	fixture.end_turn()
	_cast(hero, fixture.to_hand(hero, DAMAGE_SPELL), DAMAGE_SPELL_COST, other)
	assert_false(hero.board.contains(other))
	assert_eq(_rout(), 0)
	assert_eq(_loot(), 0, "tuer ne rapporte aucun Butin")


## « Quelle que soit la cause », pris au pied de la lettre (choix de T41, à confirmer) : une créature
## adverse détruite pour payer un coût de son propriétaire compte aussi. Aucune carte ne le fait
## aujourd'hui : le test annonce lui-même cette mort.
func test_an_enemy_creature_destroyed_to_pay_a_cost_gives_a_rout() -> void:
	var paid := CardInstance.new(MatchFixture.creature(0, 0, 1))
	game.events.entity_destroyed.emit(BANDITS, paid, MatchEvents.DestructionCause.COST)
	assert_eq(_rout(), 1)
	game.events.entity_destroyed.emit(HERO, paid, MatchEvents.DestructionCause.COST)
	assert_eq(_rout(), 1, "pas pour l'une de vos créatures")


# --- Détrousser : le Butin ------------------------------------------------------------------------


## Critère T41 : +1 avec une créature dégagée au front depuis le début du tour.
func test_an_untapped_front_creature_in_play_since_the_start_of_the_turn_loots() -> void:
	fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	_start()
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 1)


## Critère T41 : +1 seulement s'il y en a trois.
func test_three_thieves_loot_only_once_per_turn() -> void:
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, slot)
	_start()
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 1)
	_go_to_next_turn_of(BANDITS)
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 2, "un Butin par tour")


## Critère T41 : pas de Butin si la créature est engagée (elle a attaqué).
func test_a_creature_that_attacked_does_not_loot() -> void:
	var thief := fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	var guard := fixture.put(hero, MatchFixture.creature(0, 0, 5), FRONT, 0)
	_start()
	_attack(BANDITS, thief, guard)
	assert_true(thief.tapped)
	game.end_phase(BANDITS)
	assert_eq(_loot(), 0)


## Critère T41 : pas de Butin en ligne arrière ; changer de ligne engage, et celle qui reste devant a
## attaqué.
func test_a_creature_in_the_back_line_does_not_loot() -> void:
	var attacker := fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	fixture.put(bandits, MatchFixture.creature(1, 0, 3), BACK, 0)
	var mover := fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 1)
	var guard := fixture.put(hero, MatchFixture.creature(0, 0, 5), FRONT, 0)
	_start()
	_attack(BANDITS, attacker, guard)
	assert_true(game.change_line(BANDITS, mover, 1).ok)
	game.end_phase(BANDITS)
	assert_eq(_loot(), 0, "une créature dégagée derrière, deux engagées : personne ne vole")


## Critère T41 : pas de Butin pour une créature invoquée ce tour-ci ; elle vole au tour suivant.
func test_a_creature_summoned_this_turn_does_not_loot() -> void:
	_start()
	var card: CardInstance = bandits.hand[0]
	assert_true(game.summon(BANDITS, card, FRONT, 0).ok)
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 0, "dégagée, au front, mais arrivée ce tour-ci")
	_go_to_next_turn_of(BANDITS)
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 1, "en jeu depuis le début de ce tour")


## Un jeton créé ce tour-ci ne vole pas non plus ; c'est ensuite une créature comme une autre.
func test_a_token_created_this_turn_does_not_loot() -> void:
	_start()
	fixture.tadpole(bandits, FRONT, 0)
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 0)
	_go_to_next_turn_of(BANDITS)
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 1)


## Une carte retient le tour où elle arrive en jeu, et l'oublie en quittant le plateau.
func test_a_card_remembers_the_turn_it_entered_play_until_it_leaves() -> void:
	_start()
	var card: CardInstance = bandits.hand[0]
	assert_true(game.summon(BANDITS, card, FRONT, 0).ok)
	assert_eq(card.entered_play_on_turn, game.state.turn_number)
	card.leave_play()
	assert_eq(card.entered_play_on_turn, -1)


## Critère T41 : une créature qui attaque puis se dégage peut voler (Aigle Royal : il se dégage quand
## il tue au combat). De portée 2, il vise la ligne arrière depuis le front.
func test_a_creature_that_attacks_then_untaps_loots() -> void:
	var eagle := fixture.put_card(bandits, "aigle_royal", FRONT, 0)
	fixture.put(hero, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 1), BACK, 0)
	_start()
	_attack(BANDITS, eagle, prey)
	assert_false(hero.board.contains(prey))
	assert_false(eagle.tapped, "il s'est dégagé")
	game.end_phase(BANDITS)
	assert_eq(_loot(), 1)


## Critère T41 : une créature avancée automatiquement peut voler. Celle de devant meurt d'une riposte,
## celle de derrière avance, dégagée.
func test_a_creature_advanced_automatically_loots() -> void:
	var attacker := fixture.put(bandits, MatchFixture.creature(1, 0, 1), FRONT, 0)
	var follower := fixture.put(bandits, MatchFixture.creature(1, 0, 3), BACK, 1)
	var guard := fixture.put(hero, MatchFixture.creature(2, 0, 5, 1, "", COUNTER_ATTACK), FRONT, 0)
	_start()
	_attack(BANDITS, attacker, guard)
	assert_eq(bandits.board.line_of(follower), FRONT, "avancée automatique")
	game.end_phase(BANDITS)
	assert_eq(_loot(), 1)


## Le Butin ne se gagne qu'à la fin de sa propre phase de combat : rien à la fin de celle de
## l'adversaire, et les créatures de l'adversaire ne rapportent rien.
func test_nothing_is_looted_at_the_end_of_the_opponent_combat_phase() -> void:
	fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 0, 3), FRONT, 0)
	_start()
	_end_combat_phase(BANDITS)
	assert_eq(_loot(), 1)
	fixture.pass_all()
	assert_eq(game.state.active_player_index, HERO)
	_end_combat_phase(HERO)
	assert_eq(_loot(), 1)
	assert_eq(_rout(), 0)


## L'événement de fin de phase de combat dit si le joueur actif contrôle un voleur : l'objectif ne
## fouille pas le plateau.
func test_the_end_of_the_combat_phase_says_whether_the_active_player_controls_a_thief() -> void:
	var thief := fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	var told: Array[Array] = []
	game.events.combat_phase_ended.connect(
		func(player_index: int, _creatures: Array[int], controls_thief: bool) -> void:
			told.append([player_index, controls_thief])
	)
	_start()
	_end_combat_phase(BANDITS)
	fixture.pass_all()
	_end_combat_phase(HERO)
	fixture.pass_all()
	thief.tapped = true
	_end_combat_phase(BANDITS)
	assert_eq_deep(told, [[BANDITS, true], [HERO, false], [BANDITS, false]])


# --- Fin du match ---------------------------------------------------------------------------------


## Critère T41 : le match s'arrête dès que le Butin atteint son seuil, à la fin de la phase de combat.
func test_the_match_ends_as_soon_as_the_loot_threshold_is_reached() -> void:
	_new_match(ROUT_THRESHOLD, 1)
	fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	_start()
	game.end_phase(BANDITS)
	_watch()
	_end_combat_phase(BANDITS)
	_assert_won_by(BANDITS)
	assert_eq_deep(order, ["combat_phase_ended", "match_ended"])
	assert_eq(game.state.phase, MatchState.Phase.COMBAT, "pas de fin de tour")
	_assert_refused(game.end_phase(BANDITS), "Le match est terminé.")


## Critère T41 : le match s'arrête dès que la Déroute atteint son seuil ; par une attaque, une fois
## l'attaque résolue.
func test_the_match_ends_once_the_attack_that_routs_is_resolved() -> void:
	_new_match(1)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 5), BACK, 0)
	_go_to_hero_turn()
	game.end_phase(HERO)
	_watch()
	assert_true(game.attack(HERO, attacker, prey).ok)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "attack_ended", "entity_moved", "match_ended"])
	_assert_refused(game.end_phase(HERO), "Le match est terminé.")


## Une Déroute par un sort : le match s'arrête dès le sort résolu, alors qu'aucune attaque, aucune fin
## de phase ni de tour ne suit.
func test_the_match_ends_once_the_spell_that_routs_is_resolved() -> void:
	_new_match(1)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
	_go_to_hero_turn()
	_watch()
	_cast(hero, fixture.to_hand(hero, DAMAGE_SPELL), DAMAGE_SPELL_COST, prey)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "spell_resolved", "match_ended"])
	assert_eq(game.state.phase, MatchState.Phase.MAIN)
	_assert_refused(game.end_phase(HERO), "Le match est terminé.")


## Le héros lance un sort rapide juste après une action des bandits, et gagne : il ne garde pas la main
## pour en lancer un autre.
func test_no_window_follows_a_fast_spell_that_routs() -> void:
	_new_match(1)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
	var first_spell := fixture.fast_spell_to_hand(hero, DAMAGE_SPELL)
	fixture.fast_spell_to_hand(hero, DAMAGE_SPELL)
	_start()
	hero.resources = 2 * DAMAGE_SPELL_COST
	assert_true(game.summon(BANDITS, bandits.hand[0], FRONT, 1).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND, "le héros peut jouer un sort rapide")
	_watch()
	assert_true(game.cast_spell(HERO, first_spell, EffectTargets.on(prey)).ok)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "spell_resolved", "match_ended"])


## Une réponse qui tue pendant une attaque ne termine pas le match au milieu : l'attaque se résout
## d'abord, puis le match se termine.
func test_a_response_that_routs_lets_the_attack_resolve_first() -> void:
	_new_match(1)
	var attacker := fixture.put(bandits, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 1)
	var guard := fixture.put(hero, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var response := fixture.fast_spell_to_hand(hero, DAMAGE_SPELL)
	_start()
	hero.resources = DAMAGE_SPELL_COST
	game.end_phase(BANDITS)
	assert_true(game.attack(BANDITS, attacker, guard).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	_watch()
	assert_true(game.cast_spell(HERO, response, EffectTargets.on(prey)).ok)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "spell_resolved", "damage_dealt", "attack_ended", "match_ended"])
	assert_eq(guard.damage, 1, "l'attaque a porté")


## De même pendant un sort : le sort auquel on répond se résout, puis le match se termine.
func test_a_response_that_routs_lets_the_spell_resolve_first() -> void:
	_new_match(1)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
	var guard := fixture.put(hero, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var response := fixture.fast_spell_to_hand(hero, DAMAGE_SPELL)
	var mist := fixture.to_hand(bandits, TAP_SPELL)
	_start()
	hero.resources = DAMAGE_SPELL_COST
	bandits.resources = TAP_SPELL_COST
	assert_true(game.cast_spell(BANDITS, mist, EffectTargets.on(guard)).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	_watch()
	assert_true(game.cast_spell(HERO, response, EffectTargets.on(prey)).ok)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "spell_resolved", "spell_resolved", "match_ended"])
	assert_true(guard.tapped, "la Brume s'est résolue")


## Les bandits répondent à une attaque en tuant leur propre créature visée : la cible est perdue, mais
## la Déroute est atteinte. Aucune nouvelle cible n'est demandée à un match gagné : l'attaque est ratée.
func test_no_new_target_is_asked_once_an_objective_is_met() -> void:
	_new_match(1)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var target := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 5), FRONT, 1)
	var response := fixture.fast_spell_to_hand(bandits, DAMAGE_SPELL)
	_go_to_hero_turn()
	bandits.resources = DAMAGE_SPELL_COST
	game.end_phase(HERO)
	assert_true(game.attack(HERO, attacker, target).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	_watch()
	assert_true(game.cast_spell(BANDITS, response, EffectTargets.on(target)).ok)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "spell_resolved", "attack_missed", "attack_ended", "match_ended"])


## Sans objectif atteint, la même situation demande bien une nouvelle cible (GDD, Cible qui change).
func test_a_new_target_is_still_asked_while_no_objective_is_met() -> void:
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var target := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 5), FRONT, 1)
	var response := fixture.fast_spell_to_hand(bandits, DAMAGE_SPELL)
	_go_to_hero_turn()
	bandits.resources = DAMAGE_SPELL_COST
	game.end_phase(HERO)
	assert_true(game.attack(HERO, attacker, target).ok)
	assert_true(game.cast_spell(BANDITS, response, EffectTargets.on(target)).ok)
	assert_eq(_rout(), 1)
	assert_eq(game.awaited_decision(), MatchState.Decision.NEW_ATTACK_TARGET)


## Une Déroute par une capacité : les bandits ont un sort rapide jouable, mais aucune fenêtre ne
## s'ouvre après la victoire.
func test_the_match_ends_once_the_ability_that_routs_is_resolved() -> void:
	_new_match(1)
	var frog := fixture.put_card(hero, "rainette_lanceuse", FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.fast_spell_to_hand(bandits, TAP_SPELL)
	_go_to_hero_turn()
	bandits.resources = TAP_SPELL_COST
	_watch()
	assert_true(game.activate(HERO, frog, EffectTargets.on(prey)).ok)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "match_ended"])


## Sans victoire, la même capacité laisse bien la main aux bandits pour leur sort rapide.
func test_a_window_still_follows_an_ability_that_does_not_end_the_match() -> void:
	var frog := fixture.put_card(hero, "rainette_lanceuse", FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.fast_spell_to_hand(bandits, TAP_SPELL)
	_go_to_hero_turn()
	bandits.resources = TAP_SPELL_COST
	assert_true(game.activate(HERO, frog, EffectTargets.on(prey)).ok)
	assert_eq(_rout(), 1)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), BANDITS)


## Une Déroute par le poison, à la fin du tour : le match s'arrête là, sans fenêtre de fin de tour (le
## héros a pourtant un sort rapide jouable), sans défausse, et le tour ne passe pas.
func test_the_match_ends_once_the_poison_that_routs_has_struck() -> void:
	_new_match(1)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), BACK, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 5), FRONT, 0)
	prey.poisoned = true
	fixture.fast_spell_to_hand(hero, TAP_SPELL)
	_start()
	hero.resources = TAP_SPELL_COST
	var turn: int = game.state.turn_number
	game.end_phase(BANDITS)
	fixture.pass_all()
	_watch()
	game.end_phase(BANDITS)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["combat_phase_ended", "phase_changed", "damage_dealt", "match_ended"])
	assert_eq(game.state.phase, MatchState.Phase.END)
	assert_eq(game.state.turn_number, turn)
	assert_eq(game.state.active_player_index, BANDITS)


## Une Déroute par un sort rapide dans la fenêtre de fin de tour : la fenêtre ne continue pas, et le
## tour ne passe pas.
func test_the_match_ends_in_the_phase_window_where_a_spell_routs() -> void:
	_new_match(1)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), BACK, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var spell := fixture.fast_spell_to_hand(hero, DAMAGE_SPELL)
	_start()
	hero.resources = DAMAGE_SPELL_COST
	game.end_phase(BANDITS)
	fixture.pass_all()
	game.end_phase(BANDITS)
	assert_eq(game.awaited_decision(), MatchState.Decision.PHASE_WINDOW)
	assert_eq(game.awaited_player(), HERO)
	_watch()
	assert_true(game.cast_spell(HERO, spell, EffectTargets.on(prey)).ok)
	_assert_won_by(HERO)
	assert_eq_deep(order, ["damage_dealt", "spell_resolved", "match_ended"])
	assert_eq(game.state.active_player_index, BANDITS)


## Critère T41 : le match s'arrête dès qu'un des deux compteurs atteint son seuil, avec les seuils du
## GDD : cinq morts d'un côté, cinq vols de l'autre.
func test_five_routs_win_the_match() -> void:
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 9), FRONT, 0)
	_start()
	for kill: int in ROUT_THRESHOLD:
		assert_false(game.state.is_over(), "pas avant la %de mort" % ROUT_THRESHOLD)
		assert_eq(_rout(), kill)
		var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), FRONT, 0)
		prey.tapped = true
		fixture.end_turn()
		_attack(HERO, attacker, prey)
		if not game.state.is_over():
			fixture.end_turn()
	_assert_won_by(HERO)
	assert_eq(_rout(), ROUT_THRESHOLD)
	assert_eq(_loot(), 0)


func test_five_loots_win_the_match() -> void:
	fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	_start()
	for stolen: int in LOOT_THRESHOLD:
		assert_false(game.state.is_over(), "pas avant le %de vol" % LOOT_THRESHOLD)
		assert_eq(_loot(), stolen)
		_end_combat_phase(BANDITS)
		if not game.state.is_over():
			_go_to_next_turn_of(BANDITS)
	_assert_won_by(BANDITS)
	assert_eq(_loot(), LOOT_THRESHOLD)
	assert_eq(game.state.turn_number, 2 * LOOT_THRESHOLD - 1, "au 5e tour des bandits")


# --- Ressources du premier tour -------------------------------------------------------------------


## Critère T41 : avec 3 ressources de départ, le maximum vaut 3, 4, 5… jusqu'à 10, pour chaque joueur.
func test_with_3_starting_resources_the_maximum_goes_3_4_5_up_to_10() -> void:
	_new_match(ROUT_THRESHOLD, LOOT_THRESHOLD, _with_skirmish_resources)
	var seen: Array[Array] = [[], []]
	game.events.resources_changed.connect(
		func(player_index: int, resources: int, max_resources: int) -> void:
			assert_eq(resources, max_resources, "rechargées au début du tour")
			seen[player_index].append(max_resources)
	)
	_start()
	assert_eq(hero.max_resources, 0, "le héros n'a pas encore joué")
	for _turn: int in 19:
		fixture.end_turn()
	var expected: Array[int] = [3, 4, 5, 6, 7, 8, 9, 10, 10, 10]
	assert_eq_deep(seen[BANDITS], expected)
	assert_eq_deep(seen[HERO], expected)
	assert_eq(bandits.max_resources, RulesConfig.MAX_RESOURCES)


func test_the_starting_resources_of_the_rules_are_1() -> void:
	assert_eq(RulesConfig.DEFAULT_STARTING_RESOURCES, 1)
	assert_eq(MatchSetup.new().starting_resources, 1)
	assert_eq(ScenarioData.new().starting_resources, 1)
	_start()
	assert_eq(bandits.max_resources, 1)
	fixture.end_turn()
	assert_eq(hero.max_resources, 1)
	fixture.end_turn()
	assert_eq(bandits.max_resources, 2)


# --- Un seul camp a des commandants ---------------------------------------------------------------


func test_one_side_can_have_no_commanders() -> void:
	_new_match(ROUT_THRESHOLD, LOOT_THRESHOLD, _without_bandit_commanders, Callable(), true)
	assert_false(bandits.has_commanders())
	assert_null(bandits.front_commander)
	assert_null(bandits.back_commander)
	assert_true(hero.has_commanders())
	assert_eq(hero.front_commander.data.id, "general_batracien")
	_start()
	_assert_refused(game.activate_commander(BANDITS, FRONT), "Vous n'avez pas de commandants.")
	assert_true(game.valid_commander_targets(BANDITS, FRONT).is_empty())
	game.end_phase(BANDITS)
	assert_false(game.can_swap_commanders(BANDITS))
	_assert_refused(game.swap_commanders(BANDITS), "Vous n'avez pas de commandants.")
	fixture.end_turn()
	var tadpole_place: EffectTargets = game.valid_commander_targets(HERO, FRONT)[0]
	assert_true(game.activate_commander(HERO, FRONT, tadpole_place).ok, "Torita invoque son Têtard")
	fixture.pass_all()
	game.end_phase(HERO)
	assert_true(game.swap_commanders(HERO).ok)
	assert_eq(hero.back_commander.data.id, "general_batracien")
	fixture.end_turn()
	fixture.end_turn()
	assert_false(hero.back_commander.tapped, "ses commandants se dégagent au début de son tour")


## Critère T41 : un match se joue en entier avec un seul camp pourvu de commandants. Les decks et l'IA
## du POC, les objectifs et les ressources de l'escarmouche, et des Oiseaux sans commandants.
func test_a_whole_match_is_played_with_commanders_on_one_side_only() -> void:
	for seed_value: int in [1, 2, 3]:
		var setup: MatchSetup = MatchFactory.new().create_poc_setup(seed_value)
		var birds: int = setup.first_player_index
		var frogs: int = 1 - birds
		setup.front_commanders[birds] = null
		setup.back_commanders[birds] = null
		setup.starting_resources = SKIRMISH_STARTING_RESOURCES
		setup.objectives[frogs] = _objective(CardIds.ROUT_OBJECTIVE, ROUT_THRESHOLD)
		setup.objectives[birds] = _objective(CardIds.LOOT_OBJECTIVE, LOOT_THRESHOLD)
		var skirmish := Match.new(setup)
		var commander_uses: Array[int] = [0, 0]
		skirmish.events.commander_activated.connect(
			func(player_index: int, _c: Commander, _l: Board.Line, _t: EffectTargets) -> void:
				commander_uses[player_index] += 1
		)
		skirmish.start()
		assert_eq(MatchSimulation.play_to_the_end(skirmish), "", "graine %d" % seed_value)
		assert_eq(skirmish.state.outcome, MatchState.Outcome.VICTORY, "graine %d" % seed_value)
		assert_true(skirmish.objective_of(skirmish.state.winner_index).is_met(), "graine %d" % seed_value)
		assert_gt(commander_uses[frogs], 0, "graine %d : les Batraciens ont joué leurs commandants" % seed_value)
		assert_eq(commander_uses[birds], 0, "graine %d : les Oiseaux n'en ont pas" % seed_value)


# --- Un effet de commandant qui coûte des ressources ----------------------------------------------


## Critère T41 : un effet à 1 ressource est refusé, avec sa raison, sans ressource disponible.
func test_a_commander_effect_that_costs_1_resource_is_refused_without_resources() -> void:
	_new_paid_commander_match()
	var bird := fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	_start()
	bandits.resources = 0
	_assert_refused(
		game.activate_commander(BANDITS, FRONT, EffectTargets.on(bird)),
		"Pas assez de ressources : cet effet coûte 1, vous en avez 0."
	)
	assert_false(bandits.front_commander.tapped, "le commandant ne s'est pas engagé")
	assert_eq(game.attack_of(bird), 1)
	assert_true(game.valid_commander_targets(BANDITS, FRONT).is_empty(), "rien à proposer sans ressource")
	assert_eq(_commander_actions(BANDITS, FRONT), 0, "ni au joueur, ni à l'IA")


## Critère T41 : sinon le point est dépensé, à l'activation, avant l'effet.
func test_a_commander_effect_that_costs_1_resource_spends_it() -> void:
	_new_paid_commander_match()
	var bird := fixture.put(bandits, MatchFixture.creature(1, 0, 3), FRONT, 0)
	_start()
	bandits.resources = 1
	assert_eq(game.valid_commander_targets(BANDITS, FRONT).size(), 1)
	assert_eq(_commander_actions(BANDITS, FRONT), 1)
	game.events.resources_changed.connect(
		func(player_index: int, resources: int, _max: int) -> void:
			order.append("%d ressources %d" % [player_index, resources])
	)
	game.events.commander_activated.connect(
		func(_p: int, _c: Commander, _l: Board.Line, _t: EffectTargets) -> void: order.append("commandant")
	)
	game.events.entity_stats_changed.connect(func(_p: int, _e: CardInstance) -> void: order.append("effet"))
	assert_true(game.activate_commander(BANDITS, FRONT, EffectTargets.on(bird)).ok)
	assert_eq(bandits.resources, 0)
	assert_true(bandits.front_commander.tapped)
	assert_eq(game.attack_of(bird), 2)
	assert_eq_deep(order, ["%d ressources 0" % BANDITS, "commandant", "effet"])


## L'effet de l'autre ligne, sans coût, ne dépense rien (les commandants du POC).
func test_a_commander_effect_without_cost_spends_nothing() -> void:
	_new_paid_commander_match()
	var guard := fixture.put(hero, MatchFixture.creature(0, 2, 5), FRONT, 0)
	_start()
	bandits.resources = 0
	assert_true(
		game.activate_commander(BANDITS, BACK, EffectTargets.on(guard)).ok, "Bubos, derrière, ne coûte rien"
	)
	assert_eq(game.defense_of(guard), 1)
	assert_eq(bandits.resources, 0)


## L'effet enveloppé garde ses cibles : seul le coût s'ajoute.
func test_a_resource_cost_wraps_an_effect_without_changing_its_targets() -> void:
	var buff := BuffCreatureEffect.new(1, 0, 0, BuffCreatureEffect.Duration.THIS_TURN)
	var paid := ResourceCostEffect.new(buff, 2)
	assert_eq(paid.activation_resource_cost(), 2)
	assert_eq(buff.activation_resource_cost(), 0)
	assert_eq(paid.creature_target(), buff.creature_target())
	assert_eq(paid.place_target(), buff.place_target())
	assert_eq(paid.place_count(), buff.place_count())
	assert_false(paid.is_activated_ability(), "un commandant s'engage lui-même")
	# Des emplacements à choisir (un Têtard à poser), puis un choix entre deux effets (Torita).
	var tadpole := ResourceCostEffect.new(CreateTadpolesEffect.new(1), 1)
	assert_eq(tadpole.place_target(), CardEffect.PlaceTarget.FREE_SLOTS_FOR_TOKENS)
	assert_eq(tadpole.place_count(), 1)
	var modes: Array[CardEffect] = [CreateTadpolesEffect.new(1), SacrificeTadpoleToDrawEffect.new()]
	assert_eq_deep(ResourceCostEffect.new(ChooseOneEffect.new(modes), 1).modes(), modes)


## La condition propre à l'effet enveloppé est gardée : sacrifier un Têtard ne vise qu'un jeton Têtard.
func test_a_resource_cost_keeps_the_target_condition_of_its_effect() -> void:
	var sacrifice := SacrificeTadpoleToDrawEffect.new()
	var paid := ResourceCostEffect.new(sacrifice, 1)
	var creature := fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, 0)
	var context := EffectContext.new(game, hero, null, EffectTargets.on(creature))
	assert_ne(sacrifice.why_targets_rejected(context), "")
	assert_eq(paid.why_targets_rejected(context), sacrifice.why_targets_rejected(context))


# --- Outils ---------------------------------------------------------------------------------------


func _new_match(
	rout_threshold: int = ROUT_THRESHOLD, loot_threshold: int = LOOT_THRESHOLD, adjust: Callable = Callable(),
	create: Callable = Callable(), with_commanders: bool = false
) -> void:
	var objectives: Array[ObjectiveData] = [null, null]
	objectives[HERO] = _objective(CardIds.ROUT_OBJECTIVE, rout_threshold)
	objectives[BANDITS] = _objective(CardIds.LOOT_OBJECTIVE, loot_threshold)
	fixture = MatchFixture.new("", objectives, with_commanders, null, adjust, create)
	game = fixture.game
	bandits = fixture.first
	hero = fixture.second
	order = []


## Les commandants du POC, et celui de front coûte 1 ressource (voir PaidCommanderMatch).
func _new_paid_commander_match() -> void:
	_new_match(
		ROUT_THRESHOLD, LOOT_THRESHOLD, Callable(),
		func(setup: MatchSetup) -> Match: return PaidCommanderMatch.new(setup), true
	)


static func _with_skirmish_resources(setup: MatchSetup) -> void:
	setup.starting_resources = SKIRMISH_STARTING_RESOURCES


static func _without_bandit_commanders(setup: MatchSetup) -> void:
	setup.front_commanders[BANDITS] = null
	setup.back_commanders[BANDITS] = null


static func _objective(type: String, threshold: int) -> ObjectiveData:
	var data := ObjectiveData.new()
	data.type = type
	data.threshold = threshold
	return data


func _rout() -> int:
	return game.objective_of(HERO).counter


func _loot() -> int:
	return game.objective_of(BANDITS).counter


## Lance le match : la phase principale du premier tour des bandits.
func _start() -> void:
	game.start()
	fixture.pass_all()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


## Lance le match et passe le premier tour des bandits : la phase principale du premier tour du héros.
func _go_to_hero_turn() -> void:
	_start()
	fixture.end_turn()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


## Passe en phase de combat s'il le faut, et la créature attaque ; personne ne répond.
func _attack(player_index: int, attacker: CardInstance, target: CardInstance) -> void:
	if game.state.phase == MatchState.Phase.MAIN:
		game.end_phase(player_index)
	var result := game.attack(player_index, attacker, target)
	assert_true(result.ok, result.reason)
	fixture.pass_all()


## Le joueur lance ce sort de sa main sur cette créature, avec juste ce qu'il coûte ; personne ne répond.
func _cast(player: PlayerState, spell: CardInstance, cost: int, target: CardInstance) -> void:
	player.resources = cost
	var result := game.cast_spell(player.index, spell, EffectTargets.on(target))
	assert_true(result.ok, result.reason)
	fixture.pass_all()


## Le joueur actif termine sa phase principale s'il y est encore, puis sa phase de combat.
func _end_combat_phase(player_index: int) -> void:
	if game.state.phase == MatchState.Phase.MAIN:
		assert_true(game.end_phase(player_index).ok)
		fixture.pass_all()
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	assert_true(game.end_phase(player_index).ok)


## Termine le tour en cours (défausse de fin de tour comprise) et les suivants, jusqu'à la phase
## principale du prochain tour de ce joueur.
func _go_to_next_turn_of(player_index: int) -> void:
	for _turn: int in RulesConfig.PLAYER_COUNT:
		fixture.end_turn()
		if game.state.active_player_index == player_index and game.state.phase == MatchState.Phase.MAIN:
			return
	fail_test("le tour du joueur %d n'est pas venu." % player_index)


## Les actions « activer le commandant de cette ligne » que le moteur propose à ce joueur.
func _commander_actions(player_index: int, line: Board.Line) -> int:
	var count: int = 0
	for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER and action.commander_line == line:
			count += 1
	return count


## Note dans `order`, à partir de maintenant, les événements qui disent où le match s'arrête : ce qui
## se résout (dégâts, sorts, attaques, avancée), puis tout ce qui ne doit plus arriver après la
## victoire (une décision demandée, une phase, une fin ou un début de tour).
func _watch() -> void:
	var events: MatchEvents = game.events
	events.damage_dealt.connect(
		func(_p: int, _t: CardInstance, _a: int, _s: CardInstance, _k: MatchEvents.DamageKind, _d: int) -> void:
			order.append("damage_dealt")
	)
	events.spell_resolved.connect(func(_p: int, _c: CardInstance) -> void: order.append("spell_resolved"))
	events.attack_missed.connect(
		func(_p: int, _a: CardInstance, _t: CardInstance) -> void: order.append("attack_missed")
	)
	events.attack_ended.connect(
		func(_p: int, _a: CardInstance, _t: CardInstance) -> void: order.append("attack_ended")
	)
	events.entity_moved.connect(
		func(_p: int, _e: CardInstance, _l: Board.Line, _s: int, _c: MatchEvents.MoveCause) -> void:
			order.append("entity_moved")
	)
	events.combat_phase_ended.connect(
		func(_p: int, _c: Array[int], _t: bool) -> void: order.append("combat_phase_ended")
	)
	events.decision_required.connect(
		func(_p: int, _d: MatchState.Decision) -> void: order.append("decision_required")
	)
	events.phase_changed.connect(func(_p: int, _ph: MatchState.Phase) -> void: order.append("phase_changed"))
	events.turn_ended.connect(func(_p: int, _t: int) -> void: order.append("turn_ended"))
	events.turn_started.connect(func(_p: int, _t: int) -> void: order.append("turn_started"))
	events.match_ended.connect(func(_o: MatchState.Outcome, _w: int) -> void: order.append("match_ended"))


## Le match est gagné par ce joueur, annoncé une seule fois, et le moteur n'attend plus rien.
func _assert_won_by(player_index: int) -> void:
	assert_eq(game.state.outcome, MatchState.Outcome.VICTORY)
	assert_eq(game.state.winner_index, player_index)
	assert_eq(game.awaited_decision(), MatchState.Decision.NONE)
	assert_eq(game.awaited_player(), -1)
	if not order.is_empty():
		assert_eq(order.count("match_ended"), 1, "annoncé une seule fois")
		assert_eq(order.back(), "match_ended", "plus rien ne se passe ensuite")


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
