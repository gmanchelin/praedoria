class_name CardFace
extends RefCounted
## Ce qu'une carte montre sur son cadre, mini ou zoomée : son peuple (le cadre), son coût, ses stats du
## moment et leur couleur, ses icônes de statut. Il lit le moteur sans connaître aucune règle.
##
## Un chiffre est blanc à la valeur de la carte, doré au-dessus (un bonus), orangé en dessous (un
## malus) ; les PV d'une créature blessée sont rouges.

enum Stat { ATTACK, DEFENSE, HP, RANGE }

const STAT_ICONS: Dictionary[Stat, String] = {
	Stat.ATTACK: "attaque", Stat.DEFENSE: "defense", Stat.HP: "pv", Stat.RANGE: "portee",
}
const POISON_ICON: String = "poison"
const HEMORRHAGE_ICON: String = "hemorragie"
const TAPPED_ICON: String = "engage"
const FLYING_ICON: String = "vol"
## Une case de stat que la carte n'a pas (l'Attaque et la Portée d'un artéfact) est couverte d'une case
## vide, creusée (interface/cellules/mini_vide_<peuple>.png, zoom_vide_<peuple>.png) : le cadre d'une
## créature sert aussi aux artéfacts.

var card: CardInstance = null
var people: String = ImageLibrary.NEUTRAL
var is_spell: bool = false
## Le coût, vide pour un jeton (il n'en a pas).
var cost_text: String = ""
## Les stats que la carte a, dans l'ordre de Stat : une créature les a toutes, un artéfact sa Défense et
## ses PV, un sort aucune.
var stats: Array[Stat] = []
var values: Dictionary[Stat, int] = {}
var colors: Dictionary[Stat, Color] = {}
## Les icônes des statuts, dans l'ordre où elles s'affichent : poison, hémorragie, engagée, vol.
var status_icons: Array[String] = []
var tapped: bool = false


## La face de cette carte, de ce joueur (-1 : neutre). En jeu (`in_play`), ses stats du moment ; ailleurs,
## celles de la carte.
static func of(game: Match, shown: CardInstance, owner_index: int, in_play: bool, glossary: CardGlossary) -> CardFace:
	var face := CardFace.new()
	var data: CardData = shown.data
	face.card = shown
	face.people = ImageLibrary.NEUTRAL if shown.is_token else ImageLibrary.people_of_player(owner_index)
	face.is_spell = data.is_spell()
	face.cost_text = "" if shown.is_token else str(data.cost)
	face.tapped = in_play and shown.tapped
	if data.is_creature():
		face.stats = [Stat.ATTACK, Stat.DEFENSE, Stat.HP, Stat.RANGE]
	elif data.is_artifact():
		face.stats = [Stat.DEFENSE, Stat.HP]
	for stat: Stat in face.stats:
		face._set_stat(stat, game, in_play)
	if in_play:
		if shown.poisoned:
			face.status_icons.append(POISON_ICON)
		if shown.hemorrhaging:
			face.status_icons.append(HEMORRHAGE_ICON)
		if shown.tapped:
			face.status_icons.append(TAPPED_ICON)
	if data.is_creature() and _flies(data, glossary):
		face.status_icons.append(FLYING_ICON)
	return face


## Les cases de stat du cadre que la carte n'a pas : aucune pour un sort (son cadre n'en a pas).
func missing_stats() -> Array[Stat]:
	var missing: Array[Stat] = []
	if is_spell:
		return missing
	for stat: Stat in [Stat.ATTACK, Stat.DEFENSE, Stat.HP, Stat.RANGE]:
		if not stats.has(stat):
			missing.append(stat)
	return missing


## Le chiffre d'une stat, et sa couleur.
func stat_text(stat: Stat) -> String:
	return str(values[stat])


func _set_stat(stat: Stat, game: Match, in_play: bool) -> void:
	var data: CardData = card.data
	var base: int = {
		Stat.ATTACK: data.attack, Stat.DEFENSE: data.defense, Stat.HP: data.hp, Stat.RANGE: data.attack_range,
	}[stat]
	var value: int = base
	if in_play:
		match stat:
			Stat.ATTACK:
				value = game.attack_of(card)
			Stat.DEFENSE:
				value = game.defense_of(card)
			Stat.HP:
				value = game.remaining_hp_of(card)
			Stat.RANGE:
				value = game.range_of(card)
	values[stat] = value
	colors[stat] = PixelTheme.STAT_NORMAL
	if stat == Stat.HP and in_play and value < game.max_hp_of(card):
		colors[stat] = PixelTheme.STAT_DAMAGED
	elif value > base:
		colors[stat] = PixelTheme.STAT_RAISED
	elif value < base:
		colors[stat] = PixelTheme.STAT_LOWERED


static func _flies(data: CardData, glossary: CardGlossary) -> bool:
	if data.traits.has(CardIds.FLYING_TRAIT):
		return true
	return glossary != null and glossary.race_traits(data.race).has(CardIds.FLYING_TRAIT)
