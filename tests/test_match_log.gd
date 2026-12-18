extends GutTest
## MatchLog : le journal du match, en français, sans rien révéler de caché (T08a).

const FIRST_PLAYER: int = MatchFixture.FIRST_PLAYER
const SECOND_PLAYER: int = MatchFixture.SECOND_PLAYER
const FRONT: Board.Line = Board.Line.FRONT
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
		"Prédateurs invoque Buse chasseresse en front 1.",
		"Phase de combat.",
		"Buse chasseresse attaque Grenouille sentinelle.",
		"Grenouille sentinelle perd 1 PV (attaque).",
	])


func test_a_destruction_tells_its_cause() -> void:
	game.start()
	first.resources = 10
	var frog := fixture.put_card(second, "grenouille_sentinelle", FRONT, 0)
	frog.damage = 1
	match_log.lines.clear()
	game.cast_spell(FIRST_PLAYER, fixture.to_hand(first, "serres_lacerantes"), EffectTargets.on(frog))
	assert_eq_deep(match_log.lines, [
		"Prédateurs lance Serres lacérantes sur Grenouille sentinelle.",
		"Grenouille sentinelle perd 2 PV (effet).",
		"Destruction de Grenouille sentinelle (Grand-Étang) par un effet.",
		"Serres lacérantes se résout.",
	])
