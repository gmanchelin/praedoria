extends GutTest
## DeckOrderPanel : le joueur clique les cartes qu'il remet sur son deck dans l'ordre où il les
## piochera. Chacune prend son numéro, 1 sur le dessus ; recliquer la retire, et les suivantes
## remontent d'un numéro. « Confirmer » s'active quand toutes sont numérotées.

const BIRD_IDS: Array[String] = ["buse_chasseresse", "crecerelle_eclaireuse", "aigle_royal"]
const BIRDS: int = MatchFixture.FIRST_PLAYER

var fixture: MatchFixture
var panel: DeckOrderPanel
var cards: Array[CardInstance] = []
var emitted: Array[Array] = []


func before_each() -> void:
	fixture = MatchFixture.new()
	cards.clear()
	for id: String in BIRD_IDS:
		cards.append(CardInstance.new(fixture.card(id)))
	panel = DeckOrderPanel.new(CardGlossary.new())
	add_child_autofree(panel)
	emitted.clear()
	panel.confirmed.connect(func(order: Array[CardInstance]) -> void: emitted.append(order))
	panel.show_cards(fixture.game, cards, BIRDS)


func test_the_panel_shows_the_cards_none_numbered_and_confirm_greyed() -> void:
	assert_true(panel.visible)
	var shown: Array[CardInstance] = []
	for view: BigCardView in panel.card_views():
		shown.append(view.card)
		assert_eq(view.badge(), "")
	assert_eq_deep(shown, cards)
	assert_false(panel.is_confirm_enabled())


func test_a_clicked_card_takes_the_next_number() -> void:
	_click(2)
	_click(0)
	assert_eq(_badges(), ["2", "", "1"] as Array[String])
	assert_false(panel.is_confirm_enabled(), "une carte n'a pas de numéro")


func test_a_clicked_again_card_loses_its_number() -> void:
	_click(1)
	_click(1)
	assert_eq(_badges(), ["", "", ""] as Array[String])


## Deux cartes numérotées, la 1 retirée : la 2 devient la 1.
func test_the_following_numbers_move_up_when_a_card_is_removed() -> void:
	_click(0)
	_click(2)
	_click(0)
	assert_eq(_badges(), ["", "", "1"] as Array[String])
	_click(1)
	assert_eq(_badges(), ["", "2", "1"] as Array[String])


func test_confirm_is_enabled_once_every_card_is_numbered_and_gives_the_order_from_the_top() -> void:
	_click(1)
	_click(2)
	_click(0)
	assert_true(panel.is_confirm_enabled())
	panel.confirm()
	assert_eq(emitted.size(), 1)
	assert_eq_deep(emitted[0], [cards[1], cards[2], cards[0]] as Array[CardInstance])


func test_confirm_does_nothing_while_a_card_has_no_number() -> void:
	_click(1)
	_click(2)
	panel.confirm()
	assert_eq(emitted.size(), 0)


func test_reopening_the_panel_starts_a_new_order() -> void:
	_click(0)
	panel.show_cards(fixture.game, cards, BIRDS)
	assert_eq(_badges(), ["", "", ""] as Array[String])
	assert_false(panel.is_confirm_enabled())


## Clique la carte à cette position, comme à la souris.
func _click(index: int) -> void:
	var view: BigCardView = panel.card_views()[index]
	view.clicked.emit(view)


func _badges() -> Array[String]:
	var badges: Array[String] = []
	for view: BigCardView in panel.card_views():
		badges.append(view.badge())
	return badges
