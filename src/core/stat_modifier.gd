class_name StatModifier
extends RefCounted
## Un bonus temporaire donné par un effet (« +0/+2 jusqu'à la fin du tour ») : il s'ajoute aux
## caractéristiques de la créature, puis disparaît à la fin du tour numéro `last_turn`.

var attack: int = 0
var defense: int = 0
var attack_range: int = 0
var last_turn: int = 0
