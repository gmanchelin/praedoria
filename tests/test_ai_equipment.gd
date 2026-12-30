extends GutTest
## L'IA, l'équipement et les maîtrises (T49 ; GDD, même section) : dans une escarmouche, l'IA du
## joueur se sert de chacun des huit équipements et des quatre maîtrises, sur la ligne et le héros qui le
## porte, et s'en passe quand il ne sert à rien. Chaque test vérifie l'effet sur le match (la mise à
## mort, les PV, les dégâts évités), pas seulement l'action choisie.
##
## Comme dans tests/test_ai_skirmish.gd, les bandits sont le premier joueur et le héros le second ;
## les mains sont vidées, et chaque test pose ce dont il a besoin.

const BANDITS: int = MatchFixture.FIRST_PLAYER
const HERO: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const LINES: Array[Board.Line] = [FRONT, BACK]
const THRESHOLD: int = 5
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
const HIGH_GUARD: String = "garde_haute"
const FEINT: String = "feinte"
const SOFT_HAND: String = "main_douce"
const SHARP_EYE: String = "oeil_vif"
## Un emplacement vide, dans les tenues des tests.
const NOTHING: String = ""
const MATCH_SEEDS: Array[int] = [1, 2, 3]
const SCENARIOS: Array[String] = [MatchFactory.AMBUSH_SCENARIO, MatchFactory.ATTACK_SCENARIO]

var fixture: MatchFixture
var game: Match
var bandits: PlayerState
var hero: PlayerState
var hero_ai: AiPlayer = AiPlayer.new(HERO)


# --- Les épées ------------------------------------------------------------------------------------


func test_the_wooden_sword_is_paid_for_a_kill() -> void:
	_check_sword_kills("epee_de_bois", 1, WARRIOR, FRONT)
	_check_sword_kills("epee_de_bois", 1, SCHOLAR, BACK)


func test_the_iron_sword_is_paid_for_a_kill() -> void:
	_check_sword_kills("epee_de_fer", 2, WARRIOR, BACK)
	_check_sword_kills("epee_de_fer", 2, SCHOLAR, FRONT)


## La cible garde plus de Défense que l'épée n'en perce : elle ne sert à rien, même de fer.
func test_a_sword_that_changes_nothing_is_not_paid() -> void:
	for sword: String in ["epee_de_bois", "epee_de_fer"]:
		_use_worn(sword, WARRIOR, FRONT)
		fixture.put(bandits, MatchFixture.creature(0, 5, 3), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(2, 9, 5), FRONT, 0)
		_check_nothing_is_activated(sword)


## L'attaquant tue déjà sa cible : l'épée n'y ajoute rien.
func test_a_sword_is_not_paid_for_a_kill_already_won() -> void:
	for sword: String in ["epee_de_bois", "epee_de_fer"]:
		_use_worn(sword, WARRIOR, FRONT)
		fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
		fixture.put(hero, MatchFixture.creature(3, 9, 5), FRONT, 0)
		_check_nothing_is_activated(sword)


## Aucune des deux épées ne suffit seule : l'IA paie les deux, sur la même créature.
func test_both_swords_add_up_for_a_kill() -> void:
	_use_active(WARRIOR, "epee_de_bois", SCHOLAR, "epee_de_fer")
	var prey := fixture.put(bandits, MatchFixture.creature(0, 3, 1), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
	hero.resources = 2
	assert_eq(_activated_lines(_play_phase()).size(), 2)
	_play_phase()
	assert_false(bandits.board.contains(prey))
	assert_eq(_rout(), 1)


# --- Les boucliers --------------------------------------------------------------------------------


func test_the_wooden_shield_protects_the_threatened_creature() -> void:
	_check_shield_protects("bouclier_de_bois", 1, SCHOLAR, FRONT)
	_check_shield_protects("bouclier_de_bois", 1, WARRIOR, BACK)


func test_the_iron_shield_protects_the_threatened_creature() -> void:
	_check_shield_protects("bouclier_de_fer", 2, WARRIOR, FRONT)
	_check_shield_protects("bouclier_de_fer", 2, SCHOLAR, BACK)


## Deux créatures craignent la même attaque, une seule en mourrait : le bouclier va à celle-là, quel
## que soit son emplacement.
func test_a_shield_goes_to_the_creature_it_saves() -> void:
	for slot: int in 2:
		_use_worn("bouclier_de_bois", WARRIOR, BACK)
		fixture.put(bandits, MatchFixture.creature(1, 9, 9), FRONT, 0)
		var dying := fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, slot)
		fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 1 - slot)
		var played: Array[MatchAction] = _play_phase()
		assert_eq(_activated_lines(played), [BACK])
		assert_eq(played[0].targets.creature, dying, "emplacement %d" % slot)


func test_a_shield_is_not_paid_without_a_threat() -> void:
	for shield: String in ["bouclier_de_bois", "bouclier_de_fer"]:
		_use_worn(shield, WARRIOR, BACK)
		fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0)
		_check_nothing_is_activated("%s, personne en face" % shield)
		_use_worn(shield, WARRIOR, BACK)
		fixture.put(bandits, MatchFixture.creature(2, 9, 9), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(0, 2, 3), FRONT, 0)
		_check_nothing_is_activated("%s, une Défense qui suffit déjà" % shield)


## Une créature qui reste engagée pendant son prochain tour (Troubadour, Brume du Marais) n'attaquera
## pas : elle ne menace personne.
func test_a_shield_is_not_paid_against_a_locked_creature() -> void:
	_use_worn("bouclier_de_bois", WARRIOR, BACK)
	var locked := fixture.put(bandits, MatchFixture.creature(2, 9, 9), FRONT, 0)
	locked.tapped = true
	locked.stays_tapped = true
	fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0)
	_check_nothing_is_activated("le seul ennemi reste engagé")


# --- Les arcs -------------------------------------------------------------------------------------


## Le but des arcs : une proie à l'abri derrière un mur, qu'une portée 1 n'atteint pas.
func test_the_wooden_bow_reaches_the_back_line() -> void:
	_check_bow_reaches_the_back_line("arc_de_bois", 2, WARRIOR, FRONT)
	_check_bow_reaches_the_back_line("arc_de_bois", 2, SCHOLAR, BACK)


## L'Arc de fer donne aussi 1 d'Attaque : sans lui, l'attaquant n'aurait fait que blesser.
func test_the_iron_bow_reaches_and_kills_on_the_back_line() -> void:
	_check_bow_reaches_the_back_line("arc_de_fer", 1, SCHOLAR, FRONT)
	_check_bow_reaches_the_back_line("arc_de_fer", 1, WARRIOR, BACK)


## D'une ligne arrière, une portée 1 n'atteint rien : avec l'arc, elle frappe la ligne de front.
func test_a_bow_lets_a_creature_attack_from_the_back_line() -> void:
	for bow: String in ["arc_de_bois", "arc_de_fer"]:
		_use_worn(bow, WARRIOR, FRONT)
		var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(0, 9, 9), FRONT, 0)
		var shooter := fixture.put(hero, MatchFixture.creature(2, 0, 2), BACK, 0)
		var played: Array[MatchAction] = _play_phase()
		assert_eq(_activated_lines(played), [FRONT], bow)
		assert_eq(played[0].targets.creature, shooter, bow)
		_play_phase()
		assert_false(bandits.board.contains(prey), bow)


## La portée est exacte : avec l'arc, l'attaquant n'atteindrait plus la seule proie, devant lui.
func test_a_bow_that_reaches_no_better_target_is_not_used() -> void:
	for bow: String in ["arc_de_bois", "arc_de_fer"]:
		_use_worn(bow, WARRIOR, FRONT)
		var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 2), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(2, 9, 5), FRONT, 0)
		_check_nothing_is_activated(bow)
		_play_phase()
		assert_false(bandits.board.contains(prey), "%s : l'attaque ordinaire a tué" % bow)


## L'Arc de fer et une épée ne s'ajoutent que sur une cible que la nouvelle portée atteint. Ici la proie
## est devant, l'arc l'en éloigne : payer l'épée en comptant sur lui serait à perte.
func test_a_sword_does_not_count_on_the_bow_for_a_target_the_bow_leaves_out_of_reach() -> void:
	_use_active(WARRIOR, "epee_de_bois", SCHOLAR, "arc_de_fer")
	fixture.put(bandits, MatchFixture.creature(0, 2, 1), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
	_check_nothing_is_activated("ni l'épée, ni l'arc")


## La même proie derrière : l'arc l'atteint, l'épée ajoute le point qui manque.
func test_the_iron_bow_and_a_sword_add_up_on_the_back_line() -> void:
	_use_active(WARRIOR, "epee_de_bois", SCHOLAR, "arc_de_fer")
	fixture.put(bandits, MatchFixture.creature(0, 9, 9), FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 2, 1), BACK, 0)
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
	assert_eq(_activated_lines(_play_phase()).size(), 2)
	_play_phase()
	assert_false(bandits.board.contains(prey))


# --- La Longue-vue --------------------------------------------------------------------------------


func test_the_spyglass_puts_under_the_deck_a_card_too_expensive_for_next_turn() -> void:
	for line: Board.Line in LINES:
		for hero_id: String in [WARRIOR, SCHOLAR]:
			_use_worn("longue_vue", hero_id, line)
			var expensive := CardInstance.new(fixture.card("grande_salamandre_ancestrale"))
			hero.deck.append(expensive)
			assert_eq(_kinds(_play_phase()), [
				MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.PUT_UNDER_DECK, MatchAction.Kind.END_PHASE,
			])
			assert_eq(hero.deck[0], expensive, "sous le deck")


## Regarder ne coûte rien ; mettre dessous une carte jouable coûterait cette carte.
func test_the_spyglass_leaves_a_payable_card_on_top() -> void:
	for line: Board.Line in LINES:
		_use_worn("longue_vue", WARRIOR, line)
		var cheap := CardInstance.new(fixture.card("grenouille_sentinelle"))
		hero.deck.append(cheap)
		assert_eq(_kinds(_play_phase()), [
			MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.PUT_BACK_ON_DECK, MatchAction.Kind.END_PHASE,
		])
		assert_eq(hero.deck.back(), cheap, "sur le deck")


# --- La Trousse de simples ------------------------------------------------------------------------


func test_the_healing_kit_heals_a_wounded_creature() -> void:
	for line: Board.Line in LINES:
		for hero_id: String in [WARRIOR, SCHOLAR]:
			_use_worn("trousse_de_simples", hero_id, line)
			fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0)
			var wounded := fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 1)
			wounded.damage = 2
			assert_eq(_activated_lines(_play_phase()), [line])
			assert_eq(wounded.damage, 1)
			assert_eq(hero.resources, 2)


func test_the_healing_kit_is_not_paid_without_a_wound() -> void:
	for line: Board.Line in LINES:
		_use_worn("trousse_de_simples", SCHOLAR, line)
		fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0)
		_check_nothing_is_activated("personne n'est blessé")


# --- Les emplacements vides -----------------------------------------------------------------------


## Aucun objet nulle part : aucune action de commandant, aucun échange, et l'IA joue le reste du tour.
func test_heroes_without_equipment_do_nothing_and_do_not_break_the_ai() -> void:
	_use_active(WARRIOR, NOTHING, SCHOLAR, NOTHING)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
	assert_eq(_legal_commander_lines().size(), 0)
	assert_eq(AiEffects.swap_gain(AiView.new(game, HERO)), 0.0)
	assert_eq(AiEffects.boost_still_available(AiView.new(game, HERO)), 0)
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.END_PHASE])
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.ATTACK, MatchAction.Kind.END_PHASE])
	assert_false(bandits.board.contains(prey))


## Un seul emplacement vide : l'autre ligne agit, celle-là n'a aucune action.
func test_an_empty_line_has_no_action_and_the_other_one_still_acts() -> void:
	for line: Board.Line in LINES:
		_use_worn("trousse_de_simples", WARRIOR, line)
		fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0).damage = 1
		assert_eq(_legal_commander_lines(), [line])
		assert_eq(_activated_lines(_play_phase()), [line])


# --- Échanger les héros ---------------------------------------------------------------------------


## L'épée est sur la ligne arrière du guerrier, qui est devant : l'IA échange, s'en sert au tour
## suivant, et ne revient pas en arrière.
func test_the_ai_swaps_to_bring_the_sword_into_play_and_keeps_it() -> void:
	_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, BACK, "epee_de_fer"], [SCHOLAR, BACK, "longue_vue"]])
	var prey := fixture.put(bandits, MatchFixture.creature(0, 0, 3), FRONT, 0)
	_to_combat()
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.SWAP_COMMANDERS, MatchAction.Kind.END_PHASE])
	assert_eq(hero.back_commander.data.id, WARRIOR)
	_go_to_next_hero_turn()
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
	assert_eq(_activated_lines(_play_phase()), [BACK])
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.ATTACK, MatchAction.Kind.END_PHASE])
	assert_false(bandits.board.contains(prey))
	assert_eq(hero.back_commander.data.id, WARRIOR)


## Tout objet vaut mieux qu'un emplacement vide : l'échange ne coûte rien, et sans lui l'objet ne
## servirait de tout le match.
func test_the_ai_swaps_an_empty_line_for_any_useful_equipment() -> void:
	for item: String in [
		"epee_de_bois", "epee_de_fer", "bouclier_de_bois", "bouclier_de_fer", "arc_de_bois", "arc_de_fer",
		"longue_vue",
	]:
		_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, BACK, item]])
		_to_combat()
		assert_eq(
			_kinds(_play_phase()), [MatchAction.Kind.SWAP_COMMANDERS, MatchAction.Kind.END_PHASE], item
		)
		_go_to_next_hero_turn()
		_to_combat()
		assert_eq(_kinds(_play_phase()), [MatchAction.Kind.END_PHASE], "%s : pas de retour" % item)


## Rien de mieux dans l'autre disposition : l'IA ne bouge pas.
func test_the_ai_does_not_swap_away_from_the_better_equipment() -> void:
	_use_outfit(WARRIOR, SCHOLAR, [
		[WARRIOR, FRONT, "epee_de_fer"], [WARRIOR, BACK, "arc_de_bois"],
		[SCHOLAR, FRONT, "longue_vue"], [SCHOLAR, BACK, "bouclier_de_bois"],
	])
	_to_combat()
	assert_true(game.can_swap_commanders(HERO))
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.END_PHASE])


## L'échange demande un héros dégagé. Quand l'autre disposition vaut bien plus, l'IA n'engage pas le
## second pour un petit effet : elle échange.
func test_the_ai_keeps_a_hero_untapped_to_swap_when_the_other_layout_is_worth_more() -> void:
	_use_outfit(WARRIOR, SCHOLAR, [
		[WARRIOR, FRONT, "longue_vue"], [WARRIOR, BACK, "epee_de_fer"],
		[SCHOLAR, FRONT, "arc_de_fer"], [SCHOLAR, BACK, "trousse_de_simples"],
	])
	fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0).damage = 1
	assert_eq(_activated_lines(_play_phase()).size(), 1)
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.SWAP_COMMANDERS, MatchAction.Kind.END_PHASE])
	assert_eq(hero.front_commander.data.id, SCHOLAR)


## Mais une mise à mort vaut plus que l'échange : elle engage les deux héros s'il le faut.
func test_the_ai_gives_up_the_swap_for_a_kill() -> void:
	_use_outfit(WARRIOR, SCHOLAR, [
		[WARRIOR, FRONT, "epee_de_bois"], [WARRIOR, BACK, "arc_de_fer"],
		[SCHOLAR, FRONT, "epee_de_fer"], [SCHOLAR, BACK, "longue_vue"],
	])
	var prey := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	fixture.put(hero, MatchFixture.creature(2, 9, 5), FRONT, 0)
	assert_true(_activated_lines(_play_phase()).has(FRONT))
	_play_phase()
	assert_false(bandits.board.contains(prey))


# --- Les maîtrises --------------------------------------------------------------------------------


## L'épée payée pour une mise à mort laisse 1 de Défense à la créature pendant le tour adverse : l'attaque
## des bandits lui inflige 1 dégât de moins.
func test_high_guard_also_protects_the_creature_the_sword_sends_to_kill() -> void:
	for line: Board.Line in LINES:
		_check_high_guard_kills_and_protects("epee_de_bois", 1, line)
		_check_high_guard_kills_and_protects("epee_de_fer", 2, line)


## Deux créatures tueraient aussi bien la Belette avec l'épée ; une seule craint l'attaque adverse. Avec
## Garde haute, l'épée va à celle-là, quel que soit son emplacement ; sans elle, à la première.
func test_high_guard_sends_the_sword_to_the_threatened_creature() -> void:
	for slot: int in 2:
		for has_high_guard: bool in [true, false]:
			var masteries: Array = [[WARRIOR, HIGH_GUARD, FRONT]] if has_high_guard else []
			_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, "epee_de_bois"]], masteries)
			fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
			fixture.put(bandits, MatchFixture.creature(2, 9, 9), FRONT, 1)
			var threatened := fixture.put(hero, MatchFixture.creature(2, 0, 5), FRONT, slot)
			fixture.put(hero, MatchFixture.creature(2, 9, 5), FRONT, 1 - slot)
			var chosen: CardInstance = _play_phase()[0].targets.creature
			var label: String = "emplacement %d, Garde haute : %s" % [slot, has_high_guard]
			assert_eq(chosen == threatened, has_high_guard or slot == 0, label)


## Aucune attaque n'y gagne, mais une créature est menacée : l'épée vaut alors un Bouclier de bois, au
## même prix, et l'IA la paie comme lui. Personne en face : elle ne sert à rien.
func test_high_guard_makes_the_sword_worth_a_shield() -> void:
	_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, "epee_de_bois"]], [[WARRIOR, HIGH_GUARD, FRONT]])
	var enemy := fixture.put(bandits, MatchFixture.creature(1, 9, 9), FRONT, 0)
	var threatened := fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, 0)
	assert_eq(_activated_lines(_play_phase()), [FRONT])
	_bandits_attack(enemy, threatened)
	assert_true(hero.board.contains(threatened), "sauvée par Garde haute")
	_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, "epee_de_bois"]], [[WARRIOR, HIGH_GUARD, FRONT]])
	fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, 0)
	_check_nothing_is_activated("Garde haute, personne en face")


## La Défense de Garde haute ne prend pas la ressource d'une invocation.
func test_high_guard_does_not_delay_a_summon() -> void:
	_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, "epee_de_bois"]], [[WARRIOR, HIGH_GUARD, FRONT]])
	fixture.put(bandits, MatchFixture.creature(1, 9, 9), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, 0)
	fixture.to_hand(hero, "salamandre_gardienne")
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.SUMMON, MatchAction.Kind.END_PHASE])
	assert_eq(hero.resources, 0)


## Garde haute ne renforce qu'une épée : avec un arc, la créature menacée n'y gagne rien.
func test_high_guard_without_a_sword_gives_nothing() -> void:
	for bow: String in ["arc_de_bois", "arc_de_fer"]:
		_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, bow]], [[WARRIOR, HIGH_GUARD, FRONT]])
		fixture.put(bandits, MatchFixture.creature(1, 9, 9), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(0, 0, 1), FRONT, 0)
		_check_nothing_is_activated(bow)


## Une créature blessée de 2, une autre de 1 : la Trousse va à la première, et lui rend ses 2 PV.
func test_soft_hand_heals_2_hp_of_the_most_wounded_creature() -> void:
	for line: Board.Line in LINES:
		_use_scholar("trousse_de_simples", SOFT_HAND, line)
		var scratched := fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0)
		scratched.damage = 1
		var wounded := fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 1)
		wounded.damage = 2
		assert_eq(_activated_lines(_play_phase()), [line])
		assert_eq(wounded.damage, 0)
		assert_eq(scratched.damage, 1)
		assert_eq(hero.resources, 2, "le prix de la Trousse, pas plus")


## Sans la Trousse, Main douce ne soigne personne ; et la Trousse du guerrier ne rend que 1 PV.
func test_soft_hand_without_the_healing_kit_gives_nothing() -> void:
	_use_scholar("bouclier_de_bois", SOFT_HAND, BACK)
	fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0).damage = 2
	_check_nothing_is_activated("Main douce sans Trousse")
	_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, "trousse_de_simples"]], [[SCHOLAR, SOFT_HAND, FRONT]])
	var wounded := fixture.put(hero, MatchFixture.creature(0, 0, 3), FRONT, 0)
	wounded.damage = 2
	assert_eq(_activated_lines(_play_phase()), [FRONT])
	assert_eq(wounded.damage, 1, "la Trousse du guerrier")


## Il manque 1 point pour percer la Défense de la proie : Feinte le donne, sur chaque ligne et pour chaque
## héros. L'épée posée sur sa ligne n'y est plus.
func test_the_feint_is_paid_for_a_kill() -> void:
	for line: Board.Line in LINES:
		for hero_id: String in [WARRIOR, SCHOLAR]:
			var label: String = "%s, ligne %d" % [hero_id, line]
			_use_feint(hero_id, line)
			var commander: CommanderData = hero.commander_on(line).data
			assert_eq(commander.id, hero_id, label)
			assert_true(commander.has_technique_on(line), label)
			assert_null(commander.equipment_on(line), "%s : la technique a pris la place de l'épée" % label)
			var prey := fixture.put(bandits, MatchFixture.creature(0, 1, 1), FRONT, 0)
			fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
			var played: Array[MatchAction] = _play_phase()
			assert_eq(_activated_lines(played), [line], label)
			assert_eq(played[0].targets.creature, prey, label)
			assert_eq(game.defense_of(prey), 0, label)
			assert_eq(hero.resources, 2, label)
			_play_phase()
			assert_false(bandits.board.contains(prey), label)
			assert_eq(_rout(), 1, label)


func test_a_feint_that_changes_nothing_is_not_paid() -> void:
	for line: Board.Line in LINES:
		_use_feint(WARRIOR, line)
		fixture.put(bandits, MatchFixture.creature(0, 0, 5), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
		_check_nothing_is_activated("aucune Défense à retirer")
		_use_feint(WARRIOR, line)
		fixture.put(bandits, MatchFixture.creature(0, 5, 3), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(2, 9, 5), FRONT, 0)
		_check_nothing_is_activated("une Défense encore trop haute")
		_use_feint(WARRIOR, line)
		fixture.put(bandits, MatchFixture.creature(0, 1, 1), FRONT, 0)
		fixture.put(hero, MatchFixture.creature(2, 9, 5), FRONT, 0)
		_check_nothing_is_activated("une mise à mort déjà acquise")
		_use_feint(WARRIOR, line)
		fixture.put(bandits, MatchFixture.creature(0, 1, 1), FRONT, 0)
		_check_nothing_is_activated("personne pour attaquer")


## La seule créature qui attaque tuera la Belette : baisser la Défense de sa voisine, pour une blessure
## que personne n'infligera, serait payé pour rien.
func test_the_feint_is_not_paid_on_a_target_nobody_will_attack() -> void:
	for line: Board.Line in LINES:
		_use_feint(WARRIOR, line)
		var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
		fixture.put(bandits, MatchFixture.creature(0, 3, 9), FRONT, 1)
		fixture.put(hero, MatchFixture.creature(3, 9, 5), FRONT, 0)
		_check_nothing_is_activated("l'attaquant a mieux à faire, ligne %d" % line)
		_play_phase()
		assert_false(bandits.board.contains(weasel))


## Une seconde créature est libre : elle profite de la Feinte pendant que la première tue la Belette.
func test_the_feint_is_paid_for_a_second_attacker() -> void:
	_use_feint(WARRIOR, FRONT)
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(bandits, MatchFixture.creature(0, 1, 1), FRONT, 1)
	fixture.put(hero, MatchFixture.creature(4, 9, 5), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 1)
	assert_eq(_play_phase()[0].targets.creature, prey)
	_play_phase()
	assert_eq(_rout(), 2)
	assert_false(bandits.board.contains(weasel) or bandits.board.contains(prey))


## Une autre créature tue déjà la proie : que la Feinte permette à la seconde de le faire aussi n'apporte
## rien.
func test_the_feint_is_not_paid_when_another_attacker_already_kills() -> void:
	_use_feint(WARRIOR, FRONT)
	fixture.put(bandits, MatchFixture.creature(0, 1, 1), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(2, 9, 5), FRONT, 1)
	_check_nothing_is_activated("la proie meurt déjà")


## L'épée du guerrier et la Feinte du lettré s'ajoutent sur la même proie.
func test_the_feint_and_a_sword_add_up_for_a_kill() -> void:
	_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, "epee_de_bois"]], [[SCHOLAR, FEINT, BACK]])
	var prey := fixture.put(bandits, MatchFixture.creature(0, 2, 1), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 9, 5), FRONT, 0)
	assert_eq(_activated_lines(_play_phase()).size(), 2)
	_play_phase()
	assert_false(bandits.board.contains(prey))


## Deux cartes regardées, une seule payable au prochain tour : elle revient dessus, l'autre va dessous,
## dans quelque ordre qu'elles soient.
func test_sharp_eye_keeps_the_payable_card_on_top() -> void:
	_check_sharp_eye_keeps("grenouille_sentinelle", "grande_salamandre_ancestrale")


## Les deux sont payables : la plus chère dessus.
func test_sharp_eye_keeps_the_most_expensive_payable_card_on_top() -> void:
	_check_sharp_eye_keeps("crapaud_a_peau_toxique", "grenouille_sentinelle")


func test_sharp_eye_with_a_single_card_in_the_deck_puts_it_back() -> void:
	for line: Board.Line in LINES:
		_use_scholar("longue_vue", SHARP_EYE, line)
		var last := CardInstance.new(fixture.card("grande_salamandre_ancestrale"))
		hero.deck.assign([last])
		assert_eq(_kinds(_play_phase()), [
			MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.PUT_BACK_ON_DECK, MatchAction.Kind.END_PHASE,
		])
		assert_eq(hero.deck.size(), 1)
		assert_eq(hero.deck[0], last)


## Sans la Longue-vue, Œil vif ne regarde rien ; et celle du guerrier ne regarde qu'une carte.
func test_sharp_eye_without_the_spyglass_gives_nothing() -> void:
	_use_scholar("trousse_de_simples", SHARP_EYE, BACK)
	var deck: Array[CardInstance] = hero.deck.duplicate()
	_check_nothing_is_activated("Œil vif sans Longue-vue")
	assert_true(hero.deck == deck, "le deck n'a pas bougé")
	_use_outfit(WARRIOR, SCHOLAR, [[WARRIOR, FRONT, "longue_vue"]], [[SCHOLAR, SHARP_EYE, FRONT]])
	var second := CardInstance.new(fixture.card("grenouille_sentinelle"))
	var top := CardInstance.new(fixture.card("grande_salamandre_ancestrale"))
	hero.deck.append_array([second, top])
	assert_eq(_kinds(_play_phase()), [
		MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.PUT_UNDER_DECK, MatchAction.Kind.END_PHASE,
	])
	assert_eq(hero.deck.back(), second)
	assert_eq(hero.deck[0], top)


# --- Des parties entières -------------------------------------------------------------------------


## Des tenues variées, dont une vide et des lignes vides, dans chaque escarmouche : l'IA va au bout sans
## action illégale.
func test_whole_skirmishes_end_whatever_the_heroes_wear() -> void:
	var outfits: Array[Array] = [
		[],
		[[WARRIOR, BACK, "arc_de_bois"]],
		[[WARRIOR, FRONT, "arc_de_fer"], [WARRIOR, BACK, "bouclier_de_fer"], [SCHOLAR, BACK, "epee_de_fer"]],
		[
			[WARRIOR, FRONT, "trousse_de_simples"], [WARRIOR, BACK, "longue_vue"],
			[SCHOLAR, FRONT, "bouclier_de_bois"], [SCHOLAR, BACK, "arc_de_bois"],
		],
	]
	for scenario_id: String in SCENARIOS:
		for outfit: Array in outfits:
			for seed_value: int in MATCH_SEEDS:
				var setup: MatchSetup = MatchFactory.new().create_setup(scenario_id, seed_value)
				assert_true(setup.wear(_placements(outfit)).ok)
				var skirmish := Match.new(setup)
				skirmish.start()
				var label: String = "%s, graine %d, %s" % [scenario_id, seed_value, outfit]
				assert_eq(MatchSimulation.play_to_the_end(skirmish), "", label)
				assert_eq(skirmish.state.outcome, MatchState.Outcome.VICTORY, label)


## Chaque maîtrise, dans chaque escarmouche : l'IA va au bout sans action refusée, et s'en est servie.
func test_whole_skirmishes_end_whatever_the_heroes_have_learned() -> void:
	var cases: Array[Array] = [
		[[[WARRIOR, FRONT, "epee_de_bois"]], [[WARRIOR, HIGH_GUARD, FRONT]], "Épée de bois + Garde haute"],
		[[[SCHOLAR, BACK, "trousse_de_simples"]], [[SCHOLAR, SOFT_HAND, FRONT]], "Trousse de simples + Main douce"],
		[[[SCHOLAR, BACK, "longue_vue"]], [[SCHOLAR, SHARP_EYE, FRONT]], "Longue-vue + Œil vif"],
		[[], [[WARRIOR, FEINT, FRONT], [SCHOLAR, FEINT, BACK]], "Feinte"],
	]
	for scenario_id: String in SCENARIOS:
		for case: Array in cases:
			var effect_name: String = case[2]
			var used: Array[String] = []
			for seed_value: int in MATCH_SEEDS:
				var setup: MatchSetup = MatchFactory.new().create_setup(scenario_id, seed_value)
				var outfit: Array = case[0]
				var masteries: Array = case[1]
				assert_true(setup.wear(_placements(outfit)).ok)
				assert_true(setup.learn(_choices(masteries)).ok)
				var skirmish := Match.new(setup)
				skirmish.events.commander_activated.connect(
					func(_player_index: int, commander: Commander, line: Board.Line, _targets: EffectTargets) -> void:
						used.append(SimulationOutfit.effect_name(commander.data, line))
				)
				skirmish.start()
				var label: String = "%s, graine %d, %s" % [scenario_id, seed_value, effect_name]
				assert_eq(MatchSimulation.play_to_the_end(skirmish), "", label)
				assert_eq(skirmish.state.outcome, MatchState.Outcome.VICTORY, label)
			assert_has(used, effect_name, scenario_id)


# --- Vérifications communes -----------------------------------------------------------------------


## Il manque à l'attaquant exactement le bonus de l'épée pour tuer la Belette (3 PV, 0 de Défense).
func _check_sword_kills(sword: String, bonus: int, hero_id: String, line: Board.Line) -> void:
	_use_worn(sword, hero_id, line)
	var label: String = "%s, %s, ligne %d" % [sword, hero_id, line]
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(3 - bonus, 9, 5), FRONT, 0)
	var played: Array[MatchAction] = _play_phase()
	assert_eq(_activated_lines(played), [line], label)
	assert_eq(played[0].targets.creature, attacker, label)
	assert_eq(game.attack_of(attacker), 3, label)
	assert_eq(hero.resources, 2, label)
	_play_phase()
	assert_false(bandits.board.contains(weasel), label)
	assert_eq(_rout(), 1, label)


## L'attaque adverse vaut exactement la Défense que donne le bouclier : au tour des bandits, elle
## n'inflige plus rien.
func _check_shield_protects(shield: String, bonus: int, hero_id: String, line: Board.Line) -> void:
	_use_worn(shield, hero_id, line)
	var label: String = "%s, %s, ligne %d" % [shield, hero_id, line]
	var enemy := fixture.put(bandits, MatchFixture.creature(bonus, 9, 9), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(0, 9, 9), FRONT, 0)
	var threatened := fixture.put(hero, MatchFixture.creature(0, 0, bonus), FRONT, 1)
	var played: Array[MatchAction] = _play_phase()
	assert_eq(_activated_lines(played), [line], label)
	assert_eq(played[0].targets.creature, threatened, label)
	assert_eq(hero.resources, 2, label)
	fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS, label)
	assert_true(game.end_phase(BANDITS).ok, label)
	fixture.pass_all()
	assert_true(game.attack(BANDITS, enemy, threatened).ok, label)
	fixture.pass_all()
	assert_true(hero.board.contains(threatened), label)
	assert_eq(threatened.damage, 0, label)


## Un mur devant, une Pie (2 PV) derrière : seule la portée de l'arc y mène.
func _check_bow_reaches_the_back_line(bow: String, attack: int, hero_id: String, line: Board.Line) -> void:
	_use_worn(bow, hero_id, line)
	var label: String = "%s, %s, ligne %d" % [bow, hero_id, line]
	fixture.put(bandits, MatchFixture.creature(0, 9, 9), FRONT, 0)
	var magpie := fixture.put_card(bandits, "pie_voleuse", BACK, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(attack, 9, 5), FRONT, 0)
	var played: Array[MatchAction] = _play_phase()
	assert_eq(_activated_lines(played), [line], label)
	assert_eq(played[0].targets.creature, attacker, label)
	assert_eq(game.range_of(attacker), 2, label)
	assert_eq(hero.resources, 3, "%s : un arc est gratuit" % label)
	_play_phase()
	assert_false(bandits.board.contains(magpie), label)
	assert_eq(_rout(), 1, label)


## Il manque à l'attaquant exactement le bonus de l'épée pour tuer la Belette ; un autre bandit, de 2
## d'Attaque, le frappe ensuite : 1 dégât au lieu de 2.
func _check_high_guard_kills_and_protects(sword: String, bonus: int, line: Board.Line) -> void:
	var label: String = "%s, ligne %d" % [sword, line]
	var front_id: String = WARRIOR if line == FRONT else SCHOLAR
	var back_id: String = SCHOLAR if line == FRONT else WARRIOR
	_use_outfit(front_id, back_id, [[WARRIOR, line, sword]], [[WARRIOR, HIGH_GUARD, FRONT]])
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var enemy := fixture.put(bandits, MatchFixture.creature(2, 9, 9), FRONT, 1)
	var attacker := fixture.put(hero, MatchFixture.creature(3 - bonus, 0, 5), FRONT, 0)
	assert_eq(_activated_lines(_play_phase()), [line], label)
	assert_eq(hero.resources, 2, "%s : le prix de l'épée, pas plus" % label)
	_play_phase()
	assert_false(bandits.board.contains(weasel), label)
	_bandits_attack(enemy, attacker)
	assert_eq(attacker.damage, 1, label)


## Œil vif remet `kept_id` sur le dessus du deck et `other_id` tout en dessous.
func _check_sharp_eye_keeps(kept_id: String, other_id: String) -> void:
	for line: Board.Line in LINES:
		for kept_is_first: bool in [true, false]:
			var label: String = "ligne %d, déjà dessus : %s" % [line, kept_is_first]
			_use_scholar("longue_vue", SHARP_EYE, line)
			var third: CardInstance = hero.deck.back()
			var kept := CardInstance.new(fixture.card(kept_id))
			var other := CardInstance.new(fixture.card(other_id))
			hero.deck.append_array([other, kept] if kept_is_first else [kept, other])
			var deck_size: int = hero.deck.size()
			assert_eq(_kinds(_play_phase()), [
				MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.PUT_BACK_ON_DECK, MatchAction.Kind.END_PHASE,
			], label)
			assert_eq(hero.deck.size(), deck_size, label)
			assert_eq(hero.deck[-1], kept, label)
			assert_eq(hero.deck[-2], third, label)
			assert_eq(hero.deck[0], other, label)


## Au tour des bandits, `enemy` attaque `target`.
func _bandits_attack(enemy: CardInstance, target: CardInstance) -> void:
	if game.state.active_player_index == HERO:
		fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_true(game.end_phase(BANDITS).ok)
	fixture.pass_all()
	assert_true(game.attack(BANDITS, enemy, target).ok)
	fixture.pass_all()


## L'IA termine sa phase principale sans rien activer ni payer, alors qu'elle le pourrait.
func _check_nothing_is_activated(label: String) -> void:
	var resources: int = hero.resources
	assert_eq(_kinds(_play_phase()), [MatchAction.Kind.END_PHASE], label)
	assert_eq(hero.resources, resources, label)


# --- Outils ---------------------------------------------------------------------------------------


## Un seul objet en tout, porté par `hero_id` sur la ligne où il se tient ; l'autre héros n'a rien.
func _use_worn(item: String, hero_id: String, line: Board.Line) -> void:
	var other: String = SCHOLAR if hero_id == WARRIOR else WARRIOR
	if line == FRONT:
		_use_active(hero_id, item, other, NOTHING)
	else:
		_use_active(other, NOTHING, hero_id, item)


## Chaque héros ne porte que l'objet de la ligne où il se tient (NOTHING : aucun).
func _use_active(front_id: String, front_item: String, back_id: String, back_item: String) -> void:
	var outfit: Array = []
	if front_item != NOTHING:
		outfit.append([front_id, FRONT, front_item])
	if back_item != NOTHING:
		outfit.append([back_id, BACK, back_item])
	_use_outfit(front_id, back_id, outfit)


## Le lettré se tient sur `line` avec cet objet et cette maîtrise ; le guerrier n'a rien.
func _use_scholar(item: String, mastery_id: String, line: Board.Line) -> void:
	var front_id: String = SCHOLAR if line == FRONT else WARRIOR
	var back_id: String = WARRIOR if line == FRONT else SCHOLAR
	_use_outfit(front_id, back_id, [[SCHOLAR, line, item]], [[SCHOLAR, mastery_id, FRONT]])


## `hero_id` se tient sur `line`, où Feinte a pris la place de son Épée de bois ; l'autre héros n'a rien.
func _use_feint(hero_id: String, line: Board.Line) -> void:
	var other: String = SCHOLAR if hero_id == WARRIOR else WARRIOR
	var front_id: String = hero_id if line == FRONT else other
	var back_id: String = other if line == FRONT else hero_id
	_use_outfit(front_id, back_id, [[hero_id, line, "epee_de_bois"]], [[hero_id, FEINT, line]])


## Un match d'escarmouche au premier tour du héros, plateaux et mains vides, 3 ressources. `outfit` : la
## tenue entière, une liste de [héros, ligne, objet]. `masteries` : une liste de [héros, maîtrise, ligne] (la
## ligne ne sert qu'à une technique).
func _use_outfit(front_id: String, back_id: String, outfit: Array, masteries: Array = []) -> void:
	fixture = MatchFixture.new("", _objectives(), false, null, _dress.bind(front_id, back_id, outfit, masteries))
	game = fixture.game
	bandits = fixture.first
	hero = fixture.second
	game.start()
	fixture.pass_all()
	fixture.end_turn()
	bandits.hand.clear()
	hero.hand.clear()
	hero.resources = 3
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


func _dress(setup: MatchSetup, front_id: String, back_id: String, outfit: Array, masteries: Array) -> void:
	var commanders := CommanderLoader.new().load_file(MatchFixture.COMMANDERS_PATH)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var has_heroes: bool = player_index == HERO
		setup.front_commanders.append(CommanderLoader.find(commanders, front_id) if has_heroes else null)
		setup.back_commanders.append(CommanderLoader.find(commanders, back_id) if has_heroes else null)
	setup.equipment = EquipmentLoader.new().load_file(MatchFactory.EQUIPMENT_PATH)
	var result: ActionResult = setup.wear(_placements(outfit))
	assert_true(result.ok, result.reason)
	setup.masteries = MasteryLoader.new().load_file(MatchFactory.MASTERIES_PATH)
	var learned: ActionResult = setup.learn(_choices(masteries))
	assert_true(learned.ok, learned.reason)


static func _placements(outfit: Array) -> Array[EquipmentPlacement]:
	var placements: Array[EquipmentPlacement] = []
	for piece: Array in outfit:
		var hero_id: String = piece[0]
		var line: Board.Line = piece[1]
		var item: String = piece[2]
		placements.append(EquipmentPlacement.new(hero_id, line, item))
	return placements


static func _choices(masteries: Array) -> Array[MasteryChoice]:
	var choices: Array[MasteryChoice] = []
	for choice: Array in masteries:
		var hero_id: String = choice[0]
		var mastery_id: String = choice[1]
		var line: Board.Line = choice[2]
		choices.append(MasteryChoice.new(hero_id, mastery_id, line))
	return choices


static func _objectives() -> Array[ObjectiveData]:
	var objectives: Array[ObjectiveData] = [null, null]
	objectives[HERO] = _objective(CardIds.ROUT_OBJECTIVE)
	objectives[BANDITS] = _objective(CardIds.LOOT_OBJECTIVE)
	return objectives


static func _objective(type: String) -> ObjectiveData:
	var data := ObjectiveData.new()
	data.type = type
	data.threshold = THRESHOLD
	return data


func _to_combat() -> void:
	assert_true(game.end_phase(HERO).ok)
	fixture.pass_all()
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)


## Le tour des bandits passe sans qu'ils agissent ; le héros revient en phase principale, main vide.
func _go_to_next_hero_turn() -> void:
	fixture.pass_all()
	if game.state.active_player_index == HERO:
		fixture.end_turn()
	fixture.end_turn()
	hero.hand.clear()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


## L'IA du héros joue sa phase en cours jusqu'à la terminer ; les bandits passent.
func _play_phase() -> Array[MatchAction]:
	var played: Array[MatchAction] = []
	for _step: int in MatchFixture.MAX_STEPS:
		if game.state.is_over():
			break
		if game.awaited_player() != HERO:
			game.pass_priority(game.awaited_player())
			continue
		var chosen: MatchAction = hero_ai.choose_action(game)
		played.append(chosen)
		assert_true(chosen.perform(game).ok)
		if chosen.kind == MatchAction.Kind.END_PHASE:
			break
	fixture.pass_all()
	return played


static func _kinds(actions: Array[MatchAction]) -> Array:
	var kinds: Array = []
	for action: MatchAction in actions:
		kinds.append(action.kind)
	return kinds


## Les lignes des commandants activés, dans l'ordre.
static func _activated_lines(actions: Array[MatchAction]) -> Array:
	var lines: Array = []
	for action: MatchAction in actions:
		if action.kind == MatchAction.Kind.ACTIVATE_COMMANDER:
			lines.append(action.commander_line)
	return lines


## Les lignes d'où un commandant du héros peut agir maintenant, chacune une fois.
func _legal_commander_lines() -> Array:
	var lines: Array = []
	for line: Board.Line in _activated_lines(ActionCatalog.legal_actions(game, HERO)):
		if not lines.has(line):
			lines.append(line)
	return lines


func _rout() -> int:
	return game.objective_of(HERO).counter
