class_name MatchAnimator
extends Control
## Les animations du match (T15) : pour chaque étape de la file (AnimationStep), le mouvement qui
## montre son événement, puis l'image du match à son instant (DisplayFrame). C'est aussi le calque des
## animations, au-dessus du plateau et des mains : les cartes qui volent, les chiffres qui montent.
##
## Principe : pendant une animation, l'écran montre encore l'état d'avant (l'image de l'étape
## précédente) ; l'animation cache la carte qui part, fait voler sa copie, puis l'écran passe à
## l'image de l'étape. Une créature tuée reste donc sur le plateau jusqu'à sa mort à l'écran, ses PV
## défilent au moment du coup. Tout bouge par pixels entiers, sans rotation ni lissage ; seule exception
## (T23, bible section 8), la carte qui s'engage ou se dégage pivote d'un quart de tour sur place, par
## quelques images à angles fixes (CardView.pivot).
##
## Les durées et amplitudes viennent d'AnimationSettings, à l'échelle de la file (AnimationQueue).
## À l'échelle 0, les mêmes animations se jouent en un temps nul : chaque étape passe aussitôt, rien
## n'attend une image, et leurs moments sont annoncés dans le même ordre (les tests des sons en ont
## besoin).
##
## Chaque animation annonce ses moments (AnimationMoment) par la file : moment_reached.

## Les événements où une carte ou un commandant se dégage (T23).
const UNTAP_EVENTS: Array[StringName] = [&"entity_untapped", &"commander_untapped"]

## L'éclair d'une carte touchée, empoisonnée ou soignée : sa couleur remplacée par `tint`, à `amount`.
const FLASH_SHADER: String = """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0);
uniform float amount = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, tint.rgb, amount);
}
"""

var _screen: MatchScreen
var _queue: AnimationQueue
var _glossary: CardGlossary
## Le shader de l'éclair, partagé par tous les écrans : compilé une fois.
static var _flash_shader: Shader = null
## Un point transparent qui dessine avec ce shader dès l'ouverture de l'écran : le shader est compilé
## avant le premier éclair (sinon la carte touchée disparaît le temps de sa compilation).
var _warm_up: ColorRect
## Change à chaque clear() : une animation d'un match passé s'arrête à sa prochaine attente.
var _generation: int = 0
## La secousse de l'écran et le glissement du bandeau de phase : leurs tweens vivent sur des nœuds qui
## restent d'un match à l'autre, une nouvelle partie les arrête.
var _shake_tween: Tween = null
var _phase_tween: Tween = null
## L'attaque en cours : son coup a-t-il touché, ou a-t-elle été ratée ? Un coup sans dégât n'émet aucun
## événement : l'animation le montre à la riposte ou à la fin de l'attaque.
var _attack_hit_shown: bool = true
var _attack_missed: bool = false
var _attack_attacker: CardInstance = null
var _attack_target: CardInstance = null
## La carte qui vient de quitter la défausse (Axolotl Régénérant) : son invocation part de la défausse.
var _left_discard: CardInstance = null
## Les nœuds que secoue la secousse de l'écran, et leur place d'avant.
var _shaken: Dictionary[Control, Vector2] = {}
## La copie de la cible touchée par un bond : elle reste jusqu'au retour de l'attaquant, quand l'écran
## repasse à l'image de l'étape (sinon sa place resterait vide entre la fin de l'éclair et ce retour).
var _hit_sprite: CardView = null
## T23 : les étapes de dégagement déjà jouées avec une précédente (le début du tour : toutes ensemble).
var _untapped_ahead: Array[AnimationStep] = []
## T23 : l'heure (Time.get_ticks_msec) où finit le pivot de l'attaquant, qui tourne pendant que la flèche
## s'allonge ; 0 s'il n'y en a pas.
var _pivot_ends_at: int = 0


func _init(screen: MatchScreen, queue: AnimationQueue, glossary: CardGlossary) -> void:
	_screen = screen
	_queue = queue
	_glossary = glossary
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warm_up = ColorRect.new()
	_warm_up.size = Vector2.ONE
	_warm_up.color = Color(0, 0, 0, 0)
	_warm_up.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warm_up.material = _flash_material(Color(0, 0, 0, 0))
	add_child(_warm_up)


## Arrête tout (une nouvelle partie) : les copies qui volent disparaissent, l'écran ne tremble plus.
func clear() -> void:
	_generation += 1
	for child: Node in get_children():
		if child == _warm_up:
			continue
		remove_child(child)
		child.queue_free()
	_kill(_shake_tween)
	_kill(_phase_tween)
	_hit_sprite = null
	_restore_shaken()
	_screen.phase_bar().band_text_offset = 0
	_attack_hit_shown = true
	_attack_missed = false
	_attack_attacker = null
	_attack_target = null
	_left_discard = null
	_untapped_ahead.clear()
	_pivot_ends_at = 0


## Les animations qui volent encore (cartes, chiffres) : pour les tests et les captures. Celles qui
## ont fini et attendent d'être libérées ne comptent pas.
func flying_count() -> int:
	var count: int = 0
	for child: Node in get_children():
		if child != _warm_up and not child.is_queued_for_deletion():
			count += 1
	return count


## Anime cette étape, puis montre l'image du match à son instant. À l'échelle 0, l'animation dure zéro :
## l'étape passe aussitôt, ses moments sont annoncés.
func animate(step: AnimationStep) -> void:
	if step.frame == null:
		return
	if _pivot_ends_at > 0 and step.event != &"attack_declared" and not await _let_pivot_finish():
		return
	match step.event:
		&"entity_tapped":
			await _animate_tap(step)
		&"entity_untapped", &"commander_untapped":
			await _animate_untap(step)
		&"card_drawn":
			await _animate_draw(step)
		&"entity_summoned":
			await _animate_summon(step)
		&"token_created":
			await _animate_token(step)
		&"card_left_discard":
			_left_discard = step.args[1]
			_show(step)
		&"spell_cast":
			await _animate_spell_cast(step)
		&"spell_resolved", &"spell_fizzled":
			await _animate_spell_resolved(step)
		&"card_discarded":
			await _animate_discard(step)
		&"attack_declared", &"attack_retargeted":
			await _animate_attack_aimed(step)
		&"damage_dealt":
			await _animate_damage(step)
		&"attack_missed":
			await _animate_miss(step)
		&"attack_ended":
			await _animate_attack_end(step)
		&"entity_destroyed":
			await _animate_death(step)
		&"entity_moved":
			await _animate_move(step)
		&"entity_healed":
			await _animate_heal(step)
		&"entity_poisoned", &"entity_hemorrhaging":
			await _animate_status(step)
		&"objective_progressed":
			await _animate_counter(step)
		&"phase_changed":
			await _animate_phase(step)
		&"commander_activated":
			await _animate_commander(step)
		&"match_ended":
			_show(step)
			var winner: int = step.args[1]
			_announce(AnimationMoment.MATCH_ENDED, ScreenLayout.BOARD_AREA, null, winner, step)
		_:
			_show(step)


# --- Cartes qui volent -------------------------------------------------------------------------------


## Du deck à la main : face visible pour le joueur affiché, de dos pour l'autre. Le deck compte une
## carte de moins dès qu'elle s'envole ; la main la reçoit à l'arrivée.
func _animate_draw(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var card: CardInstance = step.args[1]
	var hand: Array[CardInstance] = step.frame.state.players[player_index].hand
	_screen.board_half(player_index).show_deck(_screen.game, step.frame.state.players[player_index])
	var face_up: bool = player_index == _screen.viewer_index
	var dealing: bool = step.frame.state.phase == MatchState.Phase.NOT_STARTED
	var duration: float = _queue.seconds(AnimationSettings.DEAL_SECONDS if dealing else AnimationSettings.DRAW_SECONDS)
	var from: Vector2 = _screen.board_half(player_index).deck_view().position
	var to := Vector2(HandRow.view_position(maxi(hand.find(card), 0), hand.size(), face_up))
	var shown_card: CardInstance = card if face_up else null
	var sprite: CardView = _hand_sprite(card, player_index, face_up)
	sprite.position = from
	_announce(AnimationMoment.CARD_DRAWN, _card_rect(from), shown_card, player_index, step)
	_fly(sprite, from, to, duration)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)
	_announce(AnimationMoment.CARD_LANDED, _card_rect(to), shown_card, player_index, step)


## De la main (ou de la défausse) à l'emplacement. La carte de l'adversaire quitte la rangée des dos,
## et ne se montre qu'à mi-chemin : l'événement l'a révélée.
func _animate_summon(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var entity: CardInstance = step.args[1]
	var target: CardView = _screen.board_half(player_index).slot_view(step.args[2], step.args[3])
	var from_discard: bool = _left_discard == entity
	_left_discard = null
	var source: CardView = null if from_discard else _hand_view_of(player_index, entity)
	if source == null and not from_discard:
		await _animate_token(step)
		return
	var from: Vector2 = _screen.board_half(player_index).discard_view().position if from_discard else source.position
	var face_up: bool = from_discard or _screen.hand_row(player_index).is_face_up()
	var sprite: CardView = _hand_sprite(entity, player_index, face_up)
	sprite.position = from
	if source != null:
		source.modulate.a = 0.0
	var duration: float = _queue.seconds(AnimationSettings.SUMMON_SECONDS)
	_announce(AnimationMoment.CARD_PLAYED, _card_rect(from), entity, player_index, step)
	_fly(sprite, from, target.position, duration)
	if not face_up:
		_reveal_halfway(sprite, entity, player_index, duration)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)
	_announce(AnimationMoment.SUMMON, _card_rect(target.position), entity, player_index, step)
	_announce(AnimationMoment.CARD_LANDED, _card_rect(target.position), entity, player_index, step)


## Un jeton paraît : il tombe sur son emplacement.
func _animate_token(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var token: CardInstance = step.args[1]
	var target: CardView = _screen.board_half(player_index).slot_view(step.args[2], step.args[3])
	var sprite: CardView = _board_sprite(token, player_index, step.frame.faces.get(token) as CardFace)
	var to: Vector2 = target.position
	var from: Vector2 = to - Vector2(0, AnimationSettings.TOKEN_DROP_PIXELS)
	sprite.position = from
	sprite.modulate.a = 0.0
	var duration: float = _queue.seconds(AnimationSettings.TOKEN_SECONDS)
	_fly(sprite, from, to, duration)
	sprite.create_tween().tween_property(sprite, "modulate:a", 1.0, duration)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)
	var moment: StringName = AnimationMoment.TOKEN_CREATED if step.event == &"token_created" else AnimationMoment.SUMMON
	_announce(moment, _card_rect(to), token, player_index, step)


## De la main à la zone de résolution, où le sort reste un instant visible.
func _animate_spell_cast(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var card: CardInstance = step.args[1]
	var source: CardView = _hand_view_of(player_index, card)
	var index: int = maxi(step.frame.state.resolution_zone.find(card), 0)
	var to := Vector2(ResolutionZone.card_position(index))
	var from: Vector2 = source.position if source != null else to - Vector2(0, AnimationSettings.TOKEN_DROP_PIXELS)
	var face_up: bool = source == null or _screen.hand_row(player_index).is_face_up()
	var sprite: CardView = _hand_sprite(card, player_index, face_up)
	sprite.position = from
	if source != null:
		source.modulate.a = 0.0
	var duration: float = _queue.seconds(AnimationSettings.SPELL_CAST_SECONDS)
	_announce(AnimationMoment.CARD_PLAYED, _card_rect(from), card, player_index, step)
	_fly(sprite, from, to, duration)
	if not face_up:
		_reveal_halfway(sprite, card, player_index, duration)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)
	_announce(AnimationMoment.SPELL_CAST, _card_rect(to), card, player_index, step)
	_announce(AnimationMoment.CARD_LANDED, _card_rect(to), card, player_index, step)
	await _wait(_queue.seconds(AnimationSettings.SPELL_PAUSE_SECONDS))


## Le sort résolu (ou sans effet) quitte la zone de résolution pour la défausse de son lanceur.
func _animate_spell_resolved(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var card: CardInstance = step.args[1]
	var source: CardView = null
	for view: CardView in _screen.resolution_views():
		if view.card == card:
			source = view
	if source == null:
		_show(step)
		return
	var to: Vector2 = _screen.board_half(player_index).discard_view().position
	var sprite: CardView = _hand_sprite(card, player_index, true)
	sprite.position = source.position
	source.modulate.a = 0.0
	var duration: float = _queue.seconds(AnimationSettings.SPELL_RESOLVE_SECONDS)
	_announce(AnimationMoment.SPELL_RESOLVED, _card_rect(source.position), card, player_index, step)
	_fly(sprite, source.position, to, duration)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)
	_announce(AnimationMoment.CARD_LANDED, _card_rect(to), card, player_index, step)


## Une carte de la main part en défausse ; l'événement la révèle.
func _animate_discard(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var card: CardInstance = step.args[1]
	var source: CardView = _hand_view_of(player_index, card)
	if source == null:
		_show(step)
		return
	var to: Vector2 = _screen.board_half(player_index).discard_view().position
	var sprite: CardView = _hand_sprite(card, player_index, true)
	sprite.position = source.position
	source.modulate.a = 0.0
	var duration: float = _queue.seconds(AnimationSettings.DISCARD_SECONDS)
	_fly(sprite, source.position, to, duration)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)
	_announce(AnimationMoment.CARD_DISCARDED, _card_rect(to), card, player_index, step)
	_announce(AnimationMoment.CARD_LANDED, _card_rect(to), card, player_index, step)


## Une créature change d'emplacement : elle glisse de l'un à l'autre.
func _animate_move(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var entity: CardInstance = step.args[1]
	var source: CardView = _board_view_of(entity)
	if source == null:
		_show(step)
		return
	var to: Vector2 = _screen.board_half(player_index).slot_view(step.args[2], step.args[3]).position
	var sprite: CardView = _copy_of(source)
	var from: Vector2 = source.position
	source.show_empty("")
	var duration: float = _queue.seconds(AnimationSettings.MOVE_SECONDS)
	_fly(sprite, from, to, duration)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)


# --- Attaque -------------------------------------------------------------------------------------------


## La flèche s'allonge vers la cible (l'écran l'a pointée), l'attaquant s'engage. La flèche dure plus
## que son pivot : à la fin de la flèche, il est couché. La file peut se vider là, quand le défenseur
## peut répondre (T39) : le pivot s'achève donc avec la flèche, sans attendre l'étape suivante. Son
## minuteur et l'animation de la carte peuvent finir dans la même image, le minuteur le premier (T34).
func _animate_attack_aimed(step: AnimationStep) -> void:
	_attack_attacker = step.args[1]
	_attack_target = step.args[2]
	_attack_hit_shown = false
	_attack_missed = false
	_show(step)
	if not await _wait(_queue.seconds(AnimationSettings.ARROW_SECONDS)):
		return
	if _pivot_ends_at > 0 and await _let_pivot_finish():
		var attacker_view: CardView = _board_view_of(_attack_attacker)
		if attacker_view != null:
			attacker_view.finish_pivot()


func _animate_damage(step: AnimationStep) -> void:
	var target: CardInstance = step.args[1]
	var amount: int = step.args[2]
	var source: CardInstance = step.args[3]
	var kind: MatchEvents.DamageKind = step.args[4]
	match kind:
		MatchEvents.DamageKind.ATTACK, MatchEvents.DamageKind.RIPOSTE:
			if kind == MatchEvents.DamageKind.RIPOSTE and not _attack_hit_shown:
				if not await _animate_blocked_attack(step):
					return
			if kind == MatchEvents.DamageKind.ATTACK:
				_attack_hit_shown = true
			await _lunge(source, target, step, amount)
		MatchEvents.DamageKind.POISON:
			await _hit(target, step, "-%d" % amount, AnimationSettings.POISON_COLOR, AnimationSettings.POISON_TEXT_COLOR,
				AnimationMoment.POISON_TICK, AnimationSettings.POISON_SECONDS, amount, true)
		_:
			await _hit(target, step, "-%d" % amount, AnimationSettings.HIT_FLASH_COLOR, AnimationSettings.DAMAGE_TEXT_COLOR,
				AnimationMoment.IMPACT, AnimationSettings.HIT_FLASH_SECONDS, amount, false)


## L'attaquant bondit vers sa cible ; au contact, la cible clignote en blanc, tremble, perd ses PV
## (le chiffre monte, ses PV défilent) ; puis il revient à sa place.
func _lunge(attacker: CardInstance, target: CardInstance, step: AnimationStep, amount: int) -> void:
	var generation: int = _generation
	var attacker_view: CardView = _board_view_of(attacker)
	var target_view: CardView = _board_view_of(target)
	if attacker_view == null or target_view == null:
		await _hit(target, step, "-%d" % amount, AnimationSettings.HIT_FLASH_COLOR, AnimationSettings.DAMAGE_TEXT_COLOR,
			AnimationMoment.IMPACT, AnimationSettings.HIT_FLASH_SECONDS, amount, false)
		return
	var home: Vector2 = attacker_view.position
	var sprite: CardView = _copy_of(attacker_view)
	attacker_view.show_empty("")
	var out: float = _queue.seconds(AnimationSettings.LUNGE_OUT_SECONDS)
	var back: float = _queue.seconds(AnimationSettings.LUNGE_BACK_SECONDS)
	var reach: Vector2 = _lunge_vector(home, target_view.position)
	var tween: Tween = sprite.create_tween()
	tween.tween_method(_place.bind(sprite, home, home + reach), 0.0, 1.0, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_method(_place.bind(sprite, home + reach, home), 0.0, 1.0, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_announce(AnimationMoment.ATTACK_LUNGE, _card_rect_of(sprite, home), attacker, _owner_in(step, attacker), step)
	if not await _wait(out):
		return
	var hit_duration: float = _impact(target, step, amount, generation)
	if generation != _generation:
		return
	if not await _wait(maxf(back, hit_duration)):
		return
	sprite.queue_free()
	if _hit_sprite != null:
		_hit_sprite.queue_free()
		_hit_sprite = null
	_show(step)


## Un coup d'attaque qui ne fait aucun dégât (Défense trop haute) : l'attaquant bondit, la cible
## tremble sans perdre de PV. Faux si l'animation a été arrêtée.
func _animate_blocked_attack(step: AnimationStep) -> bool:
	_attack_hit_shown = true
	var generation: int = _generation
	var attacker_view: CardView = _board_view_of(_attack_attacker)
	var target_view: CardView = _board_view_of(_attack_target)
	if attacker_view == null or target_view == null:
		return true
	var home: Vector2 = attacker_view.position
	var sprite: CardView = _copy_of(attacker_view)
	attacker_view.show_empty("")
	var out: float = _queue.seconds(AnimationSettings.LUNGE_OUT_SECONDS)
	var back: float = _queue.seconds(AnimationSettings.LUNGE_BACK_SECONDS)
	var reach: Vector2 = _lunge_vector(home, target_view.position)
	var tween: Tween = sprite.create_tween()
	tween.tween_method(_place.bind(sprite, home, home + reach), 0.0, 1.0, out).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_method(_place.bind(sprite, home + reach, home), 0.0, 1.0, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var attacker_owner: int = _owner_in(step, _attack_attacker)
	_announce(AnimationMoment.ATTACK_LUNGE, _card_rect_of(sprite, home), _attack_attacker, attacker_owner, step)
	if not await _wait(out):
		return false
	var target_sprite: CardView = _copy_of(target_view)
	target_view.show_empty("")
	_shake(target_sprite, _queue.seconds(AnimationSettings.HIT_FLASH_SECONDS))
	_float_text("0", AnimationSettings.MISS_TEXT_COLOR, target_sprite)
	var moment := _moment(AnimationMoment.BLOCKED, _card_rect_of(target_sprite), _attack_target, _owner_in(step, _attack_target), step)
	moment.kind = MatchEvents.DamageKind.ATTACK
	_queue.announce(moment)
	if not await _wait(maxf(back, _queue.seconds(AnimationSettings.HIT_FLASH_SECONDS))):
		return false
	sprite.queue_free()
	target_sprite.queue_free()
	if generation != _generation:
		return false
	_screen.redisplay()
	return true


## Le contact : la cible clignote, tremble, perd ses PV. Renvoie la durée de ce qui suit le contact. Sa
## copie (_hit_sprite) reste à sa place jusqu'au retour de l'attaquant (_lunge la libère).
func _impact(target: CardInstance, step: AnimationStep, amount: int, generation: int) -> float:
	var target_view: CardView = _board_view_of(target)
	var old_face: CardFace = target_view.face() if target_view != null else null
	_show(step)
	_board_view_of_attacker_hidden(step)
	var view_now: CardView = _screen_view_in(step, target)
	if view_now == null or generation != _generation:
		return 0.0
	var flash: float = _queue.seconds(AnimationSettings.HIT_FLASH_SECONDS)
	var sprite: CardView = _rolling_sprite(view_now, old_face, step, target)
	view_now.show_empty("")
	_flash(sprite, AnimationSettings.HIT_FLASH_COLOR, flash)
	_shake(sprite, flash)
	_float_text("-%d" % amount, AnimationSettings.DAMAGE_TEXT_COLOR, sprite)
	var moment := _moment(AnimationMoment.IMPACT, _card_rect_of(sprite), target, _owner_in(step, target), step)
	moment.amount = amount
	moment.kind = step.args[4]
	_queue.announce(moment)
	var roll: float = _roll_hp(sprite, old_face, step, target)
	_hit_sprite = sprite
	return maxf(flash, roll)


## Dégâts sans bond (sort, effet, poison, coût) ou soins : la cible clignote de cette couleur (et
## sursaute, pour le poison), un chiffre monte, ses PV défilent.
func _hit(
	target: CardInstance, step: AnimationStep, text: String, tint: Color, text_color: Color, moment_name: StringName,
	base_duration: float, amount: int, jolt: bool
) -> void:
	var target_view: CardView = _board_view_of(target)
	var old_face: CardFace = target_view.face() if target_view != null else null
	_show(step)
	var view_now: CardView = _screen_view_in(step, target)
	if view_now == null:
		return
	var duration: float = _queue.seconds(base_duration)
	var sprite: CardView = _rolling_sprite(view_now, old_face, step, target)
	view_now.show_empty("")
	_flash(sprite, tint, duration)
	if jolt:
		_jolt(sprite, duration)
	elif moment_name == AnimationMoment.IMPACT:
		_shake(sprite, duration)
	_float_text(text, text_color, sprite)
	var moment := _moment(moment_name, _card_rect_of(sprite), target, _owner_in(step, target), step)
	moment.amount = amount
	if step.event == &"damage_dealt":
		moment.kind = step.args[4]
	_queue.announce(moment)
	var roll: float = _roll_hp(sprite, old_face, step, target)
	if not await _wait(maxf(duration, roll)):
		return
	sprite.queue_free()
	_show(step)


func _animate_miss(step: AnimationStep) -> void:
	_attack_missed = true
	_show(step)
	var target: CardInstance = step.args[2]
	var view: CardView = _board_view_of(target)
	if view == null:
		view = _board_view_of(step.args[1])
	if view != null:
		_float_text(AnimationSettings.MISS_TEXT, AnimationSettings.MISS_TEXT_COLOR, view)
		_announce(AnimationMoment.ATTACK_MISSED, _card_rect_of(view), target, _owner_in(step, target), step)
	await _wait(_queue.seconds(AnimationSettings.HIT_FLASH_SECONDS))


## La fin de l'attaque : si son coup n'a fait aucun dégât, aucun événement ne l'a montré ; on le
## montre maintenant.
func _animate_attack_end(step: AnimationStep) -> void:
	if not _attack_hit_shown and not _attack_missed:
		if not await _animate_blocked_attack(step):
			return
	_attack_hit_shown = true
	_attack_attacker = null
	_attack_target = null
	_show(step)


# --- Mort, soins, statuts --------------------------------------------------------------------------------


## La créature tuée disparaît en fondu, et l'écran tremble légèrement. Sa carte ne rejoint la
## défausse, à l'écran, qu'à la fin du fondu.
func _animate_death(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var entity: CardInstance = step.args[1]
	var view: CardView = _board_view_of(entity)
	if view == null:
		_show(step)
		return
	var sprite: CardView = _copy_of(view)
	_screen.display_frame(step.frame.before_discarding(entity))
	var duration: float = _queue.seconds(AnimationSettings.DEATH_SECONDS)
	_announce(AnimationMoment.DEATH_START, _card_rect_of(sprite), entity, player_index, step)
	sprite.create_tween().tween_property(sprite, "modulate:a", 0.0, duration)
	_shake_screen(step)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)


func _animate_heal(step: AnimationStep) -> void:
	var amount: int = step.args[2]
	await _hit(step.args[1], step, "+%d" % amount, AnimationSettings.HEAL_COLOR, AnimationSettings.HEAL_TEXT_COLOR,
		AnimationMoment.HEAL, AnimationSettings.STATUS_FLASH_SECONDS, amount, false)


## Empoisonnée, ou en hémorragie : son icône paraît, un éclair de sa couleur passe sur la carte.
func _animate_status(step: AnimationStep) -> void:
	var entity: CardInstance = step.args[1]
	_show(step)
	var view: CardView = _screen_view_in(step, entity)
	if view == null:
		return
	var tint: Color = AnimationSettings.POISON_COLOR if step.event == &"entity_poisoned" else AnimationSettings.HEMORRHAGE_COLOR
	var duration: float = _queue.seconds(AnimationSettings.STATUS_FLASH_SECONDS)
	var sprite: CardView = _copy_of(view)
	view.show_empty("")
	_flash(sprite, tint, duration)
	_announce(AnimationMoment.STATUS_APPLIED, _card_rect_of(sprite), entity, step.args[0], step)
	if not await _wait(duration):
		return
	sprite.queue_free()
	_show(step)


# --- Compteurs, phase, commandants -----------------------------------------------------------------------


## Le compteur d'objectif monte : l'icône qui s'allume pulse d'un cadre doré.
func _animate_counter(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var counter: int = step.args[1]
	var threshold: int = step.args[2]
	_show(step)
	var shown: int = mini(counter, mini(threshold, ScreenLayout.MAX_OBJECTIVE_ICONS))
	if shown <= 0:
		return
	var rect: Rect2i = _screen.counters(player_index).objective_icon_rect(shown - 1)
	var duration: float = _queue.seconds(AnimationSettings.COUNTER_PULSE_SECONDS)
	var pulse := PulseRing.new(rect, AnimationSettings.COUNTER_PULSE_COLOR)
	add_child(pulse)
	pulse.grow(AnimationSettings.COUNTER_PULSE_GROW_PIXELS, duration)
	var moment := _moment(AnimationMoment.COUNTER_PULSE, rect, null, player_index, step)
	moment.amount = counter
	_queue.announce(moment)
	await _wait(duration)


## Le bandeau de phase : le texte de la nouvelle phase glisse depuis la droite jusqu'à sa place.
func _animate_phase(step: AnimationStep) -> void:
	_show(step)
	var bar: PhaseBar = _screen.phase_bar()
	var duration: float = _queue.seconds(AnimationSettings.PHASE_SLIDE_SECONDS)
	_kill(_phase_tween)
	if duration > 0.0:
		bar.band_text_offset = AnimationSettings.PHASE_SLIDE_PIXELS
		_phase_tween = bar.create_tween()
		_phase_tween.tween_method(
			func(progress: float) -> void: bar.band_text_offset = roundi(AnimationSettings.PHASE_SLIDE_PIXELS * (1.0 - progress)),
			0.0, 1.0, duration
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_announce(AnimationMoment.PHASE_SLIDE, ScreenLayout.PHASE_BAND, null, step.args[0], step)
	if not await _wait(duration):
		return
	bar.band_text_offset = 0


## Un commandant activé s'engage : il se couche (T23), puis clignote, et son effet se produit.
func _animate_commander(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var line: Board.Line = step.args[2]
	_show(step)
	var view: CardView = _screen.board_half(player_index).commander_view(line)
	var pivot: float = _queue.seconds(AnimationSettings.PIVOT_SECONDS)
	view.pivot(pivot)
	_announce(AnimationMoment.CARD_TAPPED, _card_rect_of(view), null, player_index, step)
	if not await _wait(pivot):
		return
	var duration: float = _queue.seconds(AnimationSettings.COMMANDER_FLASH_SECONDS)
	var sprite: CardView = _copy_of(view)
	_flash(sprite, AnimationSettings.HIT_FLASH_COLOR, duration)
	_announce(AnimationMoment.COMMANDER_ACTIVATED, _card_rect_of(view), null, player_index, step)
	if not await _wait(duration):
		return
	sprite.queue_free()


# --- Engagement (T23) --------------------------------------------------------------------------------------


## La carte s'engage : elle pivote d'un quart de tour dans le sens horaire, sur place, jusqu'à être
## couchée (CardView.pivot, sur la vue de son emplacement : ni copie ni double image). L'attaquant se
## couche pendant que la flèche de son attaque s'allonge : son étape n'attend pas la fin du pivot, que
## l'étape suivante (attack_declared) laisse tourner et que toute autre attend (_let_pivot_finish).
## Une créature qui change de ligne s'engage à sa place d'avant, où l'écran la montre encore (le moteur l'a
## déjà déplacée) : elle s'y couche, puis glisse couchée jusqu'à sa nouvelle place (entity_moved).
func _animate_tap(step: AnimationStep) -> void:
	var player_index: int = step.args[0]
	var entity: CardInstance = step.args[1]
	var view: CardView = _screen_view_in(step, entity)
	if view == null:
		_show(step)
		return
	var shown: CardView = _board_view_of(entity)
	if shown != null and shown != view:
		shown.show_card(_screen.game, entity, player_index, true, step.frame.faces.get(entity) as CardFace)
		view = shown
	else:
		_show(step)
	var duration: float = _queue.seconds(AnimationSettings.PIVOT_SECONDS)
	view.pivot(duration)
	_announce(AnimationMoment.CARD_TAPPED, _card_rect_of(view), entity, player_index, step)
	if _next_step_is(&"attack_declared", entity):
		_pivot_ends_at = Time.get_ticks_msec() + roundi(duration * 1000.0) if duration > 0.0 else 0
		return
	if await _wait(duration):
		view.finish_pivot()


## La carte (ou le commandant) se dégage : elle pivote d'un quart de tour dans le sens inverse, jusqu'à
## être debout. Les dégagements qui se suivent dans la file (au début du tour : les cartes engagées du
## joueur, puis ses commandants) se jouent ensemble, dans la première de leurs étapes et sur l'image de la
## dernière : toutes les cartes se redressent en même temps. Les étapes suivantes n'ont plus rien à
## montrer (_untapped_ahead).
func _animate_untap(step: AnimationStep) -> void:
	if _untapped_ahead.has(step):
		_untapped_ahead.erase(step)
		return
	var together: Array[AnimationStep] = [step]
	for pending: AnimationStep in _queue.pending():
		if pending.is_log_line():
			continue
		if not UNTAP_EVENTS.has(pending.event):
			break
		together.append(pending)
	var last: AnimationStep = together[-1]
	_show(last)
	var duration: float = _queue.seconds(AnimationSettings.PIVOT_SECONDS)
	var pivoting: Array[CardView] = []
	for untap: AnimationStep in together:
		if untap != step:
			_untapped_ahead.append(untap)
		var view: CardView = _untapped_view(untap, last.frame)
		if view == null:
			continue
		view.pivot(duration)
		pivoting.append(view)
		var card: CardInstance = untap.args[1] if untap.event == &"entity_untapped" else null
		_announce(AnimationMoment.CARD_UNTAPPED, _card_rect_of(view), card, untap.args[0], untap)
	if await _wait(duration):
		for view: CardView in pivoting:
			view.finish_pivot()


## La vue qui montre, dans cette image, la carte ou le commandant que dégage cette étape, ou null.
func _untapped_view(step: AnimationStep, frame: DisplayFrame) -> CardView:
	var half: BoardHalf = _screen.board_half(step.args[0])
	if step.event == &"entity_untapped":
		var place: BoardPlace = frame.place_of(step.args[1])
		return half.slot_view(place.line, place.slot) if place != null else null
	var commander: Commander = step.args[1]
	for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
		var view: CardView = half.commander_view(line)
		if view.mode == CardView.Mode.COMMANDER and view.commander.data == commander.data:
			return view
	return null


## La prochaine étape de la file, lignes du journal sautées, est cet événement, pour cette carte.
func _next_step_is(event: StringName, entity: CardInstance) -> bool:
	for pending: AnimationStep in _queue.pending():
		if pending.is_log_line():
			continue
		return pending.event == event and pending.args.size() > 1 and pending.args[1] == entity
	return false


## Le pivot de l'attaquant tourne encore pendant la flèche : toute autre animation attend sa fin (le bond
## part d'une carte couchée). Faux si l'animation a été arrêtée entre-temps.
func _let_pivot_finish() -> bool:
	var left: float = (_pivot_ends_at - Time.get_ticks_msec()) / 1000.0
	_pivot_ends_at = 0
	return await _wait(maxf(left, 0.0))


# --- Outils ------------------------------------------------------------------------------------------------


## L'écran passe à l'image de cette étape.
func _show(step: AnimationStep) -> void:
	_screen.display_frame(step.frame)


## Attend ce temps ; faux si l'animation a été arrêtée entre-temps (une nouvelle partie).
func _wait(duration: float) -> bool:
	var generation: int = _generation
	await _queue.wait(duration)
	return generation == _generation


## La vue de l'emplacement qui montre cette entité à l'écran, maintenant, ou null.
func _board_view_of(entity: CardInstance) -> CardView:
	if entity == null:
		return null
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var half: BoardHalf = _screen.board_half(player_index)
		for line: Board.Line in [Board.Line.FRONT, Board.Line.BACK]:
			for slot: int in RulesConfig.SLOTS_PER_LINE:
				var view: CardView = half.slot_view(line, slot)
				if view.mode == CardView.Mode.CARD and view.card == entity:
					return view
	return null


## La vue de l'emplacement de cette entité dans l'image de l'étape, ou null.
func _screen_view_in(step: AnimationStep, entity: CardInstance) -> CardView:
	var place: BoardPlace = step.frame.place_of(entity)
	if place == null:
		return null
	return _screen.board_half(step.frame.owner_of(entity)).slot_view(place.line, place.slot)


## Pendant le bond, l'emplacement de l'attaquant reste vide : sa copie est en l'air.
func _board_view_of_attacker_hidden(step: AnimationStep) -> void:
	var attacker: CardInstance = step.args[3]
	var view: CardView = _screen_view_in(step, attacker)
	if view != null:
		view.show_empty("")


## Le joueur dont le plateau porte cette entité, dans l'image de l'étape (ou à l'écran), ou -1.
func _owner_in(step: AnimationStep, entity: CardInstance) -> int:
	var owner: int = step.frame.owner_of(entity)
	if owner >= 0:
		return owner
	var view: CardView = _board_view_of(entity)
	return view.owner_index if view != null else -1


## La vue de cette carte dans la main affichée de ce joueur, ou null.
func _hand_view_of(player_index: int, card: CardInstance) -> CardView:
	var row: HandRow = _screen.hand_row(player_index)
	var index: int = row.index_of(card)
	var views: Array[CardView] = row.views()
	if index < 0 or index >= views.size():
		return null
	return views[index]


## Une copie volante d'une carte hors du plateau : sa face, ou son dos (main cachée).
func _hand_sprite(card: CardInstance, player_index: int, face_up: bool) -> CardView:
	var sprite: CardView = _new_sprite()
	if face_up:
		sprite.show_card(_screen.game, card, player_index, false)
	else:
		sprite.show_back(player_index)
	return sprite


## Une copie volante d'une entité en jeu, avec cette face (stats du moment).
func _board_sprite(card: CardInstance, player_index: int, face: CardFace) -> CardView:
	var sprite: CardView = _new_sprite()
	sprite.show_card(_screen.game, card, player_index, true, face)
	return sprite


## Une copie volante de ce que montre cette vue, à sa place.
func _copy_of(view: CardView) -> CardView:
	var sprite: CardView = _new_sprite()
	match view.mode:
		CardView.Mode.CARD:
			sprite.show_card(_screen.game, view.card, view.owner_index, view.in_play, view.face())
		CardView.Mode.COMMANDER:
			sprite.show_commander(view.commander, view.commander_line, view.owner_index)
		CardView.Mode.BACK:
			sprite.show_back(view.owner_index)
	sprite.position = view.position
	return sprite


func _new_sprite() -> CardView:
	var sprite := CardView.new(_glossary)
	sprite.show_slot = false
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sprite)
	return sprite


## La carte de l'adversaire, de dos, se montre à mi-chemin.
func _reveal_halfway(sprite: CardView, card: CardInstance, player_index: int, duration: float) -> void:
	var tween: Tween = sprite.create_tween()
	tween.tween_interval(duration * AnimationSettings.REVEAL_AT_PART)
	tween.tween_callback(func() -> void: sprite.show_card(_screen.game, card, player_index, false))


## Une copie qui montrera les PV d'avant le coup, puis les fera défiler.
func _rolling_sprite(view: CardView, old_face: CardFace, step: AnimationStep, target: CardInstance) -> CardView:
	var new_face: CardFace = step.frame.faces.get(target) as CardFace
	var face: CardFace = _face_copy(new_face) if new_face != null else null
	if face != null and old_face != null and old_face.values.has(CardFace.Stat.HP) and face.values.has(CardFace.Stat.HP):
		face.values[CardFace.Stat.HP] = old_face.values[CardFace.Stat.HP]
	var sprite: CardView = _new_sprite()
	if face != null:
		sprite.show_card(_screen.game, target, view.owner_index, true, face)
	else:
		sprite.show_card(_screen.game, target, view.owner_index, true, old_face)
	sprite.position = view.position
	return sprite


## Les PV de la copie défilent, un point à la fois, jusqu'à ceux de l'image de l'étape. Renvoie la
## durée du défilement.
func _roll_hp(sprite: CardView, old_face: CardFace, step: AnimationStep, target: CardInstance) -> float:
	var new_face: CardFace = step.frame.faces.get(target) as CardFace
	var face: CardFace = sprite.face()
	if new_face == null or old_face == null or face == null or not face.values.has(CardFace.Stat.HP):
		return 0.0
	if not old_face.values.has(CardFace.Stat.HP) or not new_face.values.has(CardFace.Stat.HP):
		return 0.0
	var from: int = old_face.values[CardFace.Stat.HP]
	var to: int = new_face.values[CardFace.Stat.HP]
	if from == to:
		return 0.0
	var duration: float = _queue.seconds(minf(AnimationSettings.HP_ROLL_SECONDS, absi(to - from) * AnimationSettings.HP_ROLL_STEP_SECONDS))
	sprite.create_tween().tween_method(
		func(value: float) -> void:
			face.values[CardFace.Stat.HP] = roundi(value)
			sprite.queue_redraw(),
		float(from), float(to), duration
	)
	return duration


## Une copie de cette face, champ par champ (les champs qu'elle aura plus tard aussi).
static func _face_copy(face: CardFace) -> CardFace:
	var copy := CardFace.new()
	for property: Dictionary in face.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var property_name: String = property["name"]
		var value: Variant = face.get(property_name)
		if value is Array:
			value = (value as Array).duplicate()
		elif value is Dictionary:
			value = (value as Dictionary).duplicate()
		copy.set(property_name, value)
	return copy


## Fait voler cette copie d'un point à un autre, par pixels entiers.
func _fly(sprite: CardView, from: Vector2, to: Vector2, duration: float) -> void:
	sprite.position = from
	sprite.create_tween().tween_method(_place.bind(sprite, from, to), 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## La copie à cette part du chemin, arrondie au pixel.
static func _place(progress: float, sprite: CardView, from: Vector2, to: Vector2) -> void:
	if is_instance_valid(sprite):
		sprite.position = from.lerp(to, progress).round()


## L'élan du bond : une part du chemin vers la cible, bornée, arrondie au pixel.
static func _lunge_vector(from: Vector2, to: Vector2) -> Vector2:
	var path: Vector2 = to - from
	var length: float = minf(path.length() * AnimationSettings.LUNGE_FRACTION, AnimationSettings.LUNGE_MAX_PIXELS)
	if path.is_zero_approx():
		return Vector2.ZERO
	return (path.normalized() * length).round()


## La copie prend cette couleur, puis la perd.
func _flash(sprite: CardView, tint: Color, duration: float) -> void:
	var material: ShaderMaterial = _flash_material(tint)
	sprite.material = material
	sprite.create_tween().tween_method(
		func(amount: float) -> void: material.set_shader_parameter("amount", amount), 1.0, 0.0, duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Un matériau d'éclair de cette couleur, à son plus fort.
static func _flash_material(tint: Color) -> ShaderMaterial:
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = FLASH_SHADER
	var material := ShaderMaterial.new()
	material.shader = _flash_shader
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("amount", 1.0)
	return material


## La copie tremble de gauche à droite, de quelques pixels, par sauts d'un pixel entier.
func _shake(sprite: CardView, duration: float) -> void:
	var home: Vector2 = sprite.position
	var steps: int = AnimationSettings.HIT_SHAKE_STEPS
	var tween: Tween = sprite.create_tween()
	for index: int in steps:
		var side: float = 1.0 if index % 2 == 0 else -1.0
		var amplitude: int = maxi(AnimationSettings.HIT_SHAKE_PIXELS - index / 2, 1)
		tween.tween_callback(_put_at.bind(sprite, home + Vector2(side * amplitude, 0)))
		tween.tween_interval(duration / (steps + 1))
	tween.tween_callback(_put_at.bind(sprite, home))


## La copie sursaute vers le haut, puis retombe (le poison), par pixels entiers.
func _jolt(sprite: CardView, duration: float) -> void:
	var home: Vector2 = sprite.position
	var top: Vector2 = home - Vector2(0, AnimationSettings.POISON_JOLT_PIXELS)
	var tween: Tween = sprite.create_tween()
	var rise: float = duration * AnimationSettings.POISON_JOLT_RISE_PART
	tween.tween_method(_place.bind(sprite, home, top), 0.0, 1.0, rise).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_place.bind(sprite, top, home), 0.0, 1.0, duration - rise).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


static func _put_at(sprite: CardView, at: Vector2) -> void:
	if is_instance_valid(sprite):
		sprite.position = at


## Un chiffre (ou « Raté ») monte au-dessus de la carte de cette vue, debout ou couchée, là où elle est.
func _float_text(text: String, color: Color, view: CardView) -> void:
	var card_rect: Rect2i = _card_rect_of(view)
	var top: int = card_rect.position.y + roundi(card_rect.size.y * AnimationSettings.FLOATING_TEXT_START_PART)
	var label := FloatingText.new(text, color, card_rect.position.x + card_rect.size.x / 2, top)
	add_child(label)
	label.rise_and_fade(
		AnimationSettings.FLOATING_TEXT_RISE_PIXELS, _queue.seconds(AnimationSettings.FLOATING_TEXT_SECONDS),
		AnimationSettings.FLOATING_TEXT_HOLD
	)


## L'écran tremble légèrement, de haut en bas : le plateau, les mains, le décor, ce calque. Le décor
## dépasse de l'écran en haut et en bas : rien ne se découvre.
func _shake_screen(step: AnimationStep) -> void:
	_announce(AnimationMoment.SCREEN_SHAKE, ScreenLayout.BOARD_AREA, null, step.args[0], step)
	var duration: float = _queue.seconds(AnimationSettings.SCREEN_SHAKE_SECONDS)
	if duration <= 0.0:
		return
	_kill(_shake_tween)
	_restore_shaken()
	for node: Control in _screen.shaken_nodes():
		_shaken[node] = node.position
	var steps: int = AnimationSettings.SCREEN_SHAKE_STEPS
	_shake_tween = create_tween()
	for index: int in steps:
		var side: int = 1 if index % 2 == 0 else -1
		var amplitude: int = maxi(AnimationSettings.SCREEN_SHAKE_PIXELS - index / 2, 1)
		_shake_tween.tween_callback(_offset_shaken.bind(side * amplitude))
		_shake_tween.tween_interval(duration / steps)
	_shake_tween.tween_callback(_restore_shaken)


func _offset_shaken(offset_y: int) -> void:
	for node: Control in _shaken:
		if is_instance_valid(node):
			node.position = _shaken[node] + Vector2(0, offset_y)


func _restore_shaken() -> void:
	for node: Control in _shaken:
		if is_instance_valid(node):
			node.position = _shaken[node]
	_shaken.clear()


static func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


## Le rectangle de la carte (40×56) dans une vue (44×60) posée là.
static func _card_rect(view_position: Vector2) -> Rect2i:
	return Rect2i(Vector2i(view_position) + ScreenLayout.CARD_IN_SLOT, ScreenLayout.CARD_SIZE)


## Le rectangle de la carte que dessine cette vue, posée à `at` (sa place, par défaut) : debout (40×56)
## ou couchée (56×40, T20). Les particules et les chiffres suivent la carte couchée.
static func _card_rect_of(view: CardView, at: Vector2 = Vector2.INF) -> Rect2i:
	var view_position: Vector2 = view.position if at == Vector2.INF else at
	var drawn: Rect2i = view.card_rect()
	return Rect2i(Vector2i(view_position) + drawn.position, drawn.size)


func _moment(moment_name: StringName, rect: Rect2i, card: CardInstance, player_index: int, step: AnimationStep) -> AnimationMoment:
	var moment := AnimationMoment.new(moment_name, rect, card, player_index)
	moment.event = step.event
	moment.args = step.args
	return moment


func _announce(moment_name: StringName, rect: Rect2i, card: CardInstance, player_index: int, step: AnimationStep) -> void:
	_queue.announce(_moment(moment_name, rect, card, player_index, step))


## Un cadre qui grandit autour d'un rectangle, puis s'efface : le compteur d'objectif qui monte.
class PulseRing:
	extends Control

	var _color: Color
	var _grown: int = 0:
		set(value):
			_grown = value
			queue_redraw()
	var _rect: Rect2i

	func _init(rect: Rect2i, color: Color) -> void:
		_rect = rect
		_color = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(ScreenLayout.SCREEN_SIZE)

	## Grandit de `pixels` en `duration` secondes en s'effaçant, puis disparaît.
	func grow(pixels: int, duration: float) -> void:
		if duration <= 0.0:
			queue_free()
			return
		var tween: Tween = create_tween()
		tween.tween_method(func(progress: float) -> void: _grown = roundi(pixels * progress), 0.0, 1.0, duration)
		var fade: Tween = create_tween()
		fade.tween_property(self, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fade.tween_callback(queue_free)

	func _draw() -> void:
		var ring := Rect2(Vector2(_rect.position), Vector2(_rect.size)).grow(_grown + 1)
		draw_rect(ring, _color, false, 1.0)
		draw_rect(ring.grow(-1), PixelTheme.OUTLINE, false, 1.0)
