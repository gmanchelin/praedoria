class_name ObjectiveData
extends RefCounted
## L'objectif d'un camp, tel que le scénario le décrit (data/scenarios.csv) : son type et ses
## paramètres. Monter ces curseurs rend un combat plus dur (GDD, Objectifs paramétrables).

## Le type d'objectif, par son id (voir ObjectiveFactory).
var type: String = ""
## Le nombre de compteurs qui donne la victoire.
var threshold: int = 0
## Contenir l'invasion : le tour de l'adversaire à partir duquel la Paix se gagne (2 : à partir de son
## 2e tour). 0 pour les objectifs qui n'en ont pas besoin.
var from_opponent_turn: int = 0
## Décimer l'ennemi : votre tour à partir duquel l'adversaire sans créature rapporte un compteur
## Conquête (2 : à partir de votre 2e tour). 0 pour les objectifs qui n'en ont pas besoin.
var from_own_turn: int = 0
