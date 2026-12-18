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
## Dégâts reçus. Ils restent jusqu'à la mort de la créature, sauf si un effet la soigne.
var damage: int = 0
## La créature a attaqué, ou changé de ligne, depuis qu'elle s'est dégagée. Vol permet de faire les
## deux en s'engageant une seule fois (GDD, Vol). Remis à zéro quand elle se dégage et au début du
## tour de son propriétaire.
var has_attacked: bool = false
var has_changed_line: bool = false
## Bonus temporaires donnés par des effets (Repli dans le Grand-Étang…), retirés à la fin de leur tour.
var modifiers: Array[StatModifier] = []
## Empoisonnée : elle subit 1 dégât à la fin du tour de chaque joueur, jusqu'à sa mort. Le poison ne
## se cumule pas (GDD, Combat).
var poisoned: bool = false
## Engagée par un effet comme Brume du marais : elle ne se dégage pas au début du prochain tour de
## son propriétaire.
var stays_tapped: bool = false
## Hémorragie (Serres coupantes du Milan dépeceur) : elle ne peut plus être soignée. Comme le poison,
## ce statut reste jusqu'à ce qu'elle quitte le jeu.
var hemorrhaging: bool = false
## Le tour où son effet « une fois par tour » a servi (Aigle royal), ou -1.
var once_per_turn_used_on_turn: int = -1
## Le dernier tour où elle a tué une créature au combat (Seigneur des Serres), ou -1.
var killed_on_turn: int = -1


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
	modifiers.clear()
	poisoned = false
	stays_tapped = false
	hemorrhaging = false
	once_per_turn_used_on_turn = -1
	killed_on_turn = -1
