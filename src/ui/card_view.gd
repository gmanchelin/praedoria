class_name CardView
extends Control
## Une mini-carte 40×56 dans son emplacement 44×60 (docs/ART.md, gabarit) : une carte face visible, le
## dos d'une carte cachée, un emplacement vide, un commandant ou une pile (deck, défausse). Elle
## affiche l'état que lui donne le moteur (stats du moment, statuts) et ne connaît aucune règle. Un
## clic émet sa clé (voir ActionKeys) ; le survol l'envoie au panneau de droite, qui la montre en grand
## avec son texte complet.
##
## Dessin, dans l'ordre de l'anatomie de la bible (section 6, T21) : l'emplacement s'il y en a un, le
## cadre du genre de la carte, la vignette dans la fenêtre d'illustration, puis les cases des stats que la
## carte a (interface/cellules/ : le coût en haut à gauche et les PV en haut à droite, posés sur les coins
## de la vignette ; l'Attaque, la Défense et la Portée dans le bandeau du bas), leurs chiffres et les
## icônes de statut. La surbrillance (l'image de surbrillance de l'emplacement, teintée) se dessine dans
## la marge de 2 px.
##
## Une carte engagée (une entité ou un commandant) se couche (T20, bible section 6) : tout son dessin,
## surbrillance comprise, tourne d'un quart de tour dans le sens horaire autour du centre de
## l'emplacement (ScreenLayout.lying_transform), qui reste debout dessous. Couchée, elle déborde de 6 px
## de chaque côté de l'emplacement : son survol et son clic la suivent (_has_point). Elle garde son
## illustration assombrie ; l'icône « engagée » ne se pose plus sur la mini-carte, qui le dit en se
## couchant (la carte zoomée, debout, la garde).
##
## T23 : quand elle s'engage ou se dégage, la file d'animations la fait pivoter (pivot) : son dessin tourne
## d'un quart de tour, image par image, jusqu'à l'orientation de son état. Le pivot continue quand l'écran
## lui redonne la même carte (une autre image du match) ; une autre carte, ou une place vide, l'arrête.
## Pendant le pivot, son rectangle (survol, clic, flèche, particules) est déjà celui de son état.
##
## T29 : la carte (ou le commandant) que l'écran a verrouillée dans le panneau de droite a un liseré clair
## d'un pixel juste autour d'elle, par-dessus sa surbrillance (set_locked).
##
## T30, au doigt (TouchGesture) : un toucher est un clic (clicked, quand le doigt se lève), un appui long
## n'est qu'un appui long (long_pressed : l'écran la verrouille sans rien jouer). Le clic de la souris que
## Godot imite avec le doigt, qui part dès l'appui, est ignoré. Les événements du doigt continuent vers
## les parents : la défausse défile quand le doigt glisse sur ses cartes.

signal clicked(view: CardView)
signal hovered(view: CardView)
## Un doigt est resté posé sur la vue sans glisser (T30).
signal long_pressed(view: CardView)

enum Highlight { NONE, CLICKABLE, SELECTED }
enum Mode { EMPTY, CARD, BACK, COMMANDER, PILE }

const VIEW_SIZE: Vector2i = ScreenLayout.SLOT_SIZE
## L'épaisseur de la surbrillance, dans la marge autour de la carte.
const HIGHLIGHT_WIDTHS: Dictionary[Highlight, int] = {Highlight.NONE: 0, Highlight.CLICKABLE: 1, Highlight.SELECTED: 2}
const HIGHLIGHT_COLORS: Dictionary[Highlight, Color] = {
	Highlight.NONE: Color.TRANSPARENT, Highlight.CLICKABLE: PixelTheme.CLICKABLE, Highlight.SELECTED: PixelTheme.SELECTED,
}
## Une carte qu'on ne peut pas jouer maintenant est assombrie.
const DIMMED: Color = Color(0.45, 0.45, 0.5)
## Une carte engagée a son illustration assombrie, en plus d'être couchée.
const TAPPED_ART: Color = Color(0.55, 0.55, 0.62)
## Les marqueurs des statuts, en icônes (GDD, Anatomie des cartes) : un crâne pour le poison, une goutte
## de sang pour l'hémorragie.
const POISON_MARKER: String = CardFace.POISON_ICON
const HEMORRHAGE_MARKER: String = CardFace.HEMORRHAGE_ICON
## La case du coût, et celle de chaque stat sur la mini-carte : les PV en haut à droite, le reste dans le
## bandeau du bas.
const COST_CELL: String = "cout"
const MINI_CELLS: Dictionary[CardFace.Stat, Rect2i] = {
	CardFace.Stat.ATTACK: ScreenLayout.MINI_ATTACK, CardFace.Stat.DEFENSE: ScreenLayout.MINI_DEFENSE,
	CardFace.Stat.HP: ScreenLayout.MINI_HP, CardFace.Stat.RANGE: ScreenLayout.MINI_RANGE,
}
## Le numéro de l'ordre choisi (cartes remises sur le deck) : une pastille en haut à gauche.
const BADGE_RECT: Rect2i = Rect2i(0, 0, 12, 12)
## Le liseré du verrou (T29) : à tant de pixels autour de la carte, dans la marge de la surbrillance.
const LOCK_OUTLINE_GROW: int = 1
## La marque du voleur (T44) : l'image allumée de ce compteur d'objectif, la bourse du Butin.
const THIEF_MARK: String = "butin"

## La clé de l'élément (ActionKeys), vide s'il ne désigne rien.
var key: String = ""
## La carte affichée, s'il y en a une.
var card: CardInstance = null
## Le commandant affiché, s'il y en a un, et sa ligne.
var commander: Commander = null
var commander_line: Board.Line = Board.Line.FRONT
var mode: Mode = Mode.EMPTY
## L'emplacement se dessine sous la carte (plateau, zone de résolution), pas dans la main.
var show_slot: bool = true
## Le joueur de la carte, ou -1 ; elle est en jeu (stats du moment) ou non.
var owner_index: int = -1
var in_play: bool = false
## Le nom de la place, pour un emplacement vide (« front 2 »).
var place_name: String = ""
## Le titre d'une pile, ses cartes, et si l'on voit celle du dessus.
var pile_title: String = ""
var pile_cards: Array[CardInstance] = []
var pile_top_visible: bool = false
var _glossary: CardGlossary
var _game: Match = null
var _face: CardFace = null
var _people: String = ImageLibrary.NEUTRAL
var _highlight: Highlight = Highlight.NONE
var _badge: String = ""
var _hover: bool = false
## La carte est verrouillée dans le panneau de droite (T29) : son liseré se dessine.
var _locked: bool = false
var _count_box: StyleBoxTexture = PixelTheme.text_panel_box(0)
## Au survol, la carte se soulève (une carte de la main, T15) : son dessin seul monte, sa zone de clic
## ne bouge pas (sinon la souris en sortirait par le bas).
var lift_on_hover: bool = false
## La file d'animations de l'écran : le soulèvement suit son échelle de temps (instantané à l'échelle 0).
## Sans file, l'échelle par défaut.
var lift_queue: AnimationQueue = null
## De combien de pixels la carte est soulevée en ce moment.
var _lift: int = 0
var _lift_tween: Tween = null
## L'angle du dessin pendant un pivot (T23), en degrés dans le sens horaire ; hors pivot, turn_degrees()
## suit l'état de la carte.
var _turn_degrees: float = 0.0
var _pivot_tween: Tween = null
## Le doigt posé sur la vue (T30).
var _touch: TouchGesture


## `glossary` donne le texte des races et des traits (l'icône de Vol, le texte complet).
func _init(glossary: CardGlossary) -> void:
	_glossary = glossary
	custom_minimum_size = VIEW_SIZE
	size = VIEW_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	_touch = TouchGesture.new(self)
	_touch.tapped.connect(func(_where: Vector2) -> void: clicked.emit(self))
	_touch.long_pressed.connect(func(_where: Vector2) -> void: long_pressed.emit(self))
	gui_input.connect(_on_gui_input)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


## Une carte, face visible. En jeu, ses stats sont celles du moment (bonus compris) ; ailleurs, celles
## de la carte. `shown_face`, s'il est donné, remplace la face lue dans le moteur : celle d'un instant
## passé, que rejoue la file d'animations (DisplayFrame, T15).
func show_card(
	game: Match, shown: CardInstance, shown_owner: int, shown_in_play: bool, shown_face: CardFace = null
) -> void:
	_reset(Mode.CARD, mode == Mode.CARD and card == shown)
	_game = game
	card = shown
	owner_index = shown_owner
	in_play = shown_in_play
	_face = shown_face if shown_face != null else CardFace.of(game, shown, shown_owner, shown_in_play, _glossary)
	_people = _face.people
	queue_redraw()


## Le dos d'une carte cachée, de ce joueur.
func show_back(back_owner: int = -1) -> void:
	_reset(Mode.BACK)
	owner_index = back_owner
	_people = ImageLibrary.people_of_player(back_owner)
	queue_redraw()


## Un emplacement libre du plateau.
func show_empty(shown_place_name: String) -> void:
	_reset(Mode.EMPTY)
	place_name = shown_place_name
	queue_redraw()


## Le même commandant d'une image à l'autre (chaque image du match a sa copie) : même fiche, même joueur.
func show_commander(shown: Commander, line: Board.Line, shown_owner: int) -> void:
	var same: bool = mode == Mode.COMMANDER and commander != null and shown != null and commander.data == shown.data
	_reset(Mode.COMMANDER, same and owner_index == shown_owner)
	commander = shown
	commander_line = line
	owner_index = shown_owner
	_people = ImageLibrary.people_of_player(shown_owner)
	queue_redraw()


## Une pile : le dos du deck, ou la carte du dessus de la défausse si on la voit ; son nombre de cartes.
func show_pile(title: String, cards: Array[CardInstance], pile_owner: int, top_visible: bool, game: Match = null) -> void:
	_reset(Mode.PILE)
	_game = game
	pile_title = title
	pile_cards = cards.duplicate()
	pile_top_visible = top_visible
	owner_index = pile_owner
	_people = ImageLibrary.people_of_player(pile_owner)
	if top_visible and not cards.is_empty() and game != null:
		_face = CardFace.of(game, cards[-1], pile_owner, false, _glossary)
	queue_redraw()


func set_highlight(highlight: Highlight) -> void:
	if highlight != _highlight:
		_highlight = highlight
		queue_redraw()


func highlight() -> Highlight:
	return _highlight


## T29 : la carte est verrouillée dans le panneau de droite (le liseré clair), ou ne l'est plus.
func set_locked(locked: bool) -> void:
	if locked != _locked:
		_locked = locked
		queue_redraw()


## Le liseré du verrou se dessine : la vue est verrouillée et montre une carte ou un commandant (pas la
## place vide que laisse un instant une carte qui bondit).
func shows_lock() -> bool:
	return _locked and mode in [Mode.CARD, Mode.COMMANDER]


func set_dimmed(dimmed: bool) -> void:
	modulate = DIMMED if dimmed else Color.WHITE


## Un numéro en haut à gauche de la carte, ou rien si `text` est vide.
func set_badge(text: String) -> void:
	_badge = text
	queue_redraw()


func badge() -> String:
	return _badge


## Les marqueurs de statut affichés (poison, hémorragie), séparés d'une espace ; vide s'il n'y en a pas.
func markers() -> String:
	var shown: Array[String] = []
	for icon_name: String in status_icons():
		if icon_name in [POISON_MARKER, HEMORRHAGE_MARKER]:
			shown.append(icon_name)
	return " ".join(shown)


## Les icônes de statut posées sur la mini-carte, dans l'ordre où elles s'affichent : celles de sa face,
## sauf « engagée » (la carte se couche).
func status_icons() -> Array[String]:
	var shown: Array[String] = []
	if mode == Mode.CARD and _face != null:
		for icon_name: String in _face.status_icons:
			if icon_name != CardFace.TAPPED_ICON:
				shown.append(icon_name)
	return shown


## T44 : la mini-carte porte la marque du voleur : une créature en jeu qui volera à la fin de la
## prochaine phase de combat de son propriétaire si rien ne change (CardFace.will_steal).
func shows_thief_mark() -> bool:
	return mode == Mode.CARD and in_play and _face != null and _face.will_steal


## Le rectangle de la marque du voleur, dans le repère de la vue (carte debout) : la bourse du Butin,
## entre la case du coût et celle des PV, sur le haut de l'illustration, cernée de rouge.
func thief_mark_rect() -> Rect2i:
	return Rect2i(ScreenLayout.CARD_IN_SLOT + ScreenLayout.MINI_THIEF_MARK.position, ScreenLayout.MINI_THIEF_MARK.size)


## La carte est engagée : elle est couchée.
func is_lying() -> bool:
	if mode == Mode.CARD:
		return _face != null and _face.tapped
	if mode == Mode.COMMANDER:
		return commander != null and commander.tapped
	return false


## L'angle de son dessin, en degrés dans le sens horaire : 0 debout, ScreenLayout.LYING_DEGREES couchée ;
## entre les deux pendant un pivot.
func turn_degrees() -> float:
	if is_pivoting():
		return _turn_degrees
	return ScreenLayout.LYING_DEGREES if is_lying() else 0.0


## T23 : elle vient de s'engager (ou de se dégager) : son dessin pivote d'un quart de tour, de l'autre
## orientation jusqu'à celle de son état, en `duration` secondes. Durée nulle : elle y est aussitôt.
func pivot(duration: float) -> void:
	_stop_pivot()
	var to: float = turn_degrees()
	var from: float = ScreenLayout.LYING_DEGREES - to
	if duration > 0.0 and is_inside_tree():
		_turn_degrees = from
		_pivot_tween = create_tween()
		_pivot_tween.tween_method(_turn_at.bind(from, to), 0.0, 1.0, duration)
		_pivot_tween.tween_callback(_end_pivot)
	queue_redraw()


## Le pivot en cours s'achève tout de suite, à l'angle d'arrivée. La file d'animations l'appelle au
## bout de l'étape du pivot : son minuteur et l'animation de la carte, de même durée, finissent dans la
## même image, le minuteur parfois le premier (T34). Sans cela, la file pourrait se vider sur une carte
## qui tourne encore.
func finish_pivot() -> void:
	_stop_pivot()


func is_pivoting() -> bool:
	return _pivot_tween != null and _pivot_tween.is_valid()


## L'angle d'un pivot à cette part de sa durée : il passe par AnimationSettings.PIVOT_STEPS images
## intermédiaires, à angles égaux, tenues chacune autant ; à la fin, l'angle d'arrivée.
static func pivot_angle(progress: float, from: float, to: float) -> float:
	var steps: int = AnimationSettings.PIVOT_STEPS
	if progress >= 1.0 or steps <= 0:
		return to
	var image: int = mini(floori(progress * steps) + 1, steps)
	return from + (to - from) * image / (steps + 1)


func _turn_at(progress: float, from: float, to: float) -> void:
	var degrees: float = pivot_angle(progress, from, to)
	if degrees != _turn_degrees:
		_turn_degrees = degrees
		queue_redraw()


func _end_pivot() -> void:
	_pivot_tween = null
	queue_redraw()


func _stop_pivot() -> void:
	if _pivot_tween != null:
		_pivot_tween.kill()
		_pivot_tween = null
		queue_redraw()


## Le rectangle de la carte dessinée, dans le repère de la vue (son emplacement 44×60) : debout (40×56),
## ou couchée (56×40).
func card_rect() -> Rect2i:
	if is_lying():
		return Rect2i(ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE)
	return Rect2i(ScreenLayout.CARD_IN_SLOT, ScreenLayout.CARD_SIZE)


## Ce que couvre la vue à l'écran, dans son repère : son emplacement, et la carte couchée qui en déborde
## avec la marge de sa surbrillance.
func shown_rect() -> Rect2i:
	var slot := Rect2i(Vector2i.ZERO, VIEW_SIZE)
	if not is_lying():
		return slot
	return slot.merge(card_rect().grow(ScreenLayout.CARD_IN_SLOT.x))


## Une carte couchée se survole et se clique aussi là où elle déborde de son emplacement.
func _has_point(point: Vector2) -> bool:
	return Rect2(shown_rect()).has_point(point)


## La face affichée (coût, stats, couleurs), ou null.
func face() -> CardFace:
	return _face if mode == Mode.CARD else null


## Le texte complet de l'élément, pour le panneau de droite (BBCode) ; vide s'il n'a rien à dire.
func details_text() -> String:
	match mode:
		Mode.CARD:
			return CardText.of_card(_game, card, _glossary, in_play)
		Mode.COMMANDER:
			return CardText.of_commander(commander, commander_line)
		Mode.PILE:
			var hint: String = "Cliquez pour la voir en grand." if pile_top_visible else ""
			return CardText.of_pile(pile_title, pile_cards, pile_top_visible, hint)
	return ""


## Le texte complet, sans balises : ce que lit le joueur.
func full_text() -> String:
	return CardText.plain(details_text())


## Vide la vue avant de lui donner ce qu'elle montre. Un pivot en cours continue si elle montre encore la
## même carte (`keep_pivot`).
func _reset(new_mode: Mode, keep_pivot: bool = false) -> void:
	if not keep_pivot:
		_stop_pivot()
	mode = new_mode
	card = null
	commander = null
	_face = null
	_game = null
	in_play = false
	place_name = ""
	pile_cards.clear()
	pile_title = ""
	pile_top_visible = false
	owner_index = -1
	_people = ImageLibrary.NEUTRAL


func _draw() -> void:
	if show_slot:
		draw_texture(ImageLibrary.slot(), Vector2.ZERO)
	var lift := Vector2(0, -_lift)
	var degrees: float = turn_degrees()
	if degrees != 0.0:
		var turn: Transform2D = ScreenLayout.turn_transform(degrees)
		turn.origin += lift
		draw_set_transform_matrix(turn)
	elif _lift != 0:
		draw_set_transform(lift)
	var origin := Vector2(ScreenLayout.CARD_IN_SLOT)
	match mode:
		Mode.CARD:
			_draw_face(origin)
		Mode.BACK:
			draw_texture(ImageLibrary.card_back(), origin)
		Mode.COMMANDER:
			_draw_commander(origin)
		Mode.PILE:
			_draw_pile(origin)
	_draw_highlight()
	_draw_lock()
	if _badge != "":
		var rect := Rect2(origin + Vector2(BADGE_RECT.position), Vector2(BADGE_RECT.size))
		draw_rect(rect, PixelTheme.SELECTED)
		draw_rect(rect, PixelTheme.OUTLINE, false, 1.0)
		PixelTheme.draw_centered_text(self, rect, _badge, PixelTheme.TEXT)


## Le cadre, la vignette, puis le coût, les PV, les stats du bandeau et les icônes de statut.
func _draw_face(origin: Vector2) -> void:
	draw_texture(ImageLibrary.card_frame(_face.people, _face.kind, false), origin)
	var art_rect := Rect2(origin + Vector2(ScreenLayout.MINI_ART.position), Vector2(ScreenLayout.MINI_ART.size))
	var art: Texture2D = ImageLibrary.card_thumbnail(card.data.id, _face.people, card.data.card_type)
	draw_texture_rect(art, art_rect, false, TAPPED_ART if _face.tapped else Color.WHITE)
	var shown: Dictionary[String, Rect2i] = cells()
	for cell_name: String in shown:
		var cell: Rect2i = shown[cell_name]
		if cell_name == COST_CELL:
			draw_texture(ImageLibrary.cost_cell(false), origin + Vector2(cell.position))
			_draw_number(origin, cell, _face.cost_text, PixelTheme.STAT_NORMAL)
		else:
			var stat: CardFace.Stat = CardFace.STAT_ICONS.find_key(cell_name)
			draw_texture(ImageLibrary.mini_cell(cell_name, _face.people), origin + Vector2(cell.position))
			_draw_number(origin, cell, _face.stat_text(stat), _face.colors[stat])
	var icons: Array[String] = status_icons()
	for index: int in icons.size():
		var position: Vector2 = origin + Vector2(ScreenLayout.MINI_STATUS_ORIGIN + Vector2i(index * ScreenLayout.MINI_STATUS_STEP, 0))
		draw_texture(ImageLibrary.icon(icons[index]), position)
	if shows_thief_mark():
		_draw_thief_mark()


## La marque du voleur (T44) : la bourse du Butin sur une pastille sombre cernée de rouge, en haut de
## l'illustration, et un liseré rouge autour de l'illustration : on la voit d'un coup d'œil, même sur une
## carte couchée (elle tourne avec elle).
func _draw_thief_mark() -> void:
	var origin := Vector2(ScreenLayout.CARD_IN_SLOT)
	var art := Rect2(origin + Vector2(ScreenLayout.MINI_ART.position), Vector2(ScreenLayout.MINI_ART.size))
	draw_rect(art, PixelTheme.THIEF, false, 1.0)
	var mark := Rect2(thief_mark_rect())
	draw_rect(mark.grow(1), PixelTheme.OUTLINE)
	draw_rect(mark.grow(1), PixelTheme.THIEF, false, 1.0)
	draw_texture(ImageLibrary.counter(THIEF_MARK, true), mark.position)


## Les cases que la mini-carte pose sur son cadre, par nom (cout, pv, attaque, defense, portee), dans
## le repère de la carte : celles des stats qu'elle a, et le coût si elle en a un. Vide sans carte.
func cells() -> Dictionary[String, Rect2i]:
	var shown: Dictionary[String, Rect2i] = {}
	if mode != Mode.CARD or _face == null:
		return shown
	if _face.cost_text != "":
		shown[COST_CELL] = ScreenLayout.MINI_COST
	for stat: CardFace.Stat in _face.stats:
		shown[CardFace.STAT_ICONS[stat]] = MINI_CELLS[stat]
	return shown


## Un commandant : son cadre (une couronne dans le bandeau du bas, ni coût ni stats) et sa vignette.
func _draw_commander(origin: Vector2) -> void:
	draw_texture(ImageLibrary.card_frame(_people, ScreenLayout.CardKind.COMMANDER, false), origin)
	var art_rect := Rect2(origin + Vector2(ScreenLayout.MINI_ART.position), Vector2(ScreenLayout.MINI_ART.size))
	var art: Texture2D = ImageLibrary.portrait_thumbnail(commander.data.id, _people)
	draw_texture_rect(art, art_rect, false, TAPPED_ART if commander.tapped else Color.WHITE)
	# T44 : l'effet de sa ligne coûte des ressources (un héros) : la case du coût le dit, comme sur une carte.
	var cost: int = commander_cost()
	if cost > 0:
		draw_texture(ImageLibrary.cost_cell(false), origin + Vector2(ScreenLayout.MINI_COST.position))
		_draw_number(origin, ScreenLayout.MINI_COST, str(cost), PixelTheme.STAT_NORMAL)


## T44 : les ressources que coûte l'effet du commandant affiché, sur la ligne où il se tient ; 0 sinon.
func commander_cost() -> int:
	if mode != Mode.COMMANDER or commander == null:
		return 0
	return CardText.commander_cost(commander.data, commander_line)


## Le deck : un dos de carte ; la défausse : sa carte du dessus ; vide : l'emplacement seul. Puis le
## nombre de cartes.
func _draw_pile(origin: Vector2) -> void:
	if not pile_cards.is_empty():
		if _face != null:
			var frame: Texture2D = ImageLibrary.card_frame(_face.people, _face.kind, false)
			draw_texture(frame, origin)
			var art_rect := Rect2(origin + Vector2(ScreenLayout.MINI_ART.position), Vector2(ScreenLayout.MINI_ART.size))
			draw_texture_rect(ImageLibrary.card_thumbnail(pile_cards[-1].data.id, _face.people, pile_cards[-1].data.card_type), art_rect, false)
		else:
			draw_texture(ImageLibrary.card_back(), origin)
	# Le nombre de cartes couvre le bandeau des stats de la carte du dessus, sur le panneau des boîtes
	# de texte.
	var band: Rect2i = ScreenLayout.MINI_STATS_BAND
	var count_rect := Rect2(origin + Vector2(band.position), Vector2(band.size))
	_count_box.draw(get_canvas_item(), count_rect)
	PixelTheme.draw_centered_text(self, count_rect, str(pile_cards.size()), PixelTheme.TEXT)


## La surbrillance, dans la marge entre la carte et le bord de l'emplacement : l'image de surbrillance
## teintée de sa couleur (doré : cliquable ; bleu, doublé d'un liseré : choisie) ; un liseré clair au
## survol.
func _draw_highlight() -> void:
	var card_rect := Rect2(Vector2(ScreenLayout.CARD_IN_SLOT), Vector2(ScreenLayout.CARD_SIZE))
	var width: int = HIGHLIGHT_WIDTHS[_highlight]
	if width > 0:
		draw_texture(ImageLibrary.slot_highlight(), Vector2.ZERO, HIGHLIGHT_COLORS[_highlight])
		for step: int in range(1, width):
			draw_rect(card_rect.grow(step + 1), HIGHLIGHT_COLORS[_highlight], false, 1.0)
	elif _hover and mode in [Mode.CARD, Mode.COMMANDER, Mode.PILE]:
		draw_rect(card_rect.grow(1), PixelTheme.TEXT_MUTED, false, 1.0)


## Le liseré du verrou (T29) : un pixel clair juste autour de la carte, par-dessus la surbrillance.
func _draw_lock() -> void:
	if not shows_lock():
		return
	var card_rect := Rect2(Vector2(ScreenLayout.CARD_IN_SLOT), Vector2(ScreenLayout.CARD_SIZE))
	draw_rect(card_rect.grow(LOCK_OUTLINE_GROW), PixelTheme.LOCKED, false, 1.0)


## Un chiffre centré dans sa case ; un nombre à deux chiffres, plus large que la case, déborde sans que
## son contour sorte de la carte (ScreenLayout.fit_number).
func _draw_number(origin: Vector2, cell: Rect2i, text: String, color: Color) -> void:
	var card := Rect2i(Vector2i.ZERO, ScreenLayout.CARD_SIZE)
	var fitted: Rect2i = ScreenLayout.fit_number(cell, int(PixelTheme.text_width(text)), card)
	PixelTheme.draw_centered_text(self, Rect2(origin + Vector2(fitted.position), Vector2(fitted.size)), text, color)


## Le clic de la souris part à l'appui ; celui du doigt, quand il se lève (T30).
func _on_gui_input(event: InputEvent) -> void:
	if _touch.handle(event) or TouchGesture.is_emulated(event):
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()


func _on_mouse_entered() -> void:
	_hover = true
	queue_redraw()
	if lift_on_hover:
		_lift_to(AnimationSettings.HOVER_LIFT_PIXELS)
	hovered.emit(self)


func _on_mouse_exited() -> void:
	_hover = false
	queue_redraw()
	_lift_to(0)


## De combien de pixels la carte est soulevée (survol).
func lift() -> int:
	return _lift


## La carte monte (ou redescend) jusqu'à cette hauteur, pixel par pixel.
func _lift_to(pixels: int) -> void:
	if _lift_tween != null:
		_lift_tween.kill()
		_lift_tween = null
	var duration: float = AnimationSettings.HOVER_LIFT_SECONDS * AnimationSettings.TIME_SCALE
	if lift_queue != null:
		duration = lift_queue.seconds(AnimationSettings.HOVER_LIFT_SECONDS)
	if duration <= 0.0 or not is_inside_tree():
		_set_lift(pixels)
		return
	_lift_tween = create_tween()
	_lift_tween.tween_method(_set_lift, _lift, pixels, duration).set_ease(Tween.EASE_OUT)


func _set_lift(pixels: int) -> void:
	if _lift != pixels:
		_lift = pixels
		queue_redraw()
