class_name CardGlossary
extends RefCounted
## Les textes des infobulles d'une carte : l'effet d'un trait ou d'un statut, les traits d'une race, le
## lore d'une allégeance (GDD, Anatomie des cartes). Il les tire des fichiers de data/ que charge
## MatchFactory (traits.csv, races.csv, allegiances.csv) et ne connaît aucune règle.

## Longueur maximale d'une ligne d'infobulle, en caractères : l'infobulle de Godot ne revient pas à la
## ligne d'elle-même.
const LINE_LENGTH: int = 60
## Une ponctuation qui ne commence jamais une ligne : elle reste collée au mot qui la précède.
const NO_BREAK_BEFORE: Array[String] = [":", ";", "!", "?", "»", "–", "·"]
## Une ponctuation qui ne finit jamais une ligne : elle reste collée au mot qui la suit.
const NO_BREAK_AFTER: Array[String] = ["«"]
## L'infobulle d'un nom que data/ ne décrit pas (les tests de data/ l'évitent).
const MISSING_TEXT: String = "Pas de description."
const RACE_TRAITS_TEXT: String = "Toutes ses créatures ont :"
const NO_RACE_TRAIT_TEXT: String = "Aucun trait de race."

var _trait_effects: Dictionary[String, String] = {}
var _races: Dictionary[String, RaceData] = {}
var _lores: Dictionary[String, String] = {}


## Remplace les textes connus par ceux d'un nouveau chargement de data/.
func set_data(traits: Array[TraitData], races: Array[RaceData], allegiances: Array[AllegianceData]) -> void:
	_trait_effects.clear()
	for trait_data: TraitData in traits:
		_trait_effects[trait_data.trait_name] = trait_data.effect_text
	_races.clear()
	for race: RaceData in races:
		_races[race.race_name] = race
	_lores.clear()
	for allegiance: AllegianceData in allegiances:
		_lores[allegiance.allegiance_name] = allegiance.lore


## Un trait, ou un statut (Empoisonné, Hémorragie) : son nom, puis son effet.
func trait_tooltip(trait_name: String) -> String:
	return _entry(trait_name, [_trait_effect(trait_name)])


## Une race : son nom, puis les traits qu'ont toutes ses créatures, avec leur effet.
func race_tooltip(race_name: String) -> String:
	if not _races.has(race_name):
		return _entry(race_name, [MISSING_TEXT])
	var race: RaceData = _races[race_name]
	if race.traits.is_empty():
		return _entry(race_name, [NO_RACE_TRAIT_TEXT])
	var paragraphs: Array[String] = [RACE_TRAITS_TEXT]
	for trait_name: String in race.traits:
		paragraphs.append("%s : %s" % [trait_name, _trait_effect(trait_name)])
	return _entry(race_name, paragraphs)


## Une allégeance : son nom, puis son lore.
func allegiance_tooltip(allegiance_name: String) -> String:
	var lore: String = _lores.get(allegiance_name, MISSING_TEXT)
	return _entry(allegiance_name, [lore])


## L'effet d'un trait ou d'un statut, d'un seul tenant (la boîte de texte le coupe à sa largeur).
func trait_effect(trait_name: String) -> String:
	return _trait_effect(trait_name)


## Les traits qu'ont toutes les créatures de cette race.
func race_traits(race_name: String) -> Array[String]:
	if not _races.has(race_name):
		return []
	return _races[race_name].traits.duplicate()


func has_race(race_name: String) -> bool:
	return _races.has(race_name)


func has_allegiance(allegiance_name: String) -> bool:
	return _lores.has(allegiance_name)


func allegiance_lore(allegiance_name: String) -> String:
	return _lores.get(allegiance_name, MISSING_TEXT)


## Coupe un texte en lignes d'au plus LINE_LENGTH caractères, entre deux mots : un mot plus long reste
## entier. Les retours à la ligne du texte sont gardés.
static func wrap_text(text: String) -> String:
	var lines: Array[String] = []
	for paragraph: String in text.split("\n"):
		var line: String = ""
		for block: String in _unbreakable_blocks(paragraph):
			if line == "":
				line = block
			elif line.length() + 1 + block.length() <= LINE_LENGTH:
				line += " " + block
			else:
				lines.append(line)
				line = block
		lines.append(line)
	return "\n".join(lines)


## Les mots d'un paragraphe, la ponctuation française collée au mot voisin (« : », « », « – »…) : on
## ne coupe la ligne qu'entre deux de ces blocs.
static func _unbreakable_blocks(paragraph: String) -> Array[String]:
	var blocks: Array[String] = []
	var glue_next: bool = false
	for word: String in paragraph.split(" ", false):
		if not blocks.is_empty() and (glue_next or word in NO_BREAK_BEFORE):
			blocks[-1] += " " + word
		else:
			blocks.append(word)
		glue_next = word in NO_BREAK_AFTER
	return blocks


func _trait_effect(trait_name: String) -> String:
	return _trait_effects.get(trait_name, MISSING_TEXT)


## Le nom sur la première ligne, puis chaque paragraphe sur les suivantes.
static func _entry(title: String, paragraphs: Array[String]) -> String:
	var lines: Array[String] = [title]
	lines.append_array(paragraphs)
	return wrap_text("\n".join(lines))
