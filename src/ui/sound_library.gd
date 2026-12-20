class_name SoundLibrary
extends RefCounted
## Retrouve le fichier d'un son (SoundTable) dans data/audio/ : un effet dans sfx/<nom>.wav, une
## musique ou un jingle dans <nom>.ogg. Les sons sont des données : en remplacer un, c'est déposer un
## autre fichier du même nom (et mettre data/audio/CREDITS.md à jour).
##
## Un son qui manque ne bloque rien : son moment reste muet, et la console l'avertit une seule fois par
## fichier. Un fichier déposé et pas encore importé par Godot se lit quand même.

const EFFECTS_DIRECTORY: String = "res://data/audio/sfx"
const MUSIC_DIRECTORY: String = "res://data/audio"
const EFFECT_EXTENSION: String = "wav"
const MUSIC_EXTENSION: String = "ogg"

## Les dossiers où chercher : un test peut les changer.
var effects_directory: String = EFFECTS_DIRECTORY
var music_directory: String = MUSIC_DIRECTORY
var _streams: Dictionary[String, AudioStream] = {}
var _missing: Dictionary[String, bool] = {}


## Le chemin du fichier de ce son.
func path_of(sound: SoundTable.Sound) -> String:
	var file_name: String = SoundTable.file_name(sound)
	if SoundTable.is_music(sound):
		return music_directory.path_join("%s.%s" % [file_name, MUSIC_EXTENSION])
	return effects_directory.path_join("%s.%s" % [file_name, EFFECT_EXTENSION])


## Le flux de ce son, ou null s'il manque (avec un avertissement, la première fois).
func stream_of(sound: SoundTable.Sound) -> AudioStream:
	var path: String = path_of(sound)
	if _streams.has(path):
		return _streams[path]
	if _missing.has(path):
		return null
	var stream: AudioStream = _load_file(path)
	if stream == null:
		_missing[path] = true
		push_warning("Son introuvable : %s. Le son « %s » reste muet." % [path, SoundTable.file_name(sound)])
		return null
	_streams[path] = stream
	return stream


## Les fichiers cherchés en vain jusqu'ici.
func missing_paths() -> Array[String]:
	var paths: Array[String] = []
	paths.assign(_missing.keys())
	return paths


static func _load_file(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if not FileAccess.file_exists(path):
		return null
	# Déposé dans data/audio/ mais pas encore importé : lu directement.
	if path.get_extension() == EFFECT_EXTENSION:
		return AudioStreamWAV.load_from_file(path)
	if path.get_extension() == MUSIC_EXTENSION:
		return AudioStreamOggVorbis.load_from_file(path)
	return null
