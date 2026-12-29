class_name ParticleSprites
extends RefCounted
## Les images des particules (T19), lues dans data/images/particules/ (ParticleSettings) et découpées :
## chaque image devient la liste de ses pixels opaques, que les calques dessinent un à un, à des
## positions entières, sans rotation ni agrandissement ni filtre (un pixel du jeu reste un pixel).
##
## Une planche qui manque ne bloque rien : chacune de ses images devient un seul pixel
## (ParticleSettings.PLACEHOLDER_COLOR), et la console le signale une fois.


## Une image découpée : ses pixels opaques, depuis son coin en haut à gauche, et leurs couleurs.
class Frame:
	extends RefCounted
	var size: Vector2i = Vector2i.ZERO
	var offsets: Array[Vector2i] = []
	var colors: Array[Color] = []


static var _sheets: Dictionary[String, Array] = {}


## L'image `index` de la rangée `row` de cette planche, découpée en images de `frame_size`.
static func frame(sheet: String, frame_size: Vector2i, index: int, row: int = 0) -> Frame:
	var key: String = "%s/%d/%d" % [ImageLibrary.root, frame_size.x, frame_size.y] + sheet
	if not _sheets.has(key):
		_sheets[key] = _cut(sheet, frame_size)
	var rows: Array = _sheets[key]
	var frames: Array = rows[clampi(row, 0, rows.size() - 1)]
	return frames[clampi(index, 0, frames.size() - 1)]


## L'image de ce fichier de data/images/ (chemin relatif), ou null s'il manque : le PNG lui-même, sinon
## sa version importée par Godot (un jeu exporté).
static func image_at(relative_path: String) -> Image:
	var path: String = ImageLibrary.root + relative_path
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			return image
	if ResourceLoader.exists(path, "Texture2D"):
		var texture: Texture2D = load(path) as Texture2D
		var imported: Image = texture.get_image() if texture != null else null
		if imported != null and not imported.is_empty():
			return imported
	return null


## Oublie les planches lues (les tests changent ImageLibrary.root).
static func clear_cache() -> void:
	_sheets.clear()


## Les images de la planche, rangée par rangée.
static func _cut(sheet: String, frame_size: Vector2i) -> Array:
	var image: Image = image_at(ParticleSettings.SHEETS_FOLDER + sheet)
	if image == null:
		push_warning("Particules : %s manque dans data/images/ ; un pixel le remplace." % (ParticleSettings.SHEETS_FOLDER + sheet))
		return [[_placeholder(frame_size)]]
	image.convert(Image.FORMAT_RGBA8)
	var rows: Array = []
	for row: int in image.get_height() / frame_size.y:
		var frames: Array = []
		for index: int in image.get_width() / frame_size.x:
			frames.append(_frame_of(image, Vector2i(index * frame_size.x, row * frame_size.y), frame_size))
		rows.append(frames)
	return rows


static func _frame_of(image: Image, origin: Vector2i, frame_size: Vector2i) -> Frame:
	var cut := Frame.new()
	cut.size = frame_size
	for y: int in frame_size.y:
		for x: int in frame_size.x:
			var color: Color = image.get_pixelv(origin + Vector2i(x, y))
			if color.a8 == 255:
				cut.offsets.append(Vector2i(x, y))
				cut.colors.append(color)
	return cut


static func _placeholder(frame_size: Vector2i) -> Frame:
	var cut := Frame.new()
	cut.size = frame_size
	cut.offsets.append(frame_size / 2)
	cut.colors.append(ParticleSettings.PLACEHOLDER_COLOR)
	return cut
