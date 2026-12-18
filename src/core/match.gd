class_name Match
extends RefCounted
## Le moteur d'un match. C'est l'API unique par laquelle agissent le joueur (via l'UI) et l'IA
## (CLAUDE.md, règle 2) : chaque action renvoie un ActionResult, et chaque changement d'état est
## annoncé par un événement de `events`.
##
## Déroulement d'un tour (GDD) : pioche → phase principale → phase de combat → fin de tour.
## La pioche et la fin de tour se déroulent d'elles-mêmes ; le joueur actif clôt sa phase principale
## et sa phase de combat avec end_phase().

var state: MatchState = MatchState.new()
var events: MatchEvents = MatchEvents.new()
var _rng: MatchRng


func _init(setup: MatchSetup) -> void:
	assert(setup.decks.size() == RulesConfig.PLAYER_COUNT, "un match se joue avec un deck par joueur.")
	assert(setup.first_player_index >= 0 and setup.first_player_index < RulesConfig.PLAYER_COUNT)
	_rng = MatchRng.new(setup.seed_value)
	for player_index: int in setup.decks.size():
		state.players.append(PlayerState.new(player_index, setup.decks[player_index]))
	state.active_player_index = setup.first_player_index


## Mélange les decks, distribue les mains de départ (sans mulligan) et lance le premier tour.
## Objectifs et UI doivent s'abonner aux événements avant cet appel.
func start() -> ActionResult:
	if state.phase != MatchState.Phase.NOT_STARTED:
		return ActionResult.refused("Le match a déjà commencé.")
	events.match_started.emit()
	for player: PlayerState in state.players:
		_rng.shuffle(player.deck)
	for player: PlayerState in state.players:
		for _card_index: int in RulesConfig.STARTING_HAND_SIZE:
			_draw_card(player)
	_start_turn()
	return ActionResult.accepted()


## Cartes que le joueur actif doit encore défausser en fin de tour pour revenir à 8 en main. Tant
## qu'il en reste, le tour attend ses choix. Le compte suit la main : si elle change pendant
## l'attente, il change aussi.
func pending_hand_discards() -> int:
	if state.phase != MatchState.Phase.END or state.is_over():
		return 0
	return maxi(state.active_player().hand.size() - RulesConfig.MAX_HAND_SIZE, 0)


## Le joueur actif termine sa phase principale (place au combat) ou sa phase de combat (place à la
## fin de tour).
func end_phase(player_index: int) -> ActionResult:
	var why_not: String = _why_player_cannot_act(player_index)
	if why_not != "":
		return ActionResult.refused(why_not)
	if pending_hand_discards() > 0:
		return ActionResult.refused(
			"Défaussez d'abord jusqu'à n'avoir que %d cartes en main." % RulesConfig.MAX_HAND_SIZE
		)
	if state.phase == MatchState.Phase.MAIN:
		_enter_phase(MatchState.Phase.COMBAT)
	else:
		_enter_end_phase()
	return ActionResult.accepted()


## En fin de tour, le joueur actif qui a plus de 8 cartes en main défausse celles de son choix, une
## par une. Dès qu'il revient à 8, le tour passe à l'adversaire.
func discard_for_hand_limit(player_index: int, card: CardInstance) -> ActionResult:
	var why_not: String = _why_player_cannot_act(player_index)
	if why_not != "":
		return ActionResult.refused(why_not)
	if pending_hand_discards() == 0:
		return ActionResult.refused("Vous n'avez aucune carte à défausser.")
	var player: PlayerState = state.active_player()
	if not player.hand.has(card):
		return ActionResult.refused("Cette carte n'est pas dans votre main.")
	player.hand.erase(card)
	player.discard.append(card)
	events.card_discarded.emit(player.index, card)
	if pending_hand_discards() == 0:
		_pass_turn()
	return ActionResult.accepted()


## Pendant sa phase principale, le joueur actif invoque une créature de sa main, ou pose un artéfact,
## sur un emplacement libre de la ligne choisie, en payant son coût (GDD, Plateau ; Portée et lignes).
func summon(player_index: int, card: CardInstance, line: Board.Line, slot: int) -> ActionResult:
	var why_not: String = _why_player_cannot_act(player_index)
	if why_not == "":
		why_not = _why_card_cannot_be_summoned(state.active_player(), card, line, slot)
	if why_not != "":
		return ActionResult.refused(why_not)
	var player: PlayerState = state.active_player()
	_spend_resources(player, card.data.cost)
	player.hand.erase(card)
	player.board.place(card, line, slot)
	events.entity_summoned.emit(player.index, card, line, slot)
	return ActionResult.accepted()


func _why_card_cannot_be_summoned(
	player: PlayerState, card: CardInstance, line: Board.Line, slot: int
) -> String:
	if state.phase != MatchState.Phase.MAIN:
		return "On n'invoque que pendant sa phase principale."
	if not player.hand.has(card):
		return "Cette carte n'est pas dans votre main."
	if card.data.is_spell():
		return "Un sort ne s'invoque pas : il se lance."
	if not Board.is_valid_slot(slot):
		return "Cet emplacement n'existe pas."
	if card.data.is_artifact() and line != Board.Line.BACK:
		return "Un artéfact se pose en ligne arrière."
	if card.data.cost > player.resources:
		return "Pas assez de ressources : cette carte coûte %d, vous en avez %d." % [
			card.data.cost, player.resources
		]
	if not player.board.is_free(line, slot):
		return "Cet emplacement est occupé."
	if (
		card.data.is_creature()
		and line == Board.Line.BACK
		and not player.board.has_creature_in(Board.Line.FRONT)
	):
		return "Il faut au moins une créature en ligne de front pour invoquer en ligne arrière."
	return ""


func _spend_resources(player: PlayerState, amount: int) -> void:
	player.resources -= amount
	events.resources_changed.emit(player.index, player.resources, player.max_resources)


## GDD, Engagement : les cartes se dégagent au début du tour de leur propriétaire.
func _untap_entities(player: PlayerState) -> void:
	for entity: CardInstance in player.board.entities():
		if entity.tapped:
			entity.tapped = false
			events.entity_untapped.emit(player.index, entity)


func _why_player_cannot_act(player_index: int) -> String:
	if state.phase == MatchState.Phase.NOT_STARTED:
		return "Le match n'a pas encore commencé."
	if state.is_over():
		return "Le match est terminé."
	if player_index != state.active_player_index:
		return "Ce n'est pas votre tour."
	return ""


## GDD, limite de tours : au-delà de 200 tours (100 par joueur), le match est déclaré nul.
func _start_turn() -> void:
	if state.turn_number >= RulesConfig.TURN_LIMIT:
		_end_match(MatchState.Outcome.TIE, -1)
		return
	state.turn_number += 1
	var player: PlayerState = state.active_player()
	player.turns_started += 1
	events.turn_started.emit(player.index, state.turn_number)
	_untap_entities(player)
	_refill_resources(player)
	_enter_phase(MatchState.Phase.DRAW)
	_draw_card(player)
	_enter_phase(MatchState.Phase.MAIN)


## GDD : on gagne 1 point de ressource par tour, jusqu'à 10 ; les points se rechargent au début du
## tour du joueur.
func _refill_resources(player: PlayerState) -> void:
	player.max_resources = mini(player.max_resources + 1, RulesConfig.MAX_RESOURCES)
	player.resources = player.max_resources
	events.resources_changed.emit(player.index, player.resources, player.max_resources)


## GDD : deck vide au moment de piocher, la défausse est remélangée pour former un nouveau deck ;
## deck et défausse vides, on ne pioche pas, sans autre pénalité.
func _draw_card(player: PlayerState) -> void:
	if player.deck.is_empty():
		if player.discard.is_empty():
			return
		_reshuffle_discard_into_deck(player)
	var card: CardInstance = player.deck.pop_back()
	player.hand.append(card)
	events.card_drawn.emit(player.index, card)


func _reshuffle_discard_into_deck(player: PlayerState) -> void:
	player.deck.assign(player.discard)
	player.discard.clear()
	_rng.shuffle(player.deck)
	events.deck_reshuffled.emit(player.index)


func _enter_phase(phase: MatchState.Phase) -> void:
	state.phase = phase
	events.phase_changed.emit(state.active_player_index, phase)


## Fin de tour : les effets de fin de tour (poison…) viendront avec leurs tickets. Ensuite, au-delà
## de 8 cartes en main, le joueur actif défausse jusqu'à 8 : le tour attend ses choix.
func _enter_end_phase() -> void:
	_enter_phase(MatchState.Phase.END)
	var discard_count: int = pending_hand_discards()
	if discard_count > 0:
		events.hand_limit_discard_required.emit(state.active_player_index, discard_count)
		return
	_pass_turn()


func _pass_turn() -> void:
	events.turn_ended.emit(state.active_player_index, state.turn_number)
	state.active_player_index = (state.active_player_index + 1) % RulesConfig.PLAYER_COUNT
	_start_turn()


func _end_match(outcome: MatchState.Outcome, winner_index: int) -> void:
	state.outcome = outcome
	state.winner_index = winner_index
	events.match_ended.emit(outcome, winner_index)
