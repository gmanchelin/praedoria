extends GutTest
## Le deck des bandits d'une escarmouche (T42 ; GDD, Escarmouche : les bandits ;
## docs/propositions/escarmouche_bandits.md, section 3) : ses 11 cartes, et l'effet de chacune de
## celles qui en ont un. Les bonus visent l'allégeance Détrousseurs, pas une race.
##
## Comme dans une embuscade, les bandits sont le premier joueur, et le joueur (« le héros ») le second.

const BANDITS: int = MatchFixture.FIRST_PLAYER
const HERO: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const DECK_PATH: String = "res://data/deck_bandits.csv"
const ROBBERS: String = "Détrousseurs"
const CREATURE: String = "Créature"
const FAST_SPELL: String = "Sort rapide"
const TECHNOLOGICAL_ARTIFACT: String = "Artéfact technologique"
## La table de la proposition validée par Gabriel : nom, exemplaires, type, coût, Attaque, Défense, PV,
## portée, race, allégeance, traits. Un chiffre qui change ici change une carte validée.
## Les textes d'effet sont ceux de la proposition, sauf celui de Main Leste, qui dit ce que fait la
## carte d'après le critère du ticket (« un Détrousseur engagé ») : à confirmer par Gabriel.
const EXPECTED_CARDS: Dictionary[String, Array] = {
	"rat_chapardeur": ["Rat Chapardeur", 3, CREATURE, 1, 1, 0, 2, 1, "Rongeur", ROBBERS, []],
	"belette_coupe_bourse": ["Belette Coupe-Bourse", 3, CREATURE, 2, 2, 0, 3, 1, "Mustélidé", ROBBERS, []],
	"pie_voleuse": ["Pie Voleuse", 3, CREATURE, 2, 2, 0, 2, 1, "Oiseau", ROBBERS, []],
	"rat_passeur": ["Rat Passeur", 3, CREATURE, 2, 1, 1, 2, 1, "Rongeur", ROBBERS, []],
	"fouine_guetteuse": ["Fouine Guetteuse", 3, CREATURE, 3, 1, 1, 3, 2, "Mustélidé", ROBBERS, []],
	"hermine_arbaletriere": ["Hermine Arbalétrière", 3, CREATURE, 3, 3, 0, 2, 2, "Mustélidé", ROBBERS, []],
	"blaireau_cogneur": ["Blaireau Cogneur", 3, CREATURE, 4, 3, 2, 4, 1, "Mustélidé", ROBBERS, ["Contre-attaque"]],
	"glouton_chef_de_bande": ["Glouton, Chef de Bande", 1, CREATURE, 6, 4, 2, 5, 1, "Mustélidé", ROBBERS, []],
	"main_leste": ["Main Leste", 3, FAST_SPELL, 1, 0, 0, 0, 0, "", ROBBERS, []],
	"poudre_aux_yeux": ["Poudre aux Yeux", 3, FAST_SPELL, 1, 0, 0, 0, 0, "", "", []],
	"planque": ["Planque", 2, TECHNOLOGICAL_ARTIFACT, 2, 0, 1, 3, 0, "", "", []],
}
const EXPECTED_EFFECT_TEXTS: Dictionary[String, String] = {
	"rat_passeur": "Quand cette créature meurt, piochez une carte.",
	"fouine_guetteuse": "Engager : l'une de vos autres créatures Détrousseurs gagne +1/0 jusqu'à la fin du tour.",
	"glouton_chef_de_bande": "Tant que cette créature est en jeu, vos autres Détrousseurs ont +1/0.",
	"main_leste": "Pendant votre phase de combat : dégagez l'une de vos créatures Détrousseurs engagées.",
	"poudre_aux_yeux": "En réponse à une attaque adverse : l'attaquant a −2/0 jusqu'à la fin du tour.",
	"planque": "Engager : l'une de vos créatures Détrousseurs gagne +0/+1 jusqu'à votre prochain tour.",
}
const OUTSIDE_COMBAT_PHASE: String = "Ce sort ne se joue que pendant votre phase de combat."
const NOT_A_RESPONSE_TO_AN_ATTACK: String = "Ce sort ne se joue qu'en réponse à une attaque adverse."
const ROBBERS_ONLY_SPELL: String = "Ce sort ne cible qu'une créature de l'allégeance Détrousseurs."
const ROBBERS_ONLY_EFFECT: String = "Cet effet ne cible qu'une créature de l'allégeance Détrousseurs."

var fixture: MatchFixture
var game: Match
var bandits: PlayerState
var hero: PlayerState


func before_each() -> void:
	var objectives: Array[ObjectiveData] = [null, null]
	objectives[HERO] = _objective(CardIds.ROUT_OBJECTIVE)
	objectives[BANDITS] = _objective(CardIds.LOOT_OBJECTIVE)
	fixture = MatchFixture.new("", objectives)
	game = fixture.game
	bandits = fixture.first
	hero = fixture.second


# --- Le deck --------------------------------------------------------------------------------------


## Critère T42 : le deck des bandits se charge et fait 30 cartes, dont 22 créatures.
func test_the_bandit_deck_loads_with_30_cards_of_which_22_creatures() -> void:
	var loader := CardLoader.new()
	var cards: Array[CardData] = loader.load_file(DECK_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq(cards.size(), 11, "11 cartes différentes")
	var deck: Array[CardInstance] = DeckBuilder.build(cards)
	assert_eq(deck.size(), RulesConfig.DECK_SIZE)
	var creature_count: int = 0
	for card: CardInstance in deck:
		if card.data.is_creature():
			creature_count += 1
	assert_eq(creature_count, 22)


func test_each_bandit_card_has_the_validated_figures() -> void:
	var cards: Array[CardData] = CardLoader.new().load_file(DECK_PATH)
	var seen: Array[String] = []
	for card: CardData in cards:
		seen.append(card.id)
		if not EXPECTED_CARDS.has(card.id):
			fail_test("%s : carte absente de la proposition." % card.id)
			continue
		assert_eq_deep(_figures(card), EXPECTED_CARDS[card.id])
		assert_eq(card.effect_text, EXPECTED_EFFECT_TEXTS.get(card.id, ""), card.id)
	for id: String in EXPECTED_CARDS:
		assert_has(seen, id, "carte absente du deck")


## Le premier deck uni par l'allégeance plutôt que par la race : trois races, une allégeance.
func test_the_bandit_creatures_are_robbers_of_three_races() -> void:
	var races: Array[String] = []
	for card: CardData in CardLoader.new().load_file(DECK_PATH):
		if not card.is_creature():
			continue
		assert_eq(card.allegiance, CardIds.ROBBERS_ALLEGIANCE, card.id)
		if not races.has(card.race):
			races.append(card.race)
	races.sort()
	assert_eq_deep(races, ["Mustélidé", "Oiseau", "Rongeur"])


# --- Pie Voleuse ----------------------------------------------------------------------------------


## Critère T42 : la Pie Voleuse a Vol par sa race. Elle attaque et change de ligne dans la même phase
## de combat ; un Rat, non.
func test_the_magpie_flies_by_its_race() -> void:
	var magpie := fixture.put_card(bandits, "pie_voleuse", FRONT, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 1)
	fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 2)
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 0)
	_start()
	assert_false(magpie.data.traits.has(CardIds.FLYING_TRAIT), "sa carte ne le répète pas")
	assert_true(game.has_trait(magpie, CardIds.FLYING_TRAIT))
	assert_false(game.has_trait(rat, CardIds.FLYING_TRAIT))
	game.end_phase(BANDITS)
	assert_true(game.attack(BANDITS, magpie, prey).ok)
	assert_true(game.change_line(BANDITS, magpie, 0).ok, "Vol : attaquer, puis changer de ligne")
	assert_eq(bandits.board.line_of(magpie), BACK)
	assert_true(game.attack(BANDITS, rat, prey).ok)
	assert_false(game.change_line(BANDITS, rat, 1).ok, "sans Vol, attaquer prend la phase de combat")


# --- Blaireau Cogneur -----------------------------------------------------------------------------


func test_the_badger_counter_attacks() -> void:
	var badger := fixture.put_card(bandits, "blaireau_cogneur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	_go_to_hero_turn()
	assert_true(game.has_trait(badger, CardIds.COUNTER_ATTACK_TRAIT))
	game.end_phase(HERO)
	assert_true(game.attack(HERO, attacker, badger).ok)
	assert_eq(badger.damage, 1, "3 d'Attaque contre 2 de Défense")
	assert_eq(attacker.damage, 3, "il riposte de ses 3 d'Attaque")


# --- Rat Passeur ----------------------------------------------------------------------------------


func test_the_smuggler_rat_draws_a_card_when_it_dies() -> void:
	var rat := fixture.put_card(bandits, "rat_passeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	_go_to_hero_turn()
	var hand_size: int = bandits.hand.size()
	game.end_phase(HERO)
	assert_true(game.attack(HERO, attacker, rat).ok)
	assert_false(bandits.board.contains(rat))
	assert_eq(bandits.hand.size(), hand_size + 1)
	assert_eq(game.objective_of(HERO).counter, 1, "et sa mort rapporte une Déroute")


# --- Glouton, Chef de Bande -----------------------------------------------------------------------


## Critère T42 : un bonus Détrousseurs touche un Rat, une Belette et une Pie, mais pas une créature
## d'une autre allégeance.
func test_the_wolverine_gives_plus_1_attack_to_your_other_robbers_of_any_race() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	var magpie := fixture.put_card(bandits, "pie_voleuse", BACK, 0)
	# Un Oiseau comme la Pie, mais de l'Armée des prédateurs : la race ne suffit pas.
	var kestrel := fixture.put_card(bandits, "crecerelle_eclaireuse", BACK, 1)
	var wolverine := fixture.put_card(bandits, "glouton_chef_de_bande", FRONT, 2)
	_start()
	assert_eq(game.attack_of(rat), 2, "Rongeur")
	assert_eq(game.attack_of(weasel), 3, "Mustélidé")
	assert_eq(game.attack_of(magpie), 3, "Oiseau")
	assert_eq(game.attack_of(kestrel), 2, "une autre allégeance : son Attaque de carte")
	assert_eq(game.attack_of(wolverine), 4, "vos autres Détrousseurs : pas lui-même")
	assert_eq(game.defense_of(rat), 0, "+1/0 : la Défense ne change pas")


func test_the_wolverine_gives_nothing_to_a_token_an_artifact_or_an_enemy_robber() -> void:
	fixture.put_card(bandits, "glouton_chef_de_bande", FRONT, 0)
	var hideout := fixture.put_card(bandits, "planque", BACK, 0)
	var enemy_rat := fixture.put_card(hero, "rat_chapardeur", FRONT, 0)
	_start()
	var tadpole := fixture.tadpole(bandits, FRONT, 1)
	assert_eq(game.attack_of(tadpole), 0, "un Têtard n'a pas d'allégeance")
	assert_eq(game.attack_of(hideout), 0)
	assert_eq(game.attack_of(enemy_rat), 1, "vos Détrousseurs, pas ceux de l'adversaire")


func test_the_bonus_of_the_wolverine_comes_and_goes_with_it() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var wolverine := fixture.to_hand(bandits, "glouton_chef_de_bande")
	var killer := fixture.put(hero, MatchFixture.creature(9, 0, 9), FRONT, 0)
	_start()
	bandits.resources = wolverine.data.cost
	var changed: Array[CardInstance] = []
	game.events.entity_stats_changed.connect(func(_p: int, entity: CardInstance) -> void: changed.append(entity))
	assert_eq(game.attack_of(rat), 1)
	assert_true(game.summon(BANDITS, wolverine, FRONT, 1).ok)
	assert_eq(game.attack_of(rat), 2)
	assert_has(changed, rat, "l'écran apprend que le Rat a changé")
	changed.clear()
	fixture.end_turn()
	game.end_phase(HERO)
	assert_true(game.attack(HERO, killer, wolverine).ok)
	assert_false(bandits.board.contains(wolverine))
	assert_eq(game.attack_of(rat), 1)
	assert_has(changed, rat)


# --- Fouine Guetteuse -----------------------------------------------------------------------------


func test_the_marten_taps_to_give_plus_1_attack_to_another_robber_until_the_end_of_the_turn() -> void:
	var marten := fixture.put_card(bandits, "fouine_guetteuse", BACK, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	_start()
	assert_true(game.activate(BANDITS, marten, EffectTargets.on(rat)).ok)
	assert_true(marten.tapped)
	assert_eq(game.attack_of(rat), 2)
	assert_eq(game.defense_of(rat), 0)
	fixture.end_turn()
	assert_eq(game.attack_of(rat), 1, "jusqu'à la fin du tour")


## Critère T42 : le bonus ne touche pas une créature d'une autre allégeance. « L'une de vos autres
## créatures » : ni elle-même, ni une créature adverse.
func test_the_marten_targets_only_another_robber_of_yours() -> void:
	var marten := fixture.put_card(bandits, "fouine_guetteuse", BACK, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var magpie := fixture.put_card(bandits, "pie_voleuse", FRONT, 1)
	var kestrel := fixture.put_card(bandits, "crecerelle_eclaireuse", FRONT, 2)
	var enemy_rat := fixture.put_card(hero, "rat_chapardeur", FRONT, 0)
	_start()
	_assert_refused(game.activate(BANDITS, marten, EffectTargets.on(kestrel)), ROBBERS_ONLY_EFFECT)
	_assert_refused(
		game.activate(BANDITS, marten, EffectTargets.on(marten)),
		"Cet effet cible une autre créature que celle qui le produit."
	)
	_assert_refused(game.activate(BANDITS, marten, EffectTargets.on(enemy_rat)), "Ciblez l'une de vos créatures.")
	assert_false(marten.tapped, "une activation refusée ne l'engage pas")
	assert_eq_deep(_targeted(game.valid_ability_targets(BANDITS, marten)), [rat, magpie])


## Comme toute capacité « Engager : » de créature, elle ne s'active qu'en phase principale.
func test_the_marten_only_taps_during_the_main_phase() -> void:
	var marten := fixture.put_card(bandits, "fouine_guetteuse", BACK, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	_start()
	game.end_phase(BANDITS)
	_assert_refused(
		game.activate(BANDITS, marten, EffectTargets.on(rat)),
		"Une créature n'active sa capacité « Engager : » que pendant la phase principale."
	)


# --- Planque --------------------------------------------------------------------------------------


func test_the_hideout_gives_plus_1_defense_to_a_robber_until_your_next_turn() -> void:
	var hideout := fixture.put_card(bandits, "planque", BACK, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	_start()
	assert_true(game.activate(BANDITS, hideout, EffectTargets.on(rat)).ok)
	assert_true(hideout.tapped)
	assert_eq(game.defense_of(rat), 1)
	assert_eq(game.attack_of(rat), 1, "+0/+1 : l'Attaque ne change pas")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.defense_of(rat), 1, "il protège pendant le tour adverse")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_eq(game.defense_of(rat), 0, "jusqu'à votre prochain tour")


## Critère T42 : le bonus ne touche pas une créature d'une autre allégeance.
func test_the_hideout_targets_only_a_robber_of_yours() -> void:
	var hideout := fixture.put_card(bandits, "planque", BACK, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 1)
	var magpie := fixture.put_card(bandits, "pie_voleuse", FRONT, 2)
	var kestrel := fixture.put_card(bandits, "crecerelle_eclaireuse", BACK, 1)
	var enemy_rat := fixture.put_card(hero, "rat_chapardeur", FRONT, 0)
	_start()
	_assert_refused(game.activate(BANDITS, hideout, EffectTargets.on(kestrel)), ROBBERS_ONLY_EFFECT)
	_assert_refused(game.activate(BANDITS, hideout, EffectTargets.on(enemy_rat)), "Ciblez l'une de vos créatures.")
	assert_eq_deep(_targeted(game.valid_ability_targets(BANDITS, hideout)), [rat, weasel, magpie])


## La capacité d'un artéfact s'active aussi pendant sa phase de combat, entre deux attaques.
func test_the_hideout_also_taps_during_the_combat_phase() -> void:
	var hideout := fixture.put_card(bandits, "planque", BACK, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	_start()
	game.end_phase(BANDITS)
	assert_true(game.activate(BANDITS, hideout, EffectTargets.on(rat)).ok)
	assert_eq(game.defense_of(rat), 1)


# --- Main Leste -----------------------------------------------------------------------------------


## Critère T42 : Main Leste ne se joue que pendant sa propre phase de combat.
func test_quick_hand_is_only_cast_during_your_own_combat_phase() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	_start()
	rat.tapped = true
	bandits.resources = 10
	_assert_refused(game.cast_spell(BANDITS, spell, EffectTargets.on(rat)), OUTSIDE_COMBAT_PHASE)
	assert_true(game.valid_targets(BANDITS, spell).is_empty(), "rien à proposer en phase principale")
	game.end_phase(BANDITS)
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)
	assert_eq_deep(_targeted(game.valid_targets(BANDITS, spell)), [rat])
	assert_true(game.cast_spell(BANDITS, spell, EffectTargets.on(rat)).ok)
	assert_false(rat.tapped)
	assert_eq(bandits.resources, 9, "elle coûte 1 ressource")
	assert_has(bandits.discard, spell)


## Pendant la phase de combat adverse, même quand le bandit a la main pour répondre à une attaque,
## Main Leste ne se joue pas : seule Poudre aux Yeux lui ouvre la fenêtre.
func test_quick_hand_is_not_cast_during_the_opponent_combat_phase() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(0, 0, 5), FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	fixture.to_hand(bandits, "poudre_aux_yeux")
	_go_to_hero_turn()
	rat.tapped = true
	bandits.resources = 10
	game.end_phase(HERO)
	assert_true(game.attack(HERO, attacker, rat).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), BANDITS)
	_assert_refused(game.cast_spell(BANDITS, spell, EffectTargets.on(rat)), OUTSIDE_COMBAT_PHASE)
	assert_true(game.valid_targets(BANDITS, spell).is_empty())


## Sans autre sort rapide, le moteur ne demande rien au bandit pendant le tour adverse : Main Leste
## n'y est jamais jouable.
func test_quick_hand_alone_opens_no_window_during_the_opponent_turn() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(0, 0, 5), FRONT, 0)
	fixture.to_hand(bandits, "main_leste")
	_go_to_hero_turn()
	rat.tapped = true
	bandits.resources = 10
	game.end_phase(HERO)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "pas de fenêtre après la fin de phase")
	assert_true(game.attack(HERO, attacker, rat).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "l'attaque s'est résolue sans attendre")
	assert_eq(game.awaited_player(), HERO)


## Critère T42 : elle ne vise qu'un Détrousseur engagé.
func test_quick_hand_targets_only_a_tapped_robber_of_yours() -> void:
	var tapped_rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var ready_rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 1)
	var kestrel := fixture.put_card(bandits, "crecerelle_eclaireuse", FRONT, 2)
	var hideout := fixture.put_card(bandits, "planque", BACK, 0)
	var enemy_rat := fixture.put_card(hero, "rat_chapardeur", FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	_start()
	for entity: CardInstance in [tapped_rat, kestrel, hideout, enemy_rat]:
		entity.tapped = true
	bandits.resources = 10
	game.end_phase(BANDITS)
	_assert_refused(game.cast_spell(BANDITS, spell, EffectTargets.on(ready_rat)), "Cette créature n'est pas engagée.")
	_assert_refused(game.cast_spell(BANDITS, spell, EffectTargets.on(kestrel)), ROBBERS_ONLY_SPELL)
	_assert_refused(game.cast_spell(BANDITS, spell, EffectTargets.on(hideout)), "Ciblez une créature, pas un artéfact.")
	_assert_refused(game.cast_spell(BANDITS, spell, EffectTargets.on(enemy_rat)), "Ciblez l'une de vos créatures.")
	_assert_refused(game.cast_spell(BANDITS, spell), "Choisissez une créature à cibler.")
	assert_eq_deep(_targeted(game.valid_targets(BANDITS, spell)), [tapped_rat])
	assert_eq(bandits.resources, 10, "un sort refusé ne coûte rien")
	assert_has(bandits.hand, spell)


## Critère T42 : la créature dégagée peut attaquer de nouveau.
func test_the_creature_untapped_by_quick_hand_can_attack_again() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	_start()
	bandits.resources = 1
	game.end_phase(BANDITS)
	assert_true(game.attack(BANDITS, weasel, prey).ok)
	assert_true(weasel.tapped)
	assert_false(game.attack(BANDITS, weasel, prey).ok, "engagée, elle n'attaque plus")
	assert_true(game.cast_spell(BANDITS, spell, EffectTargets.on(weasel)).ok)
	assert_false(weasel.tapped)
	assert_true(game.attack(BANDITS, weasel, prey).ok)
	assert_eq(prey.damage, 4, "deux attaques de 2")
	assert_eq(_loot(), 0)
	game.end_phase(BANDITS)
	assert_eq(_loot(), 0, "elle a attaqué de nouveau : engagée, elle ne vole pas")


## Critère T42 : … ou voler. Elle a attaqué, se dégage, et reste au repos sur sa ligne de front.
func test_the_creature_untapped_by_quick_hand_can_loot() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	_start()
	bandits.resources = 1
	game.end_phase(BANDITS)
	assert_true(game.attack(BANDITS, weasel, prey).ok)
	assert_true(game.cast_spell(BANDITS, spell, EffectTargets.on(weasel)).ok)
	game.end_phase(BANDITS)
	assert_eq(_loot(), 1, "elle a frappé, puis volé")


## Sans Main Leste, la même créature ne vole pas : c'est le sort qui change le tour.
func test_without_quick_hand_the_creature_that_attacked_does_not_loot() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 0)
	_start()
	game.end_phase(BANDITS)
	assert_true(game.attack(BANDITS, weasel, prey).ok)
	game.end_phase(BANDITS)
	assert_eq(_loot(), 0)


## Choix pris, à confirmer : Brume du Marais empêche la créature de se dégager au début de son tour,
## pas d'être dégagée ensuite par un effet. Main Leste la dégage donc, et elle peut voler.
func test_quick_hand_untaps_a_creature_locked_by_the_marsh_mist() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var mist := fixture.to_hand(hero, "brume_du_marais")
	var spell := fixture.to_hand(bandits, "main_leste")
	_go_to_hero_turn()
	hero.resources = mist.data.cost
	assert_true(game.cast_spell(HERO, mist, EffectTargets.on(weasel)).ok)
	fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_true(weasel.tapped, "elle ne s'est pas dégagée au début de son tour")
	bandits.resources = 1
	game.end_phase(BANDITS)
	var loot_before: int = _loot()
	assert_true(game.cast_spell(BANDITS, spell, EffectTargets.on(weasel)).ok)
	assert_false(weasel.tapped)
	game.end_phase(BANDITS)
	assert_eq(_loot(), loot_before + 1)


## Choix pris, à confirmer : de même pour le Troubadour Batracien, qui partage l'effet de la Brume
## (« engagez une créature adverse jusqu'à la fin du prochain tour »). Lu à la lettre, son texte dirait
## le contraire : le GDD ne tranche pas.
func test_quick_hand_untaps_a_creature_locked_by_the_troubadour() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var troubadour := fixture.put_card(hero, "troubadour_batracien", BACK, 0)
	fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	_go_to_hero_turn()
	assert_true(game.activate(HERO, troubadour, EffectTargets.on(weasel)).ok)
	fixture.end_turn()
	assert_true(weasel.tapped, "elle ne s'est pas dégagée au début de son tour")
	bandits.resources = 1
	game.end_phase(BANDITS)
	assert_true(game.cast_spell(BANDITS, spell, EffectTargets.on(weasel)).ok)
	assert_false(weasel.tapped)


## Main Leste se joue aussi en réponse, pendant sa propre phase de combat : l'adversaire lance un sort
## rapide après une attaque, le bandit y répond.
func test_quick_hand_can_answer_a_spell_during_your_own_combat_phase() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 1)
	var prey := fixture.put(hero, MatchFixture.creature(0, 0, 9), FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	var hero_spell := fixture.fast_spell_to_hand(hero, "brume_du_marais")
	_start()
	bandits.resources = 1
	game.end_phase(BANDITS)
	assert_true(game.attack(BANDITS, weasel, prey).ok)
	hero.resources = hero_spell.data.cost
	assert_true(game.change_line(BANDITS, rat, 0).ok)
	assert_eq(game.awaited_player(), HERO, "après une action adverse, le héros peut jouer un sort rapide")
	assert_true(game.cast_spell(HERO, hero_spell, EffectTargets.on(rat)).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), BANDITS)
	assert_true(game.cast_spell(BANDITS, spell, EffectTargets.on(weasel)).ok)
	assert_false(weasel.tapped, "la réponse s'est résolue")


## L'adversaire peut répondre à Main Leste comme à tout sort : la réponse se résout d'abord.
func test_the_opponent_can_respond_to_quick_hand() -> void:
	var weasel := fixture.put_card(bandits, "belette_coupe_bourse", FRONT, 0)
	var spell := fixture.to_hand(bandits, "main_leste")
	var answer := fixture.fast_spell_to_hand(hero, "serres_lacerantes")
	_start()
	weasel.tapped = true
	weasel.damage = 1
	bandits.resources = 1
	hero.resources = answer.data.cost
	game.end_phase(BANDITS)
	fixture.pass_all()
	assert_true(game.cast_spell(BANDITS, spell, EffectTargets.on(weasel)).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND)
	assert_eq(game.awaited_player(), HERO)
	assert_true(game.cast_spell(HERO, answer, EffectTargets.on(weasel)).ok)
	assert_false(bandits.board.contains(weasel), "2 dégâts : la Belette blessée meurt avant d'être dégagée")
	assert_has(bandits.discard, spell, "Main Leste n'a plus de cible : elle part en défausse sans effet")


# --- Poudre aux Yeux ------------------------------------------------------------------------------


## Critère T42 : Poudre aux Yeux ne se joue qu'en réponse à une attaque adverse.
func test_blinding_powder_is_cast_in_response_to_an_enemy_attack() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var spell := fixture.to_hand(bandits, "poudre_aux_yeux")
	_go_to_hero_turn()
	bandits.resources = 1
	game.end_phase(HERO)
	assert_true(game.attack(HERO, attacker, rat).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.RESPOND, "le bandit peut répondre à l'attaque")
	assert_eq(game.awaited_player(), BANDITS)
	assert_eq(game.valid_targets(BANDITS, spell).size(), 1, "jouable, sans cible à choisir")
	assert_true(game.cast_spell(BANDITS, spell).ok)
	assert_eq(bandits.resources, 0, "elle coûte 1 ressource")
	assert_eq(game.attack_of(attacker), 1, "3 − 2")
	assert_eq(rat.damage, 1, "l'attaque se résout avec l'Attaque réduite")
	assert_true(bandits.board.contains(rat), "sans la Poudre, le Rat (2 PV) mourait")
	assert_has(bandits.discard, spell)


func test_blinding_powder_lasts_until_the_end_of_the_turn() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 1, 5), FRONT, 0)
	var spell := fixture.to_hand(bandits, "poudre_aux_yeux")
	_go_to_hero_turn()
	bandits.resources = 1
	game.end_phase(HERO)
	game.attack(HERO, attacker, rat)
	assert_true(game.cast_spell(BANDITS, spell).ok)
	assert_eq(game.attack_of(attacker), 1)
	assert_eq(game.defense_of(attacker), 1, "−2/0 : la Défense ne change pas")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_eq(game.attack_of(attacker), 3, "jusqu'à la fin du tour")


## Critère T42 : l'Attaque ne descend pas sous 0.
func test_blinding_powder_does_not_bring_the_attack_below_0() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var spell := fixture.to_hand(bandits, "poudre_aux_yeux")
	_go_to_hero_turn()
	bandits.resources = 1
	game.end_phase(HERO)
	game.attack(HERO, attacker, rat)
	assert_true(game.cast_spell(BANDITS, spell).ok)
	assert_eq(game.attack_of(attacker), 0, "1 − 2 : 0, pas −1")
	assert_eq(rat.damage, 0, "une Attaque de 0 ne blesse pas")


## Pendant son propre tour, elle ne se joue pas : ni en phase principale, ni en phase de combat, avant
## ou après ses attaques.
func test_blinding_powder_is_not_cast_during_your_own_turn() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var prey := fixture.put(hero, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var spell := fixture.to_hand(bandits, "poudre_aux_yeux")
	_start()
	bandits.resources = 10
	_assert_refused(game.cast_spell(BANDITS, spell), NOT_A_RESPONSE_TO_AN_ATTACK)
	assert_true(game.valid_targets(BANDITS, spell).is_empty())
	game.end_phase(BANDITS)
	_assert_refused(game.cast_spell(BANDITS, spell), NOT_A_RESPONSE_TO_AN_ATTACK)
	assert_true(game.attack(BANDITS, rat, prey).ok)
	_assert_refused(game.cast_spell(BANDITS, spell), NOT_A_RESPONSE_TO_AN_ATTACK)
	assert_eq(bandits.resources, 10)


## Elle répond à une attaque, pas à un sort ni à une autre action adverse : le moteur ne demande alors
## rien au bandit, qui n'a pas d'autre sort rapide.
func test_blinding_powder_answers_neither_a_spell_nor_another_action() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	fixture.put(hero, MatchFixture.creature(1, 0, 5), FRONT, 0)
	var frog := fixture.to_hand(hero, "grenouille_sentinelle")
	var mist := fixture.to_hand(hero, "brume_du_marais")
	fixture.to_hand(bandits, "poudre_aux_yeux")
	_go_to_hero_turn()
	bandits.resources = 10
	hero.resources = 10
	assert_true(game.summon(HERO, frog, FRONT, 1).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "pas de fenêtre après une invocation")
	assert_eq(game.awaited_player(), HERO)
	assert_true(game.cast_spell(HERO, mist, EffectTargets.on(rat)).ok)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "pas de réponse à un sort")
	assert_true(rat.tapped, "Brume du Marais s'est résolue sans attendre")
	game.end_phase(HERO)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)
	game.end_phase(HERO)
	fixture.pass_all()
	assert_eq(game.state.active_player_index, BANDITS, "ni pendant la fin de tour, ni pendant la pioche")
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


## Elle ne cible rien : c'est l'attaquant qu'elle touche.
func test_blinding_powder_takes_no_target() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var attacker := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 0)
	var other := fixture.put(hero, MatchFixture.creature(3, 0, 5), FRONT, 1)
	var spell := fixture.to_hand(bandits, "poudre_aux_yeux")
	_go_to_hero_turn()
	bandits.resources = 1
	game.end_phase(HERO)
	game.attack(HERO, attacker, rat)
	_assert_refused(game.cast_spell(BANDITS, spell, EffectTargets.on(other)), "Cet effet ne cible pas de créature.")
	assert_true(game.cast_spell(BANDITS, spell).ok)
	assert_eq(game.attack_of(attacker), 1)
	assert_eq(game.attack_of(other), 3, "seul l'attaquant est touché")


## Le joueur aussi peut s'en servir si elle est dans sa main : « adverse » se lit du côté de celui
## qui la lance.
func test_blinding_powder_works_for_either_player() -> void:
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var spell := fixture.to_hand(hero, "poudre_aux_yeux")
	_start()
	hero.resources = 1
	game.end_phase(BANDITS)
	assert_true(game.attack(BANDITS, rat, frog).ok)
	assert_eq(game.awaited_player(), HERO)
	assert_true(game.cast_spell(HERO, spell).ok)
	assert_eq(game.attack_of(rat), 0)


# --- Outils ---------------------------------------------------------------------------------------


static func _objective(type: String) -> ObjectiveData:
	var data := ObjectiveData.new()
	data.type = type
	data.threshold = 5
	return data


## Les chiffres d'une carte, dans l'ordre d'EXPECTED_CARDS.
static func _figures(card: CardData) -> Array:
	var type_name: String = CREATURE
	if card.is_spell():
		type_name = FAST_SPELL if card.spell_speed == CardData.SpellSpeed.FAST else "Sort normal"
	elif card.is_artifact():
		type_name = "Artéfact %s" % card.artifact_kind
	var traits: Array = []
	traits.assign(card.traits)
	return [
		card.display_name, card.copies, type_name, card.cost, card.attack, card.defense, card.hp,
		card.attack_range, card.race, card.allegiance, traits,
	]


## Les créatures que visent ces cibles, dans l'ordre.
static func _targeted(all_targets: Array[EffectTargets]) -> Array[CardInstance]:
	var creatures: Array[CardInstance] = []
	for targets: EffectTargets in all_targets:
		creatures.append(targets.creature)
	return creatures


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


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
