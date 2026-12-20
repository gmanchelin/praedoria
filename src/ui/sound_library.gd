class_name SoundLibrary
extends RefCounted
## Retrouve le son d'un moment (SoundMoments) dans data/audio/ : un effet dans sfx/<nom>.wav, une
## musique ou un jingle dans <nom>.ogg. Les sons sont des données : en remplacer un, c'est déposer un
## autre fichier du même nom (et mettre data/audio/CREDITS.md à jour).
##
## Un son qui manque ne bloque rien : le moment reste muet, et la console l'avertit une seule fois par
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


## Le chemin du fichier de ce moment.
func path_of(moment: SoundMoments.Moment) -> String:
	var file_name: String = SoundMoments.sound_name(moment)
	if SoundMoments.is_music(moment):
		return music_directory.path_join("%s.%s" % [file_name, MUSIC_EXTENSION])
	return effects_directory.path_join("%s.%s" % [file_name, EFFECT_EXTENSION])


## Le son de ce moment, ou null s'il manque (avec un avertissement, la première fois).
func stream_of(moment: SoundMoments.Moment) -> AudioStream:
	var path: String = path_of(moment)
	if _streams.has(path):
		return _streams[path]
	if _missing.has(path):
		return null
	var stream: AudioStream = _load_file(path)
	if stream == null:
		_missing[path] = true
		push_warning("Son introuvable : %s. Le moment « %s » reste muet." % [path, SoundMoments.sound_name(moment)])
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
