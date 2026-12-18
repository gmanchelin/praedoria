class_name MatchSetup
extends RefCounted
## Les paramètres d'un match, fixés avant son début. Plus tard, c'est le scénario qui les fournira
## (terrain, commandants, objectifs…).

## Un deck par joueur (des Array[CardInstance], voir DeckBuilder), dans l'ordre des joueurs.
## Chaque joueur a ses propres exemplaires : un appel à DeckBuilder.build par deck, même si les deux
## joueurs jouent les mêmes cartes.
var decks: Array[Array] = []
## Les jetons que les effets peuvent créer (voir TokenLoader).
var tokens: Array[CardData] = []
## Les races et leurs traits (voir RaceLoader). Une race absente ne donne aucun trait.
var races: Array[RaceData] = []
## Le joueur qui commence, décidé par le scénario.
var first_player_index: int = 0
## La graine de l'aléatoire du match : la même graine donne le même match.
var seed_value: int = 0
