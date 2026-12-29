extends GutTest
## MatchLog : le journal du match, en français, sans rien révéler de caché (T08a).

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
const BACK: Board.Line = Board.Line.BACK
const NAMES: Array[String] = ["Grand-Étang", "Prédateurs"]

var fixture: MatchFixture
var game: Match
var first: PlayerState
var second: PlayerState
var match_log: MatchLog


func before_each() -> void:
	fixture = MatchFixture.new()
	game = fixture.game
	first = fixture.first
	second = fixture.second
	match_log = MatchLog.new(game, NAMES)


func test_the_turn_and_its_phases_are_logged_without_the_cards_drawn() -> void:
	game.start()
	assert_eq_deep(
		match_log.lines, ["— Tour 1 : Prédateurs —", "Pioche.", "Prédateurs pioche une carte.", "Phase principale."]
	)


func test_a_summon_and_a_fight_are_logged() -> void:
	game.start()
	first.resources = 10
	match_log.lines.clear()
	var hawk := fixture.to_hand(first, "buse_chasseresse")
	game.summon(FIRST_PLAYER, hawk, FRONT, 0)
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 1)
	game.end_phase(FIRST_PLAYER)
	game.attack(FIRST_PLAYER, hawk, frog)
	assert_eq_deep(match_log.lines, [
		"Prédateurs invoque Buse Chasseresse en front 1.",
		"Phase de combat.",
		"Buse Chasseresse (front 1) attaque Grenouille Sentinelle (front 2).",
		"Grenouille Sentinelle (front 2) perd 1 PV (attaque).",
	])


func test_a_destruction_tells_its_cause() -> void:
	game.start()
	first.resources = 10
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	frog.damage = 1
	match_log.lines.clear()
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(frog))
	assert_eq_deep(match_log.lines, [
		"Prédateurs lance Serres Lacérantes sur Grenouille Sentinelle (front 1).",
		"Grenouille Sentinelle (front 1) perd 2 PV (effet).",
		"Destruction de Grenouille Sentinelle (Grand-Étang) par un effet.",
		"Grand-Étang pioche une carte.",
		"Serres Lacérantes se résout.",
	])


## Deux cartes de même nom se distinguent par leur place : le Repli part du front 1, et le replay vise
## l'autre Crapaud, au front 2. Le Crapaud détruit n'a plus de place.
func test_two_cards_of_the_same_name_are_told_apart_by_their_place() -> void:
	game.start()
	var milan := fixture.put_card(first, "milan_depeceur", FRONT, 0)
	var retreating := fixture.put_card(second, "crapaud_a_peau_toxique", FRONT, 0)
	var other := fixture.put_card(second, "crapaud_a_peau_toxique", FRONT, 1)
	other.damage = game.max_hp_of(other) - 1
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	second.resources = 10
	game.end_phase(FIRST_PLAYER)
	match_log.lines.clear()
	game.attack(FIRST_PLAYER, milan, retreating)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(retreating, BoardPlace.new(BACK, 0)))
	game.choose_new_target(FIRST_PLAYER, other)
	for line: String in [
		"Saigneur Milan (front 1) attaque Crapaud à Peau Toxique (front 1).",
		"Grand-Étang lance Repli dans le Grand-Étang sur Crapaud à Peau Toxique (front 1).",
		"Crapaud à Peau Toxique passe en arrière 1.",
		"L'attaque de Saigneur Milan (front 1) est rejouée : Prédateurs choisit à nouveau sa cible.",
		"Saigneur Milan (front 1) attaque finalement Crapaud à Peau Toxique (front 2).",
		"Crapaud à Peau Toxique (front 2) perd 1 PV (attaque).",
		"Destruction de Crapaud à Peau Toxique (Grand-Étang) au combat.",
	]:
		assert_has(match_log.lines, line)


## GDD, Renoncer : l'attaquant renonce aux cibles qui restent. Le journal le dit, sans quoi l'attaque
## ratée ressemblerait à un replay oublié.
func test_an_attacker_giving_up_a_replay_is_logged() -> void:
	_milan_attacking_a_retreating_frog(true)
	game.pass_priority(FIRST_PLAYER)
	assert_eq_deep(match_log.lines, [
		"Saigneur Milan (front 1) attaque Crapaud à Peau Toxique (front 1).",
		"Grand-Étang lance Repli dans le Grand-Étang sur Crapaud à Peau Toxique (front 1).",
		"Crapaud à Peau Toxique passe en arrière 1.",
		"Repli dans le Grand-Étang se résout.",
		"L'attaque de Saigneur Milan (front 1) est rejouée : Prédateurs choisit à nouveau sa cible.",
		"Prédateurs renonce : l'attaque de Saigneur Milan (front 1) est ratée.",
	])


## Sans autre cible, l'attaque est ratée sans replay : personne n'a renoncé.
func test_an_attack_missed_for_lack_of_targets_is_logged_without_a_replay() -> void:
	_milan_attacking_a_retreating_frog(false)
	assert_eq_deep(match_log.lines, [
		"Saigneur Milan (front 1) attaque Crapaud à Peau Toxique (front 1).",
		"Grand-Étang lance Repli dans le Grand-Étang sur Crapaud à Peau Toxique (front 1).",
		"Crapaud à Peau Toxique passe en arrière 1.",
		"Repli dans le Grand-Étang se résout.",
		"L'attaque de Saigneur Milan (front 1) sur Crapaud à Peau Toxique (arrière 1) est ratée.",
		"Crapaud à Peau Toxique avance automatiquement en front 1.",
	])


## T28 : la victoire nomme le peuple gagnant avec son article, « de le Peuple » contracté en « du
## Peuple » : « Victoire du Peuple du Grand-Étang ! », plus « Victoire de Peuple du Grand-Étang ! ». Un nom
## sans « Peuple » garde « de ». Le match nul ne change pas.
func test_the_victory_names_the_winning_people_with_its_article() -> void:
	var peoples: Array[String] = ["Peuple du Grand-Étang", "Peuple des Prédateurs Aériens"]
	var full_log := MatchLog.new(game, peoples)
	game.events.match_ended.emit(MatchState.Outcome.VICTORY, 0)
	assert_eq(full_log.lines[-1], "Victoire du Peuple du Grand-Étang !")
	assert_eq(match_log.lines[-1], "Victoire de Grand-Étang !")
	game.events.match_ended.emit(MatchState.Outcome.VICTORY, 1)
	assert_eq(full_log.lines[-1], "Victoire du Peuple des Prédateurs Aériens !")
	game.events.match_ended.emit(MatchState.Outcome.TIE, -1)
	assert_eq(full_log.lines[-1], "Match nul.")


## Le Milan attaque un Crapaud, qui se replie en arrière 1 ; `with_other` : un autre Crapaud reste au
## front, à portée. Le journal commence à l'attaque.
func _milan_attacking_a_retreating_frog(with_other: bool) -> void:
	game.start()
	var milan := fixture.put_card(first, "milan_depeceur", FRONT, 0)
	var retreating := fixture.put_card(second, "crapaud_a_peau_toxique", FRONT, 0)
	if with_other:
		fixture.put_card(second, "crapaud_a_peau_toxique", FRONT, 1)
	var retreat := fixture.to_hand(second, "repli_dans_le_grand_etang")
	second.resources = 10
	game.end_phase(FIRST_PLAYER)
	match_log.lines.clear()
	game.attack(FIRST_PLAYER, milan, retreating)
	game.cast_spell(SECOND_PLAYER, retreat, EffectTargets.moving(retreating, BoardPlace.new(BACK, 0)))
