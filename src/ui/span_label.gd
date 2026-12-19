class_name SpanLabel
extends Label
## Une ligne de texte faite de morceaux, dont certains ont leur propre infobulle : le nom d'un trait,
## d'une race ou d'une allégeance, le marqueur d'un statut. La ligne ignore la souris : la carte qui la
## contient lui demande l'infobulle du point survolé (voir CardView.tooltip_at).
##
## Son texte se remplit par clear_spans() et add_span() : un texte écrit directement n'a pas de morceaux,
## et la ligne ne donne alors aucune infobulle.

var _texts: Array[String] = []
var _tooltips: Array[String] = []


## Vide la ligne.
func clear_spans() -> void:
	_texts.clear()
	_tooltips.clear()
	text = ""


## Ajoute un morceau au bout de la ligne. Sans infobulle, le survol du morceau montre celle de la carte.
func add_span(span_text: String, span_tooltip: String = "") -> void:
	_texts.append(span_text)
	_tooltips.append(span_tooltip)
	text += span_text


## L'infobulle du morceau sous ce point, dans le repère de la ligne ; vide s'il n'en a pas. Un morceau
## coupé au bord de la ligne ne répond que sur sa partie visible. Chaque bord se mesure depuis le début
## de la ligne, pour que les arrondis ne s'additionnent pas d'un morceau à l'autre.
func tooltip_at(point: Vector2) -> String:
	if not is_visible_in_tree() or not Rect2(Vector2.ZERO, size).has_point(point):
		return ""
	if "".join(_texts) != text:
		return ""
	var margin: float = get_theme_stylebox("normal").get_offset().x
	var prefix: String = ""
	var start: float = margin
	for index: int in _texts.size():
		prefix += _texts[index]
		var end: float = margin + _width_of(prefix)
		if point.x >= start and point.x < end:
			return _tooltips[index]
		start = end
	return ""


## Vrai si la ligne entière tient dans sa largeur, sans être coupée.
func fits() -> bool:
	var margins: float = get_theme_stylebox("normal").get_minimum_size().x
	return _width_of(text) <= size.x - margins


func _width_of(part: String) -> float:
	var font: Font = get_theme_font("font")
	var font_size: int = get_theme_font_size("font_size")
	return font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
