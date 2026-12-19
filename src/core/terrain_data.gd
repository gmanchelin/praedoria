class_name TerrainData
extends RefCounted
## Un terrain tel que décrit dans data/terrains.csv. Ce n'est pas une carte : il découle du lieu de la
## bataille, choisi par le scénario (GDD, Terrain).

## L'id du terrain, cité par les scénarios et par les cartes qui en dépendent (Grand Balbuzard Pêcheur).
var id: String = ""
var display_name: String = ""
## Les créatures de cette race en jeu, quelle que soit leur allégeance, ont le bonus du terrain. Vide :
## le terrain ne donne aucun bonus. Nom exact : un Bébé Batracien n'est pas un Batracien.
var bonus_race: String = ""
var bonus_attack: int = 0
var bonus_defense: int = 0
var bonus_hp: int = 0
## Le jeton que chaque joueur peut invoquer au début de sa phase principale (le Têtard du Marécage),
## par son id dans data/tokens.csv. Vide : aucun.
var main_phase_token_id: String = ""
