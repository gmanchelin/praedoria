extends SceneTree
## Captures de l'exploration, pour juger le rendu sans jouer. En fenêtre (pas en headless) :
##   godot --path . -s res://tools/capture_monde.gd -- --dossier=C:/chemin/des/captures
## Chaque scène est enregistrée en 640×360 et en ×3 (_x3.png). Aucun réglage du joueur n'est lu ; le son est
## coupé.

const FOLDER_ARGUMENT: String = "--dossier="
const UPSCALE: int = 3
## Nom du fichier, carte, case du héros, son regard ; il aborde ce qu'il a devant lui si `parle`.
const SHOTS: Array[Array] = [
	["village_place", "village", Vector2i(24, 17), Vector2i.DOWN, false],
	["village_dialogue", "village", Vector2i(24, 24), Vector2i.RIGHT, true],
	["village_derriere_toit", "village", Vector2i(12, 15), Vector2i.DOWN, false],
	["village_ponton", "village", Vector2i(45, 15), Vector2i.DOWN, false],
	["maison_doyenne", "maison_doyenne", Vector2i(6, 7), Vector2i.UP, false],
	["maison_soins", "maison_soins", Vector2i(6, 4), Vector2i.RIGHT, true],
	["monde_village", "monde", Vector2i(20, 23), Vector2i.DOWN, false],
	["monde_citadelle", "monde", Vector2i(48, 17), Vector2i.UP, true],
]


func _initialize() -> void:
	var folder: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(FOLDER_ARGUMENT):
			folder = argument.trim_prefix(FOLDER_ARGUMENT)
	if folder == "":
		printerr("Indiquez le dossier des captures : -- --dossier=C:/chemin/des/captures")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	_run.call_deferred(folder)


func _run(folder: String) -> void:
	for shot: Array in SHOTS:
		var screen := (load("res://src/world/world.tscn") as PackedScene).instantiate() as WorldScreen
		screen.settings_path = ""
		root.add_child(screen)
		screen.set_process(false)
		screen.map = null # pas de transition vers la scène à capturer
		screen.open_map(shot[1], shot[2], shot[3])
		screen.advance(1.0)
		if shot[4]:
			screen.interact()
			screen.dialogue.advance(10.0)
		for frame: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		image.save_png(folder.path_join("%s.png" % shot[0]))
		image.resize(image.get_width() * UPSCALE, image.get_height() * UPSCALE, Image.INTERPOLATE_NEAREST)
		image.save_png(folder.path_join("%s_x3.png" % shot[0]))
		screen.free()
	print("Captures : %d scènes dans %s" % [SHOTS.size(), folder])
	quit(0)
