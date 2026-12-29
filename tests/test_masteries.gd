extends GutTest
## Les maîtrises (T48 ; GDD, L'équipement et les maîtrises). Critères :
## - chaque maîtrise a son test, avec et sans l'équipement qu'elle améliore ;
## - une maîtrise est refusée à un commandant qui ne peut pas l'apprendre ; une seconde remplace la
##   première ;
## - une amélioration ne change pas le coût de l'effet ;
## - Feinte occupe une ligne : l'équipement qui s'y trouvait redevient disponible ;
## - Œil vif avec une seule carte dans le deck se résout sans erreur.
##
## Comme dans les scénarios, le guerrier commande la ligne de front et le lettré la ligne arrière, avec
## leur équipement de départ : l'Épée de bois et le Bouclier de bois pour le guerrier, la Longue-vue et
## la Trousse de simples pour le lettré. Un emplacement se désigne par le commandant et la ligne de
## l'emplacement : pour jouer l'effet de l'autre ligne, un test échange les deux héros avant le premier
## tour. Les bandits, le premier joueur, n'ont pas de commandants.

const BANDITS: int = MatchFixture.FIRST_PLAYER
const HERO: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const WARRIOR: String = "heros_guerrier"
const SCHOLAR: String = "heros_lettre"
const HIGH_GUARD: String = "garde_haute"
const FEINT: String = "feinte"
const SOFT_HAND: String = "main_douce"
const SHARP_EYE: String = "oeil_vif"
const WOODEN_SWORD: String = "epee_de_bois"
const IRON_SWORD: String = "epee_de_fer"
const WOODEN_SHIELD: String = "bouclier_de_bois"
const IRON_BOW: String = "arc_de_fer"
const SPYGLASS: String = "longue_vue"
const HERB_KIT: String = "trousse_de_simples"
const NOT_ENOUGH_RESOURCES: String = "Pas assez de ressources : cet effet coûte 1, vous en avez 0."

var fixture: MatchFixture
var setup: MatchSetup
var game: Match
var bandits: PlayerState
var hero: PlayerState


func before_each() -> void:
	fixture = MatchFixture.new("", [], false, null, _with_heroes)
	game = fixture.game
	bandits = fixture.first
	hero = fixture.second


# --- Les données ----------------------------------------------------------------------------------


## GDD, L'équipement et les maîtrises : les quatre maîtrises, leur sorte, leur texte, qui peut les
## apprendre.
func test_the_four_masteries_are_described_in_masteries_csv() -> void:
	var loader := MasteryLoader.new()
	var masteries: Array[MasteryData] = loader.load_file(MatchFactory.MASTERIES_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq(masteries.size(), 4)
	var high_guard: MasteryData = MasteryLoader.find(masteries, HIGH_GUARD)
	assert_eq(high_guard.display_name, "Garde haute")
	assert_eq(high_guard.kind, MasteryData.Kind.IMPROVEMENT)
	assert_eq(
		high_guard.effect_text,
		"La créature que renforce votre épée gagne aussi +0/+1 jusqu'à votre prochain tour."
	)
	assert_eq_deep(high_guard.learner_ids, [WARRIOR] as Array[String])
	assert_eq_deep(high_guard.improved_equipment_ids, [WOODEN_SWORD, IRON_SWORD] as Array[String])
	var feint: MasteryData = MasteryLoader.find(masteries, FEINT)
	assert_eq(feint.display_name, "Feinte")
	assert_eq(feint.kind, MasteryData.Kind.TECHNIQUE)
	assert_eq(
		feint.effect_text, "Engager, 1 ressource : une créature adverse a −1 de Défense jusqu'à la fin du tour."
	)
	assert_eq_deep(feint.learner_ids, [WARRIOR, SCHOLAR] as Array[String])
	assert_true(feint.improved_equipment_ids.is_empty())
	var soft_hand: MasteryData = MasteryLoader.find(masteries, SOFT_HAND)
	assert_eq(soft_hand.display_name, "Main douce")
	assert_eq(soft_hand.kind, MasteryData.Kind.IMPROVEMENT)
	assert_eq(soft_hand.effect_text, "Vos soins rendent 1 PV de plus.")
	assert_eq_deep(soft_hand.learner_ids, [SCHOLAR] as Array[String])
	assert_eq_deep(soft_hand.improved_equipment_ids, [HERB_KIT] as Array[String])
	var sharp_eye: MasteryData = MasteryLoader.find(masteries, SHARP_EYE)
	assert_eq(sharp_eye.display_name, "Œil vif")
	assert_eq(sharp_eye.kind, MasteryData.Kind.IMPROVEMENT)
	assert_eq(
		sharp_eye.effect_text, "Votre Longue-vue regarde 2 cartes : remettez-en une dessus, l'autre dessous."
	)
	assert_eq_deep(sharp_eye.learner_ids, [SCHOLAR] as Array[String])
	assert_eq_deep(sharp_eye.improved_equipment_ids, [SPYGLASS] as Array[String])


## Un id mal écrit passerait inaperçu : la maîtrise ne s'apprendrait pas, ou n'améliorerait rien.
func test_the_masteries_name_known_commanders_and_known_equipment() -> void:
	var commanders := CommanderLoader.new().load_file(MatchFactory.COMMANDERS_PATH)
	var equipment := EquipmentLoader.new().load_file(MatchFactory.EQUIPMENT_PATH)
	for mastery: MasteryData in MasteryLoader.new().load_file(MatchFactory.MASTERIES_PATH):
		for learner_id: String in mastery.learner_ids:
			var learner: CommanderData = CommanderLoader.find(commanders, learner_id)
			assert_not_null(learner, "%s : %s n'est pas un commandant" % [mastery.id, learner_id])
			if learner != null:
				assert_true(learner.carries_equipment, "%s : %s a des effets fixes" % [mastery.id, learner_id])
		for equipment_id: String in mastery.improved_equipment_ids:
			assert_not_null(
				EquipmentLoader.find(equipment, equipment_id),
				"%s : %s n'est pas un équipement" % [mastery.id, equipment_id]
			)
		assert_not_null(CommanderLoader.find(commanders, mastery.mentor_id), "%s : mentor inconnu" % mastery.id)


## Chaque maîtrise de data/ est programmée : une technique a son effet, une amélioration renforce
## vraiment chacun des équipements qu'elle dit améliorer.
func test_every_mastery_is_programmed() -> void:
	for mastery: MasteryData in setup.masteries:
		if mastery.is_technique():
			assert_not_null(EffectRegistry.technique_effect_of(mastery.id), mastery.id)
			assert_null(EffectRegistry.improvement_of(mastery.id), mastery.id)
			continue
		assert_not_null(EffectRegistry.improvement_of(mastery.id), mastery.id)
		assert_null(EffectRegistry.technique_effect_of(mastery.id), mastery.id)
		for equipment_id: String in mastery.improved_equipment_ids:
			assert_ne(
				EffectRegistry.improved_equipment_effect_of(mastery.id, equipment_id),
				EffectRegistry.equipment_effect_of(equipment_id),
				"%s ne change rien à %s" % [mastery.id, equipment_id]
			)


## « Engager, 1 ressource : » coûte 1 ressource : le texte de Feinte et son effet disent la même chose.
func test_the_cost_of_the_feint_is_the_one_of_its_text() -> void:
	assert_eq(EffectRegistry.technique_effect_of(FEINT).activation_resource_cost(), 1)


func test_the_masteries_of_a_match_come_from_data() -> void:
	var factory := MatchFactory.new()
	var attack: MatchSetup = factory.create_setup(MatchFactory.ATTACK_SCENARIO, 1)
	assert_eq_deep(factory.errors, [] as Array[String])
	assert_eq(attack.masteries.size(), 4)
	assert_eq(attack.mastery_of(WARRIOR), "", "aucune maîtrise active au départ")
	assert_eq(attack.mastery_of(SCHOLAR), "")
	assert_true(attack.active_masteries().is_empty())


# --- Qui peut apprendre quoi ----------------------------------------------------------------------


func test_a_hero_activates_a_mastery_he_can_learn() -> void:
	assert_true(setup.set_mastery(WARRIOR, HIGH_GUARD).ok)
	assert_eq(setup.mastery_of(WARRIOR), HIGH_GUARD)
	assert_eq(_data(WARRIOR).mastery().display_name, "Garde haute")
	assert_eq(setup.mastery_of(SCHOLAR), "", "une maîtrise ne se prête pas")
	assert_true(setup.set_mastery(SCHOLAR, SHARP_EYE).ok)
	assert_eq(setup.mastery_of(SCHOLAR), SHARP_EYE)


## Critère : une maîtrise est refusée à un commandant qui ne peut pas l'apprendre.
func test_a_mastery_is_refused_to_a_commander_who_cannot_learn_it() -> void:
	_assert_refused(setup.set_mastery(WARRIOR, SOFT_HAND), "Le guerrier ne peut pas apprendre Main douce.")
	_assert_refused(setup.set_mastery(WARRIOR, SHARP_EYE), "Le guerrier ne peut pas apprendre Œil vif.")
	_assert_refused(setup.set_mastery(SCHOLAR, HIGH_GUARD), "Le lettré ne peut pas apprendre Garde haute.")
	assert_eq(setup.why_cannot_set_mastery(SCHOLAR, HIGH_GUARD), "Le lettré ne peut pas apprendre Garde haute.")
	assert_eq(setup.why_cannot_set_mastery(SCHOLAR, SOFT_HAND), "")
	assert_eq(setup.mastery_of(WARRIOR), "")
	assert_eq(setup.mastery_of(SCHOLAR), "")
	_assert_refused(setup.set_mastery(WARRIOR, "botte_secrete"), "Cette maîtrise n'existe pas.")
	_assert_refused(setup.set_mastery("general_batracien", FEINT), "Ce commandant ne prend pas part à ce combat.")


func test_the_masteries_a_commander_can_learn_are_listed() -> void:
	assert_eq_deep(_ids(setup.masteries_for(WARRIOR)), [HIGH_GUARD, FEINT] as Array[String])
	assert_eq_deep(_ids(setup.masteries_for(SCHOLAR)), [FEINT, SOFT_HAND, SHARP_EYE] as Array[String])
	assert_true(setup.masteries_for("general_batracien").is_empty())


## Les commandants du POC gardent leurs effets fixes : aucun n'apprend de maîtrise.
func test_the_commanders_of_the_poc_learn_no_mastery() -> void:
	var poc: MatchSetup = MatchFactory.new().create_poc_setup(1)
	for commander_id: String in [
		"general_batracien", "pretresse_du_grand_etang", "seigneur_des_serres", "grand_duc_stratege",
	]:
		for mastery: MasteryData in poc.masteries:
			assert_false(poc.set_mastery(commander_id, mastery.id).ok, "%s, %s" % [commander_id, mastery.id])
		assert_eq(poc.mastery_of(commander_id), "")
	assert_true(poc.active_masteries().is_empty())


## Même si les données le disaient, un commandant aux effets fixes n'apprend pas de maîtrise.
func test_a_commander_with_fixed_effects_learns_no_mastery_whatever_the_data_say() -> void:
	var poc: MatchSetup = MatchFactory.new().create_poc_setup(1)
	var lesson := MasteryData.new()
	lesson.id = "lecon"
	lesson.display_name = "Leçon"
	lesson.kind = MasteryData.Kind.TECHNIQUE
	lesson.learner_ids = ["general_batracien"]
	poc.masteries.append(lesson)
	_assert_refused(
		poc.set_mastery("general_batracien", "lecon"), "Torita, Shogun Kaeru ne peut pas apprendre Leçon."
	)
	_assert_refused(
		poc.learn([MasteryChoice.new("general_batracien", "lecon")] as Array[MasteryChoice]),
		"Torita, Shogun Kaeru ne peut pas apprendre Leçon."
	)


## Critère : une seconde maîtrise remplace la première.
func test_a_second_mastery_replaces_the_first() -> void:
	assert_true(setup.set_mastery(SCHOLAR, SOFT_HAND).ok)
	assert_true(setup.set_mastery(SCHOLAR, SHARP_EYE).ok)
	assert_eq(setup.mastery_of(SCHOLAR), SHARP_EYE)
	assert_eq(setup.active_masteries().size(), 1, "une seule maîtrise active à la fois")
	var scholar: CommanderData = _data(SCHOLAR)
	assert_eq(
		scholar.effect_on(BACK), EffectRegistry.equipment_effect_of(HERB_KIT), "Main douce n'améliore plus la Trousse"
	)
	assert_ne(scholar.effect_on(FRONT), EffectRegistry.equipment_effect_of(SPYGLASS), "Œil vif améliore la Longue-vue")


func test_a_mastery_can_be_cleared() -> void:
	setup.set_mastery(WARRIOR, HIGH_GUARD)
	assert_true(setup.clear_mastery(WARRIOR).ok)
	assert_eq(setup.mastery_of(WARRIOR), "")
	assert_eq(_data(WARRIOR).effect_on(FRONT), EffectRegistry.equipment_effect_of(WOODEN_SWORD))
	_assert_refused(setup.clear_mastery(WARRIOR), "Le guerrier n'a aucune maîtrise active.")
	_assert_refused(setup.clear_mastery("general_batracien"), "Ce commandant ne prend pas part à ce combat.")


## Sans maîtrise, un héros a exactement l'effet de son équipement.
func test_without_mastery_the_effect_is_the_one_of_the_equipment() -> void:
	for commander: CommanderData in setup.equipment_bearers():
		for line: Board.Line in MatchSetup.EQUIPMENT_LINES:
			var item: EquipmentData = commander.equipment_on(line)
			assert_eq(commander.effect_on(line), item.effect())
			assert_eq(commander.effect_text_on(line), item.effect_text)
			assert_false(commander.is_improved_on(line))
			assert_false(commander.has_technique_on(line))


## GDD, Quand changer : sur l'écran d'avant-combat, sauf en embuscade, où l'on se bat avec ce qu'on
## portait. Hors combat on change librement : `learn` remet les maîtrises gardées, même avant une
## embuscade.
func test_an_ambush_refuses_to_change_the_mastery_before_the_combat() -> void:
	var ambush: MatchSetup = MatchFactory.new().create_setup(MatchFactory.AMBUSH_SCENARIO, 1)
	_assert_refused(ambush.set_mastery(WARRIOR, HIGH_GUARD), MatchSetup.AMBUSH_REFUSAL)
	assert_eq(ambush.why_cannot_set_mastery(WARRIOR, HIGH_GUARD), MatchSetup.AMBUSH_REFUSAL)
	assert_eq(ambush.mastery_of(WARRIOR), "")
	assert_true(ambush.learn([MasteryChoice.new(WARRIOR, HIGH_GUARD)] as Array[MasteryChoice]).ok, "hors combat")
	assert_eq(ambush.mastery_of(WARRIOR), HIGH_GUARD, "ce qu'on portait")
	_assert_refused(ambush.clear_mastery(WARRIOR), MatchSetup.AMBUSH_REFUSAL)
	_assert_refused(ambush.set_mastery(WARRIOR, FEINT), MatchSetup.AMBUSH_REFUSAL)
	assert_eq(ambush.mastery_of(WARRIOR), HIGH_GUARD)


## Les maîtrises se gardent d'un combat à l'autre : on les lit, puis on les remet sur un autre match.
func test_the_active_masteries_are_read_and_put_back() -> void:
	setup.set_mastery(WARRIOR, FEINT, BACK)
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	var kept: Array[MasteryChoice] = setup.active_masteries()
	assert_eq(kept.size(), 2)
	assert_eq([kept[0].commander_id, kept[0].mastery_id, kept[0].line], [WARRIOR, FEINT, BACK])
	assert_eq([kept[1].commander_id, kept[1].mastery_id], [SCHOLAR, SHARP_EYE])
	var next: MatchSetup = MatchFactory.new().create_setup(MatchFactory.ATTACK_SCENARIO, 2)
	assert_true(next.learn(kept).ok)
	assert_eq(next.mastery_of(WARRIOR), FEINT)
	assert_eq(next.mastery_of(SCHOLAR), SHARP_EYE)
	assert_null(next.equipment_holder(WOODEN_SHIELD), "Feinte a pris la place du Bouclier de bois")
	assert_true(next.learn([] as Array[MasteryChoice]).ok)
	assert_true(next.active_masteries().is_empty(), "un commandant qui n'est pas cité n'a plus de maîtrise")


## Des maîtrises refusées le sont en bloc : rien ne change.
func test_masteries_put_back_are_refused_as_a_whole() -> void:
	setup.set_mastery(SCHOLAR, SOFT_HAND)
	_assert_refused(
		setup.learn(
			[MasteryChoice.new(WARRIOR, HIGH_GUARD), MasteryChoice.new(SCHOLAR, HIGH_GUARD)] as Array[MasteryChoice]
		),
		"Le lettré ne peut pas apprendre Garde haute."
	)
	_assert_refused(
		setup.learn(
			[MasteryChoice.new(SCHOLAR, SHARP_EYE), MasteryChoice.new(SCHOLAR, FEINT)] as Array[MasteryChoice]
		),
		"Un commandant n'a qu'une maîtrise active à la fois."
	)
	assert_eq(setup.mastery_of(WARRIOR), "")
	assert_eq(setup.mastery_of(SCHOLAR), SOFT_HAND)


# --- Garde haute ----------------------------------------------------------------------------------


## « La créature que renforce votre épée gagne aussi +0/+1 jusqu'à votre prochain tour. »
func test_high_guard_adds_plus_1_defense_until_your_next_turn_to_the_wooden_sword() -> void:
	setup.set_mastery(WARRIOR, HIGH_GUARD)
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 2
	assert_true(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)).ok)
	assert_eq(hero.resources, 1, "le coût de l'épée, pas plus")
	assert_true(hero.front_commander.tapped)
	assert_eq(game.attack_of(frog), 2, "+1/0 de l'Épée de bois")
	assert_eq(game.defense_of(frog), 3, "+0/+1 de Garde haute")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_eq(game.attack_of(frog), 1, "l'épée : jusqu'à la fin du tour")
	assert_eq(game.defense_of(frog), 3, "Garde haute protège pendant le tour adverse")
	fixture.end_turn()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.defense_of(frog), 2, "jusqu'à votre prochain tour")


## « Votre épée » : l'Épée de fer aussi, et sur la ligne où le guerrier la porte.
func test_high_guard_improves_the_iron_sword_on_the_back_line() -> void:
	assert_true(setup.equip(WARRIOR, BACK, IRON_SWORD).ok)
	setup.set_mastery(WARRIOR, HIGH_GUARD)
	hero.swap_commanders()
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	assert_eq(hero.back_commander.data.id, WARRIOR)
	hero.resources = 1
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(frog)).ok)
	assert_eq(hero.resources, 0)
	assert_eq(game.attack_of(frog), 3, "+2/0 de l'Épée de fer")
	assert_eq(game.defense_of(frog), 3, "+0/+1 de Garde haute")


## Critère : sans l'équipement qu'elle améliore. Garde haute ne renforce ni un bouclier, ni un arc.
func test_high_guard_does_nothing_without_a_sword() -> void:
	assert_true(setup.equip(WARRIOR, FRONT, IRON_BOW).ok)
	setup.set_mastery(WARRIOR, HIGH_GUARD)
	var warrior: CommanderData = _data(WARRIOR)
	assert_eq(warrior.effect_on(FRONT), EffectRegistry.equipment_effect_of(IRON_BOW))
	assert_eq(warrior.effect_on(BACK), EffectRegistry.equipment_effect_of(WOODEN_SHIELD))
	assert_false(warrior.is_improved_on(FRONT))
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	assert_true(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)).ok)
	assert_eq(game.attack_of(frog), 2, "+1/0 de l'Arc de fer")
	assert_eq(game.defense_of(frog), 2, "pas d'épée : Garde haute n'ajoute rien")


## Une maîtrise ne se prête pas : l'épée que porte le lettré n'est pas renforcée par celle du guerrier.
func test_high_guard_does_not_improve_the_sword_of_the_other_hero() -> void:
	assert_true(setup.swap_equipment(WARRIOR, FRONT, SCHOLAR, FRONT).ok)
	setup.set_mastery(WARRIOR, HIGH_GUARD)
	hero.swap_commanders()
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	_go_to_hero_turn()
	assert_eq(hero.front_commander.data.id, SCHOLAR)
	hero.resources = 1
	assert_true(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)).ok)
	assert_eq(game.attack_of(frog), 2, "l'Épée de bois, portée par le lettré")
	assert_eq(game.defense_of(frog), 2)


func test_high_guard_is_refused_without_resources_like_the_sword() -> void:
	setup.set_mastery(WARRIOR, HIGH_GUARD)
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var rat := fixture.put_card(bandits, "rat_chapardeur", FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, FRONT, EffectTargets.on(frog)), NOT_ENOUGH_RESOURCES)
	assert_eq(game.defense_of(frog), 2)
	hero.resources = 1
	_assert_refused(game.activate_commander(HERO, FRONT, EffectTargets.on(rat)), "Ciblez l'une de vos créatures.")
	assert_eq_deep(_targeted(game.valid_commander_targets(HERO, FRONT)), [frog])


# --- Main douce -----------------------------------------------------------------------------------


## « Vos soins rendent 1 PV de plus. »
func test_soft_hand_heals_1_more_hp_with_the_herb_kit() -> void:
	setup.set_mastery(SCHOLAR, SOFT_HAND)
	var toad := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	_go_to_hero_turn()
	toad.damage = 2
	hero.resources = 1
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(toad)).ok)
	assert_eq(toad.damage, 0, "1 PV de la Trousse de simples, 1 PV de Main douce")
	assert_eq(hero.resources, 0, "le coût de la Trousse, pas plus")
	assert_true(hero.back_commander.tapped)


## La Trousse sur la ligne de front du lettré : Main douce la suit.
func test_soft_hand_improves_the_herb_kit_on_the_front_line() -> void:
	assert_true(setup.swap_equipment(SCHOLAR, FRONT, SCHOLAR, BACK).ok)
	setup.set_mastery(SCHOLAR, SOFT_HAND)
	hero.swap_commanders()
	var toad := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	_go_to_hero_turn()
	toad.damage = 2
	hero.resources = 1
	assert_true(game.activate_commander(HERO, FRONT, EffectTargets.on(toad)).ok)
	assert_eq(toad.damage, 0)


## Le soin ne dépasse pas les PV, et garde les règles du soin (GDD, Combat).
func test_soft_hand_keeps_the_rules_of_healing() -> void:
	setup.set_mastery(SCHOLAR, SOFT_HAND)
	var healthy := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	var scratched := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 1)
	_go_to_hero_turn()
	scratched.damage = 1
	hero.resources = 1
	_assert_refused(
		game.activate_commander(HERO, BACK, EffectTargets.on(healthy)), "Cette créature n'a perdu aucun PV."
	)
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(scratched)).ok)
	assert_eq(scratched.damage, 0, "pas plus que ses PV")


## Critère : sans l'équipement qu'elle améliore. Sans la Trousse, Main douce ne change rien ; et la
## Trousse que porte le guerrier ne soigne que 1 PV.
func test_soft_hand_does_nothing_without_the_herb_kit() -> void:
	assert_true(setup.swap_equipment(SCHOLAR, BACK, WARRIOR, BACK).ok)
	setup.set_mastery(SCHOLAR, SOFT_HAND)
	var scholar: CommanderData = _data(SCHOLAR)
	assert_eq(scholar.effect_on(BACK), EffectRegistry.equipment_effect_of(WOODEN_SHIELD))
	assert_eq(scholar.effect_on(FRONT), EffectRegistry.equipment_effect_of(SPYGLASS))
	hero.swap_commanders()
	var toad := fixture.put_card(hero, "crapaud_a_peau_toxique", FRONT, 0)
	_go_to_hero_turn()
	assert_eq(hero.back_commander.data.id, WARRIOR)
	toad.damage = 2
	hero.resources = 1
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(toad)).ok)
	assert_eq(toad.damage, 1, "la Trousse du guerrier : 1 PV")


# --- Œil vif --------------------------------------------------------------------------------------


## « Votre Longue-vue regarde 2 cartes : remettez-en une dessus, l'autre dessous. »
func test_sharp_eye_looks_at_two_cards_for_free() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	hero.resources = 0
	var top: CardInstance = hero.deck[-1]
	var second: CardInstance = hero.deck[-2]
	var looked: Array[Array] = []
	game.events.deck_top_looked.connect(
		func(player_index: int, cards: Array[CardInstance]) -> void: looked.append([player_index, cards])
	)
	assert_true(game.activate_commander(HERO, FRONT).ok, "la Longue-vue ne coûte que l'engagement")
	assert_true(hero.front_commander.tapped)
	assert_eq(looked.size(), 1)
	assert_eq(looked[0][0], HERO)
	assert_eq_deep(looked[0][1], [top, second] as Array[CardInstance])
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)
	assert_eq(game.awaited_player(), HERO)
	assert_eq_deep(game.cards_to_put_back(), [top, second] as Array[CardInstance])
	assert_true(game.keeps_one_on_top(), "une dessus, l'autre dessous")
	assert_false(game.can_put_under_deck(), "pas les deux dessous")


func test_sharp_eye_puts_the_chosen_card_on_top_and_the_other_under_the_deck() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	var deck_size: int = hero.deck.size()
	var top: CardInstance = hero.deck[-1]
	var second: CardInstance = hero.deck[-2]
	var third: CardInstance = hero.deck[-3]
	var kept: Array[int] = []
	var reordered: Array[int] = []
	game.events.deck_top_kept.connect(func(player_index: int) -> void: kept.append(player_index))
	game.events.deck_reordered.connect(func(player_index: int) -> void: reordered.append(player_index))
	game.activate_commander(HERO, FRONT)
	assert_true(game.put_back_on_deck(HERO, [second, top] as Array[CardInstance]).ok)
	assert_eq(hero.deck.size(), deck_size, "aucune carte n'est perdue")
	assert_eq(hero.deck[-1], second, "la carte choisie est sur le dessus")
	assert_eq(hero.deck[0], top, "l'autre est sous le deck")
	assert_eq(hero.deck[-2], third, "la suite du deck n'a pas bougé")
	assert_eq_deep(kept, [HERO])
	assert_true(reordered.is_empty())
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "l'effet est terminé")
	assert_false(game.keeps_one_on_top())


func test_sharp_eye_can_keep_the_top_card_on_top() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	var top: CardInstance = hero.deck[-1]
	var second: CardInstance = hero.deck[-2]
	game.activate_commander(HERO, FRONT)
	assert_true(game.put_back_on_deck(HERO, [top, second] as Array[CardInstance]).ok)
	assert_eq(hero.deck[-1], top)
	assert_eq(hero.deck[0], second)


## Les deux cartes se remettent : une seule ne suffit pas, et aucune ne va dessous sans l'autre dessus.
func test_sharp_eye_asks_for_both_cards() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	var deck: Array[CardInstance] = hero.deck.duplicate()
	game.activate_commander(HERO, FRONT)
	_assert_refused(
		game.put_back_on_deck(HERO, [deck[-1]] as Array[CardInstance]),
		"Remettez les 2 cartes regardées, ni plus ni moins."
	)
	_assert_refused(game.put_under_deck(HERO), "Ces cartes se remettent sur le deck, pas en dessous.")
	_assert_refused(game.put_back_on_deck(BANDITS, game.cards_to_put_back()), "Ce n'est pas à vous de remettre ces cartes.")
	assert_eq_deep(hero.deck, deck)
	assert_eq(game.awaited_decision(), MatchState.Decision.DECK_ORDER)


## Le joueur et l'IA trouvent les deux choix dans la liste des actions : chaque carte, sur le dessus.
func test_both_choices_of_sharp_eye_are_legal_actions() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	var top: CardInstance = hero.deck[-1]
	var second: CardInstance = hero.deck[-2]
	game.activate_commander(HERO, FRONT)
	var actions: Array[MatchAction] = ActionCatalog.legal_actions(game, HERO)
	assert_eq(actions.size(), 2)
	for action: MatchAction in actions:
		assert_eq(action.kind, MatchAction.Kind.PUT_BACK_ON_DECK)
	assert_eq_deep(actions[0].order, [top, second] as Array[CardInstance])
	assert_eq_deep(actions[1].order, [second, top] as Array[CardInstance])
	assert_true(actions[1].perform(game).ok)
	assert_eq(hero.deck[-1], second)
	assert_eq(hero.deck[0], top)


## Critère : Œil vif avec une seule carte dans le deck se résout sans erreur. Le lettré la regarde, et
## elle revient sur le dessus : il n'y a pas d'autre carte à mettre dessous.
func test_sharp_eye_with_a_single_card_in_the_deck() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	var last: CardInstance = hero.deck[-1]
	hero.discard.append_array(hero.deck.slice(0, hero.deck.size() - 1))
	hero.deck.assign([last])
	var discard_size: int = hero.discard.size()
	var kept: Array[int] = []
	var reordered: Array[int] = []
	game.events.deck_top_kept.connect(func(player_index: int) -> void: kept.append(player_index))
	game.events.deck_reordered.connect(func(player_index: int) -> void: reordered.append(player_index))
	assert_true(game.activate_commander(HERO, FRONT).ok)
	assert_eq_deep(game.cards_to_put_back(), [last] as Array[CardInstance])
	var actions: Array[MatchAction] = ActionCatalog.legal_actions(game, HERO)
	assert_eq(actions.size(), 1, "un seul choix : la remettre")
	assert_eq(actions[0].kind, MatchAction.Kind.PUT_BACK_ON_DECK)
	assert_true(actions[0].perform(game).ok)
	assert_eq_deep(hero.deck, [last] as Array[CardInstance])
	assert_eq(hero.discard.size(), discard_size, "la défausse n'est pas mélangée : le deck n'est pas vide")
	assert_eq_deep(reordered, [HERO])
	assert_true(kept.is_empty(), "aucune carte n'est allée dessous")
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY, "l'effet est terminé")


## Avec exactement deux cartes dans le deck : l'une dessus, l'autre dessous, et rien d'autre.
func test_sharp_eye_with_exactly_two_cards_in_the_deck() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	var top: CardInstance = hero.deck[-1]
	var second: CardInstance = hero.deck[-2]
	hero.discard.append_array(hero.deck.slice(0, hero.deck.size() - 2))
	hero.deck.assign([second, top])
	assert_true(game.activate_commander(HERO, FRONT).ok)
	assert_eq_deep(game.cards_to_put_back(), [top, second] as Array[CardInstance])
	assert_true(game.put_back_on_deck(HERO, [second, top] as Array[CardInstance]).ok)
	assert_eq_deep(hero.deck, [top, second] as Array[CardInstance])
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)


## Sans aucune carte, ni dans le deck ni dans la défausse, il n'y a rien à regarder : le lettré s'engage,
## et l'effet se termine aussitôt.
func test_sharp_eye_with_no_card_at_all() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	hero.deck.clear()
	hero.discard.clear()
	assert_true(game.activate_commander(HERO, FRONT).ok)
	assert_true(hero.front_commander.tapped)
	assert_eq(game.awaited_decision(), MatchState.Decision.PLAY)
	assert_true(game.cards_to_put_back().is_empty())
	assert_true(hero.deck.is_empty())


## Un deck vide se reforme d'abord avec la défausse, comme pour toute carte regardée.
func test_sharp_eye_with_an_empty_deck_looks_at_the_reshuffled_discard() -> void:
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	hero.swap_commanders()
	_go_to_hero_turn()
	hero.discard.append_array(hero.deck)
	hero.deck.clear()
	var card_count: int = hero.discard.size()
	assert_true(game.activate_commander(HERO, FRONT).ok)
	assert_eq(hero.deck.size(), card_count)
	assert_eq(game.cards_to_put_back().size(), 2)
	var looked: Array[CardInstance] = game.cards_to_put_back()
	assert_eq_deep(looked, [hero.deck[-1], hero.deck[-2]] as Array[CardInstance])
	assert_true(game.put_back_on_deck(HERO, [looked[1], looked[0]] as Array[CardInstance]).ok)
	assert_eq(hero.deck.size(), card_count)
	assert_eq(hero.deck[-1], looked[1])
	assert_eq(hero.deck[0], looked[0])


## Critère : sans l'équipement qu'elle améliore. Sans la Longue-vue, Œil vif ne change rien ; et la
## Longue-vue que porte le guerrier ne regarde qu'une carte.
func test_sharp_eye_does_nothing_without_the_spyglass() -> void:
	assert_true(setup.swap_equipment(SCHOLAR, FRONT, WARRIOR, FRONT).ok)
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	var scholar: CommanderData = _data(SCHOLAR)
	assert_eq(scholar.effect_on(FRONT), EffectRegistry.equipment_effect_of(WOODEN_SWORD))
	assert_eq(scholar.effect_on(BACK), EffectRegistry.equipment_effect_of(HERB_KIT))
	_go_to_hero_turn()
	assert_eq(hero.front_commander.data.id, WARRIOR)
	assert_true(game.activate_commander(HERO, FRONT).ok)
	assert_eq(game.cards_to_put_back().size(), 1, "la Longue-vue du guerrier : une carte")
	assert_true(game.can_put_under_deck())
	assert_false(game.keeps_one_on_top())


## La Longue-vue sur la ligne arrière du lettré : Œil vif la suit.
func test_sharp_eye_improves_the_spyglass_on_the_back_line() -> void:
	assert_true(setup.swap_equipment(SCHOLAR, FRONT, SCHOLAR, BACK).ok)
	setup.set_mastery(SCHOLAR, SHARP_EYE)
	_go_to_hero_turn()
	assert_true(game.activate_commander(HERO, BACK).ok)
	assert_eq(game.cards_to_put_back().size(), 2)
	assert_true(game.keeps_one_on_top())


## Les cartes que regarde Bubos se remettent toutes sur le deck, dans l'ordre choisi : rien ne change.
func test_the_cards_looked_at_by_the_grand_duke_all_go_back_on_top() -> void:
	var poc := MatchFixture.new("", [], true)
	poc.first.swap_commanders()
	poc.game.start()
	var deck: Array[CardInstance] = poc.first.deck.duplicate()
	assert_true(poc.game.activate_commander(MatchFixture.FIRST_PLAYER, FRONT).ok)
	assert_false(poc.game.keeps_one_on_top())
	var order: Array[CardInstance] = [deck[-3], deck[-1], deck[-2]]
	assert_true(poc.game.put_back_on_deck(MatchFixture.FIRST_PLAYER, order).ok)
	assert_eq_deep(poc.first.deck.slice(-3), [deck[-2], deck[-1], deck[-3]] as Array[CardInstance])
	assert_eq_deep(poc.first.deck.slice(0, -3), deck.slice(0, -3))


# --- Feinte ---------------------------------------------------------------------------------------


## Critère : Feinte occupe une ligne, l'équipement qui s'y trouvait redevient disponible.
func test_the_feint_takes_a_line_and_frees_its_equipment() -> void:
	assert_eq(setup.equipment_holder(WOODEN_SWORD).commander_id, WARRIOR)
	assert_true(setup.set_mastery(WARRIOR, FEINT, FRONT).ok)
	var warrior: CommanderData = _data(WARRIOR)
	assert_true(warrior.has_technique_on(FRONT))
	assert_false(warrior.has_technique_on(BACK))
	assert_null(warrior.equipment_on(FRONT), "la technique a pris la place de l'équipement")
	assert_null(setup.equipment_holder(WOODEN_SWORD), "l'Épée de bois n'est plus portée")
	assert_has(_ids(setup.available_equipment()), WOODEN_SWORD, "elle redevient disponible")
	assert_eq(warrior.equipment_on(BACK).id, WOODEN_SHIELD, "l'autre ligne garde son équipement")
	assert_eq(warrior.effect_on(FRONT), EffectRegistry.technique_effect_of(FEINT))
	assert_eq(warrior.effect_on(BACK), EffectRegistry.equipment_effect_of(WOODEN_SHIELD))
	assert_eq(
		warrior.effect_text_on(FRONT),
		"Engager, 1 ressource : une créature adverse a −1 de Défense jusqu'à la fin du tour."
	)
	assert_eq(warrior.effect_cost_on(FRONT), 1)
	assert_true(setup.equip(SCHOLAR, BACK, WOODEN_SWORD).ok, "un autre emplacement peut la recevoir")


## L'emplacement d'une technique ne reçoit pas d'équipement tant qu'elle y est.
func test_the_line_of_the_feint_receives_no_equipment() -> void:
	setup.set_mastery(WARRIOR, FEINT, FRONT)
	var taken: String = "Feinte occupe cet emplacement : retirez d'abord cette maîtrise."
	_assert_refused(setup.equip(WARRIOR, FRONT, WOODEN_SWORD), taken)
	assert_eq(setup.why_cannot_equip(WARRIOR, FRONT, WOODEN_SWORD), taken)
	_assert_refused(setup.swap_equipment(WARRIOR, BACK, WARRIOR, FRONT), taken)
	_assert_refused(setup.swap_equipment(WARRIOR, FRONT, SCHOLAR, BACK), taken)
	assert_null(_data(WARRIOR).equipment_on(FRONT))
	assert_eq(_data(WARRIOR).equipment_on(BACK).id, WOODEN_SHIELD)
	assert_eq(_data(SCHOLAR).equipment_on(BACK).id, HERB_KIT)
	assert_true(setup.clear_mastery(WARRIOR).ok)
	assert_null(_data(WARRIOR).effect_on(FRONT), "la technique retirée, l'emplacement est vide")
	assert_eq(_data(WARRIOR).effect_text_on(FRONT), CommanderData.NO_EQUIPMENT_TEXT)
	assert_true(setup.equip(WARRIOR, FRONT, WOODEN_SWORD).ok)


## La technique change de ligne : elle libère aussi l'équipement de sa nouvelle ligne, et l'ancienne
## reste vide.
func test_the_feint_moves_to_the_other_line() -> void:
	setup.set_mastery(SCHOLAR, FEINT, FRONT)
	assert_true(setup.set_mastery(SCHOLAR, FEINT, BACK).ok)
	var scholar: CommanderData = _data(SCHOLAR)
	assert_true(scholar.has_technique_on(BACK))
	assert_false(scholar.has_technique_on(FRONT))
	assert_null(scholar.effect_on(FRONT), "l'ancienne ligne est vide")
	assert_null(setup.equipment_holder(SPYGLASS))
	assert_null(setup.equipment_holder(HERB_KIT))
	assert_true(setup.equip(SCHOLAR, FRONT, SPYGLASS).ok)


## Une amélioration qui remplace une technique rend la ligne, vide.
func test_an_improvement_that_replaces_the_feint_leaves_its_line_empty() -> void:
	setup.set_mastery(WARRIOR, FEINT, BACK)
	assert_true(setup.set_mastery(WARRIOR, HIGH_GUARD).ok)
	var warrior: CommanderData = _data(WARRIOR)
	assert_false(warrior.has_technique_on(BACK))
	assert_null(warrior.effect_on(BACK))
	assert_true(warrior.is_improved_on(FRONT), "Garde haute renforce l'Épée de bois, restée devant")
	assert_true(setup.equip(WARRIOR, BACK, WOODEN_SHIELD).ok)


## « Les deux » : chacun des deux héros peut l'apprendre, et l'avoir en même temps que l'autre.
func test_both_heroes_can_learn_the_feint() -> void:
	assert_true(setup.set_mastery(WARRIOR, FEINT, FRONT).ok)
	assert_true(setup.set_mastery(SCHOLAR, FEINT, BACK).ok)
	assert_eq(setup.mastery_of(WARRIOR), FEINT)
	assert_eq(setup.mastery_of(SCHOLAR), FEINT)
	assert_eq(_ids(setup.available_equipment()).count(WOODEN_SWORD), 1)
	assert_eq(_ids(setup.available_equipment()).count(HERB_KIT), 1)


## « Engager, 1 ressource : une créature adverse a −1 de Défense jusqu'à la fin du tour. »
func test_the_feint_weakens_an_enemy_creature_until_the_end_of_the_turn_for_1_resource() -> void:
	setup.set_mastery(WARRIOR, FEINT, FRONT)
	var frog := fixture.put_card(hero, "grenouille_sentinelle", FRONT, 0)
	var brute := fixture.put(bandits, MatchFixture.creature(1, 2, 3), FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 2
	_assert_refused(
		game.activate_commander(HERO, FRONT, EffectTargets.on(frog)), "Ciblez une créature adverse."
	)
	assert_eq_deep(_targeted(game.valid_commander_targets(HERO, FRONT)), [brute])
	assert_true(game.activate_commander(HERO, FRONT, EffectTargets.on(brute)).ok)
	assert_eq(hero.resources, 1, "1 ressource, en plus de l'engagement")
	assert_true(hero.front_commander.tapped)
	assert_eq(game.defense_of(brute), 1)
	assert_eq(game.attack_of(brute), 1, "l'Attaque ne change pas")
	fixture.end_turn()
	assert_eq(game.defense_of(brute), 2, "jusqu'à la fin du tour")


func test_the_feint_is_refused_without_resources() -> void:
	setup.set_mastery(WARRIOR, FEINT, FRONT)
	var brute := fixture.put(bandits, MatchFixture.creature(1, 2, 3), FRONT, 0)
	_go_to_hero_turn()
	hero.resources = 0
	_assert_refused(game.activate_commander(HERO, FRONT, EffectTargets.on(brute)), NOT_ENOUGH_RESOURCES)
	assert_false(hero.front_commander.tapped)
	assert_eq(game.defense_of(brute), 2)
	assert_true(game.valid_commander_targets(HERO, FRONT).is_empty())


## Sur la ligne arrière du lettré : la technique vaut sur la ligne qu'elle occupe, pas sur l'autre.
func test_the_feint_of_the_scholar_on_the_back_line() -> void:
	setup.set_mastery(SCHOLAR, FEINT, BACK)
	var brute := fixture.put(bandits, MatchFixture.creature(1, 2, 3), FRONT, 0)
	_go_to_hero_turn()
	assert_eq(hero.back_commander.data.id, SCHOLAR)
	hero.resources = 1
	assert_true(game.activate_commander(HERO, BACK, EffectTargets.on(brute)).ok)
	assert_eq(game.defense_of(brute), 1)
	assert_eq(hero.resources, 0)


## Les deux héros échangent leur position : le lettré, devant, n'a plus sa technique de la ligne arrière
## mais sa Longue-vue ; le guerrier, derrière, son Bouclier de bois.
func test_the_feint_follows_the_line_of_its_commander() -> void:
	setup.set_mastery(SCHOLAR, FEINT, BACK)
	hero.swap_commanders()
	_go_to_hero_turn()
	assert_eq(hero.front_commander.data.id, SCHOLAR)
	assert_true(game.activate_commander(HERO, FRONT).ok)
	assert_true(game.can_put_under_deck(), "la Longue-vue du lettré, sur sa ligne de front")


# --- Une amélioration ne change pas le coût -------------------------------------------------------


## Critère : une amélioration ne change pas le coût de l'effet. Chaque amélioration, sur chacun des
## équipements qu'elle améliore, sur les deux lignes : le même coût, et le même texte suivi du sien.
func test_an_improvement_does_not_change_the_cost_of_the_effect() -> void:
	for mastery: MasteryData in setup.masteries:
		if mastery.is_technique():
			continue
		var learner_id: String = mastery.learner_ids[0]
		var learner: CommanderData = _data(learner_id)
		for equipment_id: String in mastery.improved_equipment_ids:
			for line: Board.Line in MatchSetup.EQUIPMENT_LINES:
				var context: String = "%s, %s, ligne %d" % [mastery.id, equipment_id, line]
				assert_true(setup.learn([] as Array[MasteryChoice]).ok, context)
				assert_true(
					setup.wear([EquipmentPlacement.new(learner_id, line, equipment_id)] as Array[EquipmentPlacement]).ok,
					context
				)
				var plain_cost: int = learner.effect_cost_on(line)
				var plain_text: String = learner.effect_text_on(line)
				var plain_effect: CardEffect = learner.effect_on(line)
				assert_true(setup.set_mastery(learner_id, mastery.id).ok, context)
				assert_true(learner.is_improved_on(line), context)
				assert_ne(learner.effect_on(line), plain_effect, context)
				assert_eq(learner.effect_cost_on(line), plain_cost, context)
				assert_eq(learner.effect_on(line).creature_target(), plain_effect.creature_target(), context)
				assert_eq(
					learner.effect_text_on(line),
					"%s %s : %s" % [plain_text, mastery.display_name, mastery.effect_text],
					context
				)


## Le même effet renforcé à chaque demande : un effet ne garde aucun état, il se partage.
func test_an_improved_effect_is_built_once() -> void:
	setup.set_mastery(WARRIOR, HIGH_GUARD)
	var warrior: CommanderData = _data(WARRIOR)
	assert_eq(warrior.effect_on(FRONT), warrior.effect_on(FRONT))
	assert_eq(
		EffectRegistry.improved_equipment_effect_of(HIGH_GUARD, IRON_SWORD),
		EffectRegistry.improved_equipment_effect_of(HIGH_GUARD, IRON_SWORD)
	)
	assert_eq(
		EffectRegistry.improved_equipment_effect_of(SOFT_HAND, WOODEN_SWORD),
		EffectRegistry.equipment_effect_of(WOODEN_SWORD),
		"Main douce ne s'applique pas à une épée"
	)
	assert_null(EffectRegistry.improved_equipment_effect_of(HIGH_GUARD, "objet_inconnu"))
	assert_eq(
		EffectRegistry.improved_equipment_effect_of(FEINT, WOODEN_SWORD),
		EffectRegistry.equipment_effect_of(WOODEN_SWORD),
		"une technique n'améliore rien"
	)


## Ce que l'IA et l'écran lisent d'un effet renforcé : l'effet d'origine, et ce qui s'y ajoute.
func test_the_improved_effects_can_be_read() -> void:
	var guarded: CardEffect = EffectRegistry.improved_equipment_effect_of(HIGH_GUARD, IRON_SWORD)
	assert_eq(guarded.activation_resource_cost(), 1)
	var sword_and_guard: FollowUpEffect = guarded.wrapped_effect() as FollowUpEffect
	assert_not_null(sword_and_guard, "le coût reste autour de l'effet renforcé")
	var sword: BuffCreatureEffect = sword_and_guard.effect as BuffCreatureEffect
	var guard: BuffCreatureEffect = sword_and_guard.follow_up as BuffCreatureEffect
	assert_eq([sword.attack, sword.defense, sword.duration], [2, 0, BuffCreatureEffect.Duration.THIS_TURN])
	assert_eq(
		[guard.attack, guard.defense, guard.duration],
		[0, 1, BuffCreatureEffect.Duration.UNTIL_END_OF_OPPONENT_TURN]
	)
	var healing: CardEffect = EffectRegistry.improved_equipment_effect_of(SOFT_HAND, HERB_KIT)
	assert_eq(healing.activation_resource_cost(), 1)
	assert_eq((healing.wrapped_effect() as HealCreatureEffect).amount, 2)
	var looking: LookAtTopOfDeckEffect = (
		EffectRegistry.improved_equipment_effect_of(SHARP_EYE, SPYGLASS) as LookAtTopOfDeckEffect
	)
	assert_eq(looking.count, 2)
	assert_true(looking.rest_goes_under)
	assert_false(looking.may_put_under)
	assert_eq(looking.activation_resource_cost(), 0)


# --- Du MatchSetup au match -----------------------------------------------------------------------


## La maîtrise choisie avant le combat est celle du match : il copie ses commandants à sa création, et
## ce que le MatchSetup devient ensuite ne le change plus.
func test_the_mastery_chosen_before_the_combat_is_the_one_of_the_match() -> void:
	var attack: MatchSetup = MatchFactory.new().create_setup(MatchFactory.ATTACK_SCENARIO, 1)
	assert_true(attack.set_mastery(WARRIOR, HIGH_GUARD).ok)
	assert_true(attack.set_mastery(SCHOLAR, FEINT, BACK).ok)
	var played := Match.new(attack)
	assert_true(attack.clear_mastery(WARRIOR).ok)
	assert_true(attack.set_mastery(SCHOLAR, SHARP_EYE).ok)
	var player: PlayerState = played.state.players[0]
	var warrior: CommanderData = player.front_commander.data
	var scholar: CommanderData = player.back_commander.data
	assert_eq(warrior.mastery_id, HIGH_GUARD)
	assert_true(warrior.is_improved_on(FRONT))
	assert_eq(scholar.mastery_id, FEINT)
	assert_true(scholar.has_technique_on(BACK))
	assert_eq(scholar.effect_on(BACK), EffectRegistry.technique_effect_of(FEINT))
	played.start()
	assert_eq(played.state.active_player_index, 0, "dans l'attaque, le joueur commence")
	var frog := CardInstance.new(fixture.card("grenouille_sentinelle"))
	player.board.place(frog, FRONT, 0)
	player.resources = 1
	assert_true(played.activate_commander(0, FRONT, EffectTargets.on(frog)).ok)
	assert_eq(played.attack_of(frog), 2)
	assert_eq(played.defense_of(frog), 3, "Garde haute, dans le match")
	assert_eq(player.resources, 0)


## En embuscade, on se bat avec les maîtrises qu'on portait : posées hors combat, elles jouent.
func test_the_masteries_worn_before_an_ambush_are_played() -> void:
	var ambush: MatchSetup = MatchFactory.new().create_setup(MatchFactory.AMBUSH_SCENARIO, 1)
	assert_true(ambush.set_mastery(SCHOLAR, SOFT_HAND, FRONT, true).ok, "hors combat")
	assert_true(ambush.set_mastery(WARRIOR, FEINT, BACK, true).ok)
	_assert_refused(ambush.clear_mastery(SCHOLAR), MatchSetup.AMBUSH_REFUSAL)
	assert_true(ambush.clear_mastery(WARRIOR, true).ok, "hors combat")
	assert_null(ambush.equipment_holder(WOODEN_SHIELD), "la ligne de Feinte reste vide")
	var played := Match.new(ambush)
	played.start()
	var player: PlayerState = played.state.players[0]
	var toad := CardInstance.new(fixture.card("crapaud_a_peau_toxique"))
	player.board.place(toad, FRONT, 0)
	fixture.game = played
	fixture.end_turn()
	assert_eq(played.state.active_player_index, 0, "les bandits ont joué en premier")
	toad.damage = 2
	player.resources = 1
	assert_true(played.activate_commander(0, BACK, EffectTargets.on(toad)).ok)
	assert_eq(toad.damage, 0, "Main douce, dans l'embuscade")


## D'un combat à l'autre : la tenue puis les maîtrises, lues sur un match et remises sur le suivant.
func test_the_outfit_and_the_masteries_go_from_a_combat_to_the_next() -> void:
	setup.set_mastery(WARRIOR, FEINT, BACK)
	setup.set_mastery(SCHOLAR, SOFT_HAND)
	assert_true(setup.swap_equipment(SCHOLAR, FRONT, SCHOLAR, BACK).ok)
	var outfit: Array[EquipmentPlacement] = setup.worn_equipment()
	var kept: Array[MasteryChoice] = setup.active_masteries()
	var next: MatchSetup = MatchFactory.new().create_setup(MatchFactory.AMBUSH_SCENARIO, 2)
	assert_true(next.wear(outfit).ok)
	assert_true(next.learn(kept).ok)
	assert_eq(_ids(next.available_equipment()).count(WOODEN_SHIELD), 1)
	assert_eq(next.mastery_of(WARRIOR), FEINT)
	assert_eq(next.mastery_line_of(WARRIOR), BACK)
	assert_eq(next.equipment_holder(HERB_KIT).line, FRONT)
	assert_true(next.wear(outfit).ok, "la même tenue se remet sur un match qui a déjà ses maîtrises")
	assert_true(next.learn(kept).ok)
	assert_eq(next.mastery_of(WARRIOR), FEINT)
	assert_eq(next.mastery_of(SCHOLAR), SOFT_HAND)


## La tenue donnée est entière : si elle garnit la ligne d'une technique, la technique est retirée.
func test_an_outfit_that_fills_the_line_of_the_feint_removes_it() -> void:
	setup.set_mastery(WARRIOR, FEINT, FRONT)
	setup.set_mastery(SCHOLAR, SOFT_HAND)
	setup.wear_starting_equipment()
	assert_eq(setup.mastery_of(WARRIOR), "")
	assert_eq(setup.equipment_holder(WOODEN_SWORD).line, FRONT)
	assert_eq(setup.mastery_of(SCHOLAR), SOFT_HAND, "une amélioration n'occupe aucune ligne : elle reste")


# --- Outils ---------------------------------------------------------------------------------------


## Le guerrier devant et le lettré derrière pour le héros, avec leur équipement de départ et les
## maîtrises de data/ ; aucun commandant pour les bandits.
func _with_heroes(match_setup: MatchSetup) -> void:
	setup = match_setup
	var commanders := CommanderLoader.new().load_file(MatchFactory.COMMANDERS_PATH)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var has_heroes: bool = player_index == HERO
		setup.front_commanders.append(CommanderLoader.find(commanders, WARRIOR) if has_heroes else null)
		setup.back_commanders.append(CommanderLoader.find(commanders, SCHOLAR) if has_heroes else null)
	setup.equipment = EquipmentLoader.new().load_file(MatchFactory.EQUIPMENT_PATH)
	setup.masteries = MasteryLoader.new().load_file(MatchFactory.MASTERIES_PATH)
	setup.wear_starting_equipment()


## Les ids de ces maîtrises ou de ces équipements, dans l'ordre.
static func _ids(items: Array) -> Array[String]:
	var ids: Array[String] = []
	for item: Object in items:
		ids.append(str(item.get("id")))
	return ids


## Les créatures que visent ces cibles, dans l'ordre.
static func _targeted(all_targets: Array[EffectTargets]) -> Array[CardInstance]:
	var creatures: Array[CardInstance] = []
	for targets: EffectTargets in all_targets:
		creatures.append(targets.creature)
	return creatures


## Le commandant de cet id, tel que le MatchSetup le prépare.
func _data(commander_id: String) -> CommanderData:
	for commander: CommanderData in setup.equipment_bearers():
		if commander.id == commander_id:
			return commander
	return null


## Lance le match et passe le premier tour des bandits : la phase principale du premier tour du héros.
## Le match copie ses commandants à sa création (Match._create_commanders), et MatchFixture le crée
## avant que le test ne prépare le MatchSetup : les héros du match reprennent donc ici ce que le test a
## préparé, comme si le match venait d'être créé. Le chemin réel, de MatchFactory au match, a ses tests
## (« Du MatchSetup au match »).
func _go_to_hero_turn() -> void:
	for commander: Commander in [hero.front_commander, hero.back_commander]:
		commander.data = _data(commander.data.id).copy()
	game.start()
	fixture.end_turn()
	assert_eq(game.state.active_player_index, HERO)
	assert_eq(game.state.phase, MatchState.Phase.MAIN)


func _assert_refused(result: ActionResult, reason: String) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)
