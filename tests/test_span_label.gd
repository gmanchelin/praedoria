extends GutTest
## SpanLabel : une ligne de texte en morceaux, dont certains ont leur propre infobulle (T08b).

const LAYOUT_FRAMES: int = 2
## Plus large que son texte, pour que le bord de la ligne ne cache pas celui du dernier morceau.
const LINE_WIDTH: float = 400.0

var line: SpanLabel


func before_each() -> void:
	line = SpanLabel.new()
	line.add_span("Batracien", "race")
	line.add_span(" – ")
	line.add_span("Pacifistes", "allégeance")
	line.custom_minimum_size.x = LINE_WIDTH
	add_child_autofree(line)
	await wait_process_frames(LAYOUT_FRAMES)


func test_the_text_is_the_spans_end_to_end() -> void:
	assert_eq(line.text, "Batracien – Pacifistes")


func test_each_span_answers_with_its_tooltip_and_a_span_without_one_answers_nothing() -> void:
	var middle: float = line.size.y / 2
	assert_eq(line.tooltip_at(Vector2(_x_of("Batr"), middle)), "race")
	assert_eq(line.tooltip_at(Vector2(_x_of("Batracien – Paci"), middle)), "allégeance")
	assert_eq(line.tooltip_at(Vector2(_x_of("Batracien –"), middle)), "", "le séparateur")


func test_each_span_answers_from_its_first_pixel_to_its_last() -> void:
	var middle: float = line.size.y / 2
	assert_eq(line.tooltip_at(Vector2(_x_of("Batracien") - 0.5, middle)), "race")
	assert_eq(line.tooltip_at(Vector2(_x_of("Batracien") + 0.5, middle)), "")
	assert_eq(line.tooltip_at(Vector2(_x_of("Batracien – ") - 0.5, middle)), "")
	assert_eq(line.tooltip_at(Vector2(_x_of("Batracien – ") + 0.5, middle)), "allégeance")


func test_the_last_span_answers_up_to_its_last_letter() -> void:
	var middle: float = line.size.y / 2
	var end: float = _x_of("Batracien – Pacifistes")
	assert_eq(line.tooltip_at(Vector2(end - 0.5, middle)), "allégeance")
	assert_eq(line.tooltip_at(Vector2(end + 0.5, middle)), "", "au-delà du texte")


func test_a_point_outside_the_line_answers_nothing() -> void:
	assert_eq(line.tooltip_at(Vector2(_x_of("Batr"), line.size.y + 1)), "")


func test_a_text_written_directly_has_no_tooltip() -> void:
	line.text = "Commandant"
	assert_eq(line.tooltip_at(Vector2(_x_of("Comm"), line.size.y / 2)), "")


func test_clear_spans_empties_the_line() -> void:
	line.clear_spans()
	assert_eq(line.text, "")
	assert_eq(line.tooltip_at(Vector2(1, line.size.y / 2)), "")


func _x_of(prefix: String) -> float:
	var font: Font = line.get_theme_font("font")
	return font.get_string_size(prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x
