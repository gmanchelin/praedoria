# L'escarmouche : le combat court contre des bandits

29 décembre 2026. **Validée par Gabriel comme base du premier essai** : règles reprises dans le GDD, tickets T41 à
T45. Rien n'est encore codé ni simulé. Les chiffres sont des
points de départ. Sauf mention contraire, les règles du GDD s'appliquent. Contexte : `RPG_vision.md`.

## En bref

- **Le bandit veut voler, pas tuer.** Une créature qu'il garde au repos sur sa ligne de front vole 1 Butin.
  À 5 Butins, il s'enfuit : c'est la défaite.
- **Le joueur doit vaincre 5 bandits** avant cela.
- **Durée visée : environ 10 tours**, les deux joueurs confondus, soit à peu près 5 minutes.
- Chaque Butin coûte un peu d'or, même en cas de victoire : gagner vite rapporte plus.

**D'où vient cette durée.** Les six parties du POC terminées par Gabriel font de 17 à 27 tours et ont duré de
6 à 31 minutes, pauses comprises (environ 15 minutes en médiane). La plus rapide tourne à 18 secondes par
tour, les autres entre 28 et 109. À 30 secondes par tour, 10 tours font 5 minutes.

## 1. Les objectifs

| Camp | Objectif | Condition |
| --- | --- | --- |
| Joueur | **Mettre les bandits en fuite** | +1 compteur Déroute par créature adverse non-jeton détruite, quelle que soit la cause. 5 = victoire. |
| Bandits | **Détrousser** | À la fin de leur phase de combat, s'ils contrôlent sur leur ligne de front une créature **dégagée**, en jeu depuis le début du tour : +1 compteur Butin. 5 = victoire. |

**Précisions**
- Un seul Butin par tour, quel que soit le nombre de voleurs.
- Attaquer ou changer de ligne engage : cette créature ne vole pas ce tour-là. Le bandit choisit donc
  entre frapper et voler.
- Une créature qui vient d'être invoquée ne vole pas. Il n'y a donc jamais de Butin au premier tour.
- Une créature arrivée au front par l'avancée automatique peut voler : elle n'est pas engagée.
- La Déroute compte aussi les morts par sort, poison ou riposte.
- Les deux compteurs ne montent jamais au même instant : pas de match nul de ce côté.

**Comment le joueur empêche le vol**
- Tuer les bandits du front pendant son tour. Le voleur y est à portée d'une créature de portée 1.
- L'engager : le Troubadour Batracien et la Brume du Marais prennent ici une vraie valeur.

**Pourquoi c'est court.** Le Butin sert d'horloge : si rien n'arrête les bandits, le match finit à leur 6e tour,
soit au tour 11 ou 12.

## 2. Le format

| Réglage | POC | Escarmouche |
| --- | --- | --- |
| Ressources au premier tour | 1 | **3**, puis +1 par tour |
| Terrain | Marécage | **Route**, neutre, sans effet |
| Commandants adverses | 2 | **Aucun** pour des bandits ordinaires |
| Deck, main, plateau | 30 cartes, 5 en main, 6 emplacements | Inchangés |

- Commencer à 3 ressources supprime les premiers tours presque vides.
- Sans commandants, les bandits sont plus lisibles et plus faibles que les héros. Un **chef de bande** avec
  ses commandants fera plus tard un combat plus dur.

**Qui commence**
- **Embuscade** (le bandit rattrape le joueur) : les bandits jouent en premier, et le joueur ne peut pas échanger
  ses commandants avant le combat.
- **Le joueur engage le combat** : il joue en premier et peut les échanger.

## 3. Le deck des bandits

Allégeance **Détrousseurs**, trois races : Rongeur, Mustélidé et Oiseau. C'est le premier deck uni par
l'allégeance plutôt que par la race. Ses créatures ont peu de Défense : les échanges sont rapides.

| Carte | Ex. | Type, race | Coût | Att/Déf/PV | Portée | Effet |
| --- | --- | --- | --- | --- | --- | --- |
| Rat Chapardeur | 3 | Rongeur | 1 | 1/0/2 | 1 | |
| Belette Coupe-Bourse | 3 | Mustélidé | 2 | 2/0/3 | 1 | |
| Pie Voleuse | 3 | Oiseau | 2 | 2/0/2 | 1 | (Vol, par sa race) |
| Rat Passeur | 3 | Rongeur | 2 | 1/1/2 | 1 | Quand cette créature meurt, piochez une carte. |
| Fouine Guetteuse | 3 | Mustélidé | 3 | 1/1/3 | 2 | Engager : l'une de vos autres créatures Détrousseurs gagne +1/0 jusqu'à la fin du tour. |
| Hermine Arbalétrière | 3 | Mustélidé | 3 | 3/0/2 | 2 | |
| Blaireau Cogneur | 3 | Mustélidé | 4 | 3/2/4 | 1 | Contre-attaque |
| Glouton, Chef de Bande | 1 | Mustélidé | 6 | 4/2/5 | 1 | Tant que cette créature est en jeu, vos autres Détrousseurs ont +1/0. |
| Main Leste | 3 | Sort rapide, Détrousseurs | 1 | | | Pendant votre phase de combat : dégagez l'une de vos créatures. |
| Poudre aux Yeux | 3 | Sort rapide | 1 | | | En réponse à une attaque adverse : l'attaquant a −2/0 jusqu'à la fin du tour. |
| Planque | 2 | Artéfact technologique | 2 | –/1/3 | | Engager : l'une de vos créatures Détrousseurs gagne +0/+1 jusqu'à votre prochain tour. |

Total : 30 cartes, dont 22 créatures.

**La carte signature est Main Leste** : une créature attaque, se dégage, puis vole ou attaque encore.

Les races Rongeur et Mustélidé n'ont pas de trait pour l'instant. Les exemplaires multiples du Glouton n'ont
pas de sens : il est unique.

## 4. Le camp du joueur, pour l'essai

- **Deck** : celui des Batraciens du POC, tel quel. Un deck de départ viendra avec le deckbuilding.
- **Commandants** : deux héros provisoires, plus faibles que Torita et Litoria.

| Héros | Ligne avant | Ligne arrière |
| --- | --- | --- |
| Le guerrier | Engager, 1 ressource : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour. | Engager, 1 ressource : l'une de vos créatures gagne +0/+1 jusqu'à votre prochain tour. |
| Le lettré | Engager : regardez la carte du dessus de votre deck ; vous pouvez la mettre en dessous. | Engager, 1 ressource : soignez 1 PV à l'une de vos créatures. |

L'effet avant du guerrier est l'Épée de bois de Gabriel, à 1 ressource au lieu de 0 : gratuit, il vaudrait celui
d'Eprex. Les noms des héros restent à choisir.

## 5. L'enjeu sur la carte

Montants provisoires : ils dépendront des prix en boutique.

| Issue | Effet |
| --- | --- |
| Victoire | +40 or, −5 par Butin volé, et parfois un matériau commun. Le gain net va de 20 à 40 or. |
| Défaite | −25 or (5 Butins) et 1 matériau commun. Jamais de matériau rare ou unique. |
| **Donner sa bourse** avant le combat | −25 or, pas de combat |

- On ne perd jamais plus que ce qu'on a.
- Après une défaite, le joueur reste sur place et le bandit disparaît : pas de retour à une sauvegarde.
- Un bandit vaincu ne revient pas tout de suite, pour qu'on ne puisse pas répéter le combat.

Pour l'essai, seul le match est joué : l'écran de fin affiche l'or gagné ou perdu, sans le garder.

## 6. Comment on saura que c'est réussi

**En simulation, sur 3 000 parties**

| Mesure | Cible |
| --- | --- |
| Victoires du joueur | 75 à 80 % |
| Durée moyenne | 9 à 11 tours |
| Parties de plus de 16 tours | moins de 5 % |
| Butin moyen lors d'une victoire | 2 à 3 |
| Matchs nuls | 0 |

Trois curseurs pour corriger, dans cet ordre : le seuil de Déroute (4 à 6), le seuil de Butin (4 à 6), les
ressources de départ (2 à 4).

**En jeu, par Gabriel**
- La partie dure-t-elle moins de 7 minutes ?
- Voit-on d'un coup d'œil quelle créature va voler ?
- Après trois combats de suite, a-t-on envie d'un quatrième ?

## 7. Ce qu'il faudra développer

1. **Le moteur** : deux objectifs, les ressources de départ réglables par scénario, un camp sans commandants
   (aujourd'hui, les deux camps en ont ou aucun), les cartes, les héros et leurs coûts en ressources.
2. **L'IA** : le bandit choisit qui vole et qui frappe ; l'IA du joueur vise les voleurs. C'est la partie la plus
   délicate, et les mesures de la section 6 en dépendent.
3. **L'écran** : le choix du scénario à l'écran titre, les nouveaux compteurs, une marque sur la créature qui
   s'apprête à voler. Images provisoires pour les nouvelles cartes.

## 8. Risques

- **Un match trop mécanique** : tuer le voleur à chaque tour pourrait devenir automatique. Main Leste, Poudre aux
  Yeux et la ligne arrière de portée 2 sont là pour l'éviter ; seul l'essai le dira.
- **Un blocage** : l'horloge s'arrête si le joueur engage le voleur à chaque tour sans rien tuer. La simulation
  dira si cela arrive.
- **Le deck du POC est peut-être trop fort** pour des bandits ordinaires.
