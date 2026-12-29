class_name ContainInvasionObjective
extends Objective
## Contenir l'invasion (les Pacifistes, dans le scénario du POC) : à partir du 2e tour de
## l'adversaire, chaque fois qu'il termine sa phase de combat sans avoir blessé vos créatures, et si
## vous contrôlez au moins une créature : +1 compteur Paix (GDD, Périmètre du POC).
##
## Seules les blessures que l'adversaire inflige à vos créatures pendant sa phase de combat brisent la
## Paix : une attaque qui inflige au moins 1 dégât, ou un sort rapide de l'adversaire qui blesse l'une
## d'elles. Un sort ou un effet de sa phase principale, le poison en fin de tour, ou vos propres sorts
## et coûts ne la brisent pas. Blesser un jeton Têtard la brise aussi, puisque c'est une créature ;
## blesser un artéfact, non.

## Le tour de l'adversaire à partir duquel la Paix se gagne (2 : à partir de son 2e tour).
var from_opponent_turn: int
var _opponent_turns: int = 0
var _opponent_in_combat: bool = false
var _creature_wounded: bool = false


func _init(objective_owner: int, data: ObjectiveData) -> void:
	super(objective_owner, data)
	from_opponent_turn = data.from_opponent_turn


func listen_to(events: MatchEvents) -> void:
	events.turn_started.connect(_on_turn_started)
	events.phase_changed.connect(_on_phase_changed)
	events.damage_dealt.connect(_on_damage_dealt)
	events.combat_phase_ended.connect(_on_combat_phase_ended)


## L'adversaire est dans sa phase de combat et a déjà blessé l'une de vos créatures : la Paix ne se
## gagnera pas à la fin de cette phase. Tous les joueurs le voient sur le plateau.
func is_peace_broken_this_combat() -> bool:
	return _opponent_in_combat and _creature_wounded


func display_name() -> String:
	return "Contenir l'invasion"


func counter_name() -> String:
	return "Paix"


func _on_turn_started(player_index: int, _turn_number: int) -> void:
	if player_index == opponent_index():
		_opponent_turns += 1


func _on_phase_changed(player_index: int, phase: MatchState.Phase) -> void:
	if player_index == opponent_index() and phase == MatchState.Phase.COMBAT:
		_opponent_in_combat = true
		_creature_wounded = false


## Le poison (dealer_index -1) et vos propres sorts ou coûts ne viennent pas de l'adversaire : ils ne
## comptent pas.
func _on_damage_dealt(
	player_index: int, target: CardInstance, _amount: int, _source: CardInstance,
	_kind: MatchEvents.DamageKind, dealer_index: int
) -> void:
	if not _opponent_in_combat or player_index != owner_index or not target.data.is_creature():
		return
	if dealer_index == opponent_index():
		_creature_wounded = true


func _on_combat_phase_ended(
	player_index: int, creatures_controlled: Array[int], _controls_thief: bool
) -> void:
	if player_index != opponent_index():
		return
	_opponent_in_combat = false
	if _opponent_turns < from_opponent_turn or _creature_wounded:
		return
	if creatures_controlled[owner_index] > 0:
		_add_point()
