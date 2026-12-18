class_name RulesConfig
extends RefCounted
## Constantes de règles du GDD. C'est le seul endroit où elles vivent (CLAUDE.md, règle 5).

## Ressources maximum d'un joueur.
const MAX_RESOURCES: int = 10
## Au-delà, le joueur dont c'est le tour se défausse en fin de tour jusqu'à revenir à ce nombre.
const MAX_HAND_SIZE: int = 8
## Cartes piochées au début du match, sans mulligan.
const STARTING_HAND_SIZE: int = 5
## Emplacements par ligne (front et arrière), pour chaque joueur.
const SLOTS_PER_LINE: int = 3
## Nombre de cartes d'un deck.
const DECK_SIZE: int = 30
## Au-delà de ce nombre de tours (ceux des deux joueurs comptent), le match est déclaré nul.
## Ne devrait jamais arriver : si c'est le cas, une boucle d'interactions imprévue est à corriger.
const TURN_LIMIT: int = 200
