extends GutTest
## TextBox : une boîte de texte en pixel art (T14). Un texte plus haut que la boîte défile ; un
## ascenseur et une flèche le signalent : rien n'est coupé en silence. Elle montre des lignes entières
## et défile d'une ligne entière.

const BOX_SIZE: Vector2 = Vector2(144, 80)
const SHORT_TEXT: String = "Une ligne.\nDeux lignes.\nTrois lignes."
## Les marges du cadre, en haut et en bas.
const FRAME_HEIGHT: int = 6

var box: TextBox


func before_each() -> void:
	var root := Control.new()
	root.theme = PixelTheme.theme()
	add_child_autofree(root)
	box = TextBox.new()
	root.add_child(box)
	box.size = BOX_SIZE


func test_a_short_text_fits_without_scrolling() -> void:
	box.set_text(SHORT_TEXT)
	await wait_process_frames(2)
	assert_false(box.is_overflowing())
	assert_false(box.has_more_below())
	assert_eq(box.plain_text(), SHORT_TEXT)


func test_a_long_text_scrolls_and_says_there_is_more() -> void:
	box.set_text(_long_text())
	await wait_process_frames(2)
	assert_true(box.is_overflowing())
	assert_true(box.has_more_below(), "la flèche et l'ascenseur le signalent")
	box.scroll_lines(1000)
	assert_true(box.is_overflowing())
	assert_false(box.has_more_below(), "lu jusqu'au bout")


## La hauteur que la boîte prendrait pour tout montrer : le texte (11 px par ligne) et son cadre.
func test_the_needed_height_counts_the_lines_and_the_frame() -> void:
	box.set_text(SHORT_TEXT)
	assert_eq(box.needed_height(BOX_SIZE.x), 3 * PixelTheme.LINE_HEIGHT + FRAME_HEIGHT)


## Pas de moitié de ligne en bas de la boîte : la hauteur de trop va dans la marge du bas.
func test_the_box_shows_whole_lines() -> void:
	box.set_text(_long_text())
	for height: float in [80.0, 93.0, 101.0]:
		box.size = Vector2(BOX_SIZE.x, height)
		await wait_process_frames(1)
		assert_eq(int(box.label.size.y) % PixelTheme.LINE_HEIGHT, 0, "boîte de %d px" % height)
		assert_lte(box.label.size.y, height - FRAME_HEIGHT)


func test_scrolling_moves_by_whole_lines() -> void:
	box.set_text(_long_text())
	await wait_process_frames(2)
	var bar: VScrollBar = box.label.get_v_scroll_bar()
	box.scroll_lines(1)
	assert_eq(bar.value, float(PixelTheme.LINE_HEIGHT))
	box.scroll_lines(2)
	assert_eq(bar.value, float(3 * PixelTheme.LINE_HEIGHT))
	box.scroll_lines(-10)
	assert_eq(bar.value, 0.0, "pas au-dessus du début")


func test_the_wheel_scrolls_by_whole_lines() -> void:
	box.set_text(_long_text())
	await wait_process_frames(2)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	TextBox.scroll_on_wheel(wheel, box.label)
	assert_eq(box.label.get_v_scroll_bar().value, float(TextBox.SCROLL_LINES * PixelTheme.LINE_HEIGHT))


## Le même texte redonné (l'écran se met à jour) garde la lecture du joueur ; un autre revient en haut.
func test_the_same_text_keeps_the_reading_position() -> void:
	box.set_text(_long_text())
	await wait_process_frames(2)
	var bar: VScrollBar = box.label.get_v_scroll_bar()
	box.scroll_lines(2)
	box.set_text(_long_text())
	assert_eq(bar.value, float(2 * PixelTheme.LINE_HEIGHT))
	box.set_text(_long_text() + "\nUne ligne de plus.")
	await wait_process_frames(1)
	assert_eq(bar.value, 0.0)


func _long_text() -> String:
	var lines: PackedStringArray = []
	for index: int in 20:
		lines.append("Ligne %d du texte." % (index + 1))
	return "\n".join(lines)
