class_name MatchLog
extends RefCounted
## Le journal du match : chaque événement du moteur devient une ligne en français. Il ne dit que ce que
## les deux joueurs voient : une carte piochée, ou celles que regarde le Bubos, Grand-Duc Stratège, restent
## cachées.
##
## Une entité en jeu est nommée avec sa place, au moment de l'événement : « Crapaud à Peau Toxique
## (arrière 2) ». Deux cartes de même nom se distinguent ainsi. La phrase qui donne déjà sa place
## (invocation, déplacement) ne la répète pas ; une entité détruite n'a plus de place.

signal line_added(text: String)

const PHASE_NAMES: Dictionary[MatchState.Phase, String] = {
	MatchState.Phase.DRAW: "pioche",
	MatchState.Phase.MAIN: "phase principale",
	MatchState.Phase.COMBAT: "phase de combat",
	MatchState.Phase.END: "fin de tour",
}
const DESTRUCTION_CAUSES: Dictionary[MatchEvents.DestructionCause, String] = {
	MatchEvents.DestructionCause.COST: "pour payer un coût",
	MatchEvents.DestructionCause.COMBAT: "au combat",
	MatchEvents.DestructionCause.EFFECT: "par un effet",
	MatchEvents.DestructionCause.POISON: "par le poison",
}
const DAMAGE_KINDS: Dictionary[MatchEvents.DamageKind, String] = {
	MatchEvents.DamageKind.ATTACK: "attaque",
	MatchEvents.DamageKind.RIPOSTE: "riposte",
	MatchEvents.DamageKind.EFFECT: "effet",
	MatchEvents.DamageKind.POISON: "poison",
	MatchEvents.DamageKind.COST: "coût",
}
## La phrase de la victoire, la même dans le journal et dans la fenêtre de fin (T28) : « Victoire du
## Peuple du Grand-Étang ! ». Devant le nom d'un peuple, « de le Peuple » se contracte en « du Peuple ».
const VICTORY_TEXT: String = "Victoire %s !"
const PEOPLE_WORD: String = "Peuple "
const OF_THE_PEOPLE: String = "du "
const OF: String = "de "
## Un peuple au nom pluriel (T44) : « Victoire des Bandits ! ».
const PLURAL_PEOPLES: Array[String] = ["Bandits"]
const OF_PLURAL: String = "des "

var lines: Array[String] = []
var _game: Match
## Le premier tour a commencé : les mains de départ, piochées avant, ne sont pas annoncées.
var _first_turn_started: bool = false
## Le nom de chaque joueur, dans l'ordre des joueurs.
var _names: Array[String] = []
## L'attaque en cours est rejouée : si elle est ratée ensuite, c'est que l'attaquant a renoncé aux
## cibles qui restaient (GDD, Cible qui change pendant une attaque).
var _attack_replayed: bool = false
## Le nombre de cartes que regarde le joueur sur le dessus de son deck (Bubos : trois ; le lettré : une).
var _cards_looked: int = 0


func _init(game: Match, player_names: Array[String]) -> void:
	_game = game
	_names = player_names
	var events: MatchEvents = game.events
	events.turn_started.connect(_on_turn_started)
	events.phase_changed.connect(_on_phase_changed)
	events.card_drawn.connect(_on_card_drawn)
	events.deck_reshuffled.connect(_on_deck_reshuffled)
	events.deck_top_looked.connect(_on_deck_top_looked)
	events.deck_reordered.connect(_on_deck_reordered)
	events.deck_top_put_under.connect(_on_deck_top_put_under)
	events.deck_top_kept.connect(_on_deck_top_kept)
	events.hand_limit_discard_required.connect(_on_hand_limit_discard_required)
	events.card_discarded.connect(_on_card_discarded)
	events.entity_summoned.connect(_on_entity_summoned)
	events.token_created.connect(_on_token_created)
	events.entity_destroyed.connect(_on_entity_destroyed)
	events.entity_untap_skipped_next_turn.connect(_on_entity_untap_skipped_next_turn)
	events.entity_moved.connect(_on_entity_moved)
	events.attack_declared.connect(_on_attack_declared)
	events.damage_dealt.connect(_on_damage_dealt)
	events.attack_missed.connect(_on_attack_missed)
	events.attack_retargeted.connect(_on_attack_retargeted)
	events.attack_ended.connect(_on_attack_ended)
	events.decision_required.connect(_on_decision_required)
	events.spell_cast.connect(_on_spell_cast)
	events.spell_resolved.connect(_on_spell_resolved)
	events.spell_fizzled.connect(_on_spell_fizzled)
	events.ability_activated.connect(_on_ability_activated)
	events.commander_activated.connect(_on_commander_activated)
	events.commanders_swapped.connect(_on_commanders_swapped)
	events.entity_healed.connect(_on_entity_healed)
	events.entity_hemorrhaging.connect(_on_entity_hemorrhaging)
	events.entity_poisoned.connect(_on_entity_poisoned)
	events.objective_progressed.connect(_on_objective_progressed)
	events.match_ended.connect(_on_match_ended)


func _add(text: String) -> void:
	lines.append(text)
	line_added.emit(text)


func _on_turn_started(player_index: int, turn_number: int) -> void:
	_first_turn_started = true
	_add("— Tour %d : %s —" % [turn_number, _names[player_index]])


func _on_phase_changed(_player_index: int, phase: MatchState.Phase) -> void:
	if PHASE_NAMES.has(phase):
		var phase_name: String = PHASE_NAMES[phase]
		_add("%s%s." % [phase_name.left(1).to_upper(), phase_name.substr(1)])


func _on_card_drawn(player_index: int, _card: CardInstance) -> void:
	if _first_turn_started:
		_add("%s pioche une carte." % _names[player_index])


func _on_deck_reshuffled(player_index: int) -> void:
	_add("%s mélange sa défausse pour reformer son deck." % _names[player_index])


func _on_deck_top_looked(player_index: int, cards: Array[CardInstance]) -> void:
	_cards_looked = cards.size()
	if cards.size() == 1:
		_add("%s regarde la carte du dessus de son deck." % _names[player_index])
	else:
		_add("%s regarde les %d cartes du dessus de son deck." % [_names[player_index], cards.size()])


func _on_deck_reordered(player_index: int) -> void:
	if _cards_looked == 1:
		_add("%s la laisse sur le dessus." % _names[player_index])
	else:
		_add("%s les remet dans l'ordre de son choix." % _names[player_index])


## La carte regardée va sous le deck (le lettré, ligne de front).
func _on_deck_top_put_under(player_index: int) -> void:
	if _cards_looked == 1:
		_add("%s la met sous son deck." % _names[player_index])
	else:
		_add("%s les met sous son deck." % _names[player_index])


## Une des cartes regardées revient sur le dessus, les autres vont sous le deck (Œil vif).
func _on_deck_top_kept(player_index: int) -> void:
	if _cards_looked == 2:
		_add("%s en remet une sur le dessus, et met l'autre sous son deck." % _names[player_index])
	else:
		_add("%s en remet une sur le dessus, et met les autres sous son deck." % _names[player_index])


func _on_hand_limit_discard_required(player_index: int, count: int) -> void:
	_add("%s doit défausser %d carte%s." % [_names[player_index], count, "s" if count > 1 else ""])


func _on_card_discarded(player_index: int, card: CardInstance) -> void:
	_add("%s défausse %s." % [_names[player_index], card.data.display_name])


func _on_entity_summoned(player_index: int, entity: CardInstance, line: Board.Line, slot: int) -> void:
	_add("%s invoque %s en %s." % [_names[player_index], entity.data.display_name, _place(line, slot)])


func _on_token_created(player_index: int, token: CardInstance, line: Board.Line, slot: int) -> void:
	_add("%s crée un %s en %s." % [_names[player_index], token.data.display_name, _place(line, slot)])


func _on_entity_destroyed(player_index: int, entity: CardInstance, cause: MatchEvents.DestructionCause) -> void:
	_add("Destruction de %s (%s) %s." % [entity.data.display_name, _names[player_index], DESTRUCTION_CAUSES[cause]])


func _on_entity_untap_skipped_next_turn(_player_index: int, entity: CardInstance) -> void:
	_add("%s ne se dégagera pas au prochain tour." % _on_board(entity))


func _on_entity_moved(
	_player_index: int, entity: CardInstance, line: Board.Line, slot: int, cause: MatchEvents.MoveCause
) -> void:
	var how: String = "avance automatiquement" if cause == MatchEvents.MoveCause.AUTO_ADVANCE else "passe"
	_add("%s %s en %s." % [entity.data.display_name, how, _place(line, slot)])


func _on_attack_declared(_player_index: int, attacker: CardInstance, target: CardInstance) -> void:
	_add("%s attaque %s." % [_on_board(attacker), _on_board(target)])


func _on_damage_dealt(
	_player_index: int, target: CardInstance, amount: int, _source: CardInstance, kind: MatchEvents.DamageKind,
	_dealer_index: int
) -> void:
	_add("%s perd %d PV (%s)." % [_on_board(target), amount, DAMAGE_KINDS[kind]])


## Ratée faute de cible, ou parce que l'attaquant renonce au replay : le journal dit lequel, sinon un
## renoncement de l'IA, qui passe sans délai, ressemblerait à un replay oublié.
func _on_attack_missed(player_index: int, attacker: CardInstance, target: CardInstance) -> void:
	if _attack_replayed:
		_add("%s renonce : l'attaque de %s est ratée." % [_names[player_index], _on_board(attacker)])
	else:
		_add("L'attaque de %s sur %s est ratée." % [_on_board(attacker), _on_board(target)])


func _on_attack_retargeted(_player_index: int, attacker: CardInstance, target: CardInstance) -> void:
	_add("%s attaque finalement %s." % [_on_board(attacker), _on_board(target)])


func _on_attack_ended(_player_index: int, _attacker: CardInstance, _target: CardInstance) -> void:
	_attack_replayed = false


## Replay : une réponse a changé ce que l'attaque peut viser, et l'attaquant choisit à nouveau sa cible.
func _on_decision_required(player_index: int, decision: MatchState.Decision) -> void:
	if decision != MatchState.Decision.NEW_ATTACK_TARGET:
		return
	_attack_replayed = true
	_add("L'attaque de %s est rejouée : %s choisit à nouveau sa cible." % [
		_on_board(_game.pending_attacker()), _names[player_index]
	])


func _on_spell_cast(player_index: int, card: CardInstance, targets: EffectTargets) -> void:
	_add("%s lance %s%s." % [_names[player_index], card.data.display_name, _target_text(targets)])


func _on_spell_resolved(_player_index: int, card: CardInstance) -> void:
	_add("%s se résout." % card.data.display_name)


func _on_spell_fizzled(_player_index: int, card: CardInstance) -> void:
	_add("%s n'a plus de cible valide : sans effet." % card.data.display_name)


func _on_ability_activated(player_index: int, source: CardInstance, targets: EffectTargets) -> void:
	_add("%s active %s%s." % [_names[player_index], _on_board(source), _target_text(targets)])


func _on_commander_activated(
	player_index: int, commander: Commander, line: Board.Line, targets: EffectTargets
) -> void:
	_add("%s active %s (%s)%s." % [
		_names[player_index], commander.data.display_name, ActionLabels.line_name(line), _target_text(targets)
	])


func _on_commanders_swapped(player_index: int, front_commander: Commander, back_commander: Commander) -> void:
	_add("%s échange ses commandants : %s au front, %s à l'arrière." % [
		_names[player_index], front_commander.data.display_name, back_commander.data.display_name
	])


func _on_entity_healed(_player_index: int, entity: CardInstance, amount: int) -> void:
	_add("%s récupère %d PV." % [_on_board(entity), amount])


func _on_entity_hemorrhaging(_player_index: int, entity: CardInstance) -> void:
	_add("%s subit Hémorragie : plus aucun soin possible." % _on_board(entity))


func _on_entity_poisoned(_player_index: int, entity: CardInstance) -> void:
	_add("Le poison atteint %s." % _on_board(entity))


func _on_objective_progressed(player_index: int, counter: int, threshold: int) -> void:
	var objective: Objective = _game.objective_of(player_index)
	_add("%s gagne un compteur %s : %d sur %d." % [_names[player_index], objective.counter_name(), counter, threshold])


func _on_match_ended(outcome: MatchState.Outcome, winner_index: int) -> void:
	if outcome == MatchState.Outcome.VICTORY:
		_add(victory_text(_names[winner_index]))
	else:
		_add("Match nul.")


## La victoire de ce peuple : « Victoire du Peuple des Prédateurs Aériens ! ».
static func victory_text(people: String) -> String:
	return VICTORY_TEXT % of_people(people)


## « de » devant le nom d'un peuple : « du Peuple du Grand-Étang », « des Bandits » (un nom pluriel) ;
## un autre nom (les tests) le garde tel quel : « de Grand-Étang ».
static func of_people(people: String) -> String:
	if people.begins_with(PEOPLE_WORD):
		return OF_THE_PEOPLE + people
	if PLURAL_PEOPLES.has(people):
		return OF_PLURAL + people
	return OF + people


static func _place(line: Board.Line, slot: int) -> String:
	return ActionLabels.place_name(BoardPlace.new(line, slot))


## La cible d'un sort ou d'une capacité, à sa place d'avant l'effet : le sort est annoncé avant de se
## résoudre (Repli dans le Grand-Étang dit d'où part la créature, puis où elle va).
func _target_text(targets: EffectTargets) -> String:
	if targets != null and targets.creature != null:
		return " sur %s" % _on_board(targets.creature)
	return ""


func _on_board(entity: CardInstance) -> String:
	return ActionLabels.board_name(_game, entity)
