class_name MatchAction
extends RefCounted
## Une action qu'un joueur peut faire maintenant, telle que l'énumère ActionCatalog. L'UI s'en sert
## pour savoir quoi proposer, l'IA pour choisir ; perform() la fait passer par l'API de Match, qui
## reste seule juge des règles.

enum Kind {
	SUMMON,
	SUMMON_FROM_DISCARD,
	CAST_SPELL,
	ACTIVATE,
	ACTIVATE_COMMANDER,
	SWAP_COMMANDERS,
	ATTACK,
	CHANGE_LINE,
	CHOOSE_NEW_TARGET,
	SUMMON_TERRAIN_TOKEN,
	DISCARD_FOR_HAND_LIMIT,
	DISCARD_FOR_EFFECT,
	PUT_BACK_ON_DECK,
	PUT_UNDER_DECK,
	END_PHASE,
	PASS,
}

var kind: Kind
var player_index: int
## La carte qui agit : invoquée, lancée, dont on active la capacité, qui attaque, qui change de ligne,
## ou qu'on défausse.
var card: CardInstance = null
## Le commandant activé, par sa ligne (ACTIVATE_COMMANDER).
var commander_line: Board.Line = Board.Line.FRONT
## L'emplacement où va la carte ou le jeton, sur le plateau du joueur (invocation, changement de
## ligne, jeton du terrain).
var place: BoardPlace = null
## Le Têtard détruit : pour Batramorphose (SUMMON), ou pour invoquer depuis la défausse.
var tadpole: CardInstance = null
## La cible d'une attaque (ATTACK, CHOOSE_NEW_TARGET).
var target: CardInstance = null
## Les cibles d'un sort, d'une capacité ou d'un commandant.
var targets: EffectTargets = null
## Le joueur sur le plateau duquel se trouvent les emplacements de `targets` : le sien pour des jetons,
## celui de la créature ciblée qu'on déplace (Chouette Tacticienne).
var targets_places_owner: int = -1
## L'ordre des cartes remises sur le deck, celle du dessus d'abord (PUT_BACK_ON_DECK).
var order: Array[CardInstance] = []


func _init(action_kind: Kind, acting_player: int) -> void:
	kind = action_kind
	player_index = acting_player


func perform(game: Match) -> ActionResult:
	match kind:
		Kind.SUMMON:
			return game.summon(player_index, card, place.line, place.slot, tadpole)
		Kind.SUMMON_FROM_DISCARD:
			return game.summon_from_discard(player_index, card, place.line, place.slot, tadpole)
		Kind.CAST_SPELL:
			return game.cast_spell(player_index, card, targets)
		Kind.ACTIVATE:
			return game.activate(player_index, card, targets)
		Kind.ACTIVATE_COMMANDER:
			return game.activate_commander(player_index, commander_line, targets)
		Kind.SWAP_COMMANDERS:
			return game.swap_commanders(player_index)
		Kind.ATTACK:
			return game.attack(player_index, card, target)
		Kind.CHANGE_LINE:
			return game.change_line(player_index, card, place.slot)
		Kind.CHOOSE_NEW_TARGET:
			return game.choose_new_target(player_index, target)
		Kind.SUMMON_TERRAIN_TOKEN:
			return game.summon_terrain_token(player_index, place.line, place.slot)
		Kind.DISCARD_FOR_HAND_LIMIT:
			return game.discard_for_hand_limit(player_index, card)
		Kind.DISCARD_FOR_EFFECT:
			return game.discard_for_effect(player_index, card)
		Kind.PUT_BACK_ON_DECK:
			return game.put_back_on_deck(player_index, order)
		Kind.PUT_UNDER_DECK:
			return game.put_under_deck(player_index)
		Kind.END_PHASE:
			return game.end_phase(player_index)
		Kind.PASS:
			return game.pass_priority(player_index)
	return ActionResult.refused("Action inconnue.")
