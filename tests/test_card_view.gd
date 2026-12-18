extends GutTest
## CardView : une carte à l'écran (T08b). Au survol, chaque trait, race et allégeance affiché a son
## infobulle ; une créature empoisonnée ou qui subit Hémorragie porte son marqueur.

const SEED: int = 42
## Pas du balayage de la carte, en pixels : les tests la parcourent comme une souris.
const SWEEP_STEP: float = 3.0
## Les images à attendre pour que les conteneurs placent les lignes de la carte.
const LAYOUT_FRAMES: int = 2

var glossary: CardGlossary
var fixture: MatchFixture


func before_all() -> void:
	var factory := MatchFactory.new()
	assert_not_null(factory.create_poc(SEED), ", ".join(factory.errors))
	glossary = CardGlossary.new()
	glossary.set_data(factory.traits, factory.races, factory.allegiances)


func before_each() -> void:
	fixture = MatchFixture.new()


func test_every_trait_race_and_allegiance_shown_on_a_card_has_its_tooltip() -> void:
	var views: Array[CardView] = []
	for data: CardData in _cards_and_tokens():
		var view := _view()
		view.show_card(fixture.game, CardInstance.new(data), 0, false)
		views.append(view)
	await wait_process_frames(LAYOUT_FRAMES)
	for view: CardView in views:
		var data: CardData = view.card.data
		var found: Dictionary[String, bool] = _sweep(view)
		var expected: Array[String] = []
		for trait_name: String in data.traits:
			expected.append(glossary.trait_tooltip(trait_name))
		if data.race != "":
			expected.append(glossary.race_tooltip(data.race))
		if data.allegiance != "":
			expected.append(glossary.allegiance_tooltip(data.allegiance))
		for tooltip: String in expected:
			assert_true(found.has(tooltip), "%s : infobulle introuvable au survol :\n%s" % [data.id, tooltip])
			assert_false(tooltip.contains(CardGlossary.MISSING_TEXT), "%s : %s" % [data.id, tooltip])


func test_the_lines_with_tooltips_are_never_cut() -> void:
	var views: Array[CardView] = []
	for data: CardData in _cards_and_tokens():
		var view := _view()
		view.show_card(fixture.game, CardInstance.new(data), 0, false)
		views.append(view)
		if data.is_creature():
			views.append(_with_every_status_in_play(data))
	await wait_process_frames(LAYOUT_FRAMES)
	for view: CardView in views:
		for line: Node in view.find_children("*", "Label", true, false):
			if line is SpanLabel:
				assert_true((line as SpanLabel).fits(), "%s : « %s » est coupé" % [view.card.data.id, line.text])


func test_a_poisoned_creature_bears_a_skull_that_explains_the_poison() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	var view: CardView = await _shown_in_play(frog)
	assert_eq(view.markers(), CardView.POISON_MARKER)
	assert_true(_sweep(view).has(glossary.trait_tooltip(CardIds.POISONED_STATUS)))


func test_a_hemorrhaging_creature_bears_a_drop_of_blood_that_explains_the_hemorrhage() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.hemorrhaging = true
	var view: CardView = await _shown_in_play(frog)
	assert_eq(view.markers(), CardView.HEMORRHAGE_MARKER)
	assert_true(_sweep(view).has(glossary.trait_tooltip(CardIds.HEMORRHAGE_STATUS)))


func test_a_creature_can_bear_both_markers() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.hemorrhaging = true
	var view: CardView = await _shown_in_play(frog)
	assert_eq(view.markers(), "%s %s" % [CardView.POISON_MARKER, CardView.HEMORRHAGE_MARKER])
	var found: Dictionary[String, bool] = _sweep(view)
	assert_true(found.has(glossary.trait_tooltip(CardIds.POISONED_STATUS)))
	assert_true(found.has(glossary.trait_tooltip(CardIds.HEMORRHAGE_STATUS)))


func test_a_healthy_creature_bears_no_marker() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = await _shown_in_play(frog)
	assert_eq(view.markers(), "")


func test_the_markers_lead_the_line_of_statuses() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.tapped = true
	var view: CardView = await _shown_in_play(frog)
	var lines: Array[String] = []
	for line: Node in view.find_children("*", "Label", true, false):
		lines.append((line as Label).text)
	assert_has(lines, "%s Engagée" % CardView.POISON_MARKER)


func test_the_statuses_stay_written_in_full_in_the_tooltip_of_the_card() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.hemorrhaging = true
	frog.tapped = true
	var view: CardView = await _shown_in_play(frog)
	var corner: Vector2 = view.size - Vector2.ONE
	assert_eq(view.tooltip_at(corner), view.tooltip_text, "hors d'un mot, le texte entier de la carte")
	assert_string_contains(view.tooltip_text, "Engagée · Empoisonnée · Hémorragie")


func test_a_tapped_commander_says_so_on_its_card_and_in_its_tooltip() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	var commander: Commander = with_commanders.first.commander_on(Board.Line.FRONT)
	commander.tapped = true
	var view := _view()
	view.show_commander(commander, Board.Line.FRONT, MatchFixture.FIRST_PLAYER)
	await wait_process_frames(LAYOUT_FRAMES)
	assert_string_contains(view.tooltip_text, "Engagé")
	assert_eq(view.markers(), "")


## La créature en jeu avec tous ses statuts à la fois : la ligne des statuts la plus longue.
func _with_every_status_in_play(data: CardData) -> CardView:
	var shown := fixture.put(fixture.first, data, Board.Line.FRONT, 0)
	shown.tapped = true
	shown.stays_tapped = true
	shown.poisoned = true
	shown.hemorrhaging = true
	var view := _view()
	view.show_card(fixture.game, shown, 0, true)
	fixture.first.board.remove(shown)
	return view


func _view() -> CardView:
	var view := CardView.new(glossary)
	add_child_autofree(view)
	return view


func _shown_in_play(shown: CardInstance) -> CardView:
	var view := _view()
	view.show_card(fixture.game, shown, 0, true)
	await wait_process_frames(LAYOUT_FRAMES)
	return view


## Les infobulles rencontrées en parcourant toute la carte.
func _sweep(view: CardView) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var x: float = 0.0
	while x < view.size.x:
		var y: float = 0.0
		while y < view.size.y:
			found[view.tooltip_at(Vector2(x, y))] = true
			y += SWEEP_STEP
		x += SWEEP_STEP
	return found


func _cards_and_tokens() -> Array[CardData]:
	var cards: Array[CardData] = []
	for path: String in MatchFixture.DECK_PATHS:
		cards.append_array(CardLoader.new().load_file(path))
	for token: CardData in TokenLoader.new().load_file(MatchFixture.TOKENS_PATH):
		cards.append(token)
	return cards
