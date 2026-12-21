class_name TouchSettings
extends RefCounted
## Le jeu au doigt (T30, Android) : les réglages des gestes, tous ici.
##
## Godot imite la souris avec le premier doigt (réglage du projet input_devices/pointing/
## emulate_mouse_from_touch, actif par défaut) : un doigt posé déplace la souris imitée et appuie sur son
## bouton gauche, un doigt qui glisse la déplace bouton tenu. Les boutons, les fenêtres et le survol des
## cartes (la carte sous le doigt s'affiche dans le panneau de droite) marchent donc comme à la souris.
## Ce qui distingue un toucher d'un appui long (les cartes, les noms soulignés du texte, les compteurs)
## ignore le clic de cette souris imitée, qui part à l'appui, et lit le doigt lui-même (TouchGesture).

## Un doigt tenu sans glisser tant de secondes fait un appui long : la carte se verrouille dans le panneau
## de droite sans rien jouer. Le délai d'Android est du même ordre (0,4 à 0,5 s).
const LONG_PRESS_SECONDS: float = 0.5
## Un doigt qui glisse de plus de tant de pixels natifs n'est plus un toucher ni un appui long : il fait
## défiler un texte, ou change d'avis. Sur un téléphone en ×3, à peu près le seuil d'Android (8 dp).
const SLOP_PIXELS: float = 6.0
