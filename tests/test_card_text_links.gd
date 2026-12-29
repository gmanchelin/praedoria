extends GutTest
## T22 : les textes des commandants et le glossaire au survol.
## - Un commandant montre toujours l'effet de la ligne de front, puis celui de la ligne arrière, chacun
##   après le nom de sa ligne : celui de la ligne où il se tient en blanc, l'autre en gris.
## - Le texte complet d'une carte ne contient plus les traits de sa race ni le lore de son allégeance :
##   dans la ligne du type, la race et l'allégeance sont des liens (bleus, soulignés d'un pixel, plus clairs
##   au survol) ; les survoler ouvre une petite fenêtre, dans l'écran, jamais sous la souris, ni sur la
##   ligne du type, ni par-dessus le menu. Pour Godot, ce ne sont pas des liens : pas de main au pointeur.

const SEED: int = 7
const BATRACHIANS: int = 0
const BIRDS: int = 1
const PALETTE_PATH: String = "res://docs/art/praedoria.gpl"
const COLOR_TAG: String = "\\[color=#([0-9a-f]{6})\\]([^\\[]*)\\[/color\\]"

var glossary: CardGlossary
var fixture: MatchFixture
var screen: MatchScreen


func before_all() -> void:
	var factory := MatchFactory.new()
	assert_not_null(factory.create_poc(SEED), ", ".join(factory.errors))
	glossary = CardGlossary.new()
	glossary.set_data(factory.traits, factory.races, factory.allegiances)


func before_each() -> void:
	fixture = MatchFixture.new()
	screen = null


# --- Commandants ---------------------------------------------------------------------------------------


## Chaque commandant de data/, sur l'une ou l'autre ligne : la ligne de front d'abord, la ligne arrière
## ensuite, chaque effet après le nom de sa ligne.
func test_every_commander_shows_the_front_line_effect_before_the_back_line_effect() -> void:
	for data: CommanderData in _commanders():
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			var text: String = CardText.plain(CardText.of_commander(Commander.new(data), line))
			var front: int = text.find("Ligne de front : %s" % data.effect_text_on(Board.Line.FRONT))
			var back: int = text.find("Ligne arrière : %s" % data.effect_text_on(Board.Line.BACK))
			assert_gt(front, -1, "%s : l'effet de front, après le nom de sa ligne" % data.id)
			assert_gt(back, front, "%s, en %s : la ligne arrière après la ligne de front" % [data.id, line])


## Les couleurs écrites dans le texte : blanc pour la ligne où se tient le commandant, gris pour l'autre.
func test_the_effect_of_the_commander_line_is_white_and_the_other_grey() -> void:
	for data: CommanderData in _commanders():
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			var bbcode: String = CardText.of_commander(Commander.new(data), line)
			var front: Color = _color_of(bbcode, "Ligne de front : %s" % data.effect_text_on(Board.Line.FRONT))
			var back: Color = _color_of(bbcode, "Ligne arrière : %s" % data.effect_text_on(Board.Line.BACK))
			var label: String = "%s en %s" % [data.id, CardText.LINE_NAMES[line]]
			assert_eq(front, PixelTheme.TEXT if line == Board.Line.FRONT else PixelTheme.TEXT_MUTED, label)
			assert_eq(back, PixelTheme.TEXT if line == Board.Line.BACK else PixelTheme.TEXT_MUTED, label)


## Dans le panneau de droite, l'effet blanc se voit en entier sans défiler, même en second (le commandant
## arrière) : la boîte s'ouvre défilée juste assez, pour chaque commandant, sur l'une ou l'autre ligne,
## engagé ou non. Avant chacun, un texte court : la boîte grandit en le montrant. Le panneau écrit en
## blanc l'effet de la ligne de son emplacement, en gris l'autre.
func test_the_white_effect_of_every_commander_is_shown_whole_in_the_right_panel() -> void:
	_start_screen()
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var birds: PlayerState = screen.game.state.players[BIRDS]
	for data: CommanderData in _commanders():
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for tapped: bool in [false, true]:
				var commander := Commander.new(data)
				commander.tapped = tapped
				if line == Board.Line.FRONT:
					birds.front_commander = commander
				else:
					birds.back_commander = commander
				screen.cancel_selection()
				screen.side_panel().show_text_only("Un texte court.")
				await wait_process_frames(2)
				var view: CardView = screen.board_half(BIRDS).commander_view(line)
				view.hovered.emit(view)
				await wait_process_frames(2)
				var label: String = "%s en %s%s" % [data.id, CardText.LINE_NAMES[line], ", engagé" if tapped else ""]
				var lines: Vector2i = _lines_of(box, CardText.commander_line_text(data, line))
				var top: int = roundi(box.label.get_v_scroll_bar().value) / PixelTheme.LINE_HEIGHT
				assert_gte(lines.x, top, "%s : son début se voit" % label)
				assert_lt(lines.y, top + box.shown_lines(), "%s : sa fin se voit" % label)
				assert_eq(box.shown_lines(), floori(box.label.size.y / PixelTheme.LINE_HEIGHT), label)
				for effect_line: Board.Line in CardText.COMMANDER_LINES:
					var color: Color = _color_of(box.bbcode(), CardText.commander_line_text(data, effect_line))
					var expected: Color = PixelTheme.TEXT if effect_line == line else PixelTheme.TEXT_MUTED
					assert_eq(color, expected, "%s : la couleur de sa %s dans le panneau" % [label, CardText.LINE_NAMES[effect_line]])


## Le joueur qui fait défiler le texte d'un commandant garde sa lecture tant que le texte ne change pas.
func test_the_player_keeps_reading_the_commander_text_where_he_scrolled() -> void:
	_start_screen()
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var view: CardView = screen.board_half(BIRDS).commander_view(Board.Line.BACK)
	view.hovered.emit(view)
	await wait_process_frames(2)
	assert_gt(box.label.get_v_scroll_bar().value, 0.0, "le commandant arrière : le texte s'ouvre défilé")
	box.scroll_lines(-TextBox.SCROLL_LINES)
	var reading: float = box.label.get_v_scroll_bar().value
	screen.cancel_selection()
	await wait_process_frames(2)
	assert_eq(box.label.get_v_scroll_bar().value, reading)


## Un commandant engagé le dit toujours, avant ses effets.
func test_a_tapped_commander_still_says_so_before_its_effects() -> void:
	var commander := Commander.new(_commanders()[0])
	commander.tapped = true
	var text: String = CardText.plain(CardText.of_commander(commander, Board.Line.BACK))
	assert_lt(text.find(CardText.TAPPED_COMMANDER_WORD), text.find("Ligne de front : "))


# --- Le texte complet d'une carte ---------------------------------------------------------------------


## Ni les traits de sa race, ni le lore de son allégeance ; ses propres traits, toujours.
func test_the_full_text_of_every_card_leaves_out_its_race_traits_and_allegiance_lore() -> void:
	for data: CardData in _cards_and_tokens():
		var text: String = CardText.plain(CardText.of_card(fixture.game, CardInstance.new(data), glossary, false))
		for trait_name: String in glossary.race_traits(data.race):
			if not data.traits.has(trait_name):
				assert_false(text.contains(glossary.trait_effect(trait_name)), "%s : pas le trait de sa race" % data.id)
		assert_false(text.contains(CardGlossary.RACE_TRAITS_TEXT), data.id)
		if data.allegiance != "":
			assert_false(text.contains(glossary.allegiance_lore(data.allegiance)), "%s : pas de lore" % data.id)
		for trait_name: String in data.traits:
			assert_string_contains(text, "%s : %s" % [trait_name, glossary.trait_effect(trait_name)], data.id)


## En jeu, l'effet de ses statuts reste dans le texte.
func test_the_full_text_still_explains_the_statuses() -> void:
	var frog := fixture.put_card(fixture.first, "crapaud_a_peau_toxique", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.hemorrhaging = true
	var text: String = CardText.plain(CardText.of_card(fixture.game, frog, glossary, true))
	assert_string_contains(text, "Empoisonnée : %s" % glossary.trait_effect(CardIds.POISONED_STATUS))
	assert_string_contains(text, "Hémorragie : %s" % glossary.trait_effect(CardIds.HEMORRHAGE_STATUS))
	assert_false(text.contains(glossary.allegiance_lore("Pacifistes")))


## La ligne du type : la race et l'allégeance sont des liens, dans la couleur des liens ; le reste est gris.
func test_the_race_and_the_allegiance_are_links_in_the_kind_line() -> void:
	var bbcode: String = CardText.kind_line(CardInstance.new(fixture.card("grenouille_sentinelle")), glossary)
	assert_eq(CardText.plain(bbcode), "Créature · Batracien – Pacifistes")
	assert_string_contains(bbcode, "[url=%s]" % CardText.RACE_LINK)
	assert_string_contains(bbcode, "[url=%s]" % CardText.ALLEGIANCE_LINK)
	assert_eq(_color_of(bbcode, "Batracien"), PixelTheme.LINK)
	assert_eq(_color_of(bbcode, "Pacifistes"), PixelTheme.LINK)
	assert_string_starts_with(bbcode, "[color=#%s]Créature" % PixelTheme.TEXT_MUTED.to_html(false))


## Un nom que le glossaire ne décrit pas reste en gris, sans lien.
func test_a_name_the_glossary_does_not_describe_is_plain() -> void:
	var empty := CardGlossary.new()
	var bbcode: String = CardText.kind_line(CardInstance.new(fixture.card("grenouille_sentinelle")), empty)
	assert_false(bbcode.contains("[url="), bbcode)
	assert_eq(CardText.plain(bbcode), "Créature · Batracien – Pacifistes")


## Ce que montre chaque lien : les traits de la race, avec leur effet ; le lore de l'allégeance.
func test_each_link_shows_its_glossary_entry() -> void:
	var race: String = CardText.plain(CardText.of_link(CardText.RACE_LINK, "Oiseau", glossary))
	assert_eq(race, "Oiseau\n%s\n%s : %s" % [CardGlossary.RACE_TRAITS_TEXT, CardIds.FLYING_TRAIT, glossary.trait_effect(CardIds.FLYING_TRAIT)])
	var baby: String = CardText.plain(CardText.of_link(CardText.RACE_LINK, "Bébé Batracien", glossary))
	assert_eq(baby, "Bébé Batracien\n%s" % CardGlossary.NO_RACE_TRAIT_TEXT)
	var lore: String = CardText.plain(CardText.of_link(CardText.ALLEGIANCE_LINK, "Pacifistes", glossary))
	assert_eq(lore, "Pacifistes\n%s" % glossary.allegiance_lore("Pacifistes"))


# --- Les couleurs des liens ------------------------------------------------------------------------------


## Les liens se distinguent du texte (blanc, gris, or des titres, rouge des statuts) et s'éclaircissent au
## survol, le nom comme son trait ; toutes ces couleurs viennent de la palette.
func test_the_link_colors_stand_out_and_brighten_on_hover() -> void:
	for taken: Color in [PixelTheme.TEXT, PixelTheme.TEXT_MUTED, PixelTheme.GOLD, PixelTheme.RED]:
		assert_ne(PixelTheme.LINK, taken)
		assert_ne(PixelTheme.LINK_HOVER, taken)
	assert_gt(PixelTheme.LINK_HOVER.get_luminance(), PixelTheme.LINK.get_luminance(), "le nom s'éclaircit")
	assert_gt(PixelTheme.LINK_UNDERLINE_HOVER.get_luminance(), PixelTheme.LINK_UNDERLINE.get_luminance(), "son trait aussi")
	var palette: Dictionary[int, bool] = _palette()
	for color: Color in [PixelTheme.LINK, PixelTheme.LINK_HOVER, PixelTheme.LINK_UNDERLINE, PixelTheme.LINK_UNDERLINE_HOVER]:
		assert_true(palette.has((color.r8 << 16) | (color.g8 << 8) | color.b8), "%s dans la palette" % color.to_html(false))
		assert_eq(color.a8, 255)


# --- Les liens dans la boîte de texte ---------------------------------------------------------------------


## Chaque lien est souligné d'un pixel, sur la dernière rangée de sa ligne, sur la largeur de ses lettres,
## à pixels entiers ; au survol, le trait et le nom s'éclaircissent, l'autre lien ne bouge pas.
func test_each_link_is_underlined_by_one_pixel_and_brightens_when_hovered() -> void:
	var box: TextBox = await _box_with_card("grenouille_sentinelle")
	var links: TextLinks = box.links()
	var race: TextLinks.Piece = _piece(links, CardText.RACE_LINK)
	var allegiance: TextLinks.Piece = _piece(links, CardText.ALLEGIANCE_LINK)
	assert_eq(race.text, "Batracien")
	var underline: Rect2i = links.underline_rect(race)
	assert_eq(underline.size.y, 1, "un pixel de haut")
	assert_eq(underline.position.y, links.shown_rect(race).position.y + PixelTheme.LINE_HEIGHT - 1, "la dernière rangée de la ligne")
	assert_eq(underline.size.x, roundi(PixelTheme.text_width("Batracien")) - TextLinks.LETTER_SPACING, "de la première lettre à la dernière")
	assert_eq(underline.position.x, roundi(PixelTheme.text_width("Créature · ")), "sous le nom")
	assert_eq(links.underline_color(race), PixelTheme.LINK_UNDERLINE)
	assert_eq(links.text_color(race), PixelTheme.LINK)
	links.hover_at(Vector2(links.shown_rect(race).get_center()))
	assert_eq(links.hovered_link(), CardText.RACE_LINK)
	assert_eq(links.underline_color(race), PixelTheme.LINK_UNDERLINE_HOVER)
	assert_eq(links.text_color(race), PixelTheme.LINK_HOVER)
	assert_eq(links.underline_color(allegiance), PixelTheme.LINK_UNDERLINE, "l'autre lien reste au repos")


## Survoler la race montre ses traits ; survoler l'allégeance, son lore ; la fenêtre se ferme quand la
## souris s'en va (le survol passe par les mouvements de souris que reçoit le texte).
func test_hovering_the_race_and_the_allegiance_opens_their_window() -> void:
	_start_screen()
	var frog: CardView = _hovered_slot("grenouille_sentinelle")
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var popup: GlossaryPopup = screen.side_panel().glossary_popup()
	assert_false(popup.visible, "rien tant que la souris est sur la carte")
	_move_mouse(box, _piece(box.links(), CardText.RACE_LINK))
	assert_true(popup.visible, "la race survolée")
	assert_string_contains(popup.text(), glossary.trait_effect("Batramorphose"))
	_move_mouse(box, _piece(box.links(), CardText.ALLEGIANCE_LINK))
	assert_true(popup.visible)
	assert_string_contains(popup.text(), glossary.allegiance_lore("Pacifistes"))
	assert_false(popup.text().contains("Batramorphose"), "une seule fenêtre : celle du nom survolé")
	box.label.gui_input.emit(_motion(Vector2(1, 1)))
	assert_false(popup.visible, "la souris a quitté le nom")
	_move_mouse(box, _piece(box.links(), CardText.RACE_LINK))
	box.label.mouse_exited.emit()
	assert_false(popup.visible, "la souris a quitté le texte")
	assert_same(screen.side_panel().zoom().card, frog.card, "la carte reste en grand")


## Le survol marche pendant le tour de l'IA et les animations : le texte se remontre sans fermer la
## fenêtre du nom qui reste sous la souris.
func test_the_window_stays_open_while_the_same_text_is_shown_again() -> void:
	_start_screen()
	_hovered_slot("grenouille_sentinelle")
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	_move_mouse(box, _piece(box.links(), CardText.ALLEGIANCE_LINK))
	screen.cancel_selection()
	assert_true(screen.side_panel().glossary_popup().visible)


## Pour Godot, les noms ne sont pas des liens : le pointeur reste la flèche, rien ne promet un clic.
func test_the_pointer_stays_an_arrow_over_the_names() -> void:
	var box: TextBox = await _box_with_card("grenouille_sentinelle")
	assert_false(box.label.text.contains("[url"), "le texte n'a plus de balise de lien")
	assert_eq(box.links().pieces().size(), 2, "les deux noms restent soulignés et survolables")
	for piece: TextLinks.Piece in box.links().pieces():
		var center := Vector2(box.links().shown_rect(piece).get_center())
		assert_eq(box.label.get_cursor_shape(center), Control.CURSOR_ARROW, piece.text)


## Une allégeance coupée sur la ligne suivante (« Créature · Oiseau – » / « Armée des prédateurs ») : la
## fenêtre se pose au-dessus de toute la ligne du type, sans cacher la race.
func test_the_window_never_covers_the_kind_line() -> void:
	_start_screen()
	_hovered_slot("faucon_pelerin")
	await wait_process_frames(2)
	var box: TextBox = screen.side_panel().text_box()
	var links: TextLinks = box.links()
	var race: TextLinks.Piece = _piece(links, CardText.RACE_LINK)
	var allegiance: TextLinks.Piece = _piece(links, CardText.ALLEGIANCE_LINK)
	assert_gt(allegiance.rect.position.y, race.rect.position.y, "l'allégeance commence la ligne suivante")
	var origin := Vector2i(box.label.get_global_rect().position)
	var kind_top: int = origin.y + links.shown_rect(race).position.y
	for piece: TextLinks.Piece in [race, allegiance]:
		_move_mouse(box, piece)
		var rect: Rect2i = screen.side_panel().glossary_popup().screen_rect()
		assert_eq(rect.end.y, kind_top, "%s : la fenêtre finit au-dessus de la ligne du type" % piece.text)
		for other: TextLinks.Piece in [race, allegiance]:
			assert_false(rect.intersects(Rect2i(origin + links.shown_rect(other).position, other.rect.size)), other.text)


## La fenêtre se dessine dans le panneau de droite : sous le menu, l'écran d'avant-combat et la transition,
## que l'écran pose après lui ; Échap sous une souris restée sur le nom ne la laisse pas par-dessus le menu.
func test_the_window_is_drawn_below_what_covers_the_whole_screen() -> void:
	_start_screen()
	var panel: SidePanel = screen.side_panel()
	var popup: GlossaryPopup = panel.glossary_popup()
	assert_false(popup.top_level, "pas par-dessus tout l'écran")
	assert_same(panel.get_child(panel.get_child_count() - 1), popup, "par-dessus le reste du panneau")
	var menu: Control = screen.get("_menu_panel")
	for cover: Control in [menu, screen.pre_combat_screen(), screen.screen_transition()]:
		assert_gt(cover.get_index(), panel.get_index(), "%s se dessine par-dessus" % cover.get_class())
		assert_same(cover.get_parent(), panel.get_parent())


## Une ligne cachée par le défilement n'a ni lien souligné ni fenêtre ; le texte qui défile sous la
## souris ferme la fenêtre de son nom.
func test_a_link_scrolled_out_of_view_opens_nothing() -> void:
	var box: TextBox = await _box_with_card("grenouille_sentinelle", 30)
	var links: TextLinks = box.links()
	var race: TextLinks.Piece = _piece(links, CardText.RACE_LINK)
	var where := Vector2(links.shown_rect(race).get_center())
	var opened: Array[String] = []
	links.hovered.connect(func(link: String, _name: String, _anchor: Rect2, _mouse: Vector2) -> void: opened.append(link))
	links.hover_at(where)
	assert_eq(opened, [CardText.RACE_LINK] as Array[String])
	var closed: Array[int] = [0]
	links.left.connect(func() -> void: closed[0] += 1)
	box.scroll_lines(2)
	assert_false(links.is_shown(race), "la ligne du type est cachée")
	assert_eq(closed[0], 1, "le texte a défilé sous la souris")
	assert_eq(links.hovered_link(), "")
	links.hover_at(Vector2(where.x, -5.0))
	assert_eq(links.hovered_link(), "", "au-dessus du texte, rien")
	assert_eq(opened.size(), 1)


## La fenêtre reste dans l'écran, à pixels entiers, et jamais sous la souris, la souris à chaque coin.
func test_the_window_stays_inside_the_screen_and_off_the_mouse_at_every_corner() -> void:
	var screen_rect := Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE)
	var box_size := Vector2i(ScreenLayout.GLOSSARY_POPUP_TEXT_WIDTH + 6, 94)
	var last: Vector2i = ScreenLayout.SCREEN_SIZE - Vector2i.ONE
	for mouse: Vector2i in [Vector2i.ZERO, Vector2i(last.x, 0), Vector2i(0, last.y), last, ScreenLayout.SCREEN_SIZE / 2]:
		var anchor := Rect2i(clampi(mouse.x - 20, 0, last.x - 40), mouse.y - mouse.y % PixelTheme.LINE_HEIGHT, 40, PixelTheme.LINE_HEIGHT)
		var rect: Rect2i = GlossaryPopup.placed_rect(box_size, anchor, mouse)
		assert_true(screen_rect.encloses(rect), "souris en %s : %s dans l'écran" % [mouse, rect])
		assert_false(rect.has_point(mouse), "souris en %s : la fenêtre n'est pas dessous" % mouse)
		assert_eq(rect.size, box_size)


## Ouverte près d'un nom du panneau de droite, elle se pose au-dessus de sa ligne, à pixels entiers, sans
## la cacher ; elle ne prend ni les clics ni la molette.
func test_the_window_opens_above_the_hovered_line_and_lets_the_mouse_through() -> void:
	var popup := GlossaryPopup.new()
	add_child_autofree(popup)
	var anchor := Rect2(537.0, 195.0, 46.0, 11.0)
	popup.open(CardText.of_link(CardText.ALLEGIANCE_LINK, "Pacifistes", glossary), anchor, Vector2(560.5, 200.5))
	var rect: Rect2i = popup.screen_rect()
	assert_eq(Vector2(rect.position), popup.global_position, "à pixels entiers")
	assert_eq(rect.end.y, int(anchor.position.y), "juste au-dessus de la ligne du nom")
	assert_lte(rect.size.x, ScreenLayout.GLOSSARY_POPUP_TEXT_WIDTH + 2 * SidePanel.BOX_MARGIN)
	assert_true(Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE).encloses(rect))
	assert_eq(popup.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	for child: Node in popup.get_children():
		assert_eq((child as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s laisse passer la souris" % child.name)


# --- Outils ------------------------------------------------------------------------------------------------


## Une boîte de texte de la taille de celle du panneau de droite, avec le texte complet de cette carte,
## et `extra_lines` lignes de plus pour la faire défiler.
func _box_with_card(id: String, extra_lines: int = 0) -> TextBox:
	var root := Control.new()
	root.theme = PixelTheme.theme()
	add_child_autofree(root)
	var box := TextBox.new()
	root.add_child(box)
	box.size = Vector2(ScreenLayout.CARD_TEXT_BOX.size)
	var text: String = CardText.of_card(fixture.game, CardInstance.new(fixture.card(id)), glossary, false)
	for index: int in extra_lines:
		text += "\nLigne %d." % index
	box.set_text(text)
	await wait_process_frames(2)
	return box


func _start_screen() -> void:
	screen = (load("res://src/ui/main.tscn") as PackedScene).instantiate() as MatchScreen
	screen.ai_player_index = MatchScreen.NO_AI
	screen.log_directory = ""
	screen.animation_time_scale = 0.0
	screen.settings_path = ""
	add_child_autofree(screen)
	screen.start_new_match(SEED)
	screen.launch_combat()


## Une créature posée sur le plateau des Batraciens, survolée : le panneau de droite montre son texte.
func _hovered_slot(id: String) -> CardView:
	var batrachians: PlayerState = screen.game.state.players[BATRACHIANS]
	var existing: CardInstance = batrachians.board.entity_at(Board.Line.FRONT, 0)
	if existing != null:
		batrachians.board.remove(existing)
	batrachians.board.place(CardInstance.new(fixture.card(id)), Board.Line.FRONT, 0)
	screen.cancel_selection()
	var view: CardView = screen.slot_view(BATRACHIANS, Board.Line.FRONT, 0)
	view.hovered.emit(view)
	return view


## La souris passe au milieu de ce morceau de lien, dans le texte de la boîte.
func _move_mouse(box: TextBox, piece: TextLinks.Piece) -> void:
	box.label.gui_input.emit(_motion(Vector2(box.links().shown_rect(piece).get_center())))


static func _motion(point: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	return motion


func _piece(links: TextLinks, link: String) -> TextLinks.Piece:
	for piece: TextLinks.Piece in links.pieces():
		if piece.link == link:
			return piece
	fail_test("aucun lien « %s »" % link)
	return null


## Les lignes (première, dernière) d'un passage du texte de la boîte, tel que le lit le joueur.
static func _lines_of(box: TextBox, passage: String) -> Vector2i:
	var start: int = box.plain_text().find(passage)
	return Vector2i(box.label.get_character_line(start), box.label.get_character_line(start + passage.length() - 1))


## La couleur du texte BBCode entre [color] et [/color] qui contient `text`.
static func _color_of(bbcode: String, text: String) -> Color:
	var pattern := RegEx.new()
	pattern.compile(COLOR_TAG)
	for found: RegExMatch in pattern.search_all(bbcode):
		if found.get_string(2).contains(text):
			return Color.html(found.get_string(1))
	return Color.TRANSPARENT


static func _commanders() -> Array[CommanderData]:
	return MatchFixture.commanders()


static func _cards_and_tokens() -> Array[CardData]:
	var cards: Array[CardData] = []
	for path: String in MatchFixture.DECK_PATHS:
		cards.append_array(CardLoader.new().load_file(path))
	cards.append_array(TokenLoader.new().load_file(MatchFixture.TOKENS_PATH))
	return cards


static func _palette() -> Dictionary[int, bool]:
	var colors: Dictionary[int, bool] = {}
	for line: String in FileAccess.get_file_as_string(PALETTE_PATH).split("\n"):
		var fields: PackedStringArray = line.replace("\t", " ").strip_edges().split(" ", false)
		if fields.size() < 3 or not (fields[0].is_valid_int() and fields[1].is_valid_int() and fields[2].is_valid_int()):
			continue
		colors[(fields[0].to_int() << 16) | (fields[1].to_int() << 8) | fields[2].to_int()] = true
	return colors
