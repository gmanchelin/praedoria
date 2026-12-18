class_name CardInstance
extends RefCounted
## Un exemplaire d'une carte. Les exemplaires d'une même carte partagent son CardData ; chacun a son
## propre état en jeu.

var data: CardData
## Un jeton est créé par un effet, hors deck. Détruit, il disparaît : il ne va pas en défausse.
var is_token: bool = false
## Engagée (tap) : la carte a attaqué, changé de ligne ou produit un effet « Engager : ». Elle se
## dégage au début du tour de son propriétaire.
var tapped: bool = false
## Dégâts reçus. Ils restent jusqu'à la mort de la créature : pas de soin en fin de tour.
var damage: int = 0
## La créature a attaqué, ou changé de ligne, depuis qu'elle s'est dégagée. Vol permet de faire les
## deux en s'engageant une seule fois (GDD, Vol). Remis à zéro quand elle se dégage et au début du
## tour de son propriétaire.
var has_attacked: bool = false
var has_changed_line: bool = false


func _init(card_data: CardData) -> void:
	data = card_data


## Oublie les actions de combat : la créature se dégage, ou un nouveau tour commence.
func reset_combat_actions() -> void:
	has_attacked = false
	has_changed_line = false


## La carte se dégage, au début du tour de son propriétaire ou par un effet (Aigle royal…) : elle
## retrouve ses actions de combat, et peut de nouveau attaquer ou changer de ligne (les deux avec Vol).
func untap() -> void:
	tapped = false
	reset_combat_actions()


## La carte quitte le plateau : elle perd tout son état en jeu.
func leave_play() -> void:
	tapped = false
	damage = 0
	reset_combat_actions()
