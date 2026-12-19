class_name StatModifier
extends RefCounted
## Un bonus temporaire donné par un effet (« +0/+2 jusqu'à la fin du tour ») : il s'ajoute aux
## caractéristiques de la créature, puis disparaît à la fin du tour numéro `last_turn`. Les bonus
## permanents (effets continus, terrain) n'expirent pas : ils valent tant que leur source est là.

var attack: int = 0
var defense: int = 0
var attack_range: int = 0
## PV de plus : ils s'ajoutent aux PV de la carte (Marécage : +1 PV aux Batraciens).
var hp: int = 0
var last_turn: int = 0
