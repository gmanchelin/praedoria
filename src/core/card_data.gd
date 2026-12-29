class_name CardData
extends RefCounted
## Une carte telle que décrite dans data/ : ses caractéristiques fixes, communes à tous ses exemplaires.
##
## Les caractéristiques qu'un type de carte n'a pas valent 0 ou "" : un sort n'a ni Attaque ni PV,
## un artéfact n'a ni Attaque ni portée. C'est card_type qui dit lesquelles ont un sens.

enum CardType { CREATURE, ARTIFACT, SPELL }
## Sort normal : jouable pendant sa phase principale. Sort rapide : jouable n'importe quand,
## en réponse ou sous la condition indiquée sur la carte.
enum SpellSpeed { NORMAL, FAST }

var id: String = ""
var display_name: String = ""
## Nombre d'exemplaires de la carte dans le deck.
var copies: int = 0
var card_type: CardType = CardType.CREATURE
## Sorts seulement.
var spell_speed: SpellSpeed = SpellSpeed.NORMAL
## Artéfacts seulement : biologique, technologique, religieux…
var artifact_kind: String = ""
var cost: int = 0
var attack: int = 0
var defense: int = 0
var hp: int = 0
## Portée d'attaque. (« range » est déjà une fonction de GDScript.)
var attack_range: int = 0
## Obligatoire pour une créature, facultative pour un sort : un sort qui en porte une ne cible
## qu'une créature de cette race.
var race: String = ""
## Même logique que la race.
var allegiance: String = ""
## Les traits écrits sur la carte (Peau toxique…). Ceux de sa race s'y ajoutent en jeu : voir
## Match.has_trait.
var traits: Array[String] = []
var effect_text: String = ""


func is_creature() -> bool:
	return card_type == CardType.CREATURE


func is_artifact() -> bool:
	return card_type == CardType.ARTIFACT


func is_spell() -> bool:
	return card_type == CardType.SPELL


## Comparaison exacte du nom de la race : un Bébé Batracien n'est pas un Batracien, et un Oiseau
## Charognard ne serait pas un Oiseau. Tout effet qui vise une race passe par ici.
func is_of_race(race_name: String) -> bool:
	return race != "" and race == race_name


## Comparaison exacte du nom de l'allégeance, comme pour la race : tout effet qui vise une allégeance
## passe par ici. Un artéfact et un Têtard n'en ont pas.
func is_of_allegiance(allegiance_name: String) -> bool:
	return allegiance != "" and allegiance == allegiance_name
