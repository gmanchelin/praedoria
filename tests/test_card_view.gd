extends GutTest
## CardView : une mini-carte à l'écran (T08b, T14). Son texte complet, que le panneau de droite affiche
## au survol, explique chacun de ses traits et nomme sa race et son allégeance ; une créature empoisonnée ou qui
## subit Hémorragie porte son icône, et son texte dit ce que fait le statut. La face suit le contrat des
## cartes : un sort n'a pas de stats, un artéfact n'a que sa Défense et ses PV, un jeton a le cadre neutre.

const SEED: int = 42

var glossary: CardGlossary
var fixture: MatchFixture


func before_all() -> void:
	var factory := MatchFactory.new()
	assert_not_null(factory.create_poc(SEED), ", ".join(factory.errors))
	glossary = CardGlossary.new()
	glossary.set_data(factory.traits, factory.races, factory.allegiances)


func before_each() -> void:
	fixture = MatchFixture.new()


## Le texte complet explique les traits de la carte ; sa race et son allégeance sont dans la ligne du type,
## leurs textes au survol (T22, test_card_text_links).
func test_the_text_of_every_card_explains_its_traits_and_names_its_race_and_allegiance() -> void:
	for data: CardData in _cards_and_tokens():
		var view := _view()
		view.show_card(fixture.game, CardInstance.new(data), 0, false)
		var text: String = view.full_text()
		assert_string_contains(text, data.display_name)
		for trait_name: String in data.traits:
			assert_string_contains(text, "%s : %s" % [trait_name, glossary.trait_effect(trait_name)], data.id)
		if data.race != "":
			assert_string_contains(text, data.race, data.id)
			for trait_name: String in glossary.race_traits(data.race):
				assert_false(text.contains(glossary.trait_effect(trait_name)), "%s : le trait de sa race, au survol" % data.id)
		if data.allegiance != "":
			assert_string_contains(text, data.allegiance, data.id)
			assert_false(text.contains(glossary.allegiance_lore(data.allegiance)), "%s : le lore, au survol" % data.id)
		assert_false(text.contains(CardGlossary.MISSING_TEXT), "%s : %s" % [data.id, text])


func test_a_poisoned_creature_bears_a_skull_and_its_text_explains_the_poison() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	var view: CardView = _shown_in_play(frog)
	assert_eq(view.markers(), CardView.POISON_MARKER)
	assert_string_contains(view.full_text(), "Empoisonnée : %s" % glossary.trait_effect(CardIds.POISONED_STATUS))


func test_a_hemorrhaging_creature_bears_a_drop_of_blood_and_its_text_explains_the_hemorrhage() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.hemorrhaging = true
	var view: CardView = _shown_in_play(frog)
	assert_eq(view.markers(), CardView.HEMORRHAGE_MARKER)
	assert_string_contains(view.full_text(), "Hémorragie : %s" % glossary.trait_effect(CardIds.HEMORRHAGE_STATUS))


func test_a_creature_can_bear_both_markers() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.hemorrhaging = true
	var view: CardView = _shown_in_play(frog)
	assert_eq(view.markers(), "%s %s" % [CardView.POISON_MARKER, CardView.HEMORRHAGE_MARKER])


func test_a_healthy_creature_bears_no_marker() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = _shown_in_play(frog)
	assert_eq(view.markers(), "")
	assert_eq(view.status_icons(), [] as Array[String])


## Les icônes de statut, de gauche à droite en bas de l'illustration : poison, hémorragie. Engagée, la
## carte se couche au lieu de porter une icône (T20) ; la carte zoomée, debout, la garde (CardFace).
func test_the_markers_lead_the_status_icons() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.tapped = true
	var view: CardView = _shown_in_play(frog)
	assert_eq(view.status_icons(), [CardView.POISON_MARKER] as Array[String])
	assert_true(view.is_lying(), "engagée, elle est couchée")
	assert_true(view.face().status_icons.has(CardFace.TAPPED_ICON), "la carte zoomée garde l'icône")


func test_the_statuses_stay_written_in_full_in_the_text_of_the_card() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.poisoned = true
	frog.hemorrhaging = true
	frog.tapped = true
	var view: CardView = _shown_in_play(frog)
	assert_string_contains(view.full_text(), "Engagée · Empoisonnée · Hémorragie")


func test_a_tapped_commander_says_so_on_its_card_and_in_its_text() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	var commander: Commander = with_commanders.first.commander_on(Board.Line.FRONT)
	commander.tapped = true
	var view := _view()
	view.show_commander(commander, Board.Line.FRONT, MatchFixture.FIRST_PLAYER)
	assert_string_contains(view.full_text(), "Engagé")
	assert_eq(view.markers(), "")
	assert_eq(view.status_icons(), [] as Array[String], "il se couche au lieu de porter une icône")
	assert_true(view.is_lying())


## T20, bible section 6 : une carte engagée se couche, tournée d'un quart de tour dans le sens horaire
## autour du centre de son emplacement. Couchée (56×40), elle déborde de 6 px de chaque côté, sans
## toucher le haut ni le bas de l'emplacement ; son survol et son clic la suivent là où elle déborde.
func test_a_tapped_card_lies_rotated_a_quarter_turn_clockwise() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var view: CardView = _shown_in_play(frog)
	assert_false(view.is_lying(), "dégagée, elle est debout")
	assert_eq(view.card_rect(), Rect2i(ScreenLayout.CARD_IN_SLOT, ScreenLayout.CARD_SIZE))
	assert_false(view._has_point(Vector2(-3, 30)), "debout, rien hors de l'emplacement")
	frog.tapped = true
	view = _shown_in_play(frog)
	assert_true(view.is_lying())
	assert_eq(view.card_rect(), Rect2i(-6, 10, 56, 40))
	assert_true(view._has_point(Vector2(-3, 30)), "couchée, elle se survole là où elle déborde")
	assert_true(view._has_point(Vector2(47, 30)))
	# Le quart de tour horaire : le haut de la carte passe à droite, sa gauche en haut.
	var turn: Transform2D = ScreenLayout.lying_transform()
	var card: Vector2 = Vector2(ScreenLayout.CARD_IN_SLOT)
	assert_eq(turn * card, Vector2(50, 10), "le coin haut-gauche de la carte va en haut à droite")
	assert_eq(turn * (card + Vector2(ScreenLayout.CARD_SIZE)), Vector2(-6, 50), "son coin bas-droite, en bas à gauche")
	assert_eq(turn * Vector2(ScreenLayout.SLOT_SIZE / 2), Vector2(ScreenLayout.SLOT_SIZE / 2), "autour du centre")
	assert_eq(ScreenLayout.lying_cell(ScreenLayout.MINI_STATS_BAND), Rect2i(-4, 12, 14, 36), "le bandeau des stats, à gauche")


## Un commandant engagé se couche comme une entité : la flèche de l'attaque et les particules suivent
## la carte couchée.
func test_a_tapped_commander_lies_too() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	var commander: Commander = with_commanders.first.commander_on(Board.Line.BACK)
	var view := _view()
	view.show_commander(commander, Board.Line.BACK, MatchFixture.FIRST_PLAYER)
	assert_false(view.is_lying())
	commander.tapped = true
	view.show_commander(commander, Board.Line.BACK, MatchFixture.FIRST_PLAYER)
	assert_eq(view.card_rect(), Rect2i(ScreenLayout.LYING_CARD_IN_SLOT, ScreenLayout.LYING_CARD_SIZE))


## Zoomé, un commandant engagé a toute sa fenêtre d'illustration assombrie : le fond du portrait comme
## le portrait, comme sa vignette sur la mini-carte.
func test_a_tapped_commander_darkens_its_whole_zoomed_illustration() -> void:
	var with_commanders := MatchFixture.new("", [], true)
	var commander: Commander = with_commanders.first.commander_on(Board.Line.FRONT)
	var big := BigCardView.new(glossary)
	add_child_autofree(big)
	big.show_commander(commander, Board.Line.FRONT, MatchFixture.FIRST_PLAYER)
	assert_eq(big.illustration_tint(), Color.WHITE, "dégagé : rien d'assombri")
	commander.tapped = true
	assert_eq(big.illustration_tint(), CardView.TAPPED_ART, "engagé : toute la fenêtre s'assombrit")


## Le Vol se voit sur la carte : une icône, que le trait soit celui de la carte ou de sa race.
func test_a_flying_creature_bears_the_flying_icon() -> void:
	var falcon := fixture.put_card(fixture.first, "faucon_pelerin", Board.Line.FRONT, 0)
	var frog := fixture.put_card(fixture.second, "grenouille_sentinelle", Board.Line.FRONT, 0)
	assert_has(_shown_in_play(falcon).status_icons(), CardFace.FLYING_ICON)
	assert_does_not_have(_shown_in_play(frog).status_icons(), CardFace.FLYING_ICON)


## Contrat des cartes : un sort n'a ni stats ni portée ; un artéfact n'a que sa Défense et ses PV ;
## une créature a ses quatre stats.
func test_each_kind_of_card_shows_its_own_stats() -> void:
	var spell: CardFace = _face_of("serres_lacerantes")
	assert_true(spell.is_spell)
	assert_eq(spell.stats, [] as Array[CardFace.Stat])
	var artifact: CardFace = _face_of("nid_de_guet")
	assert_eq(artifact.stats, [CardFace.Stat.DEFENSE, CardFace.Stat.HP] as Array[CardFace.Stat])
	var creature: CardFace = _face_of("buse_chasseresse")
	assert_eq(creature.stats.size(), 4)
	assert_eq(creature.cost_text, str(fixture.card("buse_chasseresse").cost))


## Un jeton a le cadre neutre et pas de coût ; une carte a le cadre du peuple de son joueur.
func test_a_token_has_the_neutral_frame_and_no_cost() -> void:
	var tadpole := fixture.tadpole(fixture.second, Board.Line.FRONT, 0)
	var token_face: CardFace = _shown_in_play(tadpole).face()
	assert_eq(token_face.people, ImageLibrary.NEUTRAL)
	assert_eq(token_face.cost_text, "")
	var view := _view()
	view.show_card(fixture.game, CardInstance.new(fixture.card("buse_chasseresse")), 1, false)
	assert_eq(view.face().people, ImageLibrary.BIRDS)


## Les chiffres disent l'état du moment : les PV d'une créature blessée en rouge, une stat augmentée en
## doré, une stat diminuée en orange.
func test_the_digits_tell_damage_and_bonuses() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	var healthy: CardFace = _shown_in_play(frog).face()
	assert_eq(healthy.colors[CardFace.Stat.HP], PixelTheme.STAT_NORMAL)
	frog.damage = 1
	var wounded: CardFace = _shown_in_play(frog).face()
	assert_eq(wounded.values[CardFace.Stat.HP], fixture.game.max_hp_of(frog) - 1)
	assert_eq(wounded.colors[CardFace.Stat.HP], PixelTheme.STAT_DAMAGED)
	assert_ne(PixelTheme.STAT_RAISED, PixelTheme.STAT_NORMAL)
	assert_ne(PixelTheme.STAT_LOWERED, PixelTheme.STAT_DAMAGED)


func test_a_card_in_play_shows_its_hp_in_its_text() -> void:
	var frog := fixture.put_card(fixture.first, "grenouille_sentinelle", Board.Line.FRONT, 0)
	frog.damage = 1
	var maximum: int = fixture.game.max_hp_of(frog)
	assert_string_contains(_shown_in_play(frog).full_text(), "PV %d / %d" % [maximum - 1, maximum])


func _face_of(id: String) -> CardFace:
	var view := _view()
	view.show_card(fixture.game, CardInstance.new(fixture.card(id)), 0, false)
	return view.face()


func _view() -> CardView:
	var view := CardView.new(glossary)
	add_child_autofree(view)
	return view


func _shown_in_play(shown: CardInstance) -> CardView:
	var view := _view()
	view.show_card(fixture.game, shown, fixture.game.owner_index_of(shown), true)
	return view


func _cards_and_tokens() -> Array[CardData]:
	var cards: Array[CardData] = []
	for path: String in MatchFixture.DECK_PATHS:
		cards.append_array(CardLoader.new().load_file(path))
	for token: CardData in TokenLoader.new().load_file(MatchFixture.TOKENS_PATH):
		cards.append(token)
	return cards
