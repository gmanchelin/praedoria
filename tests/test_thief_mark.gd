extends GutTest
## La marque du voleur (T44 ; GDD, Escarmouche : les bandits). Le moteur dit quelles créatures voleront à
## la fin de la prochaine phase de combat de leur camp si rien ne change (Match.will_steal) ; l'écran pose
## la marque sur leur mini-carte, sans recopier la règle (CardFace.will_steal, CardView.shows_thief_mark).
##
## Critère : la marque apparaît et disparaît avec la condition réelle du moteur (engagée, déplacée, tuée).
## Le moteur tient compte du dégagement au début du tour des bandits, de l'avancée automatique et de
## l'effet qui empêche de se dégager (Brume du Marais).
##
## L'écran des tests est à deux joueurs : il joue les actions des deux camps, à l'échelle de temps 0.

const PLAYER: int = 0
const BANDITS: int = 1
const SEED: int = 42
const BANDIT_DECK: String = "res://data/deck_bandits.csv"
const PLAYER_DECK: String = "res://data/deck_batrachians.csv"
const RAT: String = "rat_chapardeur"
const WEASEL: String = "belette_coupe_bourse"
const FROG: String = "grenouille_sentinelle"
## Les graines des parties jouées en entier par l'IA.
const PLAYED_SEEDS: Array[int] = [1, 2, 3]
const MAX_ACTIONS: int = 5000

var screen: MatchScreen
var game: Match
var bandits: PlayerState
var player: PlayerState


func before_each() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.scenario_id = MatchFactory.AMBUSH_SCENARIO
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	game = screen.game
	bandits = game.state.players[BANDITS]
	player = game.state.players[PLAYER]
	# Des mains vides : aucune réponse ne coupe les actions des tests.
	bandits.hand.clear()
	player.hand.clear()


# --- Le moteur : Match.will_steal ---------------------------------------------------------------------


## En embuscade, les bandits commencent : pendant leur tour, avant la fin de leur combat, vole la créature
## dégagée de leur ligne de front, en jeu depuis le début du tour.
func test_an_untapped_front_bandit_will_steal_this_turn() -> void:
	assert_eq(game.state.active_player_index, BANDITS, "les bandits jouent en premier")
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	assert_true(game.will_steal(rat))
	_go_to_combat()
	assert_true(game.will_steal(rat), "toujours pendant la phase de combat")


func test_a_tapped_bandit_does_not_steal_this_turn() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	rat.tapped = true
	assert_false(game.will_steal(rat))


func test_a_bandit_on_the_back_line_does_not_steal() -> void:
	_put(bandits, RAT, Board.Line.FRONT, 0)
	var behind: CardInstance = _put(bandits, WEASEL, Board.Line.BACK, 0)
	assert_false(game.will_steal(behind))


## Une créature invoquée pendant le tour ne vole pas ce tour-là ; elle volera au suivant.
func test_a_bandit_summoned_this_turn_steals_only_next_turn() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	rat.entered_play_on_turn = game.state.turn_number
	assert_false(game.will_steal(rat), "pas ce tour-ci")
	_end_turn()
	assert_eq(game.state.active_player_index, PLAYER)
	assert_true(game.will_steal(rat), "au prochain combat des bandits, elle sera en jeu depuis le début du tour")


## Pendant le tour du joueur, le prochain combat des bandits est celui de leur prochain tour : une
## créature engagée s'y sera dégagée, elle volera.
func test_a_tapped_bandit_will_steal_next_turn_because_it_untaps() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	rat.tapped = true
	_end_turn()
	assert_true(rat.tapped, "encore engagée pendant le tour du joueur")
	assert_true(game.will_steal(rat))


## Brume du Marais : la créature ne se dégagera pas au début du tour des bandits. Elle ne volera pas.
func test_a_bandit_that_will_not_untap_does_not_steal() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	_end_turn()
	rat.tapped = true
	rat.stays_tapped = true
	assert_false(game.will_steal(rat))
	# Le tour des bandits revient : elle est restée engagée, elle ne vole toujours pas.
	_end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_true(rat.tapped)
	assert_false(game.will_steal(rat))


## Pendant que le tour des bandits commence (les autres créatures se dégagent, les ressources montent),
## la créature que la Brume garde engagée n'est jamais annoncée voleuse : la file n'en garde aucune image.
func test_a_bandit_kept_tapped_is_never_announced_while_the_turn_starts() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	var weasel: CardInstance = _put(bandits, WEASEL, Board.Line.FRONT, 1)
	_end_turn()
	rat.tapped = true
	rat.stays_tapped = true
	weasel.tapped = true
	var seen: Array[bool] = []
	var note: Callable = func() -> void: seen.append(game.will_steal(rat))
	game.events.entity_untapped.connect(func(_owner: int, _entity: CardInstance) -> void: note.call())
	game.events.resources_changed.connect(func(_owner: int, _now: int, _most: int) -> void: note.call())
	game.events.turn_started.connect(func(_owner: int, _turn: int) -> void: note.call())
	_end_turn()
	assert_eq(game.state.active_player_index, BANDITS)
	assert_gt(seen.size(), 2, "le tour a commencé, la Belette s'est dégagée")
	assert_does_not_have(seen, true, "jamais annoncée")
	assert_true(game.will_steal(weasel), "la Belette, dégagée, volera")
	# Après leur combat, elle se dégagera au tour suivant : elle est de nouveau annoncée.
	_go_to_combat()
	_end_turn()
	assert_true(game.will_steal(rat))


## Après la fin de leur phase de combat, le Butin du tour est joué : la marque dit le tour suivant.
func test_after_their_combat_the_mark_tells_the_next_turn() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	rat.tapped = true
	_go_to_combat()
	assert_false(game.will_steal(rat), "engagée : pas de Butin ce tour-ci")
	_end_turn()
	assert_true(game.will_steal(rat), "elle se dégagera")


## Les créatures du joueur (Mettre en fuite) ne volent jamais ; hors du plateau, personne ne vole.
func test_only_the_creatures_in_play_of_the_looting_side_steal() -> void:
	var frog: CardInstance = _put(player, FROG, Board.Line.FRONT, 0)
	assert_false(game.will_steal(frog), "le joueur ne détrousse pas")
	var in_hand := CardInstance.new(_card(BANDIT_DECK, RAT))
	bandits.hand.append(in_hand)
	assert_false(game.will_steal(in_hand), "une carte en main")


func test_nobody_steals_in_the_poc_match() -> void:
	var poc: Match = MatchFactory.new().create_poc(SEED)
	poc.start()
	for side: PlayerState in poc.state.players:
		var frog := CardInstance.new(_card(PLAYER_DECK, FROG))
		side.board.place(frog, Board.Line.FRONT, 0)
		assert_false(poc.will_steal(frog))


## La condition réelle du moteur : sur des parties entières jouées par l'IA, à chaque fin de phase de
## combat des bandits, le moteur annonce un voleur si et seulement si une créature portait la marque.
func test_the_mark_agrees_with_the_loot_of_whole_matches() -> void:
	for played_seed: int in PLAYED_SEEDS:
		var played: Match = MatchFactory.new().create(MatchFactory.AMBUSH_SCENARIO, played_seed)
		var checks: Array[bool] = []
		played.events.combat_phase_ended.connect(
			func(player_index: int, _creatures: Array[int], controls_thief: bool) -> void:
				if player_index == BANDITS:
					checks.append(controls_thief == _any_marked(played))
		)
		played.start()
		var ais: Array[AiPlayer] = [AiPlayer.new(PLAYER), AiPlayer.new(BANDITS)]
		for _step: int in MAX_ACTIONS:
			if played.state.is_over():
				break
			ais[played.awaited_player()].choose_action(played).perform(played)
		assert_true(played.state.is_over(), "graine %d : la partie se termine" % played_seed)
		assert_gt(checks.size(), 0, "graine %d : des combats des bandits" % played_seed)
		assert_false(checks.has(false), "graine %d : la marque dit le Butin" % played_seed)
		for side: PlayerState in played.state.players:
			for entity: CardInstance in side.board.entities():
				assert_false(played.will_steal(entity), "match fini : plus de marque")


# --- L'écran : la marque sur la mini-carte ------------------------------------------------------------


func test_the_mark_is_on_the_mini_card_of_a_thief() -> void:
	_put(bandits, RAT, Board.Line.FRONT, 0)
	_put(bandits, WEASEL, Board.Line.BACK, 2)
	_put(player, FROG, Board.Line.FRONT, 0)
	_refresh()
	var thief: CardView = screen.slot_view(BANDITS, Board.Line.FRONT, 0)
	assert_true(thief.shows_thief_mark(), "le voleur du front")
	assert_true(thief.face().will_steal)
	assert_false(screen.slot_view(BANDITS, Board.Line.BACK, 2).shows_thief_mark(), "la ligne arrière")
	assert_false(screen.slot_view(PLAYER, Board.Line.FRONT, 0).shows_thief_mark(), "une créature du joueur")
	assert_false(screen.slot_view(BANDITS, Board.Line.FRONT, 1).shows_thief_mark(), "un emplacement vide")


## La marque tient dans l'illustration de la mini-carte, entre la case du coût et celle des PV, sans
## toucher les stats du bas ni les icônes de statut.
func test_the_mark_fits_between_the_cost_and_the_hp() -> void:
	var mark: Rect2i = ScreenLayout.MINI_THIEF_MARK.grow(1)
	assert_true(ScreenLayout.MINI_ART.encloses(mark), "dans l'illustration")
	assert_false(mark.intersects(ScreenLayout.MINI_COST), "pas sur le coût")
	assert_false(mark.intersects(ScreenLayout.MINI_HP), "pas sur les PV")
	var status := Rect2i(ScreenLayout.MINI_STATUS_ORIGIN, ScreenLayout.ICON_SIZE)
	assert_false(mark.intersects(status), "pas sur les icônes de statut")
	assert_eq(ScreenLayout.MINI_THIEF_MARK.size, ScreenLayout.COUNTER_SIZE, "l'image du compteur Butin")


## Le texte complet de la carte le dit aussi, dans le panneau de droite.
func test_the_text_of_a_thief_says_it_will_steal() -> void:
	_put(bandits, RAT, Board.Line.FRONT, 0)
	_put(bandits, WEASEL, Board.Line.BACK, 2)
	_refresh()
	assert_string_contains(screen.slot_view(BANDITS, Board.Line.FRONT, 0).full_text(), "Voleur : si rien ne change")
	assert_false(screen.slot_view(BANDITS, Board.Line.BACK, 2).full_text().contains("Voleur"))


## Critère, engagée : le voleur attaque, il s'engage, la marque disparaît.
func test_the_mark_leaves_a_thief_that_attacks() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	var frog: CardInstance = _put(player, FROG, Board.Line.FRONT, 0)
	_go_to_combat()
	assert_true(screen.slot_view(BANDITS, Board.Line.FRONT, 0).shows_thief_mark())
	_perform(BANDITS, MatchAction.Kind.ATTACK, rat, frog)
	assert_true(rat.tapped)
	assert_false(screen.slot_view(BANDITS, Board.Line.FRONT, 0).shows_thief_mark(), "engagée : plus de marque")


## Critère, déplacée : le voleur passe en ligne arrière, la marque disparaît ; son voisin du front la garde.
func test_the_mark_leaves_a_thief_that_changes_line() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	_put(bandits, WEASEL, Board.Line.FRONT, 1)
	_go_to_combat()
	var move: MatchAction = _action(BANDITS, MatchAction.Kind.CHANGE_LINE, rat)
	screen.perform(move)
	assert_eq(bandits.board.line_of(rat), Board.Line.BACK)
	assert_false(screen.slot_view(BANDITS, Board.Line.BACK, move.place.slot).shows_thief_mark(), "en ligne arrière")
	assert_true(screen.slot_view(BANDITS, Board.Line.FRONT, 1).shows_thief_mark(), "l'autre voleur reste marqué")


## Critère, tuée : le voleur meurt, sa place est vide ; la créature de la ligne arrière avance
## automatiquement et prend la marque (elle se dégagera au tour des bandits).
func test_the_mark_follows_the_death_of_a_thief_and_the_automatic_advance() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	var behind: CardInstance = _put(bandits, WEASEL, Board.Line.BACK, 2)
	var frog: CardInstance = _put(player, FROG, Board.Line.FRONT, 0)
	rat.damage = rat.data.hp - 1
	_end_turn()
	_go_to_combat()
	assert_eq(game.state.active_player_index, PLAYER)
	assert_true(screen.slot_view(BANDITS, Board.Line.FRONT, 0).shows_thief_mark(), "avant le coup")
	_perform(PLAYER, MatchAction.Kind.ATTACK, frog, rat)
	assert_false(bandits.board.contains(rat), "le voleur est mort")
	assert_eq(bandits.board.line_of(behind), Board.Line.FRONT, "la ligne arrière a avancé")
	var slot: int = bandits.board.slot_of(behind)
	assert_true(screen.slot_view(BANDITS, Board.Line.FRONT, slot).shows_thief_mark(), "la créature avancée volera")
	for other: int in RulesConfig.SLOTS_PER_LINE:
		if other != slot:
			assert_false(screen.slot_view(BANDITS, Board.Line.FRONT, other).shows_thief_mark(), "une place vide")


## Brume du Marais engage un voleur et l'empêche de se dégager : la marque disparaît dès le tour du joueur.
func test_the_mark_leaves_a_thief_caught_in_the_mist() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	_end_turn()
	assert_true(screen.slot_view(BANDITS, Board.Line.FRONT, 0).shows_thief_mark())
	var mist := CardInstance.new(_card(PLAYER_DECK, "brume_du_marais"))
	player.hand.append(mist)
	player.resources = RulesConfig.MAX_RESOURCES
	_refresh()
	var cast: MatchAction = null
	for action: MatchAction in screen.picker.actions:
		if action.card == mist and action.targets != null and action.targets.creature == rat:
			cast = action
	assert_not_null(cast, "Brume du Marais vise le voleur")
	screen.perform(cast)
	_pass_all()
	assert_true(rat.stays_tapped)
	assert_false(screen.slot_view(BANDITS, Board.Line.FRONT, 0).shows_thief_mark(), "elle ne se dégagera pas")


## La marque suit l'image de chaque étape de la file d'animations : l'image d'avant l'attaque la montre,
## celle d'après ne la montre plus.
func test_the_frames_of_the_animation_queue_carry_the_mark() -> void:
	var rat: CardInstance = _put(bandits, RAT, Board.Line.FRONT, 0)
	var frog: CardInstance = _put(player, FROG, Board.Line.FRONT, 0)
	_go_to_combat()
	var before: DisplayFrame = DisplayFrame.capture(game, CardGlossary.new())
	assert_true(before.faces[rat].will_steal)
	_perform(BANDITS, MatchAction.Kind.ATTACK, rat, frog)
	var after: DisplayFrame = DisplayFrame.capture(game, CardGlossary.new())
	assert_false(after.faces[rat].will_steal)
	assert_true(before.faces[rat].will_steal, "l'image prise avant garde sa marque")


# --- Outils -------------------------------------------------------------------------------------------


func _put(side: PlayerState, id: String, line: Board.Line, slot: int) -> CardInstance:
	var path: String = BANDIT_DECK if side == bandits else PLAYER_DECK
	var card := CardInstance.new(_card(path, id))
	side.board.place(card, line, slot)
	return card


## L'écran relit le moteur après une modification faite par le test.
func _refresh() -> void:
	screen.call("_refresh")


## Les deux joueurs passent tant que le moteur leur propose une réponse ou une fenêtre de phase.
func _pass_all() -> void:
	for _step: int in 20:
		if game.state.is_over() or game.awaited_decision() == MatchState.Decision.PLAY:
			break
		_refresh()
		var passing: MatchAction = _action(game.awaited_player(), MatchAction.Kind.PASS, null)
		if passing == null:
			break
		screen.perform(passing)
	_refresh()


## Le joueur actif va jusqu'à sa phase de combat.
func _go_to_combat() -> void:
	_pass_all()
	if game.state.phase == MatchState.Phase.MAIN:
		screen.perform(_action(game.state.active_player_index, MatchAction.Kind.END_PHASE, null))
	_pass_all()
	assert_eq(game.state.phase, MatchState.Phase.COMBAT)


## Le joueur actif termine son tour : la phase principale du tour suivant commence.
func _end_turn() -> void:
	var active: int = game.state.active_player_index
	for _step: int in 6:
		_pass_all()
		if game.state.active_player_index != active:
			break
		screen.perform(_action(active, MatchAction.Kind.END_PHASE, null))
	_pass_all()
	assert_ne(game.state.active_player_index, active, "le tour est passé")


## Joue l'attaque de cette créature sur cette cible, puis laisse passer les réponses.
func _perform(player_index: int, kind: MatchAction.Kind, card: CardInstance, target: CardInstance) -> void:
	_refresh()
	for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
		if action.kind == kind and action.card == card and action.target == target:
			screen.perform(action)
			_pass_all()
			return
	fail_test("action introuvable")


func _action(player_index: int, kind: MatchAction.Kind, card: CardInstance) -> MatchAction:
	for action: MatchAction in ActionCatalog.legal_actions(game, player_index):
		if action.kind == kind and (card == null or action.card == card):
			return action
	return null


static func _any_marked(played: Match) -> bool:
	for entity: CardInstance in played.state.players[BANDITS].board.entities():
		if played.will_steal(entity):
			return true
	return false


static func _card(path: String, id: String) -> CardData:
	for card: CardData in CardLoader.new().load_file(path):
		if card.id == id:
			return card
	return null
