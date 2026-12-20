class_name LogPanel
extends ModalPanel
## Le journal du combat en entier, depuis le premier tour (T20) : le bouton du journal de l'en-tête
## l'ouvre et le referme, Échap aussi. Il couvre la partie gauche de l'écran sous la bande du haut, dont
## les boutons répondent toujours ; le panneau de droite reste lisible.
##
## Ses lignes sont celles du journal du panneau de droite, au même instant : la file d'animations les
## lui donne une à une, à l'heure de leur animation. Le texte, dans la police du corps, défile à la
## molette par lignes entières (TextBox) ; ouvert, il montre les dernières lignes.

const TITLE: String = "Journal du combat"

var _text: TextBox


func _init() -> void:
	super(TITLE, ScreenLayout.UNDER_TOP_STRIP)
	place_at(ScreenLayout.LOG_WINDOW)
	_text = TextBox.new()
	_text.follow_end = true
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.label.scroll_following = true
	content.add_child(_text)


## Ajoute une ligne à la fin du journal.
func add_line(text: String) -> void:
	_text.add_line(text.replace("[", "[lb]"))


func clear() -> void:
	_text.clear()


## Ouvert, le journal montre ses dernières lignes : une fois la fenêtre disposée (sa boîte de texte
## prend sa taille à l'image suivante), il descend à la fin.
func open() -> void:
	super()
	_scroll_to_end.call_deferred()


## Ouvre le journal, ou le referme s'il est ouvert.
func toggle() -> void:
	if visible:
		close()
	else:
		open()


## Le journal tel que le lit le joueur, toutes ses lignes.
func text() -> String:
	return _text.plain_text()


func text_box() -> TextBox:
	return _text


func _scroll_to_end() -> void:
	var label: RichTextLabel = _text.label
	label.scroll_to_line(maxi(0, label.get_line_count() - 1))
