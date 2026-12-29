class_name RulesConfig
extends RefCounted
## Constantes de règles du GDD. C'est le seul endroit où elles vivent (CLAUDE.md, règle 5).

## Joueurs d'un match : deux allégeances s'affrontent.
const PLAYER_COUNT: int = 2
## Ressources maximum d'un joueur.
const MAX_RESOURCES: int = 10
## Ressources maximum d'un joueur à son premier tour, quand le scénario n'en dit rien ; elles montent
## ensuite de 1 par tour. Une escarmouche en donne 3 (GDD, Escarmouche : les bandits).
const DEFAULT_STARTING_RESOURCES: int = 1
## Au-delà, le joueur dont c'est le tour se défausse en fin de tour jusqu'à revenir à ce nombre.
const MAX_HAND_SIZE: int = 8
## Cartes piochées au début du match, sans mulligan.
const STARTING_HAND_SIZE: int = 5
## Emplacements par ligne (front et arrière), pour chaque joueur.
const SLOTS_PER_LINE: int = 3
## Réduction du coût d'invocation quand Batramorphose détruit un Têtard (le coût ne descend pas
## sous 0).
const BATRAMORPHOSIS_COST_REDUCTION: int = 1
## Portée minimum d'une créature : aucun effet ne la fait descendre plus bas.
const MIN_ATTACK_RANGE: int = 1
## Dégâts du poison à la fin du tour de chaque joueur ; ils ignorent la Défense.
const POISON_DAMAGE: int = 1
## Nombre de cartes d'un deck.
const DECK_SIZE: int = 30
## Exemplaires maximum d'une même carte dans un deck.
const MAX_COPIES_PER_CARD: int = 3
## Au-delà de ce nombre de tours (200 au total, soit 100 par joueur), le match est déclaré nul.
## Ne devrait jamais arriver : si c'est le cas, une boucle d'interactions imprévue est à corriger.
const TURN_LIMIT: int = 200
## Escarmouche contre des bandits (GDD, Enjeu ; montants provisoires) : l'or d'une victoire, l'or qu'en
## retire chaque Butin volé, et l'or d'une défaite (négatif : perdu).
const SKIRMISH_VICTORY_GOLD: int = 40
const SKIRMISH_GOLD_LOST_PER_LOOT: int = 5
const SKIRMISH_DEFEAT_GOLD: int = -25
