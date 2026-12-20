extends GutTest
## T21 : les cartes suivent l'anatomie de la bible (docs/ART.md section 6). Sur la mini-carte : le coût en
## haut à gauche, les PV en haut à droite, la vignette au centre, l'Attaque, la Défense et la Portée dans
## le bandeau du bas. Sur la carte zoomée : le coût en haut à gauche, les PV en haut à droite, le nom entre
## les deux, la grande illustration, le type et la race (sur deux lignes s'il le faut), l'Attaque et la
## Défense dans un cartouche en bas à gauche, la Portée dans un cartouche en bas à droite. Un sort n'a pas
## de stats, un artéfact n'a que sa Défense et ses PV, un jeton n'a pas de coût, un commandant n'a ni coût
## ni stats. Chaque genre se vérifie dans ScreenLayout et dans ce que dessinent les deux vues.

const SEED: int = 42
## Plus long que tout type et toute race des CSV : il passe forcément sur deux lignes.
const LONG_RACE: String = "Grand Batracien des Marais Profonds"
const LONG_TYPE: String = "Artéfact technologique ancestral"

var glossary: CardGlossary
var fixture: MatchFixture


func before_all() -> void:
	var factory := MatchFactory.new()
	assert_not_null(factory.create_poc(SEED), ", ".join(factory.errors))
	glossary = CardGlossary.new()
	glossary.set_data(factory.traits, factory.races, factory.allegiances)


func before_each() -> void:
	fixture = MatchFixture.new()
	ImageLibrary.root = ImageLibrary.DEFAULT_ROOT
	ImageLibrary.clear_cache()


func after_each() -> void:
	ImageLibrary.clear_cache()


# --- Chaque genre, sur les deux cartes ---------------------------------------------------------------------


func test_a_creature_has_every_cell_where_the_bible_puts_it() -> void:
	var mini: CardView = _mini("buse_chasseresse")
	assert_eq(mini.cells(), {
		"cout": ScreenLayout.MINI_COST, "attaque": ScreenLayout.MINI_ATTACK, "defense": ScreenLayout.MINI_DEFENSE,
		"pv": ScreenLayout.MINI_HP, "portee": ScreenLayout.MINI_RANGE,
	} as Dictionary[String, Rect2i])
	_assert_mini_anatomy(mini)
	var big: BigCardView = _big("buse_chasseresse")
	assert_eq(big.kind(), ScreenLayout.CardKind.CARD)
	assert_eq(big.top_cells(), {"cout": ScreenLayout.BIG_COST, "pv": ScreenLayout.BIG_HP} as Dictionary[String, Rect2i])
	var cartouches: Array[Dictionary] = big.cartouches()
	assert_eq(cartouches.size(), 2)
	assert_eq(cartouches[0]["stats"], [CardFace.Stat.ATTACK, CardFace.Stat.DEFENSE] as Array[CardFace.Stat], "en bas à gauche : Attaque et Défense")
	assert_true(cartouches[0]["double"])
	assert_eq(cartouches[1]["stats"], [CardFace.Stat.RANGE] as Array[CardFace.Stat], "en bas à droite : la Portée")
	assert_false(cartouches[1]["double"])
	_assert_big_anatomy(big)


func test_an_artifact_shows_only_its_defense_and_hp() -> void:
	var mini: CardView = _mini("nid_de_guet")
	assert_eq(mini.cells(), {
		"cout": ScreenLayout.MINI_COST, "defense": ScreenLayout.MINI_DEFENSE, "pv": ScreenLayout.MINI_HP,
	} as Dictionary[String, Rect2i])
	_assert_mini_anatomy(mini)
	var big: BigCardView = _big("nid_de_guet")
	assert_eq(big.top_cells(), {"cout": ScreenLayout.BIG_COST, "pv": ScreenLayout.BIG_HP} as Dictionary[String, Rect2i])
	var cartouches: Array[Dictionary] = big.cartouches()
	assert_eq(cartouches.size(), 1, "un seul cartouche")
	assert_eq(cartouches[0]["stats"], [CardFace.Stat.DEFENSE] as Array[CardFace.Stat])
	assert_false(cartouches[0]["double"], "simple, à gauche")
	assert_eq(cartouches[0]["rect"], ScreenLayout.big_cartouche(false, false, big.is_two_lines()))
	_assert_big_anatomy(big)


func test_a_spell_has_its_cost_and_no_stats() -> void:
	var mini: CardView = _mini("serres_lacerantes")
	assert_eq(mini.cells(), {"cout": ScreenLayout.MINI_COST} as Dictionary[String, Rect2i])
	_assert_mini_anatomy(mini)
	var big: BigCardView = _big("serres_lacerantes")
	assert_eq(big.kind(), ScreenLayout.CardKind.SPELL)
	assert_eq(big.top_cells(), {"cout": ScreenLayout.BIG_COST} as Dictionary[String, Rect2i])
	assert_eq(big.cartouches(), [] as Array[Dictionary], "pas de cartouche")
	assert_eq(_line_rect(big.name_line()), ScreenLayout.big_name_text(ScreenLayout.CardKind.SPELL), "le nom jusqu'au bord droit")
	_assert_big_anatomy(big)
	await _drawn([mini, big])
	_assert_requested("interface/carte_mini_oiseaux_sort.png")
	_assert_requested("interface/carte_zoom_oiseaux_sort.png")


func test_a_token_has_the_neutral_frame_its_stats_and_no_cost() -> void:
	var tadpole: CardInstance = fixture.tadpole(fixture.first, Board.Line.FRONT, 0)
	var mini := _mini_view()
	mini.show_card(fixture.game, tadpole, fixture.game.owner_index_of(tadpole), true)
	assert_eq(mini.cells(), {
		"attaque": ScreenLayout.MINI_ATTACK, "defense": ScreenLayout.MINI_DEFENSE, "pv": ScreenLayout.MINI_HP,
		"portee": ScreenLayout.MINI_RANGE,
	} as Dictionary[String, Rect2i], "pas de coût")
	_assert_mini_anatomy(mini)
	var big := _big_view()
	big.show_card(fixture.game, tadpole, fixture.game.owner_index_of(tadpole), true)
	assert_eq(big.kind(), ScreenLayout.CardKind.TOKEN)
	assert_eq(big.top_cells(), {"pv": ScreenLayout.BIG_HP} as Dictionary[String, Rect2i])
	assert_eq(big.cartouches().size(), 2)
	assert_eq(_line_rect(big.name_line()), ScreenLayout.big_name_text(ScreenLayout.CardKind.TOKEN), "le nom depuis le bord gauche")
	_assert_big_anatomy(big)
	await _drawn([mini, big])
	_assert_requested("interface/carte_mini_neutre.png")
	_assert_requested("interface/carte_zoom_neutre_2lignes.png", "« Jeton · Bébé Batracien » tient sur deux lignes")


## Un commandant a son propre cadre (une couronne, un liseré doré) : ni coût, ni PV, ni stats ; son nom
## dans tout le bandeau, son titre dans celui du type.
func test_a_commander_has_its_own_frame_and_no_cell() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	var commander: Commander = with_commanders.first.commander_on(Board.Line.FRONT)
	var mini := _mini_view()
	mini.show_commander(commander, Board.Line.FRONT, MatchFixture.FIRST_PLAYER)
	assert_eq(mini.cells(), {} as Dictionary[String, Rect2i])
	var big := _big_view()
	big.show_commander(commander, Board.Line.FRONT, MatchFixture.FIRST_PLAYER)
	assert_eq(big.kind(), ScreenLayout.CardKind.COMMANDER)
	assert_eq(big.top_cells(), {} as Dictionary[String, Rect2i], "pas de coût ni de PV")
	assert_eq(big.cartouches(), [] as Array[Dictionary])
	var parts: PackedStringArray = commander.data.display_name.split(", ")
	assert_eq(big.name_text(), parts[0])
	assert_eq(big.type_text().replace("\n", " "), parts[1])
	assert_eq(_line_rect(big.name_line()), ScreenLayout.big_name_text(ScreenLayout.CardKind.COMMANDER))
	_assert_big_anatomy(big)
	await _drawn([mini, big])
	var people: String = ImageLibrary.people_of_player(MatchFixture.FIRST_PLAYER)
	_assert_requested("interface/carte_mini_%s_commandant.png" % people)
	_assert_requested("interface/carte_zoom_%s_commandant%s.png" % [people, "_2lignes" if big.is_two_lines() else ""])


## Tous les commandants du POC : leur titre tient dans le bandeau du type sans défiler, coupé entre ses
## mots s'il le faut.
func test_every_commander_title_fits_its_type_band() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	for player: PlayerState in [with_commanders.first, with_commanders.second]:
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			var commander: Commander = player.commander_on(line)
			var big := _big_view()
			big.show_commander(commander, line, with_commanders.game.state.players.find(player))
			_assert_type_lines_fit(big, commander.data.display_name)


# --- Le type et la race ------------------------------------------------------------------------------------


## Le type et la race de chaque carte des CSV et du jeton tiennent sans défiler : sur une ligne (« type ·
## race ») ou sur deux, sans chevaucher le nom, l'illustration ni la plaque du bas.
func test_every_type_and_race_of_the_csvs_fits_without_overlap() -> void:
	var two_lines: int = 0
	var tokens: Array[CardData] = TokenLoader.new().load_file(MatchFixture.TOKENS_PATH)
	for data: CardData in _cards_and_tokens():
		var shown := CardInstance.new(data)
		shown.is_token = tokens.any(func(token: CardData) -> bool: return token.id == data.id)
		var big := _big_view()
		big.show_card(fixture.game, shown, 0, false)
		_assert_type_lines_fit(big, data.id)
		var lines: Array[String] = big.type_lines()
		var parts: Array[String] = CardText.type_and_race(shown)
		for part: String in parts:
			if part == "":
				continue
			assert_true(big.type_text().replace("\n", " ").replace(CardText.SEPARATOR, " ").contains(part), "%s : %s" % [data.id, part])
		if lines.size() > 1:
			two_lines += 1
	assert_gt(two_lines, 0, "au moins une carte des CSV a son type sur deux lignes (le Têtard)")


## Un type et une race plus longs que tout ce qu'ont les CSV passent sur deux lignes : la fenêtre de
## l'illustration et la plaque du bas raccourcissent, l'illustration est rognée par le bas, jamais réduite.
func test_a_long_type_and_race_wrap_on_two_lines_without_overlap() -> void:
	var data: CardData = MatchFixture.creature(2, 1, 3, 1, LONG_RACE)
	data.cost = 3
	var big := _big_view()
	big.show_card(fixture.game, CardInstance.new(data), 0, false)
	assert_true(big.is_two_lines())
	assert_eq(big.type_lines(), ["Créature", LONG_RACE] as Array[String])
	assert_eq(big.art_rect(), ScreenLayout.big_art(true))
	assert_eq(big.art_source(), Rect2i(0, 0, 112, 92), "le haut de l'image, à sa taille")
	assert_eq(big.art_source().size, big.art_rect().size, "rognée, jamais réduite")
	for cartouche: Dictionary in big.cartouches():
		assert_true(ScreenLayout.big_stats_band(true).encloses(cartouche["rect"]), "les cartouches dans la plaque raccourcie")
	_assert_big_anatomy(big)
	await _drawn([big])
	_assert_requested("interface/carte_zoom_batraciens_2lignes.png")


func test_the_type_band_wraps_type_and_race_by_width() -> void:
	var width: float = BigCardView.type_width()
	assert_eq(width, 108.0, "110 px de ligne, moins le contour du texte")
	assert_eq(CardText.band_lines("Créature", "Batracien", width), ["Créature · Batracien"] as Array[String], "tient sur une ligne")
	assert_eq(CardText.band_lines("Jeton", "Bébé Batracien", width), ["Jeton", "Bébé Batracien"] as Array[String])
	assert_eq(CardText.band_lines("Artéfact technologique", "", width), ["Artéfact", "technologique"] as Array[String], "coupé entre les mots")
	assert_eq(CardText.band_lines(LONG_TYPE, "Oiseau", width), ["Artéfact", "technologique ancestral · Oiseau"] as Array[String], "la fin du type rejoint la race")
	assert_eq(CardText.band_lines("Sort rapide", "", width), ["Sort rapide"] as Array[String])


# --- Le dos, les statuts --------------------------------------------------------------------------------------


## Un seul dos de carte : les deux peuples montrent le même fichier.
func test_both_peoples_show_the_same_back() -> void:
	var views: Array[Control] = []
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var view := _mini_view()
		view.show_back(player_index)
		views.append(view)
	await _drawn(views)
	var backs: Array[String] = []
	for path: String in ImageLibrary.requested_in("interface"):
		if path.get_file().begins_with("carte_dos"):
			backs.append(path.get_file())
	assert_eq(backs, ["carte_dos.png"] as Array[String])


## Les icônes de statut de la mini-carte se posent en bas de la vignette, sans toucher le coût ni les PV,
## dans la zone que les particules protègent.
func test_the_mini_status_icons_sit_inside_their_protected_row() -> void:
	var row: Rect2i = ProtectedArea.card_cells()[2]
	for index: int in 3:
		var icon := Rect2i(ScreenLayout.MINI_STATUS_ORIGIN + Vector2i(index * ScreenLayout.MINI_STATUS_STEP, 0), ScreenLayout.ICON_SIZE)
		assert_true(row.encloses(icon), "icône %d protégée" % index)
		assert_true(ScreenLayout.MINI_ART.encloses(icon), "icône %d sur la vignette" % index)
		assert_false(icon.intersects(ScreenLayout.MINI_COST) or icon.intersects(ScreenLayout.MINI_HP), "icône %d" % index)
	assert_has(ProtectedArea.card_cells(), ScreenLayout.MINI_HP, "les PV sont protégés")
	assert_has(ProtectedArea.card_cells(), ScreenLayout.MINI_COST, "le coût aussi")


## Les marqueurs de la carte zoomée : en bas à gauche de l'illustration, à leur taille (16×16, jamais
## agrandis). À chaque pas de leur cycle, ils restent à la même place et montrent une image entière de leur
## planche, prise sur sa grille de 16 px : l'image du cycle de ce pas, et rien d'autre.
func test_the_zoomed_status_markers_sit_on_the_pixel_grid() -> void:
	var frog: CardInstance = _poisoned_and_bleeding()
	var big := _big_view()
	big.animation_queue = _queue(1.0)
	big.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	var markers: Array[String] = big.status_markers()
	assert_eq(markers.slice(0, 2), [CardFace.POISON_ICON, CardFace.HEMORRHAGE_ICON])
	var marker_size: Vector2i = ScreenLayout.STATUS_MARKER_SIZE
	var places: Array[Rect2i] = []
	for index: int in markers.size():
		places.append(big.status_rect(index))
	var longest: int = 0
	for cycle: Array in AnimationSettings.STATUS_CYCLES.values():
		longest = maxi(longest, cycle.size())
	for step: int in longest:
		for index: int in markers.size():
			var marker: String = markers[index]
			var label: String = "%s, pas %d" % [marker, step]
			var rect: Rect2i = big.status_rect(index)
			var source: Rect2i = big.status_source(marker)
			var cycle: Array = AnimationSettings.STATUS_CYCLES.get(marker, [0])
			var sheet := Rect2i(Vector2i.ZERO, Vector2i(ImageLibrary.status_sheet(marker).get_size()))
			assert_eq(rect, places[index], "%s : il ne bouge pas" % label)
			assert_eq(rect.size, marker_size, "%s : à sa taille" % label)
			assert_eq(source.size, rect.size, "%s : jamais agrandi" % label)
			assert_eq(source.position, Vector2i(int(cycle[step % cycle.size()]) * marker_size.x, 0), "%s : l'image du cycle, sur la grille de la planche" % label)
			assert_true(sheet.encloses(source), "%s : dans sa planche" % label)
			assert_true(big.art_rect().encloses(rect), "%s : sur l'illustration" % label)
			assert_false(rect.intersects(ScreenLayout.BIG_COST) or rect.intersects(ScreenLayout.BIG_HP))
		big._process(AnimationSettings.STATUS_TICK_SECONDS)


## À l'échelle de temps 0 (les tests, les captures), les marqueurs restent sur leur première image et la
## carte ne compte pas le temps.
func test_the_status_markers_stand_still_at_zero_time_scale() -> void:
	var frog: CardInstance = _poisoned_and_bleeding()
	var big := _big_view()
	big.animation_queue = _queue(0.0)
	big.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	assert_false(big.is_processing(), "rien ne compte le temps")
	big._process(10.0)
	assert_eq(big.status_frame(CardFace.POISON_ICON), 0)
	assert_eq(big.status_frame(CardFace.HEMORRHAGE_ICON), 0)


## Le temps qui passe déroule le cycle de chaque marqueur, pas à pas, de façon déterministe ; la même
## carte remontrée continue où elle en est.
func test_the_status_markers_follow_their_cycles() -> void:
	var frog: CardInstance = _poisoned_and_bleeding()
	var big := _big_view()
	big.animation_queue = _queue(1.0)
	big.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	assert_true(big.is_processing(), "un statut animé : la carte compte le temps")
	for marker: String in [CardFace.POISON_ICON, CardFace.HEMORRHAGE_ICON]:
		var cycle: Array = AnimationSettings.STATUS_CYCLES[marker]
		var seen: Array[int] = []
		var view := _big_view()
		view.animation_queue = _queue(1.0)
		view.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
		for step: int in cycle.size():
			seen.append(view.status_frame(marker))
			view._process(AnimationSettings.STATUS_TICK_SECONDS)
		var expected: Array[int] = []
		expected.assign(cycle)
		assert_eq(seen, expected, marker)
		assert_eq(view.status_frame(marker), int(cycle[0]), "%s : le cycle recommence" % marker)
	big._process(AnimationSettings.STATUS_TICK_SECONDS * 2.5)
	var frame: int = big.status_frame(CardFace.POISON_ICON)
	big.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	assert_eq(big.status_frame(CardFace.POISON_ICON), frame, "la même carte remontrée continue")


## La carte ne se redessine que quand l'image d'un marqueur change ; sans statut animé, elle ne compte
## pas le temps.
func test_the_zoomed_card_redraws_only_when_a_marker_changes() -> void:
	var healthy: CardInstance = fixture.put_card(fixture.second, "grenouille_sentinelle", Board.Line.FRONT, 1)
	var calm := _big_view()
	calm.animation_queue = _queue(1.0)
	calm.show_card(fixture.game, healthy, fixture.game.owner_index_of(healthy), true)
	assert_false(calm.is_processing(), "aucun statut animé : rien à compter")
	var frog: CardInstance = _poisoned_and_bleeding()
	var big := _big_view()
	big.animation_queue = _queue(1.0)
	big.show_card(fixture.game, frog, fixture.game.owner_index_of(frog), true)
	big.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var draws: Array[int] = [0]
	big.draw.connect(func() -> void: draws[0] += 1)
	big._process(AnimationSettings.STATUS_TICK_SECONDS * 0.5)
	await get_tree().process_frame
	assert_eq(draws[0], 0, "un demi-pas : rien ne change")
	big._process(AnimationSettings.STATUS_TICK_SECONDS * 0.5)
	await get_tree().process_frame
	# Le premier pas garde l'image 0 du poison et de l'hémorragie (leurs cycles la répètent).
	assert_eq(draws[0], 0, "un pas sur la même image : rien à redessiner")
	big._process(AnimationSettings.STATUS_TICK_SECONDS)
	await get_tree().process_frame
	assert_eq(draws[0], 1, "le poison passe à l'image 1 : un dessin")


# --- Outils -------------------------------------------------------------------------------------------------


## La mini-carte : chaque case dans la carte ; le coût en haut à gauche, les PV en haut à droite, sans se
## toucher ; les stats du bandeau dans le bandeau, de gauche à droite (Attaque, Défense, Portée).
func _assert_mini_anatomy(view: CardView) -> void:
	var card := Rect2i(Vector2i.ZERO, ScreenLayout.CARD_SIZE)
	var cells: Dictionary[String, Rect2i] = view.cells()
	for cell_name: String in cells:
		assert_true(card.encloses(cells[cell_name]), "%s dans la carte" % cell_name)
	if cells.has("cout"):
		assert_lt(cells["cout"].get_center().x, card.get_center().x, "le coût à gauche")
		assert_lt(cells["cout"].get_center().y, ScreenLayout.MINI_ART.get_center().y, "le coût en haut")
	if cells.has("pv"):
		assert_gt(cells["pv"].get_center().x, card.get_center().x, "les PV à droite")
		assert_lt(cells["pv"].get_center().y, ScreenLayout.MINI_ART.get_center().y, "les PV en haut")
	if cells.has("cout") and cells.has("pv"):
		assert_false(cells["cout"].intersects(cells["pv"]))
	var previous_right: int = -1
	for stat_name: String in ["attaque", "defense", "portee"]:
		if not cells.has(stat_name):
			continue
		var cell: Rect2i = cells[stat_name]
		assert_true(ScreenLayout.MINI_STATS_BAND.encloses(cell), "%s dans le bandeau du bas" % stat_name)
		assert_gt(cell.position.x, previous_right, "%s après la précédente" % stat_name)
		previous_right = cell.end.x - 1


## La carte zoomée : le nom entre le coût et les PV, sans les toucher ; tout dans la carte ; l'illustration,
## le type et la plaque du bas l'un sous l'autre ; les cartouches dans la plaque, sans se toucher ; le type
## dans son bandeau, sur ses lignes.
func _assert_big_anatomy(big: BigCardView) -> void:
	var card := Rect2i(Vector2i.ZERO, ScreenLayout.BIG_CARD_SIZE)
	var name_band: Rect2i = ScreenLayout.big_name(big.kind())
	var cells: Dictionary[String, Rect2i] = big.top_cells()
	for cell_name: String in cells:
		assert_true(card.encloses(cells[cell_name]))
		assert_false(cells[cell_name].intersects(name_band), "%s hors du bandeau du nom" % cell_name)
		assert_false(cells[cell_name].intersects(big.art_rect()), "%s au-dessus de l'illustration" % cell_name)
	if cells.has("cout"):
		assert_lt(cells["cout"].position.x, name_band.position.x, "le coût à gauche du nom")
	if cells.has("pv"):
		assert_gt(cells["pv"].position.x, name_band.end.x - 1, "les PV à droite du nom")
	assert_true(name_band.encloses(_line_rect(big.name_line())))
	var type_band: Rect2i = ScreenLayout.big_type(big.is_two_lines())
	var band: Rect2i = ScreenLayout.big_stats_band(big.is_two_lines())
	assert_false(big.art_rect().intersects(type_band))
	assert_false(type_band.intersects(band))
	assert_true(card.encloses(band))
	var shown: Array[ScrollingLine] = []
	for line: ScrollingLine in big.type_line_views():
		if line.visible:
			shown.append(line)
	assert_eq(shown.size(), 2 if big.is_two_lines() else 1, "une ligne de type par ligne du bandeau")
	for index: int in shown.size():
		var rect: Rect2i = _line_rect(shown[index])
		assert_true(type_band.encloses(rect), "ligne %d du type dans son bandeau" % index)
		if index > 0:
			assert_false(rect.intersects(_line_rect(shown[index - 1])), "les deux lignes ne se chevauchent pas")
	var cartouches: Array[Dictionary] = big.cartouches()
	for index: int in cartouches.size():
		var rect: Rect2i = cartouches[index]["rect"]
		assert_true(band.encloses(rect), "le cartouche dans la plaque du bas")
		var stats: Array[CardFace.Stat] = cartouches[index]["stats"]
		for slot: int in stats.size():
			assert_true(rect.encloses(ScreenLayout.big_slot_badge(rect, slot)), "la pastille dans son cartouche")
			assert_true(rect.encloses(ScreenLayout.big_slot_icon(rect, slot)), "l'icône dans son cartouche")
		if index > 0:
			assert_false(rect.intersects(cartouches[index - 1]["rect"]))


func _assert_type_lines_fit(big: BigCardView, label: String) -> void:
	for line: ScrollingLine in big.type_line_views():
		if line.visible:
			assert_eq(line.overflow(), 0, "%s : « %s » tient sans défiler" % [label, line.text])
	assert_lte(big.type_lines().size(), 2, label)


func _assert_requested(relative_path: String, message: String = "") -> void:
	assert_has(ImageLibrary.requested_in("interface"), ImageLibrary.root + relative_path, message)


func _drawn(views: Array) -> void:
	for view: Control in views:
		view.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame


func _line_rect(line: ScrollingLine) -> Rect2i:
	return Rect2i(Vector2i(line.position), Vector2i(line.size))


func _poisoned_and_bleeding() -> CardInstance:
	var frog: CardInstance = fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.hemorrhaging = true
	return frog


func _queue(time_scale: float) -> AnimationQueue:
	var queue := AnimationQueue.new()
	queue.time_scale = time_scale
	add_child_autofree(queue)
	return queue


func _mini(id: String) -> CardView:
	var view := _mini_view()
	view.show_card(fixture.game, CardInstance.new(fixture.card(id)), MatchFixture.FIRST_PLAYER, false)
	return view


func _big(id: String) -> BigCardView:
	var view := _big_view()
	view.show_card(fixture.game, CardInstance.new(fixture.card(id)), MatchFixture.FIRST_PLAYER, false)
	return view


func _mini_view() -> CardView:
	var view := CardView.new(glossary)
	add_child_autofree(view)
	return view


func _big_view() -> BigCardView:
	var view := BigCardView.new(glossary)
	add_child_autofree(view)
	return view


func _cards_and_tokens() -> Array[CardData]:
	var cards: Array[CardData] = []
	for path: String in MatchFixture.DECK_PATHS:
		cards.append_array(CardLoader.new().load_file(path))
	cards.append_array(TokenLoader.new().load_file(MatchFixture.TOKENS_PATH))
	return cards
