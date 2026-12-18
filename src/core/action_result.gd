class_name ActionResult
extends RefCounted
## La réponse du moteur à une action demandée par un joueur : acceptée, ou refusée avec la raison,
## affichable au joueur.

var ok: bool = true
var reason: String = ""


static func accepted() -> ActionResult:
	return ActionResult.new()


static func refused(why: String) -> ActionResult:
	var result := ActionResult.new()
	result.ok = false
	result.reason = why
	return result
