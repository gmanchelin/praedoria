class_name CardText
extends RefCounted
## Le texte complet de ce que survole le joueur, pour la boîte de texte du panneau de droite (BBCode) :
## une carte, un commandant, une pile, les ressources et le compteur d'un joueur.
##
## Pour une carte : son nom, son type, son état en jeu (PV, stats modifiées, statuts), son effet, puis le
## glossaire (T08b) : l'effet de chacun de ses traits et de ses statuts. Les traits de sa race et le lore
## de son allégeance n'y sont plus (T22) : dans la ligne du type, la race et l'allégeance sont des liens
## (`[url=race]`, `[url=allegiance]`, TextLinks) qui les montrent au survol (GlossaryPopup, of_link).
## Il ne connaît aucune règle : il lit la carte et les textes de data/.

const TITLE_COLOR: Color = PixelTheme.GOLD
const MUTED_COLOR: Color = PixelTheme.TEXT_MUTED
const STATUS_COLOR: Color = PixelTheme.RED
const SEPARATOR: String = " · "
const POISONED_WORD: String = "Empoisonnée"
const HEMORRHAGE_WORD: String = "Hémorragie"
const TAPPED_WORD: String = "Engagée"
const STAYS_TAPPED_WORD: String = "ne se dégage pas"
const TAPPED_COMMANDER_WORD: String = "Engagé"
## T44 : la marque du voleur, en toutes lettres (Match.will_steal).
const THIEF_WORD: String = "Voleur"
const THIEF_TEXT: String = (
	"si rien ne change, cette créature rapporte un Butin à la fin de la prochaine phase de combat de son camp."
)
const COMMANDER_KIND: String = "Commandant"
const LINE_NAMES: Dictionary[Board.Line, String] = {
	Board.Line.FRONT: "Ligne de front", Board.Line.BACK: "Ligne arrière",
}
## Les effets d'un commandant, toujours dans cet ordre (T22) : la ligne de front, puis la ligne arrière.
const COMMANDER_LINES: Array[Board.Line] = [Board.Line.FRONT, Board.Line.BACK]
## L'effet de la ligne où se tient le commandant est blanc, celui de l'autre ligne gris.
const ACTIVE_LINE_COLOR: Color = PixelTheme.TEXT
const INACTIVE_LINE_COLOR: Color = PixelTheme.TEXT_MUTED
## Les liens de la ligne du type (`[url=...]`) : ce qu'ils montrent au survol.
const RACE_LINK: String = "race"
const ALLEGIANCE_LINK: String = "allegiance"
const LINK_COLOR: Color = PixelTheme.LINK

static var _tags: RegEx = null


## Une carte, face visible. En jeu (`in_play`), son état du moment ; ailleurs, la carte telle qu'imprimée.
static func of_card(game: Match, card: CardInstance, glossary: CardGlossary, in_play: bool) -> String:
	var data: CardData = card.data
	var lines: Array[String] = [_colored(data.display_name, TITLE_COLOR), kind_line(card, glossary)]
	if in_play and not data.is_spell():
		lines.append(_state_line(game, card))
	var statuses: Array[String] = status_words(card, in_play)
	if not statuses.is_empty():
		lines.append(_colored(SEPARATOR.join(statuses), STATUS_COLOR))
	if in_play and game.will_steal(card):
		lines.append(_entry(THIEF_WORD, THIEF_TEXT, STATUS_COLOR))
	if data.effect_text != "":
		lines.append(_escaped(data.effect_text))
	for trait_name: String in data.traits:
		lines.append(_entry(trait_name, glossary.trait_effect(trait_name)))
	if in_play and card.poisoned:
		lines.append(_entry(POISONED_WORD, glossary.trait_effect(CardIds.POISONED_STATUS), STATUS_COLOR))
	if in_play and card.hemorrhaging:
		lines.append(_entry(HEMORRHAGE_WORD, glossary.trait_effect(CardIds.HEMORRHAGE_STATUS), STATUS_COLOR))
	return "\n".join(lines)


## Un commandant : son nom, son type, s'il est engagé, puis ses deux effets, toujours la ligne de front
## avant la ligne arrière, chacun après le nom de sa ligne (on peut les échanger) : celui de la ligne où
## il se tient en blanc, l'autre en gris (T22). La ligne blanche dit où il se tient : le type ne le
## répète plus.
static func of_commander(commander: Commander, line: Board.Line) -> String:
	var data: CommanderData = commander.data
	var lines: Array[String] = [_colored(data.display_name, TITLE_COLOR), _colored(COMMANDER_KIND, MUTED_COLOR)]
	if commander.tapped:
		lines.append(_colored(TAPPED_COMMANDER_WORD, STATUS_COLOR))
	for effect_line: Board.Line in COMMANDER_LINES:
		lines.append(_colored(commander_line_text(data, effect_line), commander_line_color(effect_line, line)))
	return "\n".join(lines)


## L'effet d'une ligne d'un commandant, après le nom de sa ligne : « Ligne de front : Engager : … ».
static func commander_line_text(data: CommanderData, effect_line: Board.Line) -> String:
	return "%s : %s" % [LINE_NAMES[effect_line], commander_effect(data, effect_line)]


## Blanc pour l'effet de la ligne où se tient le commandant (`standing_line`), gris pour l'autre.
static func commander_line_color(effect_line: Board.Line, standing_line: Board.Line) -> Color:
	return ACTIVE_LINE_COLOR if effect_line == standing_line else INACTIVE_LINE_COLOR


## Ce que montre un lien de la ligne du type, au survol (BBCode) : pour la race, les traits qu'ont toutes
## ses créatures ; pour l'allégeance, son lore. `link` : RACE_LINK ou ALLEGIANCE_LINK ; `shown_name` :
## le nom survolé.
static func of_link(link: String, shown_name: String, glossary: CardGlossary) -> String:
	var lines: Array[String] = [_colored(shown_name, TITLE_COLOR)]
	if link == RACE_LINK:
		var traits: Array[String] = glossary.race_traits(shown_name)
		if traits.is_empty():
			lines.append(_colored(CardGlossary.NO_RACE_TRAIT_TEXT, MUTED_COLOR))
		else:
			lines.append(_colored(CardGlossary.RACE_TRAITS_TEXT, MUTED_COLOR))
			for trait_name: String in traits:
				lines.append(_entry(trait_name, glossary.trait_effect(trait_name)))
	elif link == ALLEGIANCE_LINK:
		lines.append(_escaped(glossary.allegiance_lore(shown_name)))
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


## Le type d'une carte en entier, pour la ligne du type du texte complet (BBCode, en gris) :
## « Créature · Batracien – Pacifistes », « Sort rapide · Oiseau », « Artéfact technologique »,
## « Jeton · Bébé Batracien ». La race et l'allégeance que le glossaire décrit sont des liens à survoler
## (T22) ; les autres restent en gris, comme le reste de la ligne.
static func kind_line(card: CardInstance, glossary: CardGlossary) -> String:
	var data: CardData = card.data
	var origin: Array[String] = []
	if data.race != "":
		origin.append(_link(RACE_LINK, data.race) if glossary.has_race(data.race) else _escaped(data.race))
	if data.allegiance != "":
		var known: bool = glossary.has_allegiance(data.allegiance)
		origin.append(_link(ALLEGIANCE_LINK, data.allegiance) if known else _escaped(data.allegiance))
	var line: String = _escaped(kind_name(card))
	if not origin.is_empty():
		line += SEPARATOR + " – ".join(origin)
	return "[color=#%s]%s[/color]" % [MUTED_COLOR.to_html(false), line]


## Un nom à survoler : un lien (`[url=link]`) dans la couleur des liens. TextLinks le souligne.
static func _link(link: String, shown_name: String) -> String:
	return "[url=%s]%s[/url]" % [link, _colored(shown_name, LINK_COLOR)]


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


## T44 : les ressources que coûte l'effet d'un commandant sur cette ligne, en plus de l'engagement (les
## héros d'une escarmouche : « Engager, 1 ressource : … ») ; 0 pour un effet gratuit ou pas encore
## programmé. Sa carte le montre dans la case du coût.
static func commander_cost(data: CommanderData, line: Board.Line) -> int:
	var effect: CardEffect = EffectRegistry.commander_effect_of(data.id, line)
	return effect.activation_resource_cost() if effect != null else 0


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
	# « [lb] » est un crochet écrit, pas une balise : il ne doit pas partir avec elles.
	return _tags.sub(bbcode.replace("[lb]", "\u0001"), "", true).replace("\u0001", "[")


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


static func _entry(title: String, text: String, color: Color = TITLE_COLOR) -> String:
	return "%s : %s" % [_colored(title, color), _escaped(text)]


static func _colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), _escaped(text)]


static func _escaped(text: String) -> String:
	return text.replace("[", "[lb]")
