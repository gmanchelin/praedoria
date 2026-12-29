class_name MustBeAttackedFirstEffect
extends CardEffect
## Hoplite Crapaud-Buffle et Salamandre Gardien (T39) : « Les créatures adverses qui peuvent attaquer
## cette créature doivent l'attaquer en priorité. » Une créature qui peut l'attaquer n'est pas obligée
## d'attaquer ; si elle attaque, elle doit le viser (GDD, Précisions sur les cartes). Si plusieurs
## créatures à priorité sont à portée, l'attaquant choisit laquelle il vise. Voir
## Match._why_target_cannot_be_attacked().


func must_be_attacked_first() -> bool:
	return true
