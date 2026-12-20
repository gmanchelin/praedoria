class_name ImageLibrary
extends RefCounted
## Les images du jeu sont des données, rangées dans data/images/ et retrouvées par leur nom (T14,
## docs/ART.md section 7) :
## - interface/ : les cadres de carte (carte_mini_<peuple>.png 40×56, carte_zoom_<peuple>.png 120×168,
##   variante _sort pour les sorts), les dos de carte, l'emplacement 44×60 et sa surbrillance, le cadre
##   de fenêtre 24×24, les boutons 16×16, le panneau des boîtes de texte 12×12, le bandeau de phase
##   32×12, le fond des portraits (fond_portrait_<peuple>.png 112×96) ;
## - interface/cellules/ : les cases du coût et de la portée de la mini-carte (mini_cout_<peuple>.png,
##   mini_portee_<peuple>.png 10×10), posées par-dessus la vignette qui les chevauche, et les cases
##   vides d'une stat que la carte n'a pas (mini_vide_<peuple>.png 10×10, zoom_vide_<peuple>.png 16×16) ;
## - interface/icones/<nom>.png 8×8 et interface/compteurs/<nom>.png 12×12 ;
## - decors/<terrain>.png 640×400 ;
## - cartes/<id>.png 112×96 (carte zoomée) et cartes/<id>_vignette.png 36×36 (mini-carte) ;
## - portraits/<id du commandant>.png 64×64 et portraits/<id>_vignette.png 36×36.
## <peuple> vaut batraciens, oiseaux, ou neutre (les jetons).
##
## Ajouter une image, c'est déposer le fichier : rien à changer dans le code. Une image importée par
## Godot se charge comme une ressource ; une image déposée et pas encore importée (un lancement sans
## l'éditeur) se lit directement depuis le fichier. Tant qu'une image manque, une image provisoire de
## la bonne taille la remplace, sans erreur ; la console le signale une seule fois.

const BATRACHIANS: String = "batraciens"
const BIRDS: String = "oiseaux"
const NEUTRAL: String = "neutre"
## Le peuple de chaque joueur, dans l'ordre des joueurs (le POC : les Batraciens, puis les Oiseaux).
const PEOPLE_BY_PLAYER: Array[String] = [BATRACHIANS, BIRDS]
const DEFAULT_ROOT: String = "res://data/images/"
const PLACEHOLDER_META: StringName = &"placeholder"
const MISSING_NOTE: String = (
	"Images provisoires : des images manquent encore dans data/images/ (ImageLibrary.missing_paths())."
)

## Le dossier des images. Les tests le remplacent par un dossier à eux.
static var root: String = DEFAULT_ROOT
static var _cache: Dictionary[String, Texture2D] = {}
static var _missing: Array[String] = []
static var _noted: bool = false


## Le peuple d'un joueur, ou NEUTRAL pour un index inconnu.
static func people_of_player(player_index: int) -> String:
	if player_index >= 0 and player_index < PEOPLE_BY_PLAYER.size():
		return PEOPLE_BY_PLAYER[player_index]
	return NEUTRAL


# --- Interface ---------------------------------------------------------------------------------------


## Le cadre d'une carte : mini (40×56) ou zoomée (120×168), sa variante de sort pour un sort.
static func card_frame(people: String, is_spell: bool, zoomed: bool) -> Texture2D:
	var kind: String = "zoom" if zoomed else "mini"
	var spell: bool = is_spell and people != NEUTRAL
	var path: String = "interface/carte_%s_%s%s.png" % [kind, people, "_sort" if spell else ""]
	var size: Vector2i = ScreenLayout.BIG_CARD_SIZE if zoomed else ScreenLayout.CARD_SIZE
	return _texture(path, size, PlaceholderArt.card_frame.bind(size, people, spell))


static func card_back(people: String) -> Texture2D:
	var path: String = "interface/carte_dos_%s.png" % people
	return _texture(path, ScreenLayout.CARD_SIZE, PlaceholderArt.card_back.bind(people))


static func slot() -> Texture2D:
	return _texture("interface/emplacement.png", ScreenLayout.SLOT_SIZE, PlaceholderArt.slot)


## La surbrillance d'un emplacement (44×60, claire, à teinter) : une carte qu'on peut cliquer.
static func slot_highlight() -> Texture2D:
	return _texture("interface/emplacement_surbrillance.png", ScreenLayout.SLOT_SIZE, PlaceholderArt.slot_highlight)


## Une case de la mini-carte (10×10) : cout, portee, ou vide (une stat que la carte n'a pas).
static func mini_cell(cell_name: String, people: String) -> Texture2D:
	var path: String = "interface/cellules/mini_%s_%s.png" % [cell_name, people]
	var size: Vector2i = ScreenLayout.MINI_COST.size
	return _texture(path, size, PlaceholderArt.cell.bind(size, cell_name))


## La pastille vide de la carte zoomée (16×16) : une stat que la carte n'a pas.
static func empty_badge(people: String) -> Texture2D:
	var path: String = "interface/cellules/zoom_vide_%s.png" % people
	return _texture(path, ScreenLayout.BIG_BADGE_SIZE, PlaceholderArt.cell.bind(ScreenLayout.BIG_BADGE_SIZE, "vide"))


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


## Un compteur d'objectif 12×12 (paix, conquete), allumé ou éteint.
static func counter(counter_name: String, lit: bool) -> Texture2D:
	var path: String = "interface/compteurs/%s_%s.png" % [counter_name, "allume" if lit else "eteint"]
	return _texture(path, ScreenLayout.COUNTER_SIZE, PlaceholderArt.counter.bind(counter_name, lit))


## Le décor d'un terrain, 640×400.
static func backdrop(terrain_id: String) -> Texture2D:
	return _texture("decors/%s.png" % terrain_id, ScreenLayout.BACKDROP_SIZE, PlaceholderArt.backdrop)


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
