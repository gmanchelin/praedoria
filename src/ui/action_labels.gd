class_name ActionLabels
extends RefCounted
## Le texte d'une action, tel que le joueur le lit dans la liste des choix.


static func of(action: MatchAction, game: Match) -> String:
	var player: PlayerState = game.state.players[action.player_index]
	match action.kind:
		MatchAction.Kind.SUMMON:
			var text: String = "Invoquer %s en %s" % [_card_name(action.card), place_name(action.place)]
			if action.tadpole != null:
				text += ", par Batramorphose : détruire %s" % entity_name(game, action.tadpole, action.player_index)
			return text
		MatchAction.Kind.SUMMON_FROM_DISCARD:
			return "Invoquer %s depuis la défausse en %s : détruire %s" % [
				_card_name(action.card), place_name(action.place), entity_name(game, action.tadpole, action.player_index)
			]
		MatchAction.Kind.CAST_SPELL:
			return "Lancer %s%s" % [_card_name(action.card), _targets_text(action, game)]
		MatchAction.Kind.ACTIVATE:
			return "Activer %s%s" % [entity_name(game, action.card, action.player_index), _targets_text(action, game)]
		MatchAction.Kind.ACTIVATE_COMMANDER:
			var commander: Commander = player.commander_on(action.commander_line)
			# T44 : un effet qui coûte des ressources (un héros) le dit.
			var cost: int = CardText.commander_cost(commander.data, action.commander_line)
			var cost_text: String = ", %d ressource%s" % [cost, "s" if cost > 1 else ""] if cost > 0 else ""
			return "Activer %s (%s%s)%s" % [
				commander.data.display_name, line_name(action.commander_line), cost_text, _targets_text(action, game)
			]
		MatchAction.Kind.SWAP_COMMANDERS:
			return "Échanger les commandants de ligne"
		MatchAction.Kind.ATTACK:
			return "%s attaque %s" % [
				entity_name(game, action.card, action.player_index), entity_name(game, action.target, action.player_index)
			]
		MatchAction.Kind.CHANGE_LINE:
			return "%s passe en %s" % [entity_name(game, action.card, action.player_index), place_name(action.place)]
		MatchAction.Kind.CHOOSE_NEW_TARGET:
			return "Nouvelle cible : %s" % entity_name(game, action.target, action.player_index)
		MatchAction.Kind.SUMMON_TERRAIN_TOKEN:
			return "Invoquer le Têtard du terrain en %s" % place_name(action.place)
		MatchAction.Kind.DISCARD_FOR_HAND_LIMIT, MatchAction.Kind.DISCARD_FOR_EFFECT:
			return "Défausser %s" % _card_name(action.card)
		MatchAction.Kind.PUT_BACK_ON_DECK:
			var names: Array[String] = []
			for card: CardInstance in action.order:
				names.append(_card_name(card))
			return "Remettre sur le deck, du dessus vers le dessous : %s" % ", ".join(names)
		MatchAction.Kind.PUT_UNDER_DECK:
			return "Mettre la carte regardée sous le deck"
		MatchAction.Kind.END_PHASE:
			if game.state.phase == MatchState.Phase.MAIN:
				return "Terminer la phase principale"
			return "Terminer la phase de combat"
		MatchAction.Kind.PASS:
			if game.awaited_decision() == MatchState.Decision.TERRAIN_TOKEN:
				return "Refuser le Têtard du terrain"
			if game.awaited_decision() == MatchState.Decision.NEW_ATTACK_TARGET:
				return "Renoncer à l'attaque"
			return "Passer"
	return "Action inconnue"


## « front 2 », « arrière 1 » : les emplacements se comptent de 1 à 3, de gauche à droite.
static func place_name(place: BoardPlace) -> String:
	return "%s %d" % [line_name(place.line), place.slot + 1]


static func line_name(line: Board.Line) -> String:
	return "front" if line == Board.Line.FRONT else "arrière"


## Le nom d'une entité et sa place sur le plateau, vue par ce joueur : « Têtard (front 1) »,
## « Grenouille Sentinelle (adverse, arrière 3) ».
static func entity_name(game: Match, entity: CardInstance, viewer_index: int) -> String:
	var place: BoardPlace = place_of(game, entity)
	if place == null:
		return _card_name(entity)
	var where: String = place_name(place)
	if game.owner_index_of(entity) != viewer_index:
		where = "adverse, " + where
	return "%s (%s)" % [_card_name(entity), where]


## Le nom d'une entité et sa place sur le plateau, sans dire à qui elle est : « Crapaud à Peau Toxique
## (arrière 2) ». Le journal, que lisent les deux joueurs, distingue ainsi deux cartes de même nom.
## Hors du plateau, son nom seul.
static func board_name(game: Match, entity: CardInstance) -> String:
	var place: BoardPlace = place_of(game, entity)
	if place == null:
		return _card_name(entity)
	return "%s (%s)" % [_card_name(entity), place_name(place)]


## La place d'une entité sur le plateau de son propriétaire, ou null si elle n'est pas en jeu.
static func place_of(game: Match, entity: CardInstance) -> BoardPlace:
	var owner_index: int = game.owner_index_of(entity)
	if owner_index < 0:
		return null
	var board: Board = game.state.players[owner_index].board
	return BoardPlace.new(board.line_of(entity), board.slot_of(entity))


static func _targets_text(action: MatchAction, game: Match) -> String:
	var targets: EffectTargets = action.targets
	var places: Array[String] = []
	for target_place: BoardPlace in targets.places:
		places.append(place_name(target_place))
	var place_list: String = ", ".join(places)
	if action.targets_places_owner >= 0 and action.targets_places_owner != action.player_index:
		place_list += " adverse"
	if targets.creature != null:
		var creature: String = entity_name(game, targets.creature, action.player_index)
		if places.is_empty():
			return " sur %s" % creature
		return " : %s vers %s" % [creature, place_list]
	if not places.is_empty():
		return " en %s" % place_list
	return ""


static func _card_name(card: CardInstance) -> String:
	return card.data.display_name
