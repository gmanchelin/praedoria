class_name SkirmishStakes
extends RefCounted
## L'enjeu d'une escarmouche contre des bandits (GDD, Escarmouche : les bandits, Enjeu ; montants
## provisoires) : l'or que le joueur gagne ou perd selon l'issue du combat.
##
## - Victoire : +40 or, −5 or par Butin volé.
## - Défaite : −25 or.
##
## Pour l'essai, l'écran de fin l'affiche sans le garder : il n'y a pas encore de bourse. Le matériau
## commun (« parfois » gagné, toujours perdu) et la règle « on ne perd jamais plus que ce qu'on a »
## attendent la bourse et la carte du monde. Les montants sont dans RulesConfig.


## L'or gagné (positif) ou perdu (négatif) par le joueur : `won`, il a mis les bandits en fuite ;
## `loot_stolen`, le nombre de Butins qu'ils ont volés pendant le combat.
static func gold(won: bool, loot_stolen: int) -> int:
	if not won:
		return RulesConfig.SKIRMISH_DEFEAT_GOLD
	return RulesConfig.SKIRMISH_VICTORY_GOLD - RulesConfig.SKIRMISH_GOLD_LOST_PER_LOOT * maxi(loot_stolen, 0)
