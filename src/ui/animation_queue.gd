class_name AnimationQueue
extends Node
## La file d'animations du match (T15). Le moteur résout tout instantanément ; l'écran met en file
## chaque événement qu'il reçoit (AnimationStep), et la file les joue un par un, dans l'ordre où le
## moteur les a émis : une étape ne commence qu'à la fin de la précédente. Une animation joue toujours
## jusqu'au bout : rien ne la coupe (décision de Gabriel).
##
## C'est `player` qui joue une étape : une fonction qui reçoit l'étape et peut attendre (await) le
## temps de son animation. La file ne sait rien des animations ; elle ne fait que les enchaîner.
##
## Une barrière (hold_from) retient la fin de la file : après une action du joueur, l'écran ne joue
## que ce qui ne dépend pas de la main de l'IA, et garde le reste pendant son délai (T09).
##
## Les durées passent par seconds(), qui applique l'échelle de temps : à 0, tout est instantané et
## la file se vide sans attendre, dans le même appel (les tests de l'écran).
##
## Les moments des animations (AnimationMoment) sortent par un seul signal, moment_reached : les
## bruitages (T16) et les particules (T19) s'y branchent.

## Un moment d'une animation : un coup qui touche, une carte qui se pose… (voir AnimationMoment).
signal moment_reached(moment: AnimationMoment)
## Une étape commence, ou finit, de jouer.
signal step_started(step: AnimationStep)
signal step_finished(step: AnimationStep)
## La file s'arrête : elle est vide, ou ce qui reste est retenu par la barrière.
signal idle

## L'échelle de toutes les durées : 1 au jeu, 0 dans les tests (tout est instantané).
var time_scale: float = AnimationSettings.TIME_SCALE
## Joue une étape : func(step: AnimationStep) -> void, qui peut attendre.
var player: Callable = Callable()

var _steps: Array[AnimationStep] = []
## Combien des premières étapes peuvent jouer ; -1 : toutes (pas de barrière).
var _playable: int = -1
var _playing: bool = false
## Change à chaque clear() : une animation en cours, d'un match passé, s'arrête à sa prochaine attente.
var _generation: int = 0
var _received: int = 0


## Une nouvelle étape, au bout de la file.
func push(event: StringName, args: Array, frame: DisplayFrame) -> AnimationStep:
	var step := AnimationStep.new(event, args, frame, _received)
	_received += 1
	_steps.append(step)
	return step


## Les étapes qui n'ont pas encore joué, dans l'ordre.
func pending() -> Array[AnimationStep]:
	return _steps.duplicate()


func pending_count() -> int:
	return _steps.size()


## Retire de la file une étape qui n'a pas encore joué (l'écran la remet plus loin).
func take(step: AnimationStep) -> void:
	_steps.erase(step)


## Remet une étape au bout de la file.
func append(step: AnimationStep) -> void:
	_steps.append(step)


## Barrière : seules les `count` premières étapes de la file peuvent jouer ; les autres attendent
## release().
func hold_from(count: int) -> void:
	_playable = -1 if count >= _steps.size() else maxi(count, 0)


## Lève la barrière : toute la file peut jouer.
func release() -> void:
	_playable = -1


## Des étapes attendent derrière la barrière.
func is_holding() -> bool:
	return _playable >= 0 and _steps.size() > _playable


## Une étape est en train de jouer.
func is_playing() -> bool:
	return _playing


## Une étape joue, ou va jouer : l'écran n'a pas fini de rattraper le moteur.
func is_busy() -> bool:
	return _playing or _can_play()


func is_instant() -> bool:
	return time_scale <= 0.0


## Cette durée des réglages, à l'échelle de temps.
func seconds(base: float) -> float:
	return maxf(base * time_scale, 0.0)


## Attend ce temps, déjà mis à l'échelle ; rien à attendre s'il est nul.
func wait(duration: float) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	await get_tree().create_timer(duration).timeout


## Annonce un moment d'animation à ceux qui l'écoutent (sons, particules).
func announce(moment: AnimationMoment) -> void:
	moment_reached.emit(moment)


## Vide la file sans rien jouer (une nouvelle partie) ; l'animation en cours s'arrête.
func clear() -> void:
	_steps.clear()
	_playable = -1
	_playing = false
	_generation += 1


## Joue les étapes qui peuvent jouer, une par une, puis émet idle. Sans effet si elle joue déjà : la
## boucle en cours prendra les nouvelles étapes. À l'échelle 0, tout se joue dans cet appel.
func play() -> void:
	if _playing:
		return
	_playing = true
	var generation: int = _generation
	while _can_play():
		var step: AnimationStep = _steps.pop_front()
		if _playable > 0:
			_playable -= 1
		if _playable == 0 and _steps.is_empty():
			_playable = -1
		step_started.emit(step)
		if player.is_valid():
			await player.call(step)
		if generation != _generation:
			return
		step_finished.emit(step)
	_playing = false
	idle.emit()


func _can_play() -> bool:
	return not _steps.is_empty() and _playable != 0
