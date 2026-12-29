extends GutTest
## L'IA dans une escarmouche (T43 ; GDD, Escarmouche : les bandits) : les bandits savent voler, le
## joueur sait arrêter un voleur, et les deux savent jouer les cartes et les héros de T42.
##
## Comme dans une embuscade, les bandits sont le premier joueur, et le joueur (« le héros ») le second.
## Les mains (des cartes de remplissage) sont vidées : chaque test donne à l'IA ce qu'il veut lui voir
## jouer. Une créature posée par le test compte comme en jeu depuis toujours : elle peut voler.

const BANDITS: int = MatchFixture.FIRST_PLAYER
const HERO: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const THRESHOLD: int = 5
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
## Des parties entières de chaque escarmouche, IA contre IA.
const MATCH_SEEDS: Array[int] = [1, 2, 3, 4, 5, 6]
const SCENARIOS: Array[String] = [MatchFactory.AMBUSH_SCENARIO, MatchFactory.ATTACK_SCENARIO]

var fixture: MatchFixture
var game: Match
var bandits: PlayerState
var hero: PlayerState
var bandit_ai: AiPlayer = AiPlayer.new(BANDITS)
var hero_ai: AiPlayer = AiPlayer.new(HERO)


func before_each() -> void:
	_use(MatchFixture.new("", _objectives()))


# --- Les bandits : voler ou frapper ---------------------------------------------------------------


## Critère T43 : avec une seule créature capable de voler et aucune attaque utile, le bandit la garde
## dégagée.
func test_the_bandit_keeps_its_only_thief_untapped_when_no_attack_is_useful() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	fixture.put(hero, MatchFixture.creature(0, 2, 9), FRONT, 0)
	_to_combat(BANDITS)
	assert_eq_deep(_kinds(_play_phase(bandit_ai, BANDITS)), [MatchAction.Kind.END_PHASE])
	assert_false(rat.tapped)
	assert_eq(_loot(), 1)


## Une blessure ne vaut pas un Butin : le seul voleur ne frappe pas pour si peu.
func test_the_only_thief_does_not_attack_just_to_wound() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 0)
	_to_combat(BANDITS)
	assert_eq_deep(_kinds(_play_phase(bandit_ai, BANDITS)), [MatchAction.Kind.END_PHASE])
	assert_false(weasel.tapped)
	assert_eq(prey.damage, 0)
	assert_eq(_loot(), 1)


## Critère T43 : à 4 Butins, le bandit vole au lieu d'attaquer : le cinquième Butin est la victoire,
## même devant une proie qui vaut plus qu'un Butin ordinaire.
func test_at_4_loot_the_bandit_steals_instead_of_attacking() -> void:
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(30, 0, 2), FRONT, 0)
	game.objective_of(BANDITS).counter = THRESHOLD - 1
	_to_combat(BANDITS)
	var view := AiView.new(game, BANDITS)
	assert_gt(view.attack_score(view.kept_thief(), prey), AiWeights.LOOT_VALUE, "plus qu'un Butin ordinaire")
	assert_eq_deep(_kinds(_play_phase(bandit_ai, BANDITS)), [MatchAction.Kind.END_PHASE])
	assert_true(hero.board.contains(prey), "la proie n'a pas été attaquée")
	assert_true(game.state.is_over())
	assert_eq(game.state.winner_index, BANDITS)


## Critère T43 : … sauf s'il peut faire les deux. Avec deux voleurs, l'un frappe et l'autre vole.
func test_at_4_loot_the_bandit_attacks_too_when_another_thief_stays() -> void:
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	var prey := fixture.put(hero, MatchFixture.creature(9, 0, 2), FRONT, 0)
	game.objective_of(BANDITS).counter = THRESHOLD - 1
	_to_combat(BANDITS)
	assert_eq_deep(
		_kinds(_play_phase(bandit_ai, BANDITS)), [MatchAction.Kind.ATTACK, MatchAction.Kind.END_PHASE]
	)
	assert_false(hero.board.contains(prey), "la proie est morte")
	assert_eq(game.state.winner_index, BANDITS)


## Le voleur gardé est celui dont l'attaque vaut le moins : la Belette tue, le Rat ne blesse même pas.
func test_the_bandit_keeps_the_thief_whose_attack_is_worth_the_least() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	fixture.put(hero, MatchFixture.creature(1, 1, 1), FRONT, 0)
	_to_combat(BANDITS)
	var played: Array[MatchAction] = _play_phase(bandit_ai, BANDITS)
	assert_eq_deep(_kinds(played), [MatchAction.Kind.ATTACK, MatchAction.Kind.END_PHASE])
	assert_eq(played[0].card, weasel)
	assert_false(rat.tapped)
	assert_eq(_loot(), 1)
	assert_eq(AiView.new(game, BANDITS).kept_thief(), null, "la phase de combat est finie")


## « Garder un voleur au front ou attaquer avec tout le monde » : une créature invoquée ce tour-ci ne
## vole pas, elle n'a aucune raison de rester dégagée.
func test_the_bandit_attacks_with_everybody_when_nobody_can_steal() -> void:
	var first_weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var second_weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	first_weasel.entered_play_on_turn = game.state.turn_number
	second_weasel.entered_play_on_turn = game.state.turn_number
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 0)
	_to_combat(BANDITS)
	assert_eq_deep(_kinds(_play_phase(bandit_ai, BANDITS)), [
		MatchAction.Kind.ATTACK, MatchAction.Kind.ATTACK, MatchAction.Kind.END_PHASE
	])
	assert_eq(prey.damage, 4)
	assert_eq(_loot(), 0)


## Le seul voleur ne s'engage pas non plus pour une capacité : la Fouine Guetteuse, seule à pouvoir
## voler, garde son bonus pour elle. En ligne arrière, où elle ne vole pas, elle le donne.
func test_the_only_thief_does_not_tap_for_its_ability() -> void:
	var marten := fixture.put_card(bandits, "fouine_guetteuse", FRONT, 0)
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	weasel.entered_play_on_turn = game.state.turn_number
	fixture.put(hero, MatchFixture.creature(1, 0, 3), FRONT, 0)
	assert_eq(AiView.new(game, BANDITS).kept_thief(), marten)
	assert_eq(bandit_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)
	bandits.board.remove(marten)
	bandits.board.place(marten, BACK, 0)
	var chosen: MatchAction = bandit_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.card, marten)
	assert_eq(chosen.targets.creature, weasel)
	# La Belette en jeu depuis le début du tour, seule devant : elle vole, le bonus ne lui servirait pas.
	weasel.entered_play_on_turn = -1
	assert_eq(AiView.new(game, BANDITS).kept_thief(), weasel)
	assert_eq(bandit_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


# --- Les bandits : qui exposer --------------------------------------------------------------------


## « Choisir le voleur le plus sûr » : les bandits exposent d'abord la créature que le joueur aura le
## plus de mal à tuer. Le Rat Passeur (Défense 1, 2 PV, coût 2) passe avant l'Hermine (Défense 0, 2 PV),
## pourtant plus chère et plus forte en Attaque.
func test_the_bandit_summons_its_sturdiest_creature_first() -> void:
	fixture.to_hand(bandits, "hermine_arbaletriere")
	var rat := fixture.to_hand(bandits, "rat_passeur")
	bandits.resources = 3
	var chosen: MatchAction = bandit_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.card, rat)
	assert_eq(chosen.place.line, FRONT)


## Les bandits n'exposent que deux créatures : une de plus serait une Déroute de plus à prendre. Les
## autres attendent en main que l'une meure. Un artéfact ne compte pas.
func test_the_bandit_keeps_its_other_creatures_in_hand() -> void:
	fixture.to_hand(bandits, "rat_chapardeur")
	fixture.to_hand(bandits, "belette_coupe_bourse")
	var rat := fixture.to_hand(bandits, "rat_passeur")
	var hideout := fixture.to_hand(bandits, "planque")
	bandits.resources = RulesConfig.MAX_RESOURCES
	var main_phase: Array[MatchAction] = _play_phase(bandit_ai, BANDITS)
	assert_eq_deep(_kinds(main_phase), [
		MatchAction.Kind.SUMMON, MatchAction.Kind.SUMMON, MatchAction.Kind.SUMMON, MatchAction.Kind.END_PHASE
	])
	assert_eq(AiEffects.creatures_of(bandits, "").size(), AiWeights.BANDITS_EXPOSED)
	assert_true(bandits.board.contains(hideout), "la Planque est en jeu")
	assert_true(bandits.board.contains(rat), "le Rat Passeur (Défense 1) avant le Rat Chapardeur")
	assert_eq(bandits.hand.size(), 1, "la troisième créature reste en main")


## Dès qu'une créature meurt, la suivante la remplace.
func test_the_bandit_replaces_a_dead_creature() -> void:
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var rat := fixture.to_hand(bandits, "rat_chapardeur")
	bandits.resources = 1
	var chosen: MatchAction = bandit_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.card, rat)


## Une créature que le joueur a engagée pour ce tour (Troubadour, Brume du Marais) ne volera pas : le
## bandit en pose une autre, devant, même s'il en a déjà deux en jeu (graine 66 de l'attaque des bandits).
func test_the_bandit_summons_another_thief_when_its_creatures_are_tapped() -> void:
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0).tapped = true
	fixture.put_card(bandits, "rat_passeur", FRONT, 1).tapped = true
	var rat := fixture.to_hand(bandits, "rat_chapardeur")
	bandits.resources = RulesConfig.MAX_RESOURCES
	var chosen: MatchAction = bandit_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.card, rat)
	assert_eq(chosen.place.line, FRONT)


## Derrière une créature engagée, une créature n'avance pas et ne vole pas : le bandit ne la pose pas
## en ligne arrière (graine 710 de l'embuscade).
func test_the_bandit_does_not_summon_behind_a_tapped_creature() -> void:
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		fixture.put_card(bandits, "rat_passeur", FRONT, slot).tapped = true
	fixture.to_hand(bandits, "rat_chapardeur")
	bandits.resources = RulesConfig.MAX_RESOURCES
	assert_eq_deep(_kinds(_play_phase(bandit_ai, BANDITS)), [MatchAction.Kind.END_PHASE])
	assert_eq(bandits.hand.size(), 1)


## Le joueur d'une escarmouche garde en main une créature de portée 1 quand la ligne de front est
## pleine : derrière, elle ne tuerait rien et prendrait la place d'une carte qui tire de loin.
func test_the_hero_keeps_a_melee_creature_in_hand_when_the_front_line_is_full() -> void:
	_go_to_hero_turn()
	for slot: int in RulesConfig.SLOTS_PER_LINE:
		fixture.put_card(hero, "grenouille_sentinelle", FRONT, slot)
	fixture.to_hand(hero, "grenouille_sentinelle")
	hero.resources = RulesConfig.MAX_RESOURCES
	assert_eq_deep(_kinds(_play_phase(hero_ai, HERO)), [MatchAction.Kind.END_PHASE])
	assert_eq(hero.hand.size(), 1)


## L'IA du joueur, elle, pose tout ce qu'elle peut payer : la retenue n'est qu'aux bandits.
func test_the_hero_summons_everything_it_can_pay_for() -> void:
	_go_to_hero_turn()
	for _index: int in 3:
		fixture.to_hand(hero, "grenouille_sentinelle")
	hero.resources = 3
	_play_phase(hero_ai, HERO)
	assert_eq(AiEffects.creatures_of(hero, "").size(), 3)


# --- Les bandits : Main Leste et Poudre aux Yeux --------------------------------------------------


## Critère T43 : le bandit joue Main Leste sur une créature qui vient d'attaquer et n'a pas d'autre
## voleur. Elle frappe, se dégage, et vole ; elle ne frappe pas une seconde fois.
func test_the_bandit_casts_quick_hand_on_its_only_thief_after_it_attacked() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(1, 0, 2), FRONT, 0)
	var other_prey := fixture.put(hero, MatchFixture.creature(1, 0, 2), FRONT, 1)
	var spell := fixture.to_hand(bandits, "main_leste")
	bandits.resources = 1
	_to_combat(BANDITS)
	var played: Array[MatchAction] = _play_phase(bandit_ai, BANDITS)
	assert_eq_deep(_kinds(played), [
		MatchAction.Kind.ATTACK, MatchAction.Kind.CAST_SPELL, MatchAction.Kind.END_PHASE
	])
	assert_eq(played[1].card, spell)
	assert_eq(played[1].targets.creature, weasel)
	assert_eq(hero.board.entities().size(), 1, "une proie est morte")
	assert_true(hero.board.contains(prey) != hero.board.contains(other_prey))
	assert_false(weasel.tapped)
	assert_eq(_loot(), 1, "elle a frappé, puis volé")


## Sans de quoi payer Main Leste, le seul voleur ne frappe pas : il vole.
func test_without_resources_for_quick_hand_the_only_thief_does_not_attack() -> void:
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(1, 0, 2), FRONT, 0)
	fixture.to_hand(bandits, "main_leste")
	bandits.resources = 0
	_to_combat(BANDITS)
	assert_eq_deep(_kinds(_play_phase(bandit_ai, BANDITS)), [MatchAction.Kind.END_PHASE])
	assert_true(hero.board.contains(prey))
	assert_eq(_loot(), 1)


## Avec un autre voleur prêt, Main Leste reste en main : la créature qui a frappé n'a plus rien à
## tuer, et le Butin est déjà assuré.
func test_the_bandit_keeps_quick_hand_when_another_thief_is_ready() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	fixture.put_card(bandits, "rat_chapardeur", FRONT, 1)
	fixture.put(hero, MatchFixture.creature(1, 0, 2), FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	bandits.resources = 1
	_to_combat(BANDITS)
	var played: Array[MatchAction] = _play_phase(bandit_ai, BANDITS)
	assert_eq_deep(_kinds(played), [MatchAction.Kind.ATTACK, MatchAction.Kind.END_PHASE])
	assert_eq(played[0].card, weasel)
	assert_has(bandits.hand, spell)
	assert_eq(_loot(), 1)


## Main Leste sert aussi à frapper de nouveau, pour une mise à mort.
func test_the_bandit_casts_quick_hand_to_kill_a_second_time() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	fixture.put_card(bandits, "rat_chapardeur", FRONT, 1)
	fixture.put(hero, MatchFixture.creature(1, 0, 2), FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 0, 2), FRONT, 1)
	fixture.to_hand(bandits, "main_leste")
	bandits.resources = 1
	_to_combat(BANDITS)
	var played: Array[MatchAction] = _play_phase(bandit_ai, BANDITS)
	assert_eq_deep(_kinds(played), [
		MatchAction.Kind.ATTACK, MatchAction.Kind.CAST_SPELL, MatchAction.Kind.ATTACK, MatchAction.Kind.END_PHASE
	])
	assert_eq(played[1].targets.creature, weasel)
	assert_true(hero.board.entities().is_empty(), "les deux proies sont mortes")
	assert_eq(_loot(), 1, "le Rat a volé")


## Une créature que le joueur a engagée (Brume du Marais, Troubadour) : Main Leste la dégage, elle vole.
func test_the_bandit_casts_quick_hand_on_a_thief_the_hero_tapped() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	rat.tapped = true
	fixture.put(hero, MatchFixture.creature(0, 2, 9), FRONT, 0)
	fixture.to_hand(bandits, "main_leste")
	bandits.resources = 1
	_to_combat(BANDITS)
	var played: Array[MatchAction] = _play_phase(bandit_ai, BANDITS)
	assert_eq_deep(_kinds(played), [MatchAction.Kind.CAST_SPELL, MatchAction.Kind.END_PHASE])
	assert_eq(played[0].targets.creature, rat)
	assert_eq(_loot(), 1)


## Poudre aux Yeux : le bandit la joue quand elle sauve la créature attaquée.
func test_the_bandit_answers_with_blinding_powder_when_it_saves_its_creature() -> void:
	_go_to_hero_turn()
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(2, 0, 5), FRONT, 0)
	var spell := fixture.to_hand(bandits, "poudre_aux_yeux")
	bandits.resources = 1
	_to_combat(HERO)
	assert_true(game.attack(HERO, attacker, rat).ok)
	assert_eq(game.awaited_player(), BANDITS)
	var chosen: MatchAction = bandit_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.CAST_SPELL)
	assert_eq(chosen.card, spell)
	assert_true(chosen.perform(game).ok)
	fixture.pass_all()
	assert_true(bandits.board.contains(rat), "le Rat a survécu")
	assert_eq(_rout(), 0)


## Elle reste en main si la créature survit sans elle, ou meurt malgré elle.
func test_the_bandit_keeps_blinding_powder_when_it_changes_nothing() -> void:
	_go_to_hero_turn()
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var weak := fixture.put(hero, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var strong := fixture.put(hero, MatchFixture.creature(4, 0, 5), FRONT, 1)
	fixture.to_hand(bandits, "poudre_aux_yeux")
	bandits.resources = 1
	_to_combat(HERO)
	assert_true(game.attack(HERO, weak, rat).ok)
	assert_eq(bandit_ai.choose_action(game).kind, MatchAction.Kind.PASS, "1 dégât sur 2 PV : il survit")
	assert_true(game.pass_priority(BANDITS).ok)
	assert_true(game.attack(HERO, strong, rat).ok)
	assert_eq(bandit_ai.choose_action(game).kind, MatchAction.Kind.PASS, "4 − 2 = 2 dégâts : il meurt quand même")


## Une créature perdue coûte une Déroute aux bandits, et le match si c'est la cinquième.
func test_a_lost_creature_costs_the_bandits_a_rout_counter() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var planque := fixture.put_card(bandits, "planque", BACK, 0)
	var view := AiView.new(game, BANDITS)
	assert_eq(view.my_death_cost(rat), AiWeights.ROUT_KILL_BONUS)
	assert_eq(view.my_death_cost(planque), 0.0, "un artéfact ne rapporte pas de Déroute")
	game.objective_of(HERO).counter = THRESHOLD - 1
	assert_eq(view.my_death_cost(rat), AiWeights.DECISIVE_VALUE)
	assert_eq(AiView.new(game, HERO).my_death_cost(rat), 0.0, "les bandits ne comptent pas les morts")


# --- Le joueur : arrêter un voleur ----------------------------------------------------------------


## Critère T43 : l'IA du joueur tue le seul voleur possible quand elle le peut, plutôt qu'une créature
## de la ligne arrière. La Rainette peut achever le Rat, seul voleur possible (le Blaireau à côté de
## lui restera engagé), ou l'Hermine de la ligne arrière, qui vaut plus : elle achève le Rat.
func test_the_hero_kills_the_only_possible_thief_rather_than_a_back_line_creature() -> void:
	_go_to_hero_turn()
	var rat := _wounded(fixture.put_card(bandits, "rat_chapardeur", FRONT, 0), 1)
	_locked(fixture.put_card(bandits, "blaireau_cogneur", FRONT, 1))
	var stoat := _wounded(fixture.put_card(bandits, "hermine_arbaletriere", BACK, 0), 1)
	var tree_frog := fixture.put_card(hero, "rainette_lanceuse", FRONT, 0)
	var view := AiView.new(game, HERO)
	assert_eq_deep(view.possible_thieves(), [rat] as Array[CardInstance])
	assert_gt(view.value_of(stoat), view.value_of(rat), "l'Hermine vaut plus que le Rat")
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.card, tree_frog)
	assert_eq(chosen.targets.creature, rat)
	assert_true(chosen.perform(game).ok)
	assert_eq(_rout(), 1)
	fixture.end_turn()
	fixture.end_turn()
	assert_eq(_loot(), 0, "aucun Butin au tour des bandits")


## Au combat aussi : le voleur d'abord, plutôt qu'une créature qui vaut plus mais restera engagée.
func test_the_hero_attacks_the_only_possible_thief_first() -> void:
	_go_to_hero_turn()
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var badger := _wounded(_locked(fixture.put_card(bandits, "blaireau_cogneur", FRONT, 1)), 3)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	assert_gt(AiView.new(game, HERO).value_of(badger), AiView.new(game, HERO).value_of(rat))
	_to_combat(HERO)
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ATTACK)
	assert_eq(chosen.card, attacker)
	assert_eq(chosen.target, rat)


## Les voleurs possibles : ceux de la ligne de front qui se dégageront ; ceux de la ligne arrière
## aussi, si rien ne tient la ligne de front (ils avanceront). Pas une créature qui restera engagée.
func test_the_possible_thieves_are_those_who_will_be_untapped_on_the_front_line() -> void:
	_go_to_hero_turn()
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var stoat := fixture.put_card(bandits, "hermine_arbaletriere", BACK, 0)
	fixture.put_card(bandits, "planque", BACK, 1)
	var view := AiView.new(game, HERO)
	assert_eq_deep(view.possible_thieves(), [rat, stoat] as Array[CardInstance])
	assert_eq(view.possible_thieves(rat), [stoat] as Array[CardInstance], "le Rat mort, l'Hermine avance")
	assert_eq(view.possible_thieves(null, rat), [] as Array[CardInstance], "le Rat engagé tient la ligne")
	rat.tapped = true
	assert_eq(view.possible_thieves(), [rat, stoat] as Array[CardInstance], "il se dégagera à son tour")
	rat.stays_tapped = true
	assert_eq_deep(view.possible_thieves(), [] as Array[CardInstance])
	assert_eq(AiView.new(game, BANDITS).loot_denial_value(rat), 0.0, "les bandits n'empêchent rien")


## Critère du périmètre : « les engager quand elle ne peut pas les tuer ». Le Troubadour engage le
## seul voleur, que rien ne peut tuer : pas de Butin au tour des bandits. Le voleur n'a pas d'Attaque :
## l'engager ne sert qu'à l'empêcher de voler.
func test_the_hero_taps_the_thief_it_cannot_kill() -> void:
	_go_to_hero_turn()
	var weasel := fixture.put(bandits, MatchFixture.creature(0, 0, 3), FRONT, 0)
	var troubadour := fixture.put_card(hero, "troubadour_batracien", BACK, 0)
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ACTIVATE)
	assert_eq(chosen.card, troubadour)
	assert_eq(chosen.targets.creature, weasel)
	assert_true(chosen.perform(game).ok)
	fixture.end_turn()
	fixture.end_turn()
	assert_eq(_loot(), 0)


## La Brume du Marais fait de même.
func test_the_hero_casts_the_marsh_mist_on_the_thief_it_cannot_kill() -> void:
	_go_to_hero_turn()
	var weasel := fixture.put(bandits, MatchFixture.creature(0, 0, 3), FRONT, 0)
	var mist := fixture.to_hand(hero, "brume_du_marais")
	hero.resources = 2
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.CAST_SPELL)
	assert_eq(chosen.card, mist)
	assert_eq(chosen.targets.creature, weasel)


## Engager un voleur qu'elle peut tuer n'empêche aucun Butin de plus : elle le tue. (Le voleur du test
## a 0 d'Attaque : engager une créature qui frappe garde sa valeur d'avant T43, la frappe évitée.)
func test_the_hero_does_not_tap_a_thief_it_can_kill() -> void:
	_go_to_hero_turn()
	var weasel := fixture.put(bandits, MatchFixture.creature(0, 0, 3), FRONT, 0)
	var troubadour := fixture.put_card(hero, "troubadour_batracien", BACK, 0)
	var killer := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	assert_eq(AiView.new(game, HERO).lock_denial_value(weasel, troubadour), 0.0)
	assert_eq(hero_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)
	_to_combat(HERO)
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ATTACK)
	assert_eq(chosen.card, killer)
	assert_eq(chosen.target, weasel)


## Engager un voleur quand il en reste un autre ne retire aucun Butin (voleurs à 0 d'Attaque, comme ci-dessus).
func test_the_hero_does_not_tap_a_thief_when_another_one_remains() -> void:
	_go_to_hero_turn()
	var thief := fixture.put(bandits, MatchFixture.creature(0, 0, 3), FRONT, 0)
	fixture.put(bandits, MatchFixture.creature(0, 0, 3), FRONT, 1)
	var troubadour := fixture.put_card(hero, "troubadour_batracien", BACK, 0)
	assert_eq(AiView.new(game, HERO).lock_denial_value(thief, troubadour), 0.0)
	assert_eq(hero_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


## Deux voleurs : elle engage celui qu'elle ne peut pas tuer, puis tue l'autre. Pas de Butin.
func test_the_hero_taps_one_thief_and_kills_the_other() -> void:
	_go_to_hero_turn()
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var badger := fixture.put_card(bandits, "blaireau_cogneur", FRONT, 1)
	var troubadour := fixture.put_card(hero, "troubadour_batracien", BACK, 0)
	fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var main_phase: Array[MatchAction] = _play_phase(hero_ai, HERO)
	assert_eq_deep(_kinds(main_phase), [MatchAction.Kind.ACTIVATE, MatchAction.Kind.END_PHASE])
	assert_eq(main_phase[0].card, troubadour)
	assert_eq(main_phase[0].targets.creature, badger)
	var combat: Array[MatchAction] = _play_phase(hero_ai, HERO)
	assert_eq(combat[0].kind, MatchAction.Kind.ATTACK)
	assert_eq(combat[0].target, weasel)
	assert_eq(_rout(), 1)
	fixture.end_turn()
	assert_eq(_loot(), 0)


## Une créature engagée pour son prochain tour tient seule la ligne de front : la tuer ferait avancer
## l'Hermine, qui volerait à sa place. L'IA du joueur ne libère pas ce voleur.
func test_the_hero_does_not_free_a_thief_by_killing_the_creature_that_holds_the_front() -> void:
	_go_to_hero_turn()
	var badger := _wounded(_locked(fixture.put_card(bandits, "blaireau_cogneur", FRONT, 0)), 3)
	fixture.put_card(bandits, "hermine_arbaletriere", BACK, 0)
	fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var view := AiView.new(game, HERO)
	assert_eq_deep(view.possible_thieves(), [] as Array[CardInstance])
	assert_eq(view.loot_denial_value(badger), -AiWeights.LOOT_DENIAL_VALUE)
	_to_combat(HERO)
	assert_eq(hero_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)
	game.objective_of(HERO).counter = THRESHOLD - 1
	assert_eq(hero_ai.choose_action(game).kind, MatchAction.Kind.ATTACK, "sauf pour la dernière Déroute")


## Une créature que le poison tuera à la fin du tour tient encore la ligne de front pendant le combat :
## la Fouine, derrière elle, est hors de portée d'une attaque de portée 1. Il faut l'engager.
func test_a_doomed_creature_still_holds_the_front_line_during_the_combat() -> void:
	_go_to_hero_turn()
	var rat := _wounded(fixture.put_card(bandits, "rat_chapardeur", FRONT, 0), 1)
	rat.poisoned = true
	var marten := _wounded(fixture.put_card(bandits, "fouine_guetteuse", BACK, 0), 2)
	var troubadour := fixture.put_card(hero, "troubadour_batracien", BACK, 0)
	fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var view := AiView.new(game, HERO)
	assert_eq_deep(view.possible_thieves(), [marten] as Array[CardInstance])
	assert_eq_deep(view.thieves_left_after_my_attacks(view.possible_thieves()), [marten] as Array[CardInstance])
	assert_eq(view.lock_denial_value(marten, troubadour), AiWeights.LOOT_DENIAL_VALUE)


# --- Le joueur : chercher les morts ---------------------------------------------------------------


## Mettre en fuite compte toute créature adverse non-jeton détruite : une mort de plus vaut son bonus,
## et tout si c'est la cinquième.
func test_a_dead_bandit_is_worth_a_rout_counter_to_the_hero() -> void:
	_go_to_hero_turn()
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var planque := fixture.put_card(bandits, "planque", BACK, 0)
	var view := AiView.new(game, HERO)
	assert_true(view.counts_any_kill())
	assert_eq(view.rout_reward(rat), AiWeights.ROUT_KILL_BONUS)
	assert_eq(view.rout_reward(planque), 0.0)
	game.objective_of(HERO).counter = THRESHOLD - 1
	assert_eq(view.rout_reward(rat), AiWeights.DECISIVE_VALUE)
	assert_eq(AiView.new(game, BANDITS).rout_reward(rat), 0.0)


## Une créature que le poison tuera à la fin du tour est déjà perdue pour les bandits : l'IA du joueur
## frappe ailleurs.
func test_the_hero_does_not_attack_a_creature_the_poison_will_kill_this_turn() -> void:
	_go_to_hero_turn()
	var rat := _wounded(fixture.put_card(bandits, "rat_chapardeur", FRONT, 0), 1)
	rat.poisoned = true
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	fixture.put(hero, MatchFixture.creature(2, 0, 5), FRONT, 0)
	assert_true(AiView.new(game, HERO).is_doomed(rat))
	assert_eq_deep(AiView.new(game, HERO).possible_thieves(), [weasel] as Array[CardInstance])
	_to_combat(HERO)
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ATTACK)
	assert_eq(chosen.target, weasel)
	assert_true(chosen.perform(game).ok)
	fixture.end_turn()
	assert_eq(_rout(), 1, "le poison a tué le Rat à la fin du tour")


## Une attaque qui laisse 1 PV à une créature empoisonnée est une mise à mort : le poison l'achève à la
## fin du tour. Elle vaut sa Déroute.
func test_an_attack_the_poison_will_finish_is_worth_a_rout_counter() -> void:
	_go_to_hero_turn()
	var poisoned := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	poisoned.poisoned = true
	var healthy := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	var attacker := fixture.put(hero, MatchFixture.creature(2, 0, 5), FRONT, 0)
	var view := AiView.new(game, HERO)
	assert_gte(
		view.attack_score(attacker, poisoned) - view.attack_score(attacker, healthy), AiWeights.ROUT_KILL_BONUS
	)
	_to_combat(HERO)
	assert_eq(hero_ai.choose_action(game).target, poisoned)
	assert_true(hero_ai.choose_action(game).perform(game).ok)
	fixture.end_turn()
	assert_eq(_rout(), 1)


## Peau toxique : empoisonner une créature saine vaut mieux que blesser encore une créature déjà
## empoisonnée, que le poison tuera sans autre attaque.
func test_the_hero_poisons_a_healthy_creature_rather_than_a_poisoned_one() -> void:
	_go_to_hero_turn()
	var poisoned := fixture.put(bandits, MatchFixture.creature(1, 0, 6), FRONT, 0)
	poisoned.poisoned = true
	var healthy := fixture.put(bandits, MatchFixture.creature(1, 0, 6), FRONT, 1)
	fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	_to_combat(HERO)
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.ATTACK)
	assert_eq(chosen.target, healthy)


## Contre des créatures à peu de PV, une créature à Peau toxique s'invoque avant une carte un peu
## plus chère : le Crapaud (coût 2) avant la Salamandre Gardien (coût 3).
func test_the_hero_summons_a_toxic_skin_creature_first() -> void:
	_go_to_hero_turn()
	fixture.to_hand(hero, "salamandre_gardienne")
	var toad := fixture.to_hand(hero, "crapaud_a_peau_toxique")
	hero.resources = 3
	var chosen: MatchAction = hero_ai.choose_action(game)
	assert_eq(chosen.kind, MatchAction.Kind.SUMMON)
	assert_eq(chosen.card, toad)


## L'IA ne triche pas : ce qu'elle décide ne dépend pas de la main adverse, qu'elle ne voit pas.
func test_the_hero_decides_the_same_whatever_the_bandits_hold() -> void:
	_go_to_hero_turn()
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	fixture.put_card(bandits, "rat_chapardeur", BACK, 0)
	fixture.put_card(hero, "troubadour_batracien", BACK, 0)
	fixture.put(hero, MatchFixture.creature(2, 0, 5), FRONT, 0)
	var without_hand: Array[float] = _scores(hero_ai, HERO)
	fixture.to_hand(bandits, "main_leste")
	fixture.to_hand(bandits, "poudre_aux_yeux")
	bandits.resources = 2
	assert_eq_deep(_scores(hero_ai, HERO), without_hand)


# --- Les héros ------------------------------------------------------------------------------------


## Le guerrier, devant, coûte 1 ressource : l'IA le paie quand son +1/0 donne une mise à mort.
func test_the_hero_pays_the_warrior_for_a_kill() -> void:
	_use(MatchFixture.new("", _objectives(), false, null, _with_heroes.bind(WARRIOR, SCHOLAR)))
	_go_to_hero_turn()
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(2, 0, 5), FRONT, 0)
	hero.resources = 1
	var main_phase: Array[MatchAction] = _play_phase(hero_ai, HERO)
	assert_eq_deep(_kinds(main_phase), [MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.END_PHASE])
	assert_eq(main_phase[0].commander_line, FRONT)
	assert_eq(main_phase[0].targets.creature, attacker)
	assert_eq(hero.resources, 0)
	_play_phase(hero_ai, HERO)
	assert_false(bandits.board.contains(weasel))
	assert_eq(_rout(), 1)


## Un effet payant qui ne change rien n'est pas payé.
func test_the_hero_does_not_pay_the_warrior_for_nothing() -> void:
	_use(MatchFixture.new("", _objectives(), false, null, _with_heroes.bind(WARRIOR, SCHOLAR)))
	_go_to_hero_turn()
	fixture.put_card(bandits, "blaireau_cogneur", FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 0, 5), FRONT, 0)
	hero.resources = 1
	assert_eq_deep(_kinds(_play_phase(hero_ai, HERO)), [MatchAction.Kind.END_PHASE])
	assert_eq(hero.resources, 1)


## Le coût d'un effet de héros compte dans sa note : le même effet, gratuit, vaudrait plus.
func test_the_resource_cost_of_a_hero_effect_lowers_its_score() -> void:
	_go_to_hero_turn()
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(2, 0, 5), FRONT, 0)
	var view := AiView.new(game, HERO)
	var free_effect := BuffCreatureEffect.new(1, 0, 0, BuffCreatureEffect.Duration.THIS_TURN)
	var free_score: float = AiEffects.score(view, free_effect, EffectTargets.on(attacker), null)
	var paid_score: float = AiEffects.score(
		view, ResourceCostEffect.new(free_effect, 2), EffectTargets.on(attacker), null
	)
	assert_gt(free_score, 0.0)
	assert_almost_eq(paid_score, free_score - 2 * AiWeights.SPELL_COST_WEIGHT, 0.0001)


## Le lettré, devant : l'IA met sous son deck la carte qu'elle ne pourra pas payer au prochain tour,
## et garde dessus celle qu'elle pourra payer.
func test_the_hero_puts_under_the_deck_the_card_it_cannot_pay_for_next_turn() -> void:
	_use(MatchFixture.new("", _objectives(), false, null, _with_heroes.bind(SCHOLAR, WARRIOR)))
	_go_to_hero_turn()
	var expensive := CardInstance.new(fixture.card("grande_salamandre_ancestrale"))
	hero.deck.append(expensive)
	var main_phase: Array[MatchAction] = _play_phase(hero_ai, HERO)
	assert_eq_deep(_kinds(main_phase), [
		MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.PUT_UNDER_DECK, MatchAction.Kind.END_PHASE
	])
	assert_eq(hero.deck[0], expensive, "sous le deck")


func test_the_hero_leaves_on_top_the_card_it_can_pay_for_next_turn() -> void:
	_use(MatchFixture.new("", _objectives(), false, null, _with_heroes.bind(SCHOLAR, WARRIOR)))
	_go_to_hero_turn()
	var cheap := CardInstance.new(fixture.card("grenouille_sentinelle"))
	hero.deck.append(cheap)
	var main_phase: Array[MatchAction] = _play_phase(hero_ai, HERO)
	assert_eq_deep(_kinds(main_phase), [
		MatchAction.Kind.ACTIVATE_COMMANDER, MatchAction.Kind.PUT_BACK_ON_DECK, MatchAction.Kind.END_PHASE
	])
	assert_eq(hero.deck.back(), cheap, "sur le deck")


## Le guerrier reste devant : son +1/0 vaut plus que l'effet avant du lettré, même payant. Un effet
## payant dont l'IA ne se servirait pas (soigner, sans blessé) ne pèse pas contre lui.
func test_the_hero_does_not_swap_the_warrior_away_from_the_front() -> void:
	_use(MatchFixture.new("", _objectives(), false, null, _with_heroes.bind(WARRIOR, SCHOLAR)))
	_go_to_hero_turn()
	_to_combat(HERO)
	assert_true(game.can_swap_commanders(HERO))
	assert_eq(hero_ai.choose_action(game).kind, MatchAction.Kind.END_PHASE)


## Constat de T41 : avant son premier tour, le joueur aura les ressources de départ du scénario, 3 dans
## une escarmouche, et non « maximum + 1 ».
func test_the_ai_knows_the_starting_resources_of_a_skirmish() -> void:
	for scenario_id: String in SCENARIOS:
		var skirmish: Match = MatchFactory.new().create(scenario_id, MATCH_SEEDS[0])
		for player_index: int in RulesConfig.PLAYER_COUNT:
			assert_eq(AiView.new(skirmish, player_index).next_turn_resources(), 3, scenario_id)
		skirmish.start()
		var active: int = skirmish.state.active_player_index
		assert_eq(AiView.new(skirmish, active).next_turn_resources(), 4, "3 à ce tour, 4 au prochain")
		assert_eq(AiView.new(skirmish, 1 - active).next_turn_resources(), 3, "il n'a pas encore joué")
	var poc: Match = MatchFactory.new().create_poc(MATCH_SEEDS[0])
	assert_eq(AiView.new(poc, 0).next_turn_resources(), 1)


# --- Des parties entières -------------------------------------------------------------------------


## Critère T43 (les 1 000 parties de chaque scénario se jouent par la simulation) : ici, quelques
## parties de chaque escarmouche vont au bout, sans action illégale, avec un vainqueur.
func test_ai_against_ai_skirmishes_end_without_any_illegal_action() -> void:
	for scenario_id: String in SCENARIOS:
		for seed_value: int in MATCH_SEEDS:
			var skirmish: Match = MatchFactory.new().create(scenario_id, seed_value)
			skirmish.start()
			var label: String = "%s, graine %d" % [scenario_id, seed_value]
			assert_eq(MatchSimulation.play_to_the_end(skirmish), "", label)
			assert_eq(skirmish.state.outcome, MatchState.Outcome.VICTORY, label)
			assert_lt(skirmish.state.turn_number, SimulationReport.LONG_GAME_TURNS, label)


# --- Outils ---------------------------------------------------------------------------------------


func _objectives() -> Array[ObjectiveData]:
	var objectives: Array[ObjectiveData] = [null, null]
	objectives[HERO] = _objective(CardIds.ROUT_OBJECTIVE)
	objectives[BANDITS] = _objective(CardIds.LOOT_OBJECTIVE)
	return objectives


static func _objective(type: String) -> ObjectiveData:
	var data := ObjectiveData.new()
	data.type = type
	data.threshold = THRESHOLD
	return data


## Les deux héros pour le joueur, `front_id` devant et `back_id` derrière ; aucun commandant pour les
## bandits.
static func _with_heroes(setup: MatchSetup, front_id: String, back_id: String) -> void:
	var commanders := CommanderLoader.new().load_file(MatchFixture.COMMANDERS_PATH)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var has_heroes: bool = player_index == HERO
		setup.front_commanders.append(CommanderLoader.find(commanders, front_id) if has_heroes else null)
		setup.back_commanders.append(CommanderLoader.find(commanders, back_id) if has_heroes else null)


## Le match commence : la phase principale du premier tour des bandits, mains vidées.
func _use(match_fixture: MatchFixture) -> void:
	fixture = match_fixture
	game = fixture.game
	bandits = fixture.first
	hero = fixture.second
	game.start()
	fixture.pass_all()
	_clear_hands()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


func _clear_hands() -> void:
	bandits.hand.clear()
	hero.hand.clear()


## Passe le premier tour des bandits, plateau vide : la phase principale du premier tour du héros.
func _go_to_hero_turn() -> void:
	fixture.end_turn()
	_clear_hands()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)
	assert_eq(_loot(), 0)


## Le joueur actif termine sa phase principale ; les fenêtres de phase sont passées.
func _to_combat(player_index: int) -> void:
	assert_true(game.end_phase(player_index).ok)
	fixture.pass_all()
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)


## L'IA joue la phase en cours de son tour jusqu'à la terminer ; l'adversaire passe. Renvoie ses
## actions, « terminer la phase » comprise.
func _play_phase(ai: AiPlayer, player_index: int) -> Array[MatchAction]:
	var played: Array[MatchAction] = []
	for _step: int in MatchFixture.MAX_STEPS:
		if game.state.is_over():
			break
		if game.awaited_player() != player_index:
			game.pass_priority(game.awaited_player())
			continue
		var chosen: MatchAction = ai.choose_action(game)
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


## La note que l'IA donne à chacune de ses actions légales, dans l'ordre du catalogue.
func _scores(ai: AiPlayer, player_index: int) -> Array[float]:
	var scores: Array[float] = []
	for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
		scores.append(ai.score_of(game, action))
	return scores


static func _wounded(creature: CardInstance, damage: int) -> CardInstance:
	creature.damage = damage
	return creature


## Engagée par Brume du Marais ou le Troubadour : elle ne se dégagera pas au début de son tour.
static func _locked(creature: CardInstance) -> CardInstance:
	creature.tapped = true
	creature.stays_tapped = true
	return creature


func _loot() -> int:
	return game.objective_of(BANDITS).counter


func _rout() -> int:
	return game.objective_of(HERO).counter
