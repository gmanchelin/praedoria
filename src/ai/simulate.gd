extends SceneTree
## Lance la simulation IA contre IA (T09) en headless, depuis la racine du projet :
##   godot --headless --path . -s res://src/ai/simulate.gd -- --parties=1000 --graine=1
## Affiche le taux de victoire par allégeance et les graines des matchs nuls. Code de sortie 0 si
## aucune partie n'est nulle ni en erreur, 1 sinon.
##
## Avec --sans-terrain, le scénario se joue sans son terrain (T11) : ni bonus ni Têtard du Marécage.
## Avec --scenario=<id> (T43), un autre scénario que celui du POC : `embuscade_des_bandits` ou
## `attaque_des_bandits`. Le bilan d'une escarmouche donne en plus les parties de plus de 16 tours, la
## répartition des durées, les parties les plus longues avec leur graine, et le Butin moyen lors d'une
## victoire du joueur (docs/propositions/escarmouche_bandits.md, section 6).
## Avec --statistiques (T34), le bilan donne aussi, carte par carte, la part des exemplaires piochés
## qui ont été joués et les capacités activées par partie ; depuis T39, le taux de victoire du camp de
## chaque carte quand il l'a jouée, et celui des Batraciens selon qu'ils ont joué le Hoplite
## Crapaud-Buffle et le Soldat Salamandre Ancestrale (SimulationReport.CENTRAL_CARDS), et selon leur
## tirage, et celui de la Salamandre Gardien : chacune parmi les premières cartes du deck mélangé, ou
## non (EARLY_DRAW_CARDS). Le bilan de toute simulation compte les parties de 60 tours ou plus et donne
## leurs graines.
##
## Avec --equipement=commandant:ligne:objet,… et --maitrises=commandant:maitrise[:ligne],… (T49), les
## héros d'une escarmouche changent d'équipement et de maîtrise (voir SimulationOutfit) : par exemple
## --scenario=embuscade_des_bandits --equipement=heros_guerrier:front:epee_de_fer
## --maitrises=heros_guerrier:garde_haute. Le bilan d'une escarmouche dit ce que portent les héros, et
## combien de fois chaque effet de commandant a servi par partie (aussi avec --statistiques).

const GAMES_ARGUMENT: String = "--parties="
const FIRST_SEED_ARGUMENT: String = "--graine="
const WITHOUT_TERRAIN_ARGUMENT: String = "--sans-terrain"
const STATISTICS_ARGUMENT: String = "--statistiques"
const SCENARIO_ARGUMENT: String = "--scenario="
const EQUIPMENT_ARGUMENT: String = "--equipement="
const MASTERIES_ARGUMENT: String = "--maitrises="
const DEFAULT_GAMES: int = 1000
const DEFAULT_FIRST_SEED: int = 1
## Afficher l'avancement toutes les N parties.
const PROGRESS_STEP: int = 100


func _initialize() -> void:
	var game_count: int = DEFAULT_GAMES
	var first_seed: int = DEFAULT_FIRST_SEED
	var without_terrain: bool = false
	var card_statistics: bool = false
	var scenario_id: String = MatchFactory.POC_SCENARIO
	var equipment: String = ""
	var masteries: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(GAMES_ARGUMENT):
			game_count = argument.trim_prefix(GAMES_ARGUMENT).to_int()
		elif argument.begins_with(FIRST_SEED_ARGUMENT):
			first_seed = argument.trim_prefix(FIRST_SEED_ARGUMENT).to_int()
		elif argument == WITHOUT_TERRAIN_ARGUMENT:
			without_terrain = true
		elif argument == STATISTICS_ARGUMENT:
			card_statistics = true
		elif argument.begins_with(SCENARIO_ARGUMENT):
			scenario_id = argument.trim_prefix(SCENARIO_ARGUMENT)
		elif argument.begins_with(EQUIPMENT_ARGUMENT):
			equipment = argument.trim_prefix(EQUIPMENT_ARGUMENT)
		elif argument.begins_with(MASTERIES_ARGUMENT):
			masteries = argument.trim_prefix(MASTERIES_ARGUMENT)
		else:
			# Une option mal écrite ne lance pas des milliers de parties avec la mauvaise tenue.
			printerr("Option inconnue : %s" % argument)
			quit(1)
			return
	var factory := MatchFactory.new()
	var first_setup: MatchSetup = factory.create_setup(scenario_id, first_seed)
	if first_setup == null:
		printerr("Scénario « %s » impossible à monter : %s" % [scenario_id, ", ".join(factory.errors)])
		quit(1)
		return
	var outfit := SimulationOutfit.new(equipment, masteries)
	var why_not: String = outfit.apply(first_setup)
	if why_not != "":
		printerr("Tenue refusée : " + why_not)
		quit(1)
		return
	var details: String = ", sans terrain" if without_terrain else ""
	if scenario_id != MatchFactory.POC_SCENARIO:
		details += ", scénario %s" % scenario_id
	print("Simulation : %d parties à partir de la graine %d%s…" % [game_count, first_seed, details])
	var started_at: int = Time.get_ticks_msec()
	var report: SimulationReport = MatchSimulation.run(
		game_count, first_seed, _show_progress.bind(game_count), without_terrain, card_statistics, scenario_id, outfit
	)
	print(report.summary())
	if card_statistics:
		print(report.card_statistics())
	# T49 : les effets des commandants, avec les statistiques, et toujours dans une escarmouche.
	var commanders: String = report.commander_statistics()
	if commanders != "" and (card_statistics or scenario_id in MatchSimulation.SKIRMISH_SCENARIOS):
		print(commanders)
	print("Durée : %d s" % ((Time.get_ticks_msec() - started_at) / 1000))
	quit(0 if report.is_clean() else 1)


func _show_progress(played: int, game_count: int) -> void:
	if played % PROGRESS_STEP == 0 and played < game_count:
		print("  %d / %d" % [played, game_count])
