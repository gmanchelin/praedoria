class_name ImageLibrary
extends RefCounted
## Les images du jeu sont des données, rangées dans data/images/ et retrouvées par leur nom (T14,
## docs/ART.md section 7 ; cartes refaites selon la bible en T21) :
## - interface/ : les cadres de carte (carte_mini_<peuple>.png 40×56, carte_zoom_<peuple>.png 120×168 ;
##   variantes _sort et _commandant, et _2lignes pour une carte zoomée dont le type tient sur deux
##   lignes ; un jeton prend le cadre neutre), le dos de carte unique (carte_dos.png), l'emplacement
##   44×60 et sa surbrillance, le cadre de fenêtre 24×24, les boutons 16×16, le panneau des boîtes de
##   texte 12×12, le bandeau de phase 32×12, le fond des portraits (fond_portrait_<peuple>.png 112×96) ;
## - interface/cellules/ : les cases que le code pose sur les cadres, seulement pour les stats que la
##   carte a : le coût (mini_cout.png 10×10, zoom_cout.png 14×14, un rond orange clair pour tous), les
##   PV de la carte zoomée (zoom_pv.png 14×14, un cœur vert), les cases de la mini-carte
##   (mini_<stat>_<peuple>.png 10×10 : pv, attaque, defense, portee), les pastilles de la carte zoomée
##   (zoom_<stat>_<peuple>.png 16×16 : attaque, defense, portee) et leurs cartouches
##   (cartouche_double_<peuple>.png 59×20, cartouche_simple_<peuple>.png 31×20) ;
## - interface/statuts/<nom>.png : les marqueurs de statut de la carte zoomée, 16×16 par image, les images
##   d'une animation côte à côte (poison et hemorragie : 4 images ; vol et engage : 1) ;
## - interface/icones/<nom>.png 8×8 et interface/compteurs/<nom>.png 12×12 ;
## - decors/<terrain>.png 640×400 ;
## - cartes/<id>.png 112×96 (carte zoomée) et cartes/<id>_vignette.png 36×36 (mini-carte) ;
## - portraits/<id du commandant>.png 64×64 et portraits/<id>_vignette.png 36×36 ; le Crapaud Oracle, qui
##   n'est pas un commandant, y a aussi son portrait (crapaud_oracle.png, l'écran d'avant-combat).
## <peuple> vaut batraciens, oiseaux, ou neutre (les jetons).
##
## Ajouter une image, c'est déposer le fichier : rien à changer dans le code. Une image importée par
## Godot se charge comme une ressource ; une image déposée et pas encore importée (un lancement sans
## l'éditeur) se lit directement depuis le fichier. Tant qu'une image manque, une image provisoire de
## la bonne taille la remplace, sans erreur ; la console le signale une seule fois.

const BATRACHIANS: String = "batraciens"
const BIRDS: String = "oiseaux"
const NEUTRAL: String = "neutre"
## Le peuple de chaque joueur du match du POC, dans l'ordre des joueurs : les Batraciens, puis les
## Oiseaux. Un autre scénario donne les siens (show_peoples).
const PEOPLE_BY_PLAYER: Array[String] = [BATRACHIANS, BIRDS]
## Les images de chaque peuple de data/scenarios.csv, par son nom. Un peuple qui n'a pas encore ses
## images (les Bandits d'une escarmouche, T44) prend les cadres neutres.
const PEOPLE_IMAGES: Dictionary[String, String] = {
	"Peuple du Grand-Étang": BATRACHIANS,
	"Peuple des Prédateurs Aériens": BIRDS,
}
## Le nombre d'images de chaque marqueur de statut (interface/statuts/).
const STATUS_FRAMES: Dictionary[String, int] = {"poison": 4, "hemorragie": 4, "vol": 1, "engage": 1}
const DEFAULT_ROOT: String = "res://data/images/"
const PLACEHOLDER_META: StringName = &"placeholder"
const MISSING_NOTE: String = (
	"Images provisoires : des images manquent encore dans data/images/ (ImageLibrary.missing_paths())."
)

## Le dossier des images. Les tests le remplacent par un dossier à eux.
static var root: String = DEFAULT_ROOT
static var _cache: Dictionary[String, Texture2D] = {}
static var _missing: Array[String] = []
## Les images facultatives absentes (les illustrations en scène des commandants pas encore redessinés).
static var _absent: Dictionary[String, bool] = {}
static var _noted: bool = false
## Le peuple de chaque joueur du match affiché, dans l'ordre des joueurs.
static var _people_by_player: Array[String] = PEOPLE_BY_PLAYER.duplicate()


## Le peuple d'un joueur du match affiché, ou NEUTRAL pour un index inconnu.
static func people_of_player(player_index: int) -> String:
	if player_index >= 0 and player_index < _people_by_player.size():
		return _people_by_player[player_index]
	return NEUTRAL


## Le match affiché oppose ces peuples (leurs noms dans data/scenarios.csv, dans l'ordre des joueurs) :
## chaque joueur prend les cadres du sien, les neutres si son peuple n'a pas encore d'images. Sans noms,
## les peuples du POC reviennent.
static func show_peoples(people_names: Array[String] = []) -> void:
	if people_names.is_empty():
		_people_by_player = PEOPLE_BY_PLAYER.duplicate()
		return
	_people_by_player.clear()
	for people_name: String in people_names:
		_people_by_player.append(PEOPLE_IMAGES.get(people_name, NEUTRAL))


# --- Interface ---------------------------------------------------------------------------------------


## Le cadre d'une carte de ce genre, mini (40×56) ou zoomée (120×168). Un jeton prend le cadre neutre ; un
## sort et un commandant ont le leur. La carte zoomée dont le type tient sur deux lignes (`two_lines`) a
## sa variante : l'illustration et la bande du bas y perdent quelques pixels.
static func card_frame(people: String, kind: ScreenLayout.CardKind, zoomed: bool, two_lines: bool = false) -> Texture2D:
	var shown_people: String = NEUTRAL if kind == ScreenLayout.CardKind.TOKEN else people
	var suffix: String = ""
	if shown_people != NEUTRAL:
		if kind == ScreenLayout.CardKind.SPELL:
			suffix = "_sort"
		elif kind == ScreenLayout.CardKind.COMMANDER:
			suffix = "_commandant"
	var shown_two_lines: bool = zoomed and two_lines
	if shown_two_lines:
		suffix += "_2lignes"
	var path: String = "interface/carte_%s_%s%s.png" % ["zoom" if zoomed else "mini", shown_people, suffix]
	var size: Vector2i = ScreenLayout.BIG_CARD_SIZE if zoomed else ScreenLayout.CARD_SIZE
	return _texture(path, size, PlaceholderArt.card_frame.bind(size, shown_people, kind, shown_two_lines))


## Le dos de carte, le même pour tous les peuples.
static func card_back() -> Texture2D:
	return _texture("interface/carte_dos.png", ScreenLayout.CARD_SIZE, PlaceholderArt.card_back)


static func slot() -> Texture2D:
	return _texture("interface/emplacement.png", ScreenLayout.SLOT_SIZE, PlaceholderArt.slot)


## La surbrillance d'un emplacement (44×60, claire, à teinter) : une carte qu'on peut cliquer.
static func slot_highlight() -> Texture2D:
	return _texture("interface/emplacement_surbrillance.png", ScreenLayout.SLOT_SIZE, PlaceholderArt.slot_highlight)


## La case du coût, la même pour tous les peuples : 10×10 sur la mini-carte, 14×14 sur la carte zoomée.
static func cost_cell(zoomed: bool) -> Texture2D:
	var size: Vector2i = ScreenLayout.BIG_COST.size if zoomed else ScreenLayout.MINI_COST.size
	var path: String = "interface/cellules/%s_cout.png" % ("zoom" if zoomed else "mini")
	return _texture(path, size, PlaceholderArt.cell.bind(size, "cout"))


## La case des PV de la carte zoomée (14×14), la même pour tous les peuples.
static func zoom_hp_cell() -> Texture2D:
	var size: Vector2i = ScreenLayout.BIG_HP.size
	return _texture("interface/cellules/zoom_pv.png", size, PlaceholderArt.cell.bind(size, "pv"))


## Une case de la mini-carte (10×10) : pv, attaque, defense ou portee.
static func mini_cell(stat_name: String, people: String) -> Texture2D:
	var path: String = "interface/cellules/mini_%s_%s.png" % [stat_name, people]
	var size: Vector2i = ScreenLayout.MINI_HP.size
	return _texture(path, size, PlaceholderArt.cell.bind(size, stat_name))


## Une pastille de la carte zoomée (16×16) : attaque, defense ou portee.
static func zoom_badge(stat_name: String, people: String) -> Texture2D:
	var path: String = "interface/cellules/zoom_%s_%s.png" % [stat_name, people]
	var size: Vector2i = ScreenLayout.BIG_BADGE_SIZE
	return _texture(path, size, PlaceholderArt.cell.bind(size, stat_name))


## Le cartouche du bas de la carte zoomée : double (l'Attaque et la Défense) ou simple (la Portée, ou la
## Défense d'un artéfact).
static func cartouche(people: String, double: bool) -> Texture2D:
	var size: Vector2i = ScreenLayout.BIG_CARTOUCHE_DOUBLE_SIZE if double else ScreenLayout.BIG_CARTOUCHE_SINGLE_SIZE
	var path: String = "interface/cellules/cartouche_%s_%s.png" % ["double" if double else "simple", people]
	return _texture(path, size, PlaceholderArt.cartouche.bind(size, people))


## La planche d'un marqueur de statut de la carte zoomée (poison, hemorragie, vol, engage) : ses images
## de 16×16 côte à côte, de gauche à droite.
static func status_sheet(status_name: String) -> Texture2D:
	var frames: int = STATUS_FRAMES.get(status_name, 1)
	var size := Vector2i(ScreenLayout.STATUS_MARKER_SIZE.x * frames, ScreenLayout.STATUS_MARKER_SIZE.y)
	var path: String = "interface/statuts/%s.png" % status_name
	return _texture(path, size, PlaceholderArt.status_sheet.bind(status_name, frames))


## Le panneau extensible des boîtes de texte (12×12, coins 4×4).
static func text_panel() -> Texture2D:
	var size := Vector2i(ScreenLayout.TEXT_PANEL_SIZE, ScreenLayout.TEXT_PANEL_SIZE)
	return _texture("interface/panneau_texte.png", size, PlaceholderArt.text_panel)


## Le bandeau de phase extensible (32×12).
static func phase_band() -> Texture2D:
	return _texture("interface/bandeau_phase.png", ScreenLayout.PHASE_BAND_FRAME_SIZE, PlaceholderArt.phase_band)


static func window_frame() -> Texture2D:
	var size := Vector2i(ScreenLayout.WINDOW_FRAME_SIZE, ScreenLayout.WINDOW_FRAME_SIZE)
	return _texture("interface/fenetre_cadre.png", size, PlaceholderArt.window_frame)


## Un bouton dans cet état : normal, survol, appuye, desactive.
static func button(state: String) -> Texture2D:
	var size := Vector2i(ScreenLayout.BUTTON_FRAME_SIZE, ScreenLayout.BUTTON_FRAME_SIZE)
	return _texture("interface/bouton_%s.png" % state, size, PlaceholderArt.button.bind(state))


## Une icône 8×8 : attaque, defense, pv, portee, ressource, ressource_vide, vol, poison, hemorragie,
## engage.
static func icon(icon_name: String) -> Texture2D:
	return _texture("interface/icones/%s.png" % icon_name, ScreenLayout.ICON_SIZE, PlaceholderArt.icon.bind(icon_name))


## Un compteur d'objectif 12×12 (paix, conquete, deroute, butin), allumé ou éteint.
static func counter(counter_name: String, lit: bool) -> Texture2D:
	var path: String = "interface/compteurs/%s_%s.png" % [counter_name, "allume" if lit else "eteint"]
	return _texture(path, ScreenLayout.COUNTER_SIZE, PlaceholderArt.counter.bind(counter_name, lit))


## Le décor d'un terrain, 640×400.
static func backdrop(terrain_id: String) -> Texture2D:
	return _texture("decors/%s.png" % terrain_id, ScreenLayout.BACKDROP_SIZE, PlaceholderArt.backdrop.bind(terrain_id))


# --- Cartes et commandants ----------------------------------------------------------------------------


## La grande illustration d'une carte (112×96), sur la carte zoomée.
static func card_art(card_id: String, people: String, kind: CardData.CardType) -> Texture2D:
	var size: Vector2i = ScreenLayout.ART_SIZE
	return _texture("cartes/%s.png" % card_id, size, PlaceholderArt.illustration.bind(size, people, kind, card_id))


## La vignette d'une carte (36×36), sur sa mini-carte.
static func card_thumbnail(card_id: String, people: String, kind: CardData.CardType) -> Texture2D:
	var size: Vector2i = ScreenLayout.THUMBNAIL_SIZE
	var path: String = "cartes/%s_vignette.png" % card_id
	return _texture(path, size, PlaceholderArt.illustration.bind(size, people, kind, card_id))


## Le portrait d'un commandant (64×64, fond transparent).
static func portrait(commander_id: String, people: String) -> Texture2D:
	var path: String = "portraits/%s.png" % commander_id
	return _texture(path, ScreenLayout.PORTRAIT_SIZE, PlaceholderArt.portrait.bind(people))


## L'illustration en scène d'un commandant (112×96, T26), ou null s'il n'en a pas encore : sa carte
## zoomée montre alors son portrait sur le fond de son peuple. Son absence n'est pas une image manquante.
static func commander_illustration(commander_id: String) -> Texture2D:
	var path: String = root.path_join("portraits/%s_illustration.png" % commander_id)
	if _cache.has(path):
		return _cache[path]
	if _absent.has(path):
		return null
	var texture: Texture2D = _load_file(path)
	if texture == null:
		_absent[path] = true
	else:
		_cache[path] = texture
	return texture


## La vignette d'un commandant (36×36), sur sa mini-carte.
static func portrait_thumbnail(commander_id: String, people: String) -> Texture2D:
	var size: Vector2i = ScreenLayout.THUMBNAIL_SIZE
	var path: String = "portraits/%s_vignette.png" % commander_id
	return _texture(path, size, PlaceholderArt.illustration.bind(size, people, CardData.CardType.CREATURE, commander_id))


## Le fond d'un portrait sur la carte zoomée d'un commandant (112×96).
static func portrait_backdrop(people: String) -> Texture2D:
	var path: String = "interface/fond_portrait_%s.png" % people
	return _texture(path, ScreenLayout.ART_SIZE, PlaceholderArt.portrait_backdrop.bind(people))


# --- Chargement ---------------------------------------------------------------------------------------


## L'image de ce fichier, ou celle que dessine `placeholder` (un Callable qui renvoie une Image de la
## taille `size`) s'il manque. `path` est un chemin complet (res://, user://).
static func load_or_placeholder(path: String, size: Vector2i, placeholder: Callable) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var texture: Texture2D = _load_file(path)
	if texture == null:
		var image: Image = placeholder.call()
		assert(image.get_size() == size, "image provisoire de %s : %s au lieu de %s" % [path, image.get_size(), size])
		texture = ImageTexture.create_from_image(image)
		texture.set_meta(PLACEHOLDER_META, true)
		_note_missing(path)
	_cache[path] = texture
	return texture


## Vrai si cette texture est une image provisoire.
static func is_placeholder(texture: Texture2D) -> bool:
	return texture != null and texture.has_meta(PLACEHOLDER_META)


## Les fichiers demandés qui manquent, remplacés par une image provisoire.
static func missing_paths() -> Array[String]:
	return _missing.duplicate()


## Les fichiers manquants d'un dossier de `root` ("interface", "decors", "cartes", "portraits") : les
## images provisoires de cette catégorie.
static func missing_in(folder: String) -> Array[String]:
	return _in_folder(_missing, folder)


## Les fichiers demandés depuis le dernier clear_cache dans un dossier de `root`, trouvés ou non.
static func requested_in(folder: String) -> Array[String]:
	var requested: Array[String] = []
	requested.assign(_cache.keys())
	return _in_folder(requested, folder)


static func _in_folder(paths: Array[String], folder: String) -> Array[String]:
	var prefix: String = root.path_join(folder) + "/"
	var found: Array[String] = []
	for path: String in paths:
		if path.begins_with(prefix):
			found.append(path)
	return found


## Oublie les images chargées : un fichier déposé depuis sera lu au prochain appel.
static func clear_cache() -> void:
	_cache.clear()
	_absent.clear()
	_missing.clear()


static func _texture(relative_path: String, size: Vector2i, placeholder: Callable) -> Texture2D:
	return load_or_placeholder(root.path_join(relative_path), size, placeholder)


## Une image importée par Godot, ou un PNG déposé et pas encore importé, ou null. Un PNG reçu avec son
## .import mais pas encore importé sur cette machine (aucun fichier dans .godot/imported) ne se charge
## pas comme une ressource : il se lit alors lui aussi depuis le fichier.
static func _load_file(path: String) -> Texture2D:
	if ResourceLoader.exists(path, "Texture2D"):
		var imported: Texture2D = load(path) as Texture2D
		if imported != null:
			return imported
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			return ImageTexture.create_from_image(image)
	return null


static func _note_missing(path: String) -> void:
	if not _missing.has(path):
		_missing.append(path)
	if not _noted:
		_noted = true
		print(MISSING_NOTE)
