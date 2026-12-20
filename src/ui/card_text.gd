class_name CardText
extends RefCounted
## Le texte complet de ce que survole le joueur, pour la boîte de texte du panneau de droite (BBCode) :
## une carte, un commandant, une pile, les ressources et le compteur d'un joueur.
##
## Pour une carte : son nom, son type, son état en jeu (PV, stats modifiées, statuts), son effet, puis le
## glossaire (T08b) : l'effet de chacun de ses traits, les traits de sa race, l'effet de ses statuts et
## le lore de son allégeance. Il ne connaît aucune règle : il lit la carte et les textes de data/.

const TITLE_COLOR: Color = PixelTheme.GOLD
const MUTED_COLOR: Color = PixelTheme.TEXT_MUTED
const STATUS_COLOR: Color = PixelTheme.RED
const SEPARATOR: String = " · "
const POISONED_WORD: String = "Empoisonnée"
const HEMORRHAGE_WORD: String = "Hémorragie"
const TAPPED_WORD: String = "Engagée"
const STAYS_TAPPED_WORD: String = "ne se dégage pas"
const TAPPED_COMMANDER_WORD: String = "Engagé"
const RACE_WITHOUT_TRAIT: String = "aucun trait de race."
const LINE_NAMES: Dictionary[Board.Line, String] = {
	Board.Line.FRONT: "Ligne de front", Board.Line.BACK: "Ligne arrière",
}

static var _tags: RegEx = null


## Une carte, face visible. En jeu (`in_play`), son état du moment ; ailleurs, la carte telle qu'imprimée.
static func of_card(game: Match, card: CardInstance, glossary: CardGlossary, in_play: bool) -> String:
	var data: CardData = card.data
	var lines: Array[String] = [_colored(data.display_name, TITLE_COLOR), _colored(kind_line(card), MUTED_COLOR)]
	if in_play and not data.is_spell():
		lines.append(_state_line(game, card))
	var statuses: Array[String] = status_words(card, in_play)
	if not statuses.is_empty():
		lines.append(_colored(SEPARATOR.join(statuses), STATUS_COLOR))
	if data.effect_text != "":
		lines.append(_escaped(data.effect_text))
	for trait_name: String in data.traits:
		lines.append(_entry(trait_name, glossary.trait_effect(trait_name)))
	if data.race != "" and glossary.has_race(data.race):
		lines.append(_race_entry(data.race, glossary))
	if in_play and card.poisoned:
		lines.append(_entry(POISONED_WORD, glossary.trait_effect(CardIds.POISONED_STATUS), STATUS_COLOR))
	if in_play and card.hemorrhaging:
		lines.append(_entry(HEMORRHAGE_WORD, glossary.trait_effect(CardIds.HEMORRHAGE_STATUS), STATUS_COLOR))
	if data.allegiance != "":
		lines.append(_colored("%s : %s" % [data.allegiance, glossary.allegiance_lore(data.allegiance)], MUTED_COLOR))
	return "\n".join(lines)


## Un commandant : son nom, sa ligne, s'il est engagé, l'effet de sa ligne, puis plus discret celui de
## l'autre ligne (on peut les échanger).
static func of_commander(commander: Commander, line: Board.Line) -> String:
	var data: CommanderData = commander.data
	var lines: Array[String] = [
		_colored(data.display_name, TITLE_COLOR),
		_colored("Commandant%s%s" % [SEPARATOR, LINE_NAMES[line].to_lower()], MUTED_COLOR),
	]
	if commander.tapped:
		lines.append(_colored(TAPPED_COMMANDER_WORD, STATUS_COLOR))
	lines.append(_escaped(commander_effect(data, line)))
	var other: Board.Line = Board.other_line(line)
	lines.append(_colored("%s : %s" % [LINE_NAMES[other], commander_effect(data, other)], MUTED_COLOR))
	return "\n".join(lines)


## Une pile : son nom, son nombre de cartes, et la carte du dessus si on la voit.
static func of_pile(title: String, cards: Array[CardInstance], top_visible: bool, hint: String) -> String:
	var lines: Array[String] = [_colored(title, TITLE_COLOR), count_text(cards.size())]
	if top_visible and not cards.is_empty():
		lines.append("Dessus : %s" % _escaped(cards[-1].data.display_name))
	if hint != "":
		lines.append(_colored(hint, MUTED_COLOR))
	return "\n".join(lines)


## Les ressources, le compteur d'objectif et les cartes d'un joueur.
## `shown_counter`, s'il est positif ou nul, remplace le compteur d'objectif du moteur (celui que montre
## l'écran pendant les animations).
static func of_player(
	game: Match, player: PlayerState, player_name: String, objective_text: String, shown_counter: int = -1
) -> String:
	var lines: Array[String] = [
		_colored(player_name, TITLE_COLOR),
		"Ressources : %d / %d" % [player.resources, player.max_resources],
	]
	var objective: Objective = game.objective_of(player.index)
	if objective != null:
		var counter: int = shown_counter if shown_counter >= 0 else objective.counter
		lines.append("%s : %d / %d%s%s" % [
			objective.counter_name(), mini(counter, objective.threshold), objective.threshold,
			SEPARATOR, objective.display_name(),
		])
		if objective_text != "":
			lines.append(_colored(objective_text, MUTED_COLOR))
	lines.append("Main : %s%sDeck : %d%sDéfausse : %d" % [
		count_text(player.hand.size()), SEPARATOR, player.deck.size(), SEPARATOR, player.discard.size(),
	])
	return "\n".join(lines)


## Le type d'une carte en entier : « Créature · Batracien – Pacifistes », « Sort rapide · Oiseau »,
## « Artéfact technologique », « Jeton · Bébé Batracien ».
static func kind_line(card: CardInstance) -> String:
	var data: CardData = card.data
	var parts: Array[String] = [kind_name(card)]
	var origin: Array[String] = []
	if data.race != "":
		origin.append(data.race)
	if data.allegiance != "":
		origin.append(data.allegiance)
	if not origin.is_empty():
		parts.append(" – ".join(origin))
	return SEPARATOR.join(parts)


## Le type seul : Créature, Jeton, Sort rapide, Sort normal, Artéfact technologique…
static func kind_name(card: CardInstance) -> String:
	var data: CardData = card.data
	if card.is_token:
		return "Jeton"
	if data.is_artifact():
		return ("Artéfact %s" % data.artifact_kind).strip_edges()
	if data.is_spell():
		return "Sort rapide" if data.spell_speed == CardData.SpellSpeed.FAST else "Sort normal"
	return "Créature"


## Le type et la race, pour le bandeau de la carte zoomée (bible, section 6) : « Créature » et
## « Batracien », « Jeton » et « Bébé Batracien », « Artéfact biologique » et rien.
static func type_and_race(card: CardInstance) -> Array[String]:
	var parts: Array[String] = [kind_name(card), card.data.race]
	return parts


## Le type et la race sur une ligne de cette largeur, ou sur deux : « type · race » s'il tient ; sinon
## le type, puis la race. Un type trop long seul se coupe entre ses mots (la fin du type, avec la race,
## passe sur la seconde ligne). Une ligne qui reste trop longue défile (ScrollingLine).
static func band_lines(type_name: String, race: String, width: float) -> Array[String]:
	var lines: Array[String] = []
	var whole: String = type_name if race == "" else type_name + SEPARATOR + race
	if PixelTheme.text_width(whole) <= width:
		lines.append(whole)
		return lines
	if race != "" and PixelTheme.text_width(type_name) <= width:
		lines.append_array([type_name, race])
		return lines
	var words: PackedStringArray = type_name.split(" ", false)
	var first: String = words[0] if not words.is_empty() else type_name
	var used: int = 1
	while used < words.size() and PixelTheme.text_width(first + " " + words[used]) <= width:
		first += " " + words[used]
		used += 1
	var rest: String = " ".join(words.slice(used))
	if race != "":
		rest = race if rest == "" else rest + SEPARATOR + race
	lines.append(first)
	if rest != "":
		lines.append(rest)
	return lines


## Les statuts d'une créature en jeu, en toutes lettres : Engagée, ne se dégage pas, Empoisonnée,
## Hémorragie.
static func status_words(card: CardInstance, in_play: bool) -> Array[String]:
	var words: Array[String] = []
	if not in_play:
		return words
	if card.tapped:
		words.append(TAPPED_WORD)
	if card.stays_tapped:
		words.append(STAYS_TAPPED_WORD)
	if card.poisoned:
		words.append(POISONED_WORD)
	if card.hemorrhaging:
		words.append(HEMORRHAGE_WORD)
	return words


static func commander_effect(data: CommanderData, line: Board.Line) -> String:
	return data.front_effect_text if line == Board.Line.FRONT else data.back_effect_text


## « 1 carte », « 12 cartes ».
static func count_text(count: int) -> String:
	return "%d carte%s" % [count, "s" if count > 1 else ""]


## Le texte sans ses balises BBCode : ce que lit le joueur.
static func plain(bbcode: String) -> String:
	if _tags == null:
		_tags = RegEx.new()
		_tags.compile("\\[/?[a-z]+(=[^\\]]*)?\\]")
	return _tags.sub(bbcode, "", true).replace("[lb]", "[")


## Les PV restants sur les PV max, et chaque stat qui n'est plus celle de la carte.
static func _state_line(game: Match, card: CardInstance) -> String:
	var data: CardData = card.data
	var parts: Array[String] = []
	var remaining: int = game.remaining_hp_of(card)
	var maximum: int = game.max_hp_of(card)
	var hp: String = "PV %d / %d" % [remaining, maximum]
	parts.append(_colored(hp, STATUS_COLOR) if remaining < maximum else hp)
	if data.is_creature():
		parts.append_array(_changed("Att.", game.attack_of(card), data.attack))
		parts.append_array(_changed("Portée", game.range_of(card), data.attack_range))
	parts.append_array(_changed("Déf.", game.defense_of(card), data.defense))
	return SEPARATOR.join(parts)


static func _changed(stat_name: String, value: int, base: int) -> Array[String]:
	if value == base:
		return []
	return ["%s %d (%+d)" % [stat_name, value, value - base]]


static func _race_entry(race_name: String, glossary: CardGlossary) -> String:
	var traits: Array[String] = glossary.race_traits(race_name)
	if traits.is_empty():
		return "%s : %s" % [_colored(race_name, TITLE_COLOR), RACE_WITHOUT_TRAIT]
	var entries: Array[String] = []
	for trait_name: String in traits:
		entries.append("%s, %s" % [trait_name, _escaped(_lowercase_first(glossary.trait_effect(trait_name)))])
	return "%s : %s" % [_colored(race_name, TITLE_COLOR), "; ".join(entries)]


static func _entry(title: String, text: String, color: Color = TITLE_COLOR) -> String:
	return "%s : %s" % [_colored(title, color), _escaped(text)]


static func _colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), _escaped(text)]


static func _escaped(text: String) -> String:
	return text.replace("[", "[lb]")


static func _lowercase_first(text: String) -> String:
	if text == "":
		return text
	return text[0].to_lower() + text.substr(1)
