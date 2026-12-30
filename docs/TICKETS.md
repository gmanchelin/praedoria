# Praedoria — Tickets du POC

Ordre de réalisation : T01 → T11, avec T04b entre T04 et T05, et T05 découpé en T05a puis T05b.
Les tickets T01 à T07 ne touchent pas à l'UI : tout se vérifie par des tests.
Chaque critère d'acceptation doit devenir au moins un test.

Référence des règles : `docs/GDD.md`. Référence des cartes : `data/`.

---

## T01 — Modèles de données et chargement des cartes

**Objectif** : représenter les cartes et les charger depuis `data/`.

**Périmètre**
- Ajouter une colonne `id` (snake_case, stable) aux CSV des decks si elle manque — demander avant.
- Modèles : `CardData` (commun), avec type Créature / Artéfact / Sort et sous-type (Sort normal ou
  rapide ; Artéfact biologique, technologique…), et `CommanderData`.
- Champs : id, nom, exemplaires, type, coût, attaque, défense, PV, portée, race, allégeance,
  traits (liste), texte d'effet.
- Chargeur : lit un CSV et produit une liste de `CardData` ; construit un deck (liste d'instances
  selon les exemplaires).
- Fichier de constantes de règles (voir CLAUDE.md).

**Critères d'acceptation**
- [ ] Le deck du Peuple du Grand-Étang et celui du Peuple des Prédateurs Aériens se chargent et font
      chacun exactement 30 cartes.
- [ ] Les traits sont parsés en liste (« Peau toxique, Contre-attaque » → 2 traits).
- [ ] Une carte Sort ou Artéfact sans attaque, portée, race ou allégeance se charge sans erreur
      (valeurs nulles gérées).
- [ ] Un CSV mal formé produit une erreur claire, pas un plantage silencieux.
- [ ] Une carte à plus de 3 exemplaires produit une erreur claire.

**Hors périmètre** : effets des cartes, logique de match.

---

## T02 — État du match et déroulement du tour

**Objectif** : un match qui avance tour par tour, sans combat.

**Périmètre**
- `MatchState` : deux joueurs, deck mélangé (RNG avec graine), main, défausse, ressources.
- Système d'événements du moteur (voir CLAUDE.md, règle 3).
- Phases : pioche → phase principale → phase de combat → fin de tour.
- Premier joueur défini par le scénario. Main de départ 5 cartes, sans mulligan.
- Ressources : +1 par tour, maximum 10, rechargées au début du tour ; les points non dépensés
  restent disponibles pendant le tour adverse.
- Deck vide : la défausse est remélangée pour former un nouveau deck.
- Fin de tour : au-delà de 8 cartes en main, défausse jusqu'à 8.

**Critères d'acceptation**
- [ ] Le premier joueur pioche dès son premier tour.
- [ ] Au tour N d'un joueur, son maximum de ressources vaut min(N, 10).
- [ ] Deux matchs avec la même graine donnent exactement les mêmes pioches.
- [ ] Deck vide + pioche → la défausse est remélangée, la pioche réussit.
- [ ] Main à 9 cartes en fin de tour → le joueur défausse 1 carte de son choix.
- [ ] Chaque changement de phase émet un événement.

---

## T03 — Plateau, invocation, engagement et jetons

**Objectif** : poser des cartes sur le plateau.

**Périmètre**
- Plateau : ligne de front et ligne arrière, 3 emplacements chacune, par joueur.
- Invoquer une créature (payer son coût) sur un emplacement libre de la ligne choisie ; pas en ligne
  arrière si la ligne de front n'a aucune créature.
- Artéfacts : ligne arrière uniquement, jamais déplacés.
- Engagement (tap) / dégagement au début du tour de son propriétaire.
- Jetons Têtard : 0/0, 1 PV, race Bébé Batracien, ne comptent pas comme Batraciens.
- **Batramorphose** : détruire 1 de ses jetons Têtard pour réduire de 1 le coût d'invocation de la créature.

**Critères d'acceptation**
- [ ] Impossible d'invoquer sans assez de ressources ou sur un emplacement occupé.
- [ ] Impossible d'invoquer en ligne arrière quand la ligne de front n'a aucune créature.
- [ ] Impossible de poser un artéfact en ligne de front.
- [ ] Les cartes engagées se dégagent au début du tour de leur propriétaire, pas avant.
- [ ] Batramorphose réduit le coût de 1 et détruit exactement 1 Têtard.
- [ ] Batramorphose : le Têtard détruit libère son emplacement ; s'il était la seule créature de front,
      la créature est invoquée en ligne de front.
- [ ] Un jeton détruit disparaît : il ne va pas en défausse.
- [ ] Un artéfact peut être posé en ligne arrière même sans créature de front.
- [ ] Un Têtard ne bénéficie pas des bonus « Batracien ».

---

## T04 — Combat

**Objectif** : la phase de combat complète, hors sorts.

**Périmètre**
- En phase de combat, chaque créature dégagée peut, en s'engageant : attaquer une cible éligible
  **ou** changer de ligne. **Vol** : attaquer et/ou changer de ligne, dans l'ordre choisi.
- Portée : 1 = ligne la plus proche ; 2 = une ligne plus loin, et seulement elle : la portée est une
  distance exacte (règle précisée pendant T08a ; voir GDD, « Portée et lignes »).
- Dégâts = Attaque de l'attaquant − Défense du défenseur (0 si négatif). Les dégâts persistent.
- Créature à 0 PV : détruite, va à la défausse (événement « créature tuée au combat »).
- **Contre-attaque** : si le défenseur survit, il riposte avec le même calcul.
- Les artéfacts sont des cibles valides (PV + Défense, pas d'attaque).
- Avancée automatique : dès qu'une ligne de front est vide, la ligne arrière avance (les artéfacts
  restent) ; pendant une attaque, à la fin de l'attaque (voir GDD, « Portée et lignes »).

**Critères d'acceptation**
- [ ] Une 3/2 qui attaque une 4/2 lui inflige 1 dégât ; avec Contre-attaque, la 4/2 riposte de 2.
- [ ] Attaque ≤ Défense : aucun dégât.
- [ ] Une créature de portée 1 ne peut pas cibler la ligne arrière adverse.
- [ ] Une créature de front de portée 2 peut cibler la ligne arrière adverse, même si notre ligne de
      front est occupée.
- [ ] Une créature de front de portée 2 ne peut pas cibler la ligne de front adverse (précisé pendant
      T08a).
- [ ] Dernière créature de front tuée → la ligne arrière avance à la fin du combat, pas avant.
- [ ] Une créature sans Vol ne peut pas changer de ligne et attaquer dans la même phase.
- [ ] La dernière créature de la ligne de front ne peut pas reculer.
- [ ] Une créature dégagée par un effet retrouve ses actions de combat.

---

## T04b — Traits

**Objectif** : les effets récurrents des cartes deviennent des traits, portés par la carte ou par sa
race.

**Périmètre**
- Vocabulaire : « trait » remplace « mot-clé » ; Croissance devient Batramorphose.
- `data/traits.csv` : le nom et l'effet de chaque trait (le texte des infobulles).
- `data/races.csv` : les traits de chaque race (Batracien : Batramorphose ; Oiseau : Vol).
- Une créature a les traits écrits sur sa carte et ceux de sa race, retrouvée par son nom exact.
- Les decks ne répètent plus les traits de race.

**Critères d'acceptation**
- [ ] Un Batracien a Batramorphose et un Oiseau a Vol par leur race, sans que leur carte l'écrive.
- [ ] Un Têtard (Bébé Batracien) n'a pas Batramorphose ; une race « Oiseau Charognard » n'aurait pas
      les traits des Oiseaux.
- [ ] Chaque race des decks et des jetons est décrite dans `races.csv`, chaque trait dans
      `traits.csv`.

---

## T05a — Sorts, réponses, attaque ratée, replay et poison

**Objectif** : jouer des sorts, y compris pendant le tour adverse.

**Périmètre**
- Sort joué → zone de résolution → effet → défausse. Un sort dont la cible n'est plus valide à sa
  résolution n'a pas d'effet ; son coût reste payé.
- Sort normal : jouable pendant sa phase principale. Sort rapide : jouable n'importe quand, en réponse
  ou sous la condition indiquée sur la carte. Sans fenêtre précisée dans son texte, il se joue à
  n'importe quelle phase, pioche et fin de tour comprises : ces phases doivent alors laisser aux
  joueurs l'occasion de le jouer.
- Un sort qui porte une race ou une allégeance ne peut cibler qu'une créature de cette race ou de
  cette allégeance.
- Fenêtre de réponse : l'adversaire peut répondre par **un** sort rapide ; pas de réponse à une
  réponse.
- Attaque ratée : la cible n'est plus éligible après une réponse, sans replay possible (voir
  ci-dessous) → l'attaque est ratée, l'attaquant reste engagé, puis fin du combat et avancée
  automatique éventuelle.
- Replay : une réponse amène une créature sur la ligne visée, ou détruit la cible, ou la met hors de
  portée, ou change la portée de l'attaquant, alors que d'autres cibles sont à portée (règle précisée
  pendant T08a) → l'attaquant choisit à nouveau sa cible, ou y renonce.
- Poison : « Peau toxique » empoisonne ; une créature empoisonnée subit 1 dégât à la fin du tour de
  chaque joueur.
- Le mécanisme des effets de cartes (`src/core/effects/`, retrouvés par id), testé avec trois cartes :
  Serres lacérantes, Brume du marais, Repli dans le Grand-Étang.
- Le moteur dit à tout moment quelle décision il attend, et de quel joueur (pour l'UI et l'IA).

**Critères d'acceptation**
- [ ] Un sort normal ne peut être joué que pendant la phase principale de son lanceur.
- [ ] Un sort rapide sans fenêtre précisée peut être joué pendant la pioche et pendant la fin de
      tour.
- [ ] Impossible de répondre à une réponse.
- [ ] Repli dans le Grand-Étang (race Batracien) ne peut pas cibler un Têtard.
- [ ] Repli dans le Grand-Étang sur la cible d'une attaque de portée 1, sans autre créature à portée
      → attaque ratée, attaquant engagé ; avec une autre créature à portée → replay.
- [ ] Une réponse qui amène une créature sur la ligne visée → l'attaquant choisit à nouveau sa cible.
- [ ] Poison : 1 dégât à chaque fin de tour, y compris celle de l'adversaire.

---

## T05b — Effets des cartes

**Objectif** : chaque carte des deux decks du POC fait ce que dit son texte.

**Périmètre**
- Capacités « Engager : » des créatures et des artéfacts : pendant sa phase principale, et pour les
  artéfacts aussi pendant sa phase de combat, entre deux attaques (règle précisée pendant T08a) ; on
  ne peut pas y répondre (GDD, Réponses).
- Effets déclenchés (créature tuée au combat, fin de tour), effets continus (bonus tant que la carte
  est en jeu), invocation depuis la défausse (Axolotl régénérant).
- Implémenter les effets de toutes les cartes des deux decks du POC.

**Critères d'acceptation**
- [ ] Éclosion n'est jouable qu'avec 2 emplacements libres ; la Grappe d'Œufs ne peut pas s'engager
      si le plateau est plein.
- [ ] L'Aigle royal ne se dégage qu'une fois par tour en tuant une créature.
- [ ] Chaque carte des deux decks a au moins un test de son effet.

---

## T06 — Objectifs et terrain

**Objectif** : gagner ou perdre un match selon le scénario.

**Périmètre**
- Système d'objectifs : une classe par type, qui écoute les événements du moteur ; compteurs visibles.
- Scénario « L'invasion du Grand-Étang » (voir GDD) :
  - Pacifistes (Peuple du Grand-Étang), **Contenir l'invasion** : à partir du 2e tour adverse, si l'adversaire termine sa
    phase de combat sans avoir blessé leurs créatures, et s'ils contrôlent au moins une créature :
    +1 Paix. 3 Paix = victoire.
  - Armée des prédateurs (Peuple des Prédateurs Aériens), **Décimer l'ennemi** : +1 Conquête par créature ennemie non-jeton tuée au combat ; +1 à la
    fin de leur tour si l'adversaire ne contrôle aucune créature à la fin de leur phase de combat.
    7 Conquête = victoire.
- Terrain Marécage : créatures de race Batracien +1/+1 et +1 PV ; au début de sa phase principale, chaque joueur peut
  invoquer un jeton Têtard.
- Scénario décrit en données (premier joueur, terrain, objectifs et leurs paramètres).

**Critères d'acceptation**
- [ ] Une attaque qui inflige au moins 1 dégât en phase de combat bloque la Paix ce tour.
- [ ] Poison ou sort de phase principale : ne bloque pas la Paix. Sort rapide qui blesse une créature
      en phase de combat : la bloque.
- [ ] Blesser un Têtard bloque la Paix.
- [ ] Aucune Paix au 1er tour adverse.
- [ ] Le Marécage ne propose pas de Têtard à un joueur dont le plateau est plein.
- [ ] Les jetons tués ne donnent pas de Conquête.
- [ ] Le match se termine dès qu'un compteur atteint son seuil.
- [ ] Changer un seuil dans les données du scénario change la condition, sans toucher au code.

---

## T07 — Commandants

**Objectif** : les deux commandants par allégeance.

**Périmètre**
- Deux commandants hors deck : un de front, un d'arrière ; jamais sur le plateau, ni attaquables.
- Chaque commandant a un effet selon sa ligne ; activation en s'engageant, sans coût en ressources ;
  un effet par commandant et par tour.
- En phase de combat : échanger la position des deux commandants.
- Implémenter les 4 commandants du POC.

**Critères d'acceptation**
- [ ] Un commandant ne peut utiliser qu'un effet par tour.
- [ ] Après échange, chaque commandant utilise l'effet de sa nouvelle ligne.
- [ ] Chaque commandant a un test par effet.

---

## T08a — Plateau jouable

**Objectif** : jouer un match complet à la souris, à deux joueurs sur le même écran.

**Périmètre**
- Plateau conforme au schéma du GDD : 2 lignes × 3 emplacements par joueur, commandants à gauche,
  deck et défausse à droite, ressources et compteurs d'objectif au-dessus et en dessous.
- Cartes = rectangles avec du texte (nom, coût, stats, race, allégeance, traits, effets).
- Zone de résolution des sorts.
- Actions : invoquer (avec ou sans Batramorphose), invoquer depuis la défausse (Axolotl régénérant),
  attaquer, changer de ligne, activer un effet, jouer un sort, répondre, passer, activer un
  commandant (`activate_commander`), échanger les commandants (`swap_commanders`).
- L'effet d'un commandant peut demander un choix : la carte à défausser (`EFFECT_DISCARD`, Prêtresse
  du Grand-Étang), ou l'ordre des cartes regardées (`DECK_ORDER`, Grand-Duc stratège :
  `cards_to_put_back()`), que seul ce joueur voit.
- Quand le moteur attend le joueur pour un sort rapide (`awaited_decision()`), une fenêtre lui
  demande : « Votre adversaire vient d'effectuer une action pour laquelle vous avez une réponse en
  main. Voulez-vous répondre ? » (GDD, Quand jouer un sort rapide).
- Sur le Marécage, au début de sa phase principale, le moteur propose un Têtard au joueur
  (`TERRAIN_TOKEN`) : choisir son emplacement, ou passer.
- Compteurs d'objectif : `objective_of()` (compteur, seuil, noms) et l'événement `objective_progressed`.
- Mode « deux joueurs humains sur le même écran » pour tester sans IA : le plateau reste fixe,
  Batraciens en bas ; on voit la main du joueur dont le moteur attend la décision, celle de l'autre
  face cachée.
- Le moteur énumère les actions possibles d'un joueur : l'UI s'en sert pour savoir quoi proposer,
  l'IA (T09) s'en servira pour choisir.

**Critères d'acceptation**
- [ ] Un match complet se joue de bout en bout à la souris, jusqu'à la victoire d'une allégeance.
- [ ] L'UI ne contient aucune règle : elle appelle l'API du moteur et affiche son état.
- [ ] Les actions impossibles sont grisées ou refusées avec un message clair.

---

## T08b — Lisibilité

**Objectif** : comprendre les cartes sans ouvrir le GDD.

**Périmètre**
- Infobulles au survol : un trait affiche son effet, une race ses traits, une allégeance quelques
  lignes de lore.
- Le lore des allégeances vit dans `data/allegiances.csv` : premier jet de Claude, tiré du GDD, que
  Gabriel relit et réécrit.
- Statuts en marqueurs sur la carte : un crâne pour le poison, une goutte de sang pour
  l'hémorragie.

**Critères d'acceptation**
- [ ] Chaque trait, race et allégeance affiché sur une carte a son infobulle.
- [ ] Une créature empoisonnée ou qui subit Hémorragie porte son marqueur.

---

## T09 — IA adverse basique

**Objectif** : jouer contre le Peuple des Prédateurs Aériens.

**Périmètre**
- L'IA joue via la même API que le joueur.
- Après chaque action du joueur, l'IA prend le même bref délai (moins d'une seconde), qu'elle ait un
  sort rapide jouable ou non : son temps de réflexion ne trahit pas sa main. Elle ne se sert pas de
  ce que le moteur révèle de la main du joueur (il ne l'attend que s'il a un sort rapide jouable).
- Stratégie simple, guidée par son objectif : jouer ce qu'elle peut payer, attaquer les cibles qu'elle
  peut tuer, bloquer la Paix adverse quand c'est possible.
- Elle décide aussi du Têtard que lui propose le Marécage (`TERRAIN_TOKEN`), active et échange ses
  commandants, et fait les choix qu'ils demandent (ordre des cartes du Grand-Duc stratège).
- Mode simulation : IA contre IA en headless, N parties, taux de victoire par allégeance.

**Critères d'acceptation**
- [ ] L'IA ne fait jamais d'action illégale.
- [ ] Un match IA contre IA se termine toujours (pas de boucle infinie).
- [ ] La simulation de 1 000 parties sort un taux de victoire par allégeance.
- [ ] Les matchs nuls de la simulation sont listés avec leur graine, pour être rejoués : un nul est
      un bug à étudier (GDD, Matchs nuls).

---

## T10 — Écran d'avant-combat

**Objectif** : préparer le joueur avant le match.

**Périmètre**
- Affiche : notre condition de victoire, celle de l'adversaire (formulation de l'Oracle), qui joue en
  premier, les effets des deux commandants adverses, un bouton « Lancer le combat ».
- Le joueur peut y échanger la position de ses deux commandants (`MatchSetup.swap_starting_commanders`).

**Critères d'acceptation**
- [ ] Toutes les informations viennent des données du scénario, rien n'est codé en dur.
- [ ] Le bouton lance le match avec la bonne configuration.

---

## T11 — Équilibrage

**Objectif** : un match serré à armes égales, et un net avantage, sans être écrasant, pour les
Batraciens attaqués chez eux.

**Point de départ** : sur 1 000 parties simulées (T09), les Batraciens gagnent 96,5 % des matchs sur
le Marécage.

**Cibles**, en simulation IA contre IA :
- sans terrain : environ 50 % de victoires pour chaque camp ;
- sur le Marécage : 70 à 75 % de victoires pour les Batraciens. Être attaqué à domicile doit les
  avantager.

**Périmètre**
- La simulation se joue aussi sans terrain (`--sans-terrain`), pour mesurer les deux decks seuls. Son
  bilan donne le compteur d'objectif moyen de chaque camp dans ses défaites : il dit si le perdant est
  passé près de la victoire.
- Avant de toucher aux chiffres, vérifier que l'IA joue correctement les deux decks : un défaut de
  l'IA fausserait l'équilibrage.
- Leviers, du plus léger au plus lourd : les seuils des objectifs (`data/scenarios.csv`, conçus comme
  des curseurs de difficulté), le bonus du Marécage (`data/terrains.csv`), puis les cartes et les
  commandants.
- Gabriel valide chaque changement de données ou de règle avant le merge.

**Critères d'acceptation**
- [ ] Sur 5 000 parties sans terrain, chaque camp gagne entre 45 et 55 % des matchs.
- [ ] Sur 5 000 parties sur le Marécage, les Batraciens gagnent entre 70 et 75 % des matchs.
- [ ] Aucun match nul, aucune partie en erreur.

---

# Après le POC : rendre le combat vivant

Le POC a répondu à sa question : le match est fun. Il reste à le rendre vivant : du mouvement, du son,
de l'art. Le moteur (`src/core/`) ne bouge pas : ces tickets touchent l'outillage, l'UI, les images et
le son. Les règles d'architecture du CLAUDE.md restent valables : l'UI lit l'état du moteur et réagit à
ses événements, sans contenir de règle.

Ordre de réalisation : T12 → T19. T17 (bible artistique) n'attend pas : c'est surtout le travail de
Gabriel, à mener en parallèle des tickets T12 à T16. T20 et T21 viennent des retours de Gabriel sur le
premier rendu (20 décembre) : ils suivent T19, comme T22 et T23, venus de ses demandes suivantes.

Direction artistique déjà fixée : pixel art en 640×360 natifs, affiché ×3 en 1080p. Gabarits dans
`data/images/gabarits/`, premiers portraits dans `data/images/praedoria-art/`.

---

## T12 — Outillage : tests automatiques sur GitHub

**Objectif** : chaque push et chaque pull request lance la suite de tests, sans action de personne.

**Périmètre**
- Un workflow GitHub Actions : il installe Godot (la version de `project.godot`) en headless, importe
  le projet (`--import`), lance GUT et échoue si un test échoue.
- Il lance aussi une courte simulation IA contre IA (100 parties) : un nul ou une partie en erreur est
  un bug (GDD, Matchs nuls).
- Le statut du workflow s'affiche sur chaque pull request.
- Commiter le skill Ponytail installé pour le projet (`.claude/skills/ponytail/`, `skills-lock.json`).

**Critères d'acceptation**
- [ ] Une pull request dont un test échoue est marquée en échec sur GitHub.
- [ ] Un fichier de test qui ne compile pas fait échouer le workflow (voir `tests/test_test_suite.gd`).
- [ ] Un nul ou une partie en erreur dans la simulation fait échouer le workflow.

**Hors périmètre** : l'export automatique du jeu, la publication.

---

## T13 — Découpage de l'écran de match

**Objectif** : préparer l'UI aux animations, sans rien changer à ce que voit le joueur.

**Périmètre**
- `src/ui/match_screen.gd` (environ 1 200 lignes) est découpé selon les zones du gabarit : plateau,
  main, panneau de droite (carte zoomée, texte de la carte, actions et journal), bandeau de phase,
  ressources et compteurs d'objectif. Chaque zone a son script.
- Un point d'entrée unique reçoit les événements du moteur côté UI et les distribue aux zones : c'est
  là que T15 branchera la file d'animations.
- Aucun changement de comportement ni de rendu.

**Critères d'acceptation**
- [ ] Tous les tests passent ; leurs attentes ne changent pas (seul l'accès aux éléments de l'écran
      peut changer).
- [ ] Chaque zone du gabarit a son propre script.
- [ ] Un match complet se joue exactement comme avant (contrôle par Gabriel).

**Hors périmètre** : le nouveau rendu (T14), les animations (T15).

---

## T14 — Écran en pixel art 640×360

**Objectif** : l'écran suit le gabarit `data/images/gabarits/ecran_1920x1080_annote.png`, net au pixel.

**Périmètre**
- Résolution de base 640×360, mise à l'échelle par multiples entiers (×3 en 1080p, bandes noires si
  la fenêtre n'est pas un multiple), filtre « nearest » : aucun flou.
- Disposition du gabarit : emplacements 44×60, mini-cartes 40×56, carte zoomée 120×168 dans le
  panneau de droite, ressources en icônes 8×8, compteurs d'objectif en icônes 12×12, bouton
  « Fin de phase » en cadre extensible 16×16, main de l'IA en dos de cartes dont seul le bas dépasse.
- Une police pixel lisible, sous licence libre (validé par Gabriel).
- Les images sont des données, lues dans `data/images/`. Une carte a deux images, retrouvées par son
  id : la grande illustration (`data/images/cartes/<id>.png`, carte zoomée) et la vignette 36×36
  (`data/images/cartes/<id>_vignette.png`, mini-carte). Tant qu'une image manque, une image provisoire
  la remplace. Voir `docs/ART.md`.
- L'écran d'avant-combat passe lui aussi en 640×360.

**Critères d'acceptation**
- [ ] En 1920×1080, un pixel du jeu fait exactement 3×3 pixels d'écran, sans flou.
- [ ] Une carte sans illustration affiche l'image provisoire, sans erreur.
- [ ] Ajouter une illustration se fait en déposant un fichier, sans toucher au code.
- [ ] Tout le texte reste lisible en 1080p (contrôle par Gabriel).

**Questions ouvertes**
- Quelle police pixel : Claude en propose deux ou trois, Gabriel choisit.

**Hors périmètre** : l'art définitif (T18), les animations (T15).

---

## T15 — Animations du combat

**Objectif** : on voit et on sent ce qui se passe, même avec des images provisoires.

**Périmètre**
- File d'animations : le moteur résout tout instantanément ; l'UI met ses événements en file et les
  anime un par un, dans l'ordre d'émission. L'écran rejoint l'état du moteur quand la file est vide.
- Animations :
  - survol : la carte se soulève ;
  - pioche (deck → main), invocation (main → emplacement), sort (main → zone de résolution →
    défausse) ;
  - attaque : l'attaquant bondit vers sa cible puis revient ; la cible clignote en blanc et tremble ;
  - dégâts en chiffres qui montent, PV qui défilent jusqu'à leur nouvelle valeur ;
  - mort : la créature disparaît en fondu ; légère secousse de l'écran ;
  - poison : sursaut vert à la fin du tour ;
  - compteur d'objectif qui pulse quand il monte ; bandeau de phase qui glisse.
- Le tour de l'IA se suit à l'œil : chaque action s'anime avant la suivante.
- Durées et amplitudes dans un seul fichier de réglages (pas de nombres magiques).

**Critères d'acceptation**
- [ ] Les événements d'une action s'animent dans l'ordre où le moteur les a émis.
- [ ] Pendant une animation, aucune action du joueur n'est envoyée au moteur.
- [ ] Une action de l'IA ne commence à s'animer qu'une fois l'animation précédente finie.
- [ ] Le délai de l'IA reste le même, qu'elle ait un sort rapide jouable ou non (T09) : les
      animations ne trahissent pas sa main.
- [ ] Une animation joue toujours jusqu'au bout : un clic ne la termine pas (décision de Gabriel).
- [ ] Les tests de l'écran tournent avec des durées nulles.

**Hors périmètre** : le son (T16), les particules (T19).

---

## T16 — Bruitages et musiques

**Objectif** : chaque moment important du match s'entend.

**Périmètre**
- Bruitages : carte piochée, carte jouée, invocation, coup qui blesse, coup sans dégât, créature
  tuée, poison, compteur d'objectif qui monte, bouton, victoire, défaite.
- Les sons sont des données, dans `data/audio/`. Ils partent depuis la file d'animations de T15,
  au bon moment de l'animation.
- Musiques : combat, avant-combat, victoire, défaite. La musique de combat d'avant T16 était provisoire
  (un fichier personnel de Gabriel) : elle est remplacée par une musique libre de droits.
- Volumes de la musique et des effets réglables séparément.
- Chaque son a sa source, son auteur et sa licence notés dans un fichier de crédits dans
  `data/audio/`.

**Critères d'acceptation**
- [ ] Un son manquant ne bloque rien : le moment reste muet, avec un avertissement dans la console.
- [ ] Le son d'un coup part à l'impact de l'animation, pas au départ de l'attaquant.
- [ ] Chaque fichier de `data/audio/` figure dans les crédits.

**Sources possibles** : jsfxr (bruitages rétro), packs Kenney (CC0), freesound (licence à vérifier
son par son : CC-BY oblige à citer l'auteur).

---

## T17 — Bible artistique

**Objectif** : fixer les règles visuelles avant de produire l'art. Un document, pas de code.

**Périmètre** : `docs/ART.md`. Claude propose un premier jet, Gabriel le réécrit.
- Palette : une palette fixe et limitée, déclinée par peuple et pour le Marécage. Point de départ :
  les couleurs des deux portraits existants.
- Langage de formes : rond et doux pour les proies, anguleux pour les prédateurs.
- Tailles : portrait 64×64, illustration 112×96, mini-carte 40×56, carte zoomée 120×168,
  emplacement 44×60, icônes 8×8 et 12×12, écran 640×360.
- Règles de dessin : contour, direction de la lumière, tramage ou non, pas d'anti-aliasing
  automatique.
- Animations : nombre d'images et durée par animation.
- Références visuelles, outils (Aseprite ou Pixelorama ; générateurs d'images spécialisés en pixel art
  à évaluer) et licences.

**Critères d'acceptation**
- [ ] Les deux portraits existants respectent la bible, ou la bible est ajustée.
- [ ] Chaque taille utilisée par l'écran (T14) y figure.

---

## T18a — Habillage de l'interface

**Objectif** : l'interface du match en art définitif.

**Périmètre**
- Gabriel produit, en suivant la bible : fond du Marécage 640×360, cadres de cartes par peuple, dos de
  carte, emplacements, bouton, icônes (ressources, Paix, Conquête, poison, hémorragie, stats).
- Claude les intègre au fur et à mesure.
- Un test liste les images manquantes ou à la mauvaise taille.

**Critères d'acceptation**
- [ ] Le test des images signale toute image d'interface manquante ou à la mauvaise taille.
- [ ] L'interface du match n'utilise plus aucune image provisoire.

---

## T18b — Illustrations des cartes et des commandants

**Objectif** : chaque carte et chaque commandant a son illustration.

**Périmètre**
- Gabriel produit, pour chaque carte des deux decks et chaque jeton, la grande illustration (112×96)
  et la vignette (36×36), et le portrait des quatre commandants (64×64).
- Le test des images de T18a couvre aussi les illustrations.

**Critères d'acceptation**
- [ ] Le test des images signale toute carte, tout jeton ou tout commandant sans illustration.
- [ ] Un match complet se joue sans aucune image provisoire.

---

## T19 — Particules et transitions

**Objectif** : la touche finale.

**Périmètre**
- Particules en pixel art, aux couleurs de la bible : bulles vertes pour le poison, plumes quand un
  Oiseau est touché, ambiance du Marécage (lucioles, brume).
- Transitions entre les écrans : avant-combat → match → fin du match.

**Critères d'acceptation**
- [ ] Les particules restent sur la grille des pixels : ni flou, ni rotation hors grille.
- [ ] Les particules ne cachent jamais une information (stats, PV, marqueurs).

---

## T20 — Réagencement de l'écran de match

**Objectif** : l'écran suit la maquette de Gabriel (`docs/maquettes/ecran_combat_2026-12-20.png`) :
le plateau au centre, les décisions dans des fenêtres par-dessus.

**Périmètre**
- Le plateau se recentre. La zone de résolution passe à sa gauche, à mi-hauteur entre les deux camps.
  Chaque joueur garde ses ressources et son compteur d'objectif à gauche, du côté de son camp ; le
  bouton principal reste en bas à gauche. La main de l'IA et l'en-tête du match (scénario, terrain)
  restent en haut, la main du joueur en bas, le panneau de droite (carte zoomée, texte, actions) à
  droite.
- Les noms des lignes (« Ligne de front », « Ligne arrière ») disparaissent.
- Le bouton « Échanger » n'apparaît que pendant la phase de combat, entre les deux commandants du
  joueur.
- Une carte engagée se couche : tournée de 90° dans le sens horaire (bible, section 6). Les
  emplacements sont assez espacés pour qu'une carte couchée ne chevauche jamais sa voisine.
- Les fenêtres qui demandent une décision s'ouvrent au milieu du plateau, par-dessus :
  - répondre ou passer ;
  - l'invocation du Têtard par le Marécage, qui devient une fenêtre « Accepter » / « Refuser ». Après
    « Accepter », le joueur choisit l'emplacement du Têtard, comme aujourd'hui.
- Le bouton « Menu » devient un bouton carré à icône (une roue dentée, proposition) ; il ouvre le même
  menu qu'Échap. À côté, un bouton carré à icône de feuille écrite ouvre le journal complet du combat,
  comme avant T14. Le même bouton ou Échap le referme.
- Le décor du Marécage suit le nouveau plateau : la dalle, la pierre de résolution, les marges.

**Critères d'acceptation**
- [ ] Plus aucun nom de ligne à côté du plateau (les textes des commandants les gardent, T22).
- [ ] Le bouton « Échanger » n'est visible que pendant la phase de combat du joueur, quand l'échange
      est permis.
- [ ] Une carte engagée est couchée ; deux cartes couchées voisines ne se chevauchent pas.
- [ ] La fenêtre de réponse et celle du Têtard s'ouvrent au centre du plateau.
- [ ] Le bouton du journal montre tout le journal du match, depuis le premier tour.
- [ ] La disposition suit la maquette (contrôle par Gabriel).

**Hors périmètre** : le dessin des cartes (T21).

---

## T21 — Cartes refaites selon la bible

**Objectif** : les cartes, leurs icônes et leurs statuts suivent l'anatomie fixée par Gabriel le
20 décembre (`docs/ART.md`, section 6).

**Périmètre**
- Mini-carte : coût en haut à gauche, PV en haut à droite, vignette au centre, bandeau Attaque,
  Défense, Portée en bas.
- Carte zoomée : coût en haut à gauche, PV en haut à droite, nom entre les deux ; la grande
  illustration ; le type et la race, sur deux lignes s'il le faut (la fenêtre de l'illustration et le
  bandeau du bas rétrécissent de quelques pixels : l'illustration est rognée, jamais réduite) ;
  l'Attaque et la Défense dans un petit cartouche en bas à gauche, la Portée en bas à droite.
- Un seul dos de carte pour les deux peuples.
- Icônes : un œil pour la portée ; la ressource devient un rond orange clair, du même orange et de la
  même forme que la case du coût.
- Statuts : le crâne du poison dans un cercle vert, la goutte de l'hémorragie dans un cercle noir. Ils
  ressortent sur la carte zoomée et s'animent légèrement : le sang goutte ; des bulles de poison
  violettes remontent, traversent le crâne et ressortent par ses yeux.
- Les scripts de `tools/art/interface/`, le test des images et la section 6 de la bible suivent.

**Critères d'acceptation**
- [ ] La mini-carte et la carte zoomée suivent l'anatomie de la bible pour les créatures, les
      artéfacts, les sorts, les jetons et les commandants.
- [ ] Un type ou une race trop longs passent sur deux lignes sans rien chevaucher.
- [ ] Les deux peuples ont le même dos de carte.
- [ ] Les animations des statuts restent sur la grille des pixels.
- [ ] Un statut se voit d'un coup d'œil sur la carte zoomée (contrôle par Gabriel).

**Hors périmètre** : les illustrations des personnages, en attente d'une meilleure méthode de création
(Gabriel).

---

## T22 — Textes des commandants et glossaire au survol

**Objectif** : le texte complet d'une carte va à l'essentiel (demande de Gabriel, 20 décembre).

**Périmètre**
- Commandants : leurs deux effets s'affichent toujours dans le même ordre, la ligne de front puis la
  ligne arrière, chacun précédé du nom de sa ligne. L'effet de la ligne où se tient le commandant est
  en blanc, l'autre en gris. Partout où l'écran montre ces effets : le panneau de droite et l'écran
  d'avant-combat.
- Le texte complet d'une carte ne montre plus les traits de sa race ni le lore de son allégeance. Ils
  s'affichent au survol de leur nom, dans la ligne du type (« Créature · Batracien – Pacifistes »), dans
  une petite fenêtre en pixel art près de la souris.
- Ces deux noms ressortent pour inviter au survol : une couleur à part et un soulignement d'un pixel
  (proposition), plus clairs quand la souris passe dessus.
- Les traits de la carte elle-même (Vol, Poison…) et l'effet de ses statuts restent dans le texte.

**Critères d'acceptation**
- [ ] Pour chaque commandant, sur l'une ou l'autre ligne, l'effet de la ligne de front s'écrit avant
      celui de la ligne arrière.
- [ ] L'effet de la ligne où se tient le commandant est en blanc, l'autre en gris.
- [ ] Le texte complet d'une carte ne contient ni les traits de sa race ni le lore de son allégeance.
- [ ] Survoler la race montre ses traits, survoler l'allégeance montre son lore ; la fenêtre se ferme
      quand la souris s'en va.
- [ ] La race et l'allégeance se distinguent du reste du texte d'un coup d'œil (contrôle par Gabriel).

---

## T23 — La carte qui se couche et se redresse

**Objectif** : on voit une carte s'engager et se dégager (demande de Gabriel, 20 décembre).

**Périmètre**
- Quand une carte ou un commandant s'engage, il pivote de 90° dans le sens horaire jusqu'à être couché
  (T20) ; quand il se dégage, il pivote en sens inverse jusqu'à être debout.
- L'animation passe par la file de T15, au moment de l'événement qui engage ou dégage. Au dégagement
  du début de tour, toutes les cartes du joueur se redressent ensemble.
- Pendant le pivot, la carte reste dessinée dans la grille de 640×360 : ses pixels gardent la taille
  de ceux du jeu, sans lissage. C'est la seule rotation permise par la bible (section 8, à compléter).
- Durée dans le fichier de réglages des animations.

**Critères d'acceptation**
- [ ] Une carte qui s'engage pivote dans le sens horaire, une carte qui se dégage dans l'autre sens.
- [ ] Au début du tour, les cartes engagées se redressent toutes en même temps.
- [ ] Les tests de l'écran tournent avec des durées nulles.
- [ ] Le pivot se voit sans ralentir le jeu (contrôle par Gabriel).

---

## T24 — Direction japonaise et Tritus en samouraï

**Objectif** : la bible suit la direction que Gabriel a donnée le 21 décembre (Batraciens dans un Japon
médiéval, références d'ambiance), et un premier portrait la met à l'épreuve.

**Périmètre**
- `docs/ART.md` : les réponses de Gabriel (sections 1, 3, 5, 6, 7, 10 et questions ouvertes) ; plus
  aucune référence aux deux portraits de test de Gabriel.
- Le portrait de test du général (`data/images/praedoria-art/portrait_crapaud_general.*`) est supprimé ;
  celui de l'Oracle reste, tant qu'un meilleur ne le remplace pas.
- La palette gagne les couleurs vives des Batraciens : Jade, Rainette, Dendrobate, Jaune, Tatouage,
  Laque.
- `docs/art/references/` : les planches d'ambiance de Gabriel, ignorées par Godot (`.gdignore`).
- Le pilote : Tritus en samouraï, portrait 64×64 et vignette 36×36, dessinés en estampe (aplats,
  contour franc, peu de tons).
- Les outils de `tools/art/` : la planche de comparaison montre l'image d'avant au lieu du portrait de
  Gabriel ; l'aperçu d'un portrait le pose sur le vrai fond de portrait du peuple.

**Critères d'acceptation**
- [ ] La bible ne cite plus les portraits de test comme référence et ne se contredit plus sur les
  Batraciens et les Oiseaux.
- [ ] Le portrait et la vignette de Tritus respectent les règles de livraison (`python tools/art/check.py`).
- [ ] Le portrait de Tritus est à la hauteur du reste de l'écran (contrôle par Gabriel) ; sinon, on le
  reprend avant de refaire les autres. Refusé le 21 décembre (trop raide, de face) : repris en T26.

---

## T25 — Cadres des Oiseaux en acier et rouge

**Objectif** : le cadre brun-roux des cartes des Oiseaux déplaît à Gabriel (21 décembre) ; il passe aux
couleurs des Oiseaux de la bible : acier clair, liseré rouge, noir et blanc.

**Périmètre**
- Les cadres, cases et cartouches `_oiseaux` de `data/images/interface/` (scripts de
  `tools/art/interface/`), et les fonds de portrait des Oiseaux s'il le faut.

**Critères d'acceptation**
- [x] Plus aucun brun-roux sur les cartes des Oiseaux (test : `test_the_birds_cards_have_no_russet`).
- [ ] Les deux camps se distinguent toujours d'un coup d'œil sur le plateau (contrôle par Gabriel).

---

## T26 — Tritus en scène

**Objectif** : Gabriel refuse le samouraï de face de T24 (« trop rigide ») et décrit le sien : peau
marron aux traits bordeaux, une petite tige de bambou dans la bouche, une expression ferme, de trois
quarts, en contre-plongée, la main sur le fourreau, prêt à dégainer son katana, dans un champ dégagé aux
teintes du marécage, un temple japonais au loin. Les commandants ont désormais une illustration en scène.

**Périmètre**
- `tools/art/portraits/general_batracien.py` : l'illustration 112×96 (`illustration()`, le personnage
  seul dans `figure()`), le portrait 64×64 recadré du personnage, la vignette 36×36 redessinée.
- La palette gagne Brun (6) et Bordeaux (3).
- `ImageLibrary.commander_illustration(id)` : `portraits/<id>_illustration.png`, facultative (son absence
  n'est pas une image manquante). La carte zoomée d'un commandant la montre quand elle existe ; sinon,
  comme avant, le fond de portrait du peuple et le portrait 64×64.
- `tools/art/build.py` et `check.py` : la règle de l'illustration de commandant (112×96, opaque,
  32 couleurs).
- `docs/ART.md` : le cadrage des commandants (pose dynamique, trois quarts, en scène), le nouveau Tritus,
  les trois images d'un commandant.

**Critères d'acceptation**
- [x] Les images de Tritus respectent les règles de livraison (`python tools/art/check.py`).
- [x] Un test : l'illustration d'un commandant est facultative, retrouvée par son nom, gardée en cache.
- [ ] Tritus a une pose et une personnalité, et sa scène est à la hauteur du reste de l'écran (contrôle
  par Gabriel) ; sinon, on le reprend avant de refaire Litoria. **Refusé** par Gabriel (« très mal
  dessiné ») : remplacé par T27.

---

## T27 — Torita, Shogun Kaeru, repris de PixelLab

**Objectif** : dessiner un personnage par le calcul a échoué trois fois. Gabriel a généré son commandant
sur PixelLab, à partir de son prompt (un crapaud à la peau orange, en armure de shogun rouge, kabuto
rouge et or, un roseau dans la bouche, la main sur son katana, un matin de brume au marais et un temple
au loin), et l'a renommé : Tritus, Général Batracien devient **Torita, Shogun Kaeru** (l'id
`general_batracien` ne change pas). Claude reprend l'image pour en tirer les trois images du commandant.

**Périmètre**
- `docs/art/sources/` : l'image d'origine (la variante choisie, 128×128 avec son cadre) et la planche des
  quatre variantes, gardées telles quelles, hors de Godot.
- `tools/art/reprise.py` : reprendre une image générée (zone utile sans le cadre, couleurs jumelles
  fondues, couleur de palette la plus proche en OKLab sans fondre deux tons d'un dégradé, recadrage à
  l'échelle d'origine, détourage par les couleurs du fond, limite du nombre de couleurs).
- `tools/art/portraits/general_batracien.py` : l'illustration 112×96, le portrait 64×64 détouré et la
  vignette 36×36, trois cadrages de l'image d'origine (122×122 utiles), jamais réduite.
- La palette gagne Orange (3), Dorure (3) et Matin (4), les couleurs qui font l'identité de l'image.
- Le nom, dans `data/commanders.csv`, le GDD, les commentaires et les tests.
- `docs/ART.md`, `tools/art/README.md`, `data/images/CREDITS.md` : les personnages viennent de PixelLab,
  la méthode de reprise, les crédits et la licence.

**Critères d'acceptation**
- [x] Les images de Torita respectent les règles de livraison (`python tools/art/check.py`), et aucune
  autre image ne change.
- [x] La carte et l'écran d'avant-combat affichent « Torita, Shogun Kaeru » (tests du chargement des
  commandants et de l'écran d'avant-combat).
- [ ] Torita, dans le jeu, est fidèle à l'image choisie sur PixelLab (contrôle par Gabriel).

---

## T28 — Finitions : le poison vert, la victoire, le son de la pioche

**Objectif** : les retours de Gabriel du 21 décembre.

**Périmètre**
- **Le poison est vert partout**, comme son icône et ses bulles de particules : plus aucun violet dans
  ses marqueurs de statut (mini-carte, carte zoomée, marqueurs animés de `interface/statuts/`).
- **La phrase de fin** « Victoire de Peuple… » se reformule (par exemple « Victoire du Peuple du
  Grand-Étang ! »), partout où elle s'affiche : fenêtre de fin, journal, à un et à deux joueurs.
- **Le son de la pioche** est trop fort, et la pioche de départ (5 cartes) sonne comme une rafale de
  mitraillette. Baisser son volume propre ; quand plusieurs cartes sont piochées d'un coup, un seul son,
  ou des sons espacés et adoucis (`AudioSettings`, `SoundPlayer`, `SoundTable`).
- Les autres points ouverts de la nuit du 20 (noms qui défilent sur la carte zoomée, chiffres des cartes
  couchées, fenêtres sur le bandeau de phase, fenêtre d'illustration des sorts) restent tels quels
  (décidé par Gabriel).

**Critères d'acceptation**
- [x] Plus aucun violet pour le poison (test sur les couleurs ou les images, et capture).
- [x] Un test : la pioche de départ ne lance pas 5 sons de pioche rapprochés à plein volume.
- [x] La phrase de fin est correcte dans les deux modes (test).
- [ ] Le son de la pioche est agréable (contrôle par Gabriel).

---

## T29 — La carte zoomée à deux modes et les infobulles qui restent

**Objectif** : sur PC, Gabriel perd la carte zoomée quand son curseur, en allant faire défiler le texte
du panneau de droite, passe sur une autre carte. Sur mobile, son doigt masque l'infobulle qu'il doit
maintenir.

**Périmètre**
- **Le survol**, comme aujourd'hui : la carte sous le curseur s'affiche dans le panneau de droite.
- **Le verrou** : un clic sur une carte (main, plateau, commandant, zone de résolution, défausse) la
  verrouille dans le panneau. Tant qu'elle est verrouillée, survoler d'autres cartes ne change pas la
  vue. Un clic ailleurs (sur une autre carte, qui se verrouille à son tour, ou hors des cartes) ou Échap
  enlève le verrou. Le clic garde son action habituelle (sélectionner, jouer, cibler). Un signe discret
  montre le verrou (proposition : un liseré sur la carte verrouillée et un petit cadenas dans le panneau).
- **Le texte du panneau** défile à la molette et au glisser sans perdre la carte.
- **Les infobulles** des races et des allégeances : un clic sur le nom souligné ouvre l'infobulle et la
  garde ouverte jusqu'au prochain clic ailleurs ; le survol continue de l'ouvrir.

**Critères d'acceptation**
- [x] Tests : verrou par un clic, survol sans effet pendant le verrou, verrou enlevé par un clic ailleurs
  et par Échap, l'action du clic inchangée, infobulle gardée ouverte par un clic.
- [ ] Le confort de lecture sur PC (contrôle par Gabriel).

---

## T30 — Jouer au doigt (Android)

**Objectif** : l'export Android existe depuis le 21 décembre, mais le jeu suppose une souris : sans
survol, on ne voit ni la carte zoomée ni les infobulles.

**Périmètre**
- **Sans survol** : toucher une carte fait ce que fait un clic (son action et le verrou de T29). Un
  appui long la verrouille dans le panneau sans rien jouer : de quoi lire une carte adverse sans
  l'attaquer.
- **Les infobulles** s'ouvrent d'un appui et restent ouvertes (T29).
- **Le texte du panneau** défile au glisser du doigt.
- **Les zones à toucher** : les petits boutons (16×16 natifs) gagnent une zone de toucher plus large,
  sans changer leur dessin.
- Ne pas toucher aux réglages d'export Android de `project.godot` ni à `export_presets.cfg` (locaux à
  Gabriel).

**Critères d'acceptation**
- [x] Tests avec des événements tactiles : appui, appui long, glisser.
- [ ] Une partie jouée au doigt sur le téléphone de Gabriel (contrôle par Gabriel).

---

## T31 — L'écran titre

**Objectif** : le jeu s'ouvre directement sur l'avant-combat ; il lui faut une entrée.

**Périmètre**
- Au lancement, un écran titre sur le décor du Marécage (640×400, avec son ambiance) : le titre
  « Praedoria » (Jacquard 12), puis Nouvelle partie (l'avant-combat), À deux joueurs, Réglages (volumes,
  plein écran : ceux du menu Échap) et Quitter.
- Les transitions de T19 entre l'écran titre et l'avant-combat ; la musique d'avant-combat.
- Les options de la ligne de commande (`--deux-joueurs`, `--seed=`) et les outils de capture gardent leur
  effet (proposition : elles sautent l'écran titre). L'outil de capture gagne l'état `titre`.

**Critères d'acceptation**
- [x] Tests : chaque bouton mène où il faut ; les options de la ligne de commande sautent l'écran titre.
- [ ] L'écran titre (contrôle par Gabriel).

---

## T32 — Prompts PixelLab des sorts, des artéfacts et des commandants

**Périmètre**
- `docs/art/prompts_pixellab.md` gagne, en français et en anglais, sur le même modèle : les 10 sorts et
  artéfacts (des scènes et des objets, 128×128), les 3 commandants à refaire (Litoria, Eprex, Bubos : en
  scène, de trois quarts, une pose qui dit leur caractère, `docs/ART.md` section 1) et l'Oracle.

**Critères d'acceptation**
- [x] 14 prompts complets, en français et en anglais.

---

## T33 — Les sorts et les artéfacts dessinés par Claude

**Objectif** : les sorts et les artéfacts sont des objets et des scènes, plus proches du décor (que
Gabriel aime) que les personnages. Claude les dessine ; Gabriel comparera avec PixelLab (T32).

**Périmètre**
- 10 cartes, chacune une illustration 112×96 et une vignette 36×36, un script par carte dans
  `tools/art/cartes/` : Grappe d'Œufs du Grand-Étang, Palissade de Roseaux, Brume du Marais, Repli dans
  le Grand-Étang, Éclosion (Batraciens) ; Nid de Guet, Autel des Serres Lacérantes, Cri de Chasse,
  Serres Lacérantes, Curée (Oiseaux).
- Le style du décor du Marécage (`tools/art/interface/decor_marecage.py`) : aplats, trames, lumière en
  haut à gauche. Pas de personnage en pied ; une serre ou une silhouette lointaine au plus.
- Les couleurs de la palette existante seulement.

**Critères d'acceptation**
- [ ] `python tools/art/check.py` sans défaut ; les images vues dans le jeu (`planche_cartes`).
- [ ] À la hauteur du décor (contrôle par Gabriel), sinon PixelLab.

---

## T34 — Des cartes plus vivantes (proposition à valider)

**Objectif** : Gabriel trouve Éclosion et Curée peu jouées et difficiles à utiliser, trop de cartes sans
effet, et le Hoplite Crapaud-Buffle avec le Soldat Salamandre Ancestrale rend la partie quasi ingagnable
pour les Oiseaux une fois en jeu. Il veut des cartes plus marquantes, même à faible coût, des deux côtés.

**Périmètre**
- **Éclosion** (proposé par Gabriel) : coût 1, invoquez un jeton Têtard, puis piochez une carte.
- **Curée** (proposé par Gabriel) : jusqu'à la fin du tour, vos Oiseaux en jeu infligent 1 dégât de plus
  quand leur attaque inflige des dégâts. Son coût se règle par la simulation.
- **Un effet ou un trait** pour la plupart des créatures qui n'en ont pas, des deux côtés ; des cartes à
  faible coût plus marquantes.
- **Le verrou du Hoplite et de la Salamandre Ancestrale** : le casser.
- Une proposition écrite (`docs/propositions/T34_cartes.md` : chaque changement, sa raison, les
  chiffres), puis le code (cartes, effets, IA, textes, tests, GDD sur la branche), puis la simulation :
  sans terrain ≈ 50 %, Batraciens 70–75 % sur le Marécage, aucun nul.
- **Rien n'est mergé** : la pull request attend la validation de Gabriel.

**Critères d'acceptation**
- [x] La proposition, avec les taux de victoire mesurés (1 000 parties avec et sans terrain).
- [x] L'IA joue les cartes changées (mesuré dans la simulation).
- [ ] Validation par Gabriel avant tout merge.

---

## T35 — Pixeliser une image d'un générateur gratuit

**Objectif** : Gabriel a atteint la limite gratuite de PixelLab. Les générateurs gratuits généralistes
(Google Gemini, Adobe Firefly, ChatGPT…) font des images « à l'air pixel art » d'environ 1024 pixels :
leurs faux pixels sont de gros carrés flous, sur une grille un peu irrégulière, souvent en JPEG, jamais
sur notre palette. PixelLab donnait du vrai pixel art 128×128, que `tools/art/reprise.py` (T27) sait
reprendre. Il faut le chemin entre les deux.

**Périmètre**
- `tools/art/pixelise.py` : d'une telle image, tirer une vraie image native. La grille des faux pixels
  (le nombre de pixels donné, par exemple 128 de large, ou compté d'après l'écart entre les bords
  voisins), chaque ligne posée sur un bord réel (une grille irrégulière est suivie) ; chaque case lue en
  son centre (la médiane du tiers du milieu), jamais une moyenne à travers le bord flou de deux cases ;
  les couleurs de bruit fondues ; au choix, le nombre de couleurs limité ou la palette imposée. Il écrit
  `docs/art/sources/<nom>_natif.png`, que `reprise.py` reprend comme une image de PixelLab
  (`reprise.py` ne change pas : on l'importe). Une image sans aucune grille (perchance.org) : le compte
  ne vaut rien, le script refuse d'écrire et demande `--largeur 128`.
- **La preuve** (`--essai`) : les deux vraies images de PixelLab, Torita et la Sentinelle (la variante en
  bas à gauche de sa planche, gardée dans `docs/art/sources/`), sont abîmées comme par un générateur
  (agrandies ×7,7, floutées, en JPEG), pixelisées, et comparées pixel à pixel à l'original.
- `tools/art/README.md` : comment se servir d'un générateur gratuit (le prompt : « pixel art on a 128×128
  grid, large clean pixels, flat colors, no gradients, no anti-aliasing » ; Torita et la Sentinelle en
  images de référence, pour que la troupe se ressemble ; exporter en PNG plutôt qu'en JPEG), puis
  `pixelise.py`, puis `reprise.py`.
- `docs/ART.md`, section 10 : vérifier les conditions de chaque générateur pour l'usage commercial ;
  le contenu généré par IA se déclare sur Steam.

**Critères d'acceptation**
- [x] `python tools/art/pixelise.py --essai` retrouve au moins 95 % des pixels de Torita et de la
  Sentinelle abîmées (écart perçu sous 3, couleurs jumelles fondues), le nombre de pixels donné ou
  compté (mesuré : 99,3 % et 99,8 %).
- [x] Les résultats regardés agrandis (aperçus de l'essai : original, image abîmée, résultat, pixels
  manqués).
- [ ] Une vraie image d'un générateur gratuit, pixelisée puis reprise, à la hauteur de PixelLab
  (contrôle par Gabriel).

---

## T36 — La Grenouille Sentinelle, reprise de PixelLab

**Objectif** : Gabriel a généré la Grenouille Sentinelle (`grenouille_sentinelle`) sur PixelLab, avec
son prompt de `docs/art/prompts_pixellab.md` (une jeune grenouille de guet vert tendre, en armure de
fantassin de laque rouge, un jingasa sur la tête, une lance yari, une tour de guet dans les roseaux), et
a choisi la variante en bas à gauche de la planche de quatre. Claude la reprend comme Torita (T27) et
remplace la Sentinelle dessinée par script de la nuit du 20 décembre.

**Périmètre**
- `docs/art/sources/` : la variante choisie (128×128 avec son cadre) et la planche des quatre
  variantes, gardées telles quelles.
- `tools/art/cartes/grenouille_sentinelle.py` : un script de reprise sur le modèle de
  `portraits/general_batracien.py`, l'illustration 112×96 et la vignette 36×36, deux cadrages de l'image
  d'origine (124×124 utiles), jamais réduite. Sur la mini-carte, le coût et les PV couvrent les 9
  premiers pixels des coins du haut : le visage et le jingasa restent lisibles entre eux.
- `tools/art/reprise.py` : le détourage par le contour (`outlined_mask`), pour un sujet qui a les
  couleurs de son fond (une grenouille verte dans un marais vert).
- La palette gagne Laque rouge (4) et Vert tendre (1), les couleurs qui font l'identité de l'image ;
  `docs/art/palette.png` redessinée, `docs/ART.md` section 3.
- `data/images/CREDITS.md`, `tools/art/README.md`.

**Critères d'acceptation**
- [x] Les images de la Sentinelle respectent les règles de livraison (`python tools/art/check.py`), et
  aucune autre image ne change (`python tools/art/build.py`, puis `git status`).
- [x] Sur la mini-carte, la pointe du jingasa, les yeux et la bouche se lisent entre les cases du coût
  et des PV (captures `planche_cartes` et `debut`).
- [ ] La Sentinelle, dans le jeu, est fidèle à l'image choisie sur PixelLab (contrôle par Gabriel).

---

## T37 — Créatures, commandants et Oracle venus de Perchance

**Objectif** : Gabriel a généré sur [Perchance](https://perchance.org/ai-pixel-art-generator), un
générateur gratuit, les 20 créatures, le Têtard, trois commandants (Litoria, Eprex, Bubos) et l'Oracle,
avec les prompts de `docs/art/prompts_pixellab.md` (l'Oracle avec sa capuche : le générateur ne savait
pas dessiner le crâne de kappa). Claude les ramène à de vrais pixels et les reprend comme Torita (T27),
pour en tirer les images du jeu. Elles remplacent les images dessinées la nuit du 20 décembre, la
Sentinelle de PixelLab (T36) et le portrait de test de l'Oracle.

**Périmètre**
- `docs/art/sources/` : les 24 originaux (`<id>_perchance.jfif`, 768×768), leur version native 128×128
  (`<id>_natif.png`, `pixelise.py --largeur 128 --couleurs 48`) et, pour 20 vignettes, une version
  native plus grossière de la même image (`<id>_vignette_natif.png`, 96, 80, 72 ou 64 cases de large) où
  le visage tient en 36×36.
- `tools/art/cartes/<id>.py` (20 créatures et le Têtard) : un script de reprise par carte, l'illustration
  112×96 et la vignette 36×36, jamais réduites. `tools/art/portraits/<id>.py` (Litoria, Eprex, Bubos,
  l'Oracle) : l'illustration en scène 112×96 (pas pour l'Oracle), le portrait 64×64 détouré et la
  vignette 36×36.
- La palette gagne Axolotl (2), Cobalt (1), Toxique (2), Turquoise (1), Rouge vif (1) et Orbe (1), les
  couleurs qui font un personnage et s'écartaient de plus de 6 ; `docs/art/palette.png` redessinée,
  `docs/ART.md` section 3.
- L'écran d'avant-combat montre le nouvel Oracle (`data/images/portraits/crapaud_oracle.png`, retrouvé
  par `ImageLibrary.portrait`) ; le portrait de test de Gabriel (`data/images/praedoria-art/`) est
  retiré.
- `docs/ART.md` (sections 1, 3 et 7), `tools/art/README.md` (le chemin de Perchance),
  `data/images/CREDITS.md` (les conditions d'usage commercial de Perchance ne sont pas claires : à
  vérifier avant une sortie), `docs/art/prompts_pixellab.md` (la note de l'Oracle).

**Critères d'acceptation**
- [x] Les 24 personnages respectent les règles de livraison (`python tools/art/check.py`) ; la nouvelle
  palette ne change aucune autre image (Torita, les sorts, les artéfacts, l'interface et le décor :
  `python tools/art/build.py`, puis `git status`).
- [x] Sur la mini-carte, chaque visage se lit et les yeux restent hors des cases du coût et des PV
  (captures `planche_cartes`, `debut`, `milieu`, `survol`).
- [x] L'écran d'avant-combat montre le portrait de l'Oracle venu de Perchance (test de l'écran
  d'avant-combat, capture `avant_combat`).
- [ ] Chaque personnage, dans le jeu, est fidèle à l'image générée sur Perchance (contrôle par Gabriel).

---

## T38 — La Rainette vise l'adversaire, pas de soin sans blessure, le verrou ne gêne plus

**Objectif** : trois réponses de Gabriel au bilan du 22 décembre. La Rainette ne vise qu'une créature
adverse (question 4) ; dans la même logique, un soin n'est pas proposé quand aucune de nos créatures
n'est blessée. Le verrou du zoom (T29) ne gêne plus le jeu : choisir un attaquant le verrouillait, et
survoler les cibles ne les montrait plus (question 9).

**Périmètre**
- **Magicienne Rainette** : « Engager : infligez 1 dégât à une créature adverse. »
  (`data/deck_batrachians.csv`, avec l'accord de Gabriel ; `DamageCreatureEffect` prend la forme de ses
  cibles). Serres Lacérantes vise toujours n'importe quelle créature.
- **Les soins** (Guérisseuse de la Couveuse, Litoria en ligne arrière) ne ciblent qu'une créature blessée,
  qui a perdu au moins 1 PV (`HealCreatureEffect`) : sans créature blessée, la capacité n'est pas proposée,
  ni au joueur ni à l'IA, et ne s'engage pas pour rien. GDD, Combat et précisions sur les cartes.
- **Le verrou** : un clic qui joue ou choisit (une carte à jouer, un attaquant, une cible, une carte de la
  fenêtre du Grand-Duc qu'il numérote) ne verrouille plus la carte, et enlève le verrou d'avant ; seul le
  clic qui n'a rien à faire (lire une carte) et l'appui long au doigt verrouillent. Toute action jouée,
  même depuis la liste du panneau de droite, enlève le verrou. Le texte d'accueil du panneau le dit : « si
  elle n'a rien à jouer, un clic l'y garde ». L'outil de capture remplace `t29_verrou_main` par
  `t38_main_choisie` (une carte de la main choisie, sans verrou) et `t38_attaquant_cible` (un attaquant
  choisi, sa cible lue au survol).

**Critères d'acceptation**
- [x] La Rainette ne peut viser que les créatures adverses, des deux lignes.
- [x] Sans créature blessée, ni la Guérisseuse ni Litoria en ligne arrière ne sont proposées.
- [x] Après avoir choisi un attaquant, le survol d'une cible la montre dans le panneau de droite.
- [x] L'équilibre ne bouge pas : l'IA ne visait déjà pas ses créatures et ne soignait pas une créature
  intacte (simulation de 1 000 parties avec et sans terrain).
- [ ] Le choix d'un attaquant, puis des cibles, se lit bien en jouant (contrôle par Gabriel).

---

## T39 — Le Hoplite et la Salamandre moins centraux (proposition à valider)

**Objectif** : réponse 6 de Gabriel au bilan du 22 décembre. « J'aimerais que les parties soient moins
centralisées sur ces créatures [le Hoplite Crapaud-Buffle et le Soldat Salamandre Ancestrale], il faudrait
potentiellement les nerf (stats du Hoplite moins élevées quitte à réduire son coût) et améliorer les autres
avec des effets plus impactants, tout en gardant le % de win de base (50 sans Marécage, 70 à 75 avec). »

**Périmètre**
- **La mesure** : `--statistiques` donne le taux de victoire des Batraciens selon qu'ils ont joué le Hoplite
  et la Salamandre Ancestrale, et selon leur tirage (le Hoplite parmi les 10 premières cartes du deck
  mélangé, la Salamandre Ancestrale parmi les 12 premières, la Salamandre Gardien parmi les 10
  premières). Le bilan liste les parties de 60 tours ou plus, avec leurs graines.
- **Les cartes** (`data/deck_batrachians.csv`, avec l'accord de Gabriel pour ce ticket) : le Hoplite
  raboté (coût 4, 2/3/5), la Salamandre Ancestrale à 4/3/6, la Salamandre Gardien prend la phrase du
  Hoplite (attaquée en priorité), le Crapaud à Peau Toxique à 2/2/3, l'Axolotl à 2/1/3, la Rainette à
  2/0/3, le Troubadour ne perd plus de PV.
- Aucune règle nouvelle, aucun effet nouveau : la priorité existe déjà, l'IA la lit déjà.
- Une proposition écrite (`docs/propositions/T39_hoplite.md`), puis le code, les tests, le GDD sur la
  branche, et la simulation : sans terrain 48 à 52 %, Marécage 70 à 75 %, aucun nul.
- **Rien n'est mergé** : la pull request attend la validation de Gabriel.

**Critères d'acceptation**
- [x] Les deux taux dans leurs cibles, sans nul ni erreur (5 000 parties de chaque sorte). Sur 2 000
  graines neuves de chaque sorte (70 001 à 72 000) : 52,6 % et 73,1 %, et un nul sur le Marécage
  (graine 71241, une partie bloquée de 200 tours : le ticket pour l'IA des Batraciens).
- [x] La centralisation sur le Hoplite et la Salamandre Ancestrale nettement plus faible qu'avant : baisse
  nette sur le Marécage (tirage du Hoplite 20,8 → 7,7 points) et sur les cartes jouées. Sans terrain, le
  poids glisse sur la Salamandre Gardien (tirage 11,0 → 17,0 points, autant que le Hoplite avant) :
  question 10 de la proposition.
- [x] Validation par Gabriel avant tout merge : oui aux 10 questions de la proposition, le 23 décembre.

---

## T40 — L'IA des Batraciens sort du blocage

**Objectif** : réponse 2 de Gabriel au bilan du 22 décembre. Si T39 laisse encore des parties de plus
de 60 tours, l'IA des Batraciens doit savoir sortir du blocage. T39 en laisse : sur le Marécage, environ
1 partie sur 1 500 dépasse 60 tours, et la graine 71241 va jusqu'à la limite de 200 tours (un nul).
À faire après la décision de Gabriel sur T39 : ses cartes changent les parties bloquées.

**Le blocage** (`docs/propositions/T39_hoplite.md`, section 4) : le plateau des Batraciens est plein
(des Guérisseuses devant, un Hoplite en ligne arrière, qui ne peut pas attaquer de là ; parfois une
Grappe d'Œufs sur la dernière place), la main est pleine. Un Oiseau blesse une créature à chaque tour,
une Guérisseuse la soigne : la Paix est brisée à chaque tour, et personne ne meurt, donc pas de
Conquête. Aucun camp n'avance vers son objectif. Le correctif de T34 (graine 5291 : l'IA n'invoque
plus une créature de portée 1 en ligne arrière sur la dernière place libre) ne couvre pas ce cas.

**Périmètre**
- L'IA des Batraciens seulement (`src/ai/`) : aucune règle, aucune carte, l'IA des Oiseaux inchangée.
- Étudier d'abord les journaux des parties bloquées, puis choisir le correctif. Pistes, à confirmer par
  l'étude : l'IA repère qu'elle n'avance plus (ni Paix, ni Oiseau tué depuis plusieurs tours) et change
  de plan, par exemple faire passer une créature de portée 1 de la ligne arrière au front, libérer un
  emplacement pour jouer sa main, ou viser l'Oiseau qui blesse.
- `--statistiques` garde les graines des parties de 60 tours ou plus (T39).

**Critères d'acceptation**
- [x] Les parties bloquées connues finissent en moins de 60 tours. Sur le code de T39 : graines 1573,
  862, 1403 sur les 5 000 parties de mesure ; 70633, 70854, 71241 sur les graines de contrôle ; 80730,
  81788 sur celles de la relecture de Fable. Avant → après : 1573 (71 → 41 tours), 862 (67 → 35), 1403
  (61 → 41), 70633 (99 → 41), 70854 (81 → 43), 71241 (200, nul → 53), 80730 (63 → 41), 81788 (63 → 55).
- [x] Sur 10 000 parties de chaque sorte (graines 1 à 10 000), aucun nul ni partie en erreur, avant comme
  après. Sur le Marécage, les parties de 60 tours ou plus passent de 7 (1573, 862, 4216, 1403, 4668,
  6824, 7383, de 61 à 71 tours) à **0** ; la plus longue fait 59 tours (graine 3345, voir le bilan). Sans
  terrain : 0 avant comme après, la plus longue 55 tours → 49.
- [x] Les taux restent dans leurs cibles : sans terrain **51,9 % → 51,8 %**, Marécage **72,7 % →
  72,3 %**. Durée moyenne : 19,8 → 19,8 tours, 24,8 → 24,8.
- [x] Chaque blocage corrigé a son test (`tests/test_ai_player.gd`) : la position de la graine 71241,
  posée à la main (plateau plein, main pleine, le Hoplite de la ligne arrière blessé), où la Guérisseuse
  ne le soigne plus ; avec une carte de moins en main, elle le soigne ; plateau et main pleins, elle
  soigne encore le Hoplite de la ligne de front. Et les huit graines bloquées finissent en moins de 60
  tours, avec un vainqueur.

**Bilan**
- **La boucle**, la même dans les huit parties : le plateau des Batraciens est plein, avec un Hoplite en
  ligne arrière (dans les huit), d'où sa portée 1 n'atteint rien ; devant, une ou deux Guérisseuses, qui
  n'attaquent pas ; derrière, six fois sur huit une Grappe d'Œufs, inutile sur un plateau plein. La
  main se remplit d'Archers, de Troubadours, de la Salamandre Ancestrale, qui ne s'invoquent jamais. Un
  Oiseau de portée 2 (le Hibou Grand-Duc, l'Aigle Royal) blesse chaque tour le Hoplite de derrière,
  prioritaire, ou une créature de devant ; les Guérisseuses les soignent. La Paix est brisée à chaque
  tour, et une ou deux créatures seulement attaquent : elles tuent un petit Oiseau de temps en temps, que
  les Oiseaux remplacent. Le blocage dure jusqu'à ce qu'un Hoplite meure ou que les Oiseaux n'aient plus
  de cartes (70633), ou 200 tours (71241).
- **Le correctif** (`AiEffects._heal_score`, `AiView.board_and_hand_full`) : plateau plein et main
  pleine, l'IA ne soigne plus une créature qui n'attaque pas d'où elle est (portée 1 en ligne arrière).
  Elle finit par mourir, et sa place va à une carte de la main : une créature qui tire de derrière, par
  la règle de T34 (`_fills_board_idle`). Seuls les Batraciens soignent : l'IA des Oiseaux ne change pas.
  Elle change peu de parties : sur les graines 1 à 1 000 du Marécage, elle aurait retiré un soin dans 69
  parties sur 1 000 (2 tours par partie en moyenne), et le taux bouge de 0,4 point.
- **La plus longue partie restante**, la graine 3345 (59 tours ; 57 avant) : la même boucle, un Hoplite
  en ligne arrière soigné jusqu'au tour 40. La main n'est pleine qu'au tour 43 (deux cartes au tour 30) ;
  le Hoplite, plus soigné, ne perd qu'un PV tous les deux tours, et meurt au tour 57. Le correctif borne
  la boucle, il ne la supprime pas : elle dure le temps de remplir la main, puis celui de tuer le Hoplite.
- **Les graines de contrôle**, Marécage, avec le correctif (6 000 parties) : graines 60 001 à 62 000,
  72,6 % ; 70 001 à 72 000, 72,6 % (73,1 % avant, avec le nul) ; 80 001 à 82 000, 71,5 %. Aucun nul,
  aucune erreur, aucune partie de 60 tours ou plus (la plus longue : 55 tours, la graine 81788).
- **Écarté** :
  - Mesuré : la Grappe d'Œufs ne prend plus la dernière place libre (la variante écartée de T34), seule.
    Les parties changent dès le début, et trois des huit graines restent au-delà de 60 tours (1573 : 113
    tours, 70854 : 81, 1403 : 61).
  - Pas codé : faire passer le Hoplite de derrière au front. On ne change de ligne qu'en phase de combat,
    après les invocations de la phase principale, qui prennent la place libre ; et pendant ces blocages,
    une place ne se libère devant que zéro à quatre fois par partie.
  - Pas codé : viser l'Oiseau qui blesse. Ce sont surtout le Hibou Grand-Duc et l'Aigle Royal (portée 2,
    4 et 6 PV, le Hibou à Contre-attaque), que les une ou deux créatures qui attaquent n'entament que
    d'un PV par tour ; et la main resterait bloquée.

---

# L'escarmouche : le combat court contre des bandits

Premier pas vers le RPG (`docs/propositions/RPG_vision.md`). Règles : `docs/GDD.md`, section « Escarmouche :
les bandits », validée par Gabriel le 29 décembre 2026. Cartes, cibles et risques :
`docs/propositions/escarmouche_bandits.md`.

La question : **un combat court est-il assez amusant pour qu'on en rejoue plusieurs de suite ?**

Ordre : T41 → T42, puis T43 et T44 en parallèle, puis T45. Le match du POC ne change pas : ses tests passent, et
ses simulations donnent les mêmes résultats à graine égale.

---

## T41 — Le moteur accepte une escarmouche

**Objectif** : les règles du format, sans les cartes des bandits.

**Périmètre**
- Deux objectifs, une classe chacun, déclarés dans `ObjectiveFactory` : **Mettre en fuite** (Déroute) et
  **Détrousser** (Butin).
- L'événement de fin de phase de combat dit aussi si le joueur actif contrôle un voleur : une créature dégagée,
  sur sa ligne de front, en jeu depuis le début du tour. L'objectif ne fouille pas l'état du match.
- Ressources du premier tour réglables par scénario (1 par défaut).
- Un camp peut n'avoir aucun commandant quand l'autre en a deux. Un seul commandant reste une erreur.
- Un effet de commandant peut coûter des ressources en plus de l'engagement. Le coût se paie à l'activation.
- Un scénario peut interdire l'échange des commandants avant le combat.
- `data/scenarios.csv` gagne les colonnes nécessaires ; la ligne du POC garde son comportement.

**Critères d'acceptation**
- [x] Déroute : +1 pour une mort au combat, par riposte, par sort et par poison ; rien pour un jeton, ni pour une
      créature du joueur lui-même.
- [x] Butin : +1 avec une créature dégagée au front depuis le début du tour ; +1 seulement s'il y en a trois.
- [x] Pas de Butin si la créature est engagée, en ligne arrière, ou invoquée ce tour-ci.
- [x] Une créature qui attaque puis se dégage peut voler ; une créature avancée automatiquement aussi.
- [x] Le match s'arrête dès qu'un des deux compteurs atteint son seuil.
- [x] Avec 3 ressources de départ, le maximum vaut 3, 4, 5… jusqu'à 10, pour chaque joueur.
- [x] Un match se joue en entier avec un seul camp pourvu de commandants.
- [x] Un effet à 1 ressource est refusé, avec sa raison, sans ressource disponible ; sinon le point est dépensé.
- [x] À graines égales, 1 000 parties du POC donnent les mêmes résultats qu'avant le ticket.

**Hors périmètre** : le deck des bandits, l'IA, l'écran.

**Bilan**
- **Les objectifs** : `RoutObjective` (Mettre en fuite, compteurs Déroute, id `mettre_en_fuite`) et
  `LootObjective` (Détrousser, compteurs Butin, id `detrousser`). La fin de la phase de combat dit si le
  joueur actif contrôle un voleur (`combat_phase_ended`, troisième valeur) ; chaque carte retient le tour où
  elle arrive en jeu (`CardInstance.entered_play_on_turn`).
- **La fin du match** : la Déroute monte aussi hors des attaques. Le match se termine donc aussi une fois
  résolus un sort et sa réponse, une capacité, l'effet d'un commandant, le poison et les effets de fin de
  tour ; plus aucune fenêtre ne s'ouvre ensuite. Une réponse qui tue ne coupe rien : le sort ou l'attaque
  auquel elle répond se résout d'abord. L'ordre du POC ne change pas (la Paix arrive toujours avant le
  poison).
- **`data/scenarios.csv`**, deux colonnes, communes aux deux lignes d'un scénario : `starting_resources`
  (vide : 1) et `pre_combat_swap` (`oui` ou `non`). Les deux colonnes des commandants peuvent être vides
  toutes les deux. Le POC : `1` et `oui`.
- **Le coût en ressources** d'un effet de commandant : `ResourceCostEffect` enveloppe l'effet et porte son
  coût. Les héros arrivent avec T42 : le test remplace l'effet d'un commandant du POC, sans rien enregistrer
  dans le jeu.
- **L'échange avant le combat** se refuse dans `MatchSetup.swap_starting_commanders` ; l'écran d'avant-combat
  cache son bouton, et ne plante pas devant un camp sans commandants (son texte reste pour T44).
- **Non-régression** : 1 000 parties du POC (graines 1 à 1 000, Marécage, `--statistiques`), en huit lots de
  125, avant et après le ticket : les huit bilans sont identiques ligne à ligne, durée d'exécution mise à
  part. 1 138 tests passent, dont 44 nouveaux dans `tests/test_skirmish.gd`.
- **Choix pris, à confirmer** :
  - « Quelle que soit la cause » est pris au pied de la lettre : une créature adverse détruite pour payer un
    coût de son propriétaire rapporterait aussi une Déroute. Aucune carte ne le fait aujourd'hui.
  - Un jeton est une créature : en jeu depuis le début du tour, dégagé et au front, il vole.
  - Si une réponse remplit un objectif et fait perdre sa cible à l'attaque en cours, on ne demande pas de
    nouvelle cible : l'attaque est ratée, et le match se termine.
- **Reste pour la suite** : l'IA estime ses ressources du tour suivant à « maximum + 1 », faux avant le
  premier tour d'une escarmouche (T43) ; elle ne sait pas encore lire un effet enveloppé par un coût (T43) ;
  le test « chaque peuple d'un scénario a un commandant » devra laisser passer les bandits (T42).

---

## T42 — Les Détrousseurs et les deux héros

**Objectif** : toutes les données de l'escarmouche, et leurs effets.

**Périmètre**
- `data/` : le deck des bandits (11 cartes, 30 exemplaires), les races Rongeur et Mustélidé, l'allégeance
  Détrousseurs et son texte d'infobulle, les deux héros, le terrain Route, et deux scénarios (embuscade, attaque
  du joueur). Gabriel a validé ces contenus le 29 décembre 2026.
- Effets à écrire : l'aura et les bonus limités à une allégeance (Glouton, Fouine Guetteuse, Planque), Main
  Leste, Poudre aux Yeux, et les quatre effets des héros. Réutiliser les effets existants quand ils suffisent.
- Le joueur garde le deck des Batraciens du POC.

**Critères d'acceptation**
- [x] Le deck des bandits se charge et fait 30 cartes, dont 22 créatures.
- [x] Chaque carte à effet et chaque effet de héros a son test.
- [x] Un bonus Détrousseurs touche un Rat, une Belette et une Pie, mais pas une créature d'une autre allégeance.
- [x] Main Leste ne se joue que pendant sa propre phase de combat et ne vise qu'un Détrousseur engagé. La
      créature dégagée peut attaquer de nouveau, ou voler.
- [x] Poudre aux Yeux ne se joue qu'en réponse à une attaque adverse ; l'Attaque ne descend pas sous 0.
- [x] La Pie Voleuse a Vol par sa race.
- [x] Les deux scénarios se chargent, avec le bon premier joueur et la bonne règle d'échange des commandants.

**Hors périmètre** : illustrations (images provisoires), équilibrage.

**Bilan**
- **Les données** : `data/deck_bandits.csv` (11 cartes, 30 exemplaires, 22 créatures, chiffres de la
  proposition), les races Rongeur et Mustélidé (sans trait), l'allégeance Détrousseurs et son infobulle, le
  terrain `route` (neutre : ni bonus, ni jeton), les héros `heros_guerrier` et `heros_lettre` (« Le guerrier »,
  « Le lettré », rattachés au Peuple du Grand-Étang), et deux scénarios : `embuscade_des_bandits` et
  `attaque_des_bandits` (3 ressources, Déroute 5, Butin 5, le guerrier devant et le lettré derrière). Le joueur
  est le joueur 0 et garde le deck des Batraciens ; le peuple des bandits s'appelle « Bandits ».
- **Les bonus d'allégeance** : `AllegianceAuraEffect` (Glouton), et `BuffCreatureEffect` limité à une
  allégeance (`for_allegiance`, Planque) ou à une autre créature que la source (`for_another_creature`, Fouine
  Guetteuse). La Pie Voleuse a Vol par sa race, sans rien de neuf.
- **La fenêtre d'un sort** : un effet dit quand son sort se joue (`CardEffect.PlayWindow`), et le moteur le
  vérifie. Main Leste (`UntapCreatureEffect`) : pendant sa propre phase de combat. Poudre aux Yeux
  (`WeakenAttackerEffect`) : en réponse à une attaque adverse, sans cible à choisir. Hors de sa fenêtre, un sort
  n'ouvre aucune demande de réponse : le bandit qui n'a que Main Leste en main n'est jamais interrogé pendant le
  tour adverse.
- **Les héros** : trois effets coûtent 1 ressource (`ResourceCostEffect`, de T41). Le lettré, devant, regarde
  la carte du dessus : la décision est celle de Bubos (`DECK_ORDER`), avec une action de plus,
  `Match.put_under_deck` (`MatchAction.Kind.PUT_UNDER_DECK`, événement `deck_top_put_under`).
- **Hors du moteur**, une seule ligne : le libellé de la nouvelle action (`src/ui/action_labels.gd`). L'IA n'est
  pas touchée.
- **Le GDD** : la règle « Fin de partie » cite maintenant les sorts et leur réponse, les capacités, les effets
  de commandant et le poison, comme le fait le moteur depuis T41. Rien d'autre.
- **Le test des peuples** : un camp sans commandants n'a plus besoin d'un peuple à commandants, mais tout camp
  a besoin d'un deck, et seuls les Détrousseurs peuvent n'avoir aucun commandant.
- **Vérifications** : 1 204 tests passent (72 scripts), dont 66 nouveaux : `tests/test_bandit_cards.gd`,
  `tests/test_heroes.gd`, `tests/test_bandit_scenarios.gd`. Non-régression : 1 000 parties du POC (graines 1 à
  1 000, Marécage, `--statistiques`), en huit lots de 125 : les huit bilans sont identiques ligne à ligne à
  ceux de la référence prise avant le ticket, durée mise à part. Hors du ticket, pour s'assurer que rien ne plante : 300 parties de
  chaque scénario jouées par l'IA du POC, sans erreur (embuscade : 266 victoires du joueur, 32 des bandits,
  2 nuls, 12,9 tours ; attaque : 269, 28, 3 nuls, 13,9 tours). Ces chiffres ne mesurent rien : cette IA ne joue
  ni Main Leste, ni Poudre aux Yeux, ni les héros, et ne cherche pas le Butin.
- **Choix pris, à confirmer** :
  - **Main Leste** : son texte devient « Pendant votre phase de combat : dégagez l'une de vos créatures
    Détrousseurs engagées. » La proposition disait « l'une de vos créatures » ; le critère du ticket, « un
    Détrousseur engagé ». Une créature déjà dégagée n'est pas une cible.
  - **Main Leste contre Brume du Marais et le Troubadour Batracien** : elle dégage aussi une créature qu'ils
    ont engagée. Leur effet empêche de se dégager au début du tour, pas d'être dégagé ensuite. Le texte du
    Troubadour (« jusqu'à la fin du prochain tour ») pourrait se lire autrement, et la proposition compte sur
    ces deux cartes pour arrêter un voleur : à trancher avant T45.
  - **Poudre aux Yeux** ne cible rien : elle touche l'attaquant. Le malus dure tout le tour, même si
    l'attaquant se dégage et attaque de nouveau. Elle ne répond ni à un sort, ni à une capacité.
  - **Fouine Guetteuse** : comme toute capacité de créature, elle ne s'active qu'en phase principale.
  - **Les héros** : le guerrier commence devant, le lettré derrière (l'ordre de la table). « Jusqu'à votre
    prochain tour » dure jusqu'à la fin du tour adverse, comme pour Torita.
  - **Des noms provisoires** : le peuple « Bandits », les scénarios « L'embuscade des bandits » et « L'attaque
    des bandits », et l'infobulle des Détrousseurs (« Des bandits de grand chemin, de toutes races, que seul le
    butin réunit. Ils ne cherchent pas à tuer : ils vident les bourses, puis disparaissent. »).
  - **L'Oracle** ne prédit rien pour une escarmouche : l'objectif adverse s'affiche en clair, comme pour un
    combat facultatif. Changé après T44 : l'Oracle annonce le vol, sur accord de Gabriel.
- **Reste pour la suite** :
  - T43 : l'IA ne sait estimer ni Main Leste, ni Poudre aux Yeux, ni un effet à coût en ressources, et ne met
    jamais la carte du lettré sous le deck. Des nuls par limite de tours existent avec l'IA actuelle.
  - T44 : le journal n'écrit rien pour `deck_top_put_under`, et dit « regarde les 1 cartes » ; la fenêtre de
    Bubos n'a pas de bouton « dessous » (l'action existe dans la liste des actions) ; « Victoire de Bandits ! »
    se lit mal ; les nouvelles cartes et les héros n'ont pas d'image.

---

## T43 — L'IA sait voler, et arrêter un voleur

**Objectif** : une IA qui joue les deux camps vers leur objectif, pour que les simulations aient un sens.

**Périmètre**
- **Bandits** : à chaque combat, garder un voleur au front ou attaquer avec tout le monde ; choisir le voleur le
  plus sûr ; jouer Main Leste au bon moment.
- **Joueur** : viser d'abord les voleurs possibles, les engager quand elle ne peut pas les tuer, et chercher les
  morts plutôt que la Paix.
- **Simulation** : une option pour choisir le scénario ; le rapport donne les mesures de la section 6 de la
  proposition (victoires, durée, parties de plus de 16 tours, Butin lors d'une victoire, nuls).

**Critères d'acceptation**
- [x] Avec une seule créature capable de voler et aucune attaque utile, le bandit la garde dégagée.
- [x] À 4 Butins, le bandit vole au lieu d'attaquer, sauf s'il peut faire les deux.
- [x] Le bandit joue Main Leste sur une créature qui vient d'attaquer et n'a pas d'autre voleur.
- [x] L'IA du joueur tue le seul voleur possible quand elle le peut, plutôt qu'une créature de la ligne arrière.
- [x] 1 000 parties de chaque scénario se terminent sans erreur ; les nuls sont listés avec leur graine.
- [x] L'IA du POC ne change pas : mêmes résultats à graines égales.

**Hors périmètre** : changer les cartes ou les seuils.

**Bilan**
- **Les bandits** (`src/ai/ai_view.gd`, section « Escarmouche ») : à chaque combat, ils gardent dégagé le
  voleur dont l'attaque vaut le moins (`kept_thief`) ; les autres frappent. Un Butin vaut plus qu'une blessure
  ou qu'une mise à mort ordinaire, et tout au quatrième. Main Leste part sur le seul voleur après son attaque,
  sur un voleur que le joueur a engagé (Brume, Troubadour : la règle confirmée par Gabriel), ou pour une
  seconde mise à mort quand un autre voleur reste. Poudre aux Yeux répond quand elle sauve la créature
  attaquée. Ils n'exposent que deux voleurs à la fois, les plus solides d'abord (Défense, puis PV) : chaque
  créature de plus est une Déroute de plus à prendre. Une créature engagée par le joueur ne compte pas : ils
  en posent une autre, devant.
- **Le joueur** : une mort vaut sa Déroute, et tout à la cinquième. Tuer le dernier voleur possible vaut le
  Butin empêché ; engager (Troubadour, Brume) le voleur que ses attaques ne tueront pas aussi, si elles tuent
  tous les autres. Il ne tue pas la créature engagée qui tient seule la ligne de front adverse quand cela
  ferait avancer un voleur. Il n'attaque pas une créature que le poison tuera à la fin du tour, compte comme
  une mort l'attaque que le poison achèvera, cherche à empoisonner, pose ses Peau toxique d'abord, et garde en
  main une créature de portée 1 plutôt que de la poser derrière. Les héros : le guerrier paie pour une mise à
  mort, pas pour rien ; le lettré met dessous la carte qu'il ne pourra pas payer au tour suivant.
- **L'IA ne triche pas** : elle ne lit ni la main ni le deck adverses (un test le vérifie : mêmes notes quelle
  que soit la main des bandits). Elle ne devine donc pas Main Leste.
- **La simulation** : `--scenario=embuscade_des_bandits` ou `--scenario=attaque_des_bandits`. Le bilan d'une
  escarmouche ajoute le nom du scénario, les parties de plus de 16 tours, la répartition des durées, les cinq
  plus longues avec leur graine, et le compteur moyen du perdant lors de chaque victoire. Sans l'option, la
  sortie du POC est identique à l'octet près.
- **Fichier partagé touché** : `src/core/match.gd`, un seul accesseur en lecture, `starting_resources()`.
  `Match.will_steal` (T44) n'est pas utilisée : l'IA a besoin d'hypothèses (« si cette créature mourait »).
- **Mesures**, 3 000 parties par scénario (graines 1 à 3 000, 24 lots de 125), aucune erreur, aucun nul :

  | Mesure | Cible | Embuscade | Attaque |
  | --- | --- | --- | --- |
  | Victoires du joueur | 75 à 80 % | 75,9 % (2 277) | 90,8 % (2 725) |
  | Victoires des bandits | | 24,1 % (723) | 9,2 % (275) |
  | Durée moyenne | 9 à 11 tours | 10,7 | 10,4 |
  | Parties de plus de 16 tours | moins de 5 % | 0,2 % (5) | 0,3 % (10) |
  | Butin moyen lors d'une victoire du joueur | 2 à 3 | 2,7 | 1,7 |
  | Déroute moyenne lors d'une victoire des bandits | | 2,9 | 3,0 |
  | Matchs nuls | 0 | 0 | 0 |
  | Partie la plus longue | | 21 tours (graine 2388) | 20 tours (graine 1337) |

  Par millier (joueur, embuscade puis attaque) : 75,7 % et 91,5 % ; 75,6 % et 88,8 % ; 76,4 % et 92,2 %.
  L'embuscade est dans les cibles. L'attaque (le joueur commence) est trop facile pour lui : rien n'a été
  réglé, c'est T45. Avec l'IA d'avant le ticket (300 parties) : 88,7 % et 89,7 %, 2 et 3 nuls.
- **Ce que les mesures ont montré**, pour T45 :
  - **Le poison décide** : sans la recherche du poison, le joueur tombe à 60 % et 74 % (−12 à −15 points).
    Les Peau toxique empoisonnent même à 0 dégât, et toute mort compte pour la Déroute.
  - **Viser les voleurs** ne rapporte que 0,5 à 1 point au joueur : tuer, n'importe qui, suffit presque.
  - **Les bandits gagnent surtout en s'exposant peu** : sans limite, 13 % et 6 % de victoires ; deux voleurs,
    les plus solides d'abord : 24 % et 9 %.
  - **Les parties longues** (étudiées : graine 66 de l'attaque, 58 tours, et graine 710 de l'embuscade,
    23 tours, avant correction ; graine 904 de l'attaque, 18 tours, après). Deux causes. L'IA : les bandits
    ne posaient jamais de troisième créature quand le joueur engageait leurs deux voleurs à chaque tour ;
    corrigé ici (15 tours au plus pour ces deux graines depuis). Les règles : un Troubadour engage un voleur à chaque tour, sans
    rien payer, et les bandits n'ont que Main Leste pour répondre ; c'est le risque 8 de la proposition, il
    reste visible dans la queue (18 à 21 tours), sans blocage.
- **Vérifications** : 1 308 tests passent (76 scripts), dont 46 dans `tests/test_ai_skirmish.gd` et 6 nouveaux
  dans `tests/test_match_simulation.gd`. Non-régression : 1 000 parties du POC (graines 1 à 1 000, Marécage,
  `--statistiques`), en huit lots de 125, après le rebase sur T44 : les huit bilans sont identiques ligne à
  ligne à ceux de la référence, durée mise à part ; un test fige en plus le vainqueur et la durée des graines
  1 à 8 du POC. Une relecture du diff par un agent neuf a trouvé trois défauts de l'IA du joueur (voleur
  libéré par une mise à mort, créature condamnée crue déjà partie, poison qui achève non compté) : corrigés
  et testés, mesures refaites ensuite.
- **Questions de règles et points à savoir** :
  - **« Le seul voleur possible »** n'existe que si autre chose tient la ligne de front (une créature qui reste
    engagée, un artéfact) : sinon, le voleur mort, la ligne arrière avance et vole. Le test du critère pose
    donc un Blaireau engagé à côté du Rat.
  - **La portée est exacte** : un même attaquant ne choisit jamais entre une cible de devant et une de
    derrière. Le test du critère passe par la capacité de la Rainette, qui vise où elle veut.
  - Aucune règle n'a été inventée ni changée.
- **Faiblesses connues de l'IA**, qui pèseront sur T45 :
  - Elle joue un coup à la fois et ne garde pas de ressources pour un sort rapide : Main Leste et Poudre aux
    Yeux ne partent que s'il en reste, Repli presque jamais. Les bandits d'un joueur humain seront plus forts.
  - L'IA du joueur ne voit pas Main Leste venir : elle compte un voleur engagé comme arrêté.
  - Elle engage encore un voleur qu'elle va tuer (la note d'avant T43 : une frappe évitée), et lance la Brume
    dès qu'elle peut la payer, sans la garder pour un vol à empêcher.
  - Les bandits exposent toujours deux voleurs, quel que soit le score ; une Fouine engagée pour sa capacité
    est comptée comme engagée par le joueur (une troisième créature peut alors sortir).
  - Le plateau du joueur s'encombre parfois de créatures qui n'attaquent pas (Guérisseuses, Grappe,
    Troubadours).
  - La simulation n'échange jamais les héros avant le combat : le guerrier est toujours devant.
- **Reste pour T45** : régler l'attaque des bandits (90,8 % pour le joueur, Butin à 1,7 lors de ses
  victoires). Commande : `godot --headless --path . -s res://src/ai/simulate.gd -- --parties=1000 --graine=1
  --scenario=attaque_des_bandits` (environ 3 minutes ; `--statistiques` pour le détail par carte).

---

## T44 — L'escarmouche à l'écran

**Objectif** : Gabriel peut jouer une escarmouche contre l'IA.

**Périmètre**
- Écran titre : choisir entre l'invasion du Grand-Étang, l'embuscade et l'attaque des bandits. Une option de la
  ligne de commande lance directement un scénario.
- Avant-combat : les deux objectifs, « aucun commandant » du côté des bandits, et pas de bouton d'échange en
  embuscade.
- Compteurs Déroute et Butin, avec leur détail au survol et au toucher.
- **Une marque sur chaque créature adverse qui pourra voler** à son prochain combat, si on la laisse là.
- Coût en ressources visible sur les effets des héros. Pas de commandants ni de bouton Échanger du côté qui n'en a pas.
- Fin du match : l'or gagné ou perdu, affiché mais pas gardé.
- Le nouveau gain de Butin et le nouveau gain de Déroute passent par la file d'animations. Sons existants.
- Images provisoires pour les cartes, les héros et le décor de la Route.

**Critères d'acceptation**
- [x] Les trois matchs se lancent depuis l'écran titre, et « Nouvelle partie » relance le même.
- [x] La marque apparaît et disparaît avec la condition réelle du moteur (engagée, déplacée, tuée).
- [x] En embuscade, rien ne permet d'échanger les commandants avant le combat.
- [x] L'or affiché suit le GDD : une victoire avec 2 Butins donne +30, une défaite −25.
- [x] Les captures de l'écran couvrent l'avant-combat, un voleur marqué et la fin du match.
- [x] Contrôle par Gabriel : on voit d'un coup d'œil quelle créature va voler.

**Hors périmètre** : la bourse du joueur, « donner sa bourse », la carte du monde.

**Bilan**
- **L'écran titre** : « Nouvelle partie » ouvre le choix du combat (l'invasion du Grand-Étang, l'embuscade des
  bandits, l'attaque des bandits, Retour) ; les six boutons ne tenaient pas dans la fenêtre du titre. « Nouvelle
  partie », du menu ou de la fenêtre de fin, relance le même combat. En ligne de commande :
  `godot --path . -- --scenario=embuscade` (ou `attaque`, `invasion`), qui saute l'écran titre.
- **L'avant-combat** : la prédiction de l'Oracle sur le vol (phrase validée par Gabriel après T44), la condition du
  joueur, « Aucun commandant. » du côté des bandits, les deux héros du joueur. En embuscade, le bouton d'échange
  n'existe pas : une phrase le remplace (« Pas d'échange avant ce combat : vos commandants gardent leur
  position. »).
- **La marque du voleur** : le moteur répond à une seule question, `Match.will_steal(créature)` : volera-t-elle à
  la fin de la prochaine phase de combat de son camp, si rien ne change ? L'écran ne recopie pas la règle. La
  mini-carte marquée a son illustration cernée de rouge et la bourse du Butin (12×12) en haut ; son texte, à
  droite, le dit en toutes lettres (« Voleur : si rien ne change… »). La marque tient compte du dégagement au
  début du tour des bandits, de l'avancée automatique et de la Brume du Marais ; elle tombe quand la créature est
  engagée, déplacée à l'arrière ou tuée. Les particules ne passent pas devant.
- **Les compteurs** : la bourse du Butin et le drapeau de la Déroute (12×12, provisoires), leur détail au survol
  et au toucher ; leurs gains passent par la file d'animations, avec les sons existants.
- **Les héros** : le coût en ressources de l'effet de leur ligne s'affiche dans une case sur leur carte (mini et
  zoomée) et dans le nom de l'action (« Activer Le guerrier (front, 1 ressource) »). Le lettré ouvre la fenêtre
  de la carte regardée, avec deux boutons : « Laisser dessus », « Mettre dessous ». La fenêtre de Bubos ne change
  pas.
- **Le camp sans commandants** n'a ni emplacements de commandants ni bouton Échanger ; ses cartes ont un cadre
  neutre.
- **La fin** : « +30 or » ou « −25 or » sous la phrase de victoire, le détail du calcul, et « Pour l'essai, cet or
  s'affiche sans être gardé. » Rien pour le match du POC, à deux joueurs ou en cas de nul.
- **Le journal** : « Victoire des Bandits ! », « regarde la carte du dessus de son deck », « la laisse sur le
  dessus », « la met sous son deck ».
- **Images provisoires** (aucun fichier ajouté à `data/`) : `placeholder_art.gd` dessine le décor de la Route,
  les deux compteurs, les cartes des bandits et les héros.
- **Fichiers du moteur touchés** : `match.gd` (`will_steal`, lecture seule ; `_is_thief`, extrait de
  `_controls_thief` sans changer la règle ; la liste des créatures que la Brume vient de garder engagées, le
  temps du début du tour, pour que la marque ne clignote pas), `objective.gd` et `loot_objective.gd`
  (`counts_thieves`), `rules_config.gd` (les trois montants d'or), et le nouveau `skirmish_stakes.gd` (le calcul
  de l'or).
- **Vérifications** : 1 256 tests passent (75 scripts), dont 52 nouveaux : `tests/test_thief_mark.gd`,
  `tests/test_skirmish_screen.gd`, `tests/test_skirmish_stakes.gd`. Trois parties entières jouées par l'écran à
  la vitesse du jeu (`capture_animations.gd --etats=partie --scenario=…`), l'écran comparé au moteur à chaque
  fois que la file se vide, marque du voleur comprise : embuscade (6 tours, 34 vérifications), attaque (7 tours,
  44), invasion (25 tours, 229), aucun écart. Onze captures `t44_…` regardées, et celles du POC (avant-combat,
  milieu, Grand-Duc) : rien n'a bougé. Une relecture du diff par un agent neuf : ses remarques fondées sont
  corrigées (la marque qui clignotait au début du tour, les montants d'or hors de `RulesConfig`, la scène
  `transition_titre` de l'outil, la marque hors des zones protégées).
- **Choix pris, à confirmer** :
  - **Un clic de plus** sur l'écran titre : « Nouvelle partie », puis le combat.
  - **« À deux joueurs »** reste le match du POC ; l'escarmouche ne se joue que contre l'IA.
  - **L'or** : seul l'or s'affiche. Le matériau commun (« parfois ») et « on ne perd jamais plus que ce qu'on a »
    attendent la bourse.
  - **La marque et le poison** : une voleuse que le poison tuera avant son combat reste marquée (« si rien ne
    change » ne prévoit pas les dégâts à venir).
  - **Le nom « Bandits »** s'accorde mal dans le journal : « Bandits pioche une carte. », « Bandits réfléchit… ».
    Seules la phrase de victoire et « Les Bandits jouent en premier. » sont accordées. Un nom au singulier dans
    `data/` (« Bande de détrousseurs » ?) réglerait tout d'un coup.
  - **Les bandits ont un cadre neutre** et le dos de carte commun.
- **Reste pour la suite** :
  - La Pie Voleuse (race Oiseau) perd des plumes mais n'a pas le son des Oiseaux : le son suit le peuple, les
    plumes la race.
  - Sous la fenêtre de fin, assombris, les drapeaux allumés et éteints de la Déroute se distinguent mal.
  - Le détail des compteurs au toucher est testé par le signal du geste, pas par un événement tactile poussé.
  - Poudre aux Yeux (sans cible) n'a pas de test d'écran à elle.
  - Les parties jouées par l'écran finissent en 6 ou 7 tours : l'IA d'avant T43 ne cherche pas le Butin.

---

## T45 — Équilibrage de l'escarmouche

**Objectif** : atteindre les cibles, puis faire jouer Gabriel.

**Périmètre**
- 3 000 parties de chaque scénario. Cibles : 75 à 80 % de victoires du joueur, 9 à 11 tours en moyenne, moins de 5 %
  de parties de plus de 16 tours, 2 à 3 Butins lors d'une victoire, aucun nul.
- Les curseurs, dans l'ordre : seuil de Déroute (4 à 6), seuil de Butin (4 à 6), ressources de départ (2 à 4). Une
  carte ne change qu'en dernier recours.
- Vérifier que l'horloge ne se bloque pas : étudier les parties les plus longues.

**Critères d'acceptation**
- [x] Un bilan compare les réglages essayés, avec leurs graines, et en recommande un.
- [ ] Gabriel valide le réglage avant tout changement de `data/` ou du GDD.
- [x] Aucun match nul sur les parties de mesure.
- [x] Contrôle par Gabriel : moins de 7 minutes par combat, et l'envie d'un quatrième. Oui aux deux, le 29 décembre 2026 ; ses
      journaux montrent deux embuscades gagnées (9 et 10 tours, 5 min 27 et 3 min 52), aucune attaque.

**Bilan** (mesures faites, réglage à choisir par Gabriel) : `docs/propositions/T45_equilibrage.md`. L'embuscade
atteint toutes les cibles ; l'attaque du joueur est trop facile (91 % de victoires). Recommandé : garder les
seuils actuels et jouer d'abord ; sinon, 4 Butins pour l'attaque (82 %).

---

# L'équipement et les maîtrises

Deuxième étape du RPG. Règles : `docs/GDD.md`, section « L'équipement et les maîtrises », validée par Gabriel le
29 décembre 2026. Mesures, essai et risques : `docs/propositions/equipement_maitrises.md`.

La question : **préparer ses héros donne-t-il envie de rejouer un combat autrement ?**

Ordre : T47 → T48, puis T49 et T50 en parallèle, puis T51. Le match du POC ne change pas : mêmes résultats à
graines égales. Epic : `epic/equipement`. (T46 est l'ébauche du village, sur sa propre branche.)

---

## T47 — Un commandant porte des équipements

**Objectif** : les effets d'un héros viennent de ce qu'il porte.

**Périmètre**
- `data/` : la liste des huit équipements (id, nom, texte de l'effet) et l'équipement de départ des deux héros.
- L'effet d'un commandant se lit sur le commandant lui-même, plus seulement par son id : le moteur, l'IA et
  l'écran passent par le même accès. Les commandants du POC gardent leurs effets fixes.
- Le choix se fait avant le match (`MatchSetup`) : poser, retirer, échanger. Un objet n'est posé qu'une fois.
- Un scénario d'embuscade refuse tout changement, avec sa raison.

**Critères d'acceptation**
- [x] Avec l'équipement de départ, les deux héros ont exactement leurs effets d'aujourd'hui : mêmes résultats des
      deux escarmouches sur 1 000 parties à graines égales.
- [x] Chaque équipement a son test, sur les deux lignes et sur les deux héros.
- [x] Un emplacement vide ne donne aucun effet, et le dit.
- [x] Le même objet ne peut pas être posé deux fois.
- [x] En embuscade, un changement est refusé.
- [x] À graines égales, 1 000 parties du POC donnent les mêmes résultats.

**Hors périmètre** : les maîtrises, l'IA, l'écran.

**Bilan**
- **Les données** : `data/equipment.csv`, les huit équipements du GDD (id, nom, texte de l'effet, et pour les
  quatre de départ leur héros et leur ligne). Dans `data/commanders.csv`, les deux héros n'ont plus de texte
  d'effet : c'est ce qui dit qu'ils portent des équipements. Les quatre commandants du POC ne changent pas.
- **Un seul accès** : l'effet d'un commandant, son texte et son coût se lisent sur lui
  (`CommanderData.effect_on`, `effect_text_on`, `effect_cost_on`). Le moteur, l'IA et l'écran ne passent plus
  par son id. Un commandant du POC rend ses effets fixes ; un héros, ceux de l'équipement de la ligne.
- **Le choix avant le match** (`MatchSetup`) : poser, retirer, échanger, lister ce qui est disponible, dire qui
  porte un objet, et dire pourquoi un changement est refusé. Un objet déjà porté ne se pose pas ailleurs. Un
  commandant du POC refuse tout équipement.
- **L'embuscade** refuse tout changement sur l'avant-combat, avec sa raison : « C'est une embuscade : vous vous
  battez avec ce que vous portiez. » Hors combat, on change librement : l'écran titre (T50) et la simulation
  (T49) le disent par une option, ou remettent d'un coup une tenue gardée.
- **Un emplacement vide** ne donne aucun effet. L'écran écrit « Aucun équipement, aucun effet. », et l'activation
  est refusée : « Ce commandant ne porte aucun équipement sur cette ligne : il n'a aucun effet. »
- **Le match garde sa tenue** : il copie ses commandants à sa création. Changer l'équipement ensuite ne touche
  pas le match en cours.
- **L'écran** : deux lignes changées dans `src/ui/card_text.gd`. Le panneau de droite, l'avant-combat et la case
  du coût suivent ce que porte le héros. Rien de neuf à voir avec l'équipement de départ.
- **La place des maîtrises (T48)** : un commandant a un champ pour sa maîtrise active et sa ligne, et `MatchSetup`
  a les fonctions pour la poser et la retirer. Elles refusent tout pour l'instant.
- **Vérifications** : 1 353 tests passent (78 scripts), dont 45 nouveaux : `tests/test_equipment.gd` (chaque
  équipement sur les deux lignes et les deux héros) et `tests/test_equipment_loader.gd`. Non-régression, en huit
  lots de 125 parties (graines 1 à 1 000, `--statistiques`) : le POC, l'embuscade et l'attaque des bandits donnent
  des bilans identiques ligne à ligne à ceux d'avant le ticket, durée mise à part. Une relecture indépendante du
  diff a été faite, et ses remarques traitées ou notées ci-dessous.
- **Choix pris, à confirmer** :
  - **L'embuscade fige l'équipement par la même colonne que l'échange des commandants** (`pre_combat_swap` de
    `data/scenarios.csv`). Le GDD dit que c'est la même règle ; aucune colonne n'a été ajoutée.
  - **Poser un objet sur un emplacement occupé** remplace l'ancien, qui redevient disponible. Poser un objet déjà
    porté ailleurs est refusé : il faut le retirer ou l'échanger.
  - **Échanger avec un emplacement vide** déplace l'objet. Échanger deux emplacements vides est refusé.
  - **Le texte d'un emplacement vide** : « Aucun équipement, aucun effet. »
  - **Le nom de l'équipement ne s'affiche pas encore** : l'écran montre le texte de l'effet, comme avant. À T50
    de montrer les noms.
  - **Un commandant sans aucun texte d'effet dans `data/commanders.csv`** porte des équipements. Un seul texte
    vide reste une erreur.
- **Reste pour la suite** :
  - T48 : dire ce que deviennent poser, échanger et la tenue entière sur la ligne qu'occupe une technique ;
    « votre épée » vise deux objets (Épée de bois, Épée de fer) ; les effets du registre sont partagés, une
    amélioration doit en créer un nouveau ; l'effet de la Longue-vue n'accepte pas encore 2 cartes avec le dessous.
  - T49 et T50 : le journal d'une partie n'écrit pas ce que portent les héros. Dès que l'équipement varie, la
    graine et le scénario ne suffisent plus à rejouer une partie.
  - T50 : pour cacher le bouton Équipement du POC, regarder si le match a des porteurs d'équipement. La raison
    d'un refus se demande à l'avance pour poser ; pour retirer et échanger, il faut tenter l'action.

---

## T48 — Les maîtrises

**Objectif** : une maîtrise active par commandant, amélioration ou technique.

**Périmètre**
- `data/` : les quatre maîtrises (sorte, texte, qui peut l'apprendre).
- Garde haute, Main douce et Œil vif améliorent un effet porté ; Feinte remplace celui d'une ligne au choix.
- Œil vif : regarder 2 cartes, en remettre une dessus et l'autre dessous.

**Critères d'acceptation**
- [x] Chaque maîtrise a son test, avec et sans l'équipement qu'elle améliore.
- [x] Une maîtrise est refusée à un commandant qui ne peut pas l'apprendre ; une seconde remplace la première.
- [x] Une amélioration ne change pas le coût de l'effet.
- [x] Feinte occupe une ligne : l'équipement qui s'y trouvait redevient disponible.
- [x] Œil vif avec une seule carte dans le deck se résout sans erreur.

**Bilan**
- Les quatre maîtrises sont dans `data/masteries.csv`, avec les textes du GDD. Aucune n'est active au départ : les
  deux héros et le match du POC jouent comme avant.
- Une maîtrise se choisit avant le combat (`MatchSetup.set_mastery`, `clear_mastery`), sauf en embuscade. Hors combat
  (`out_of_combat`), elle se choisit même avant une embuscade ; `MatchSetup.learn` remet d'un coup les maîtrises
  gardées, comme `wear` remet la tenue.
- L'effet d'un commandant se lit toujours au même endroit (`CommanderData.effect_on`, `effect_text_on`) : il comprend
  la maîtrise. Le texte d'un effet amélioré est celui de l'équipement, suivi du nom et du texte de la maîtrise.
- Œil vif, en match : la fenêtre des cartes regardées, la consigne et le journal disent « une dessus, l'autre
  dessous ». L'écran où l'on choisit une maîtrise est celui de T50.
- Tests : `tests/test_masteries.gd`, `test_mastery_loader.gd`, `test_mastery_screen.gd`.

**Choix pris, à confirmer par Gabriel**
- **Main douce** ne renforce que la Trousse de simples que porte le lettré, pas les soins des cartes du deck.
- **Garde haute** vaut pour les deux épées (bois et fer), pas pour l'Arc de fer.
- **Une amélioration ne se prête pas** : l'épée que porte le lettré n'est pas renforcée par la Garde haute du guerrier.
- **Feinte** peut être active chez les deux héros à la fois. Sa ligne ne reçoit plus d'équipement tant qu'elle y
  est : il faut d'abord retirer la maîtrise. Retirée, elle laisse la ligne vide.
- **Œil vif avec une seule carte dans le deck** : le lettré la regarde, elle revient sur le dessus. Sans aucune
  carte, ni deck ni défausse, il s'engage pour rien.
- **Le texte d'un effet amélioré** est celui de l'équipement suivi de celui de la maîtrise. Pour Œil vif, les deux
  phrases se contredisent un peu (« vous pouvez la mettre en dessous », puis « regarde 2 cartes ») : un texte
  propre à la Longue-vue améliorée serait plus clair, à écrire avec Gabriel.
- **Remettre une tenue entière** (`wear`) sur la ligne d'une Feinte retire la Feinte.
- Les quatre maîtrises n'ont pas de mentor en jeu : le mentor est noté dans les données, rien ne s'en sert encore.

---

## T49 — L'IA et la simulation avec équipement

**Objectif** : des mesures qui comparent des équipements.

**Périmètre**
- L'IA lit les effets portés et améliorés, dont Œil vif et Garde haute.
- Simulation : une option choisit l'équipement et les maîtrises des héros ; le bilan dit combien de fois chaque
  effet a servi.

**Critères d'acceptation**
- [x] L'IA utilise chaque équipement et chaque maîtrise dans une situation où il sert.
- [x] La simulation retrouve, à l'incertitude près, les mesures de la section 2 de la proposition.
- [x] L'IA du POC ne change pas : mêmes résultats à graines égales.

**Bilan**
- **L'IA lit l'effet sur le commandant** (`CommanderData.effect_on`), équipement et maîtrise compris, par la forme
  de l'effet, jamais par l'id d'un objet. Ce qu'elle sait de plus (`src/ai/`) :
  - **Garde haute** : l'effet et sa suite comptent tous les deux (`FollowUpEffect`) ; à gain égal, l'épée va à la
    créature menacée, et elle se paie pour la seule Défense, comme un Bouclier de bois.
  - **Œil vif** : elle remet dessus la carte qu'elle pourra payer au prochain tour (la plus chère des deux), l'autre
    va dessous.
  - **Boucliers** : un ennemi qui restera engagé ne menace personne ; le bonus qui empêche une mort passe avant
    celui qui évite une blessure (`AiWeights.SAVED_CREATURE_FACTOR`).
  - **Feinte** : le malus de Défense est noté sur toutes ses attaques du tour réparties au mieux
    (`AiView.best_attacks_total`) : plus de Feinte payée pour un coup que personne ne portera.
  - **Arcs** : un bonus qui change la portée ne se cumule pas avec une épée sur une cible qu'il met hors de portée.
  - **Emplacement vide** : aucune action, aucune erreur ; l'IA échange ses héros sans marge quand l'autre disposition
    donne un effet de plus.
- **L'IA ne triche pas** : elle ne lit que les plateaux, sa main et les cartes que l'effet lui montre.
- **La simulation** : `--equipement=commandant:ligne:objet,…` et `--maitrises=commandant:maitrise[:ligne],…`
  (`src/ai/simulation_outfit.gd`). On part de l'équipement de départ ; `ligne` vaut `front` ou `arriere` ; `objet` est
  un id de `data/equipment.csv`, ou `vide`. Un objet porté ailleurs quitte son ancien emplacement. Sont refusés,
  avec leur raison : un emplacement ou un objet cité deux fois, une ligne donnée à une amélioration, une technique
  sur une ligne que l'option équipe, un id inconnu, une option inconnue. La tenue passe par `MatchSetup.wear` puis
  `learn` : l'embuscade l'accepte, les règles y tiennent.
- **Le bilan** d'une escarmouche dit ce que portent les héros (« Équipement, Le guerrier : … ») et combien de fois
  chaque effet de commandant a servi par partie terminée, même zéro, sous le nom de l'objet ou de la maîtrise
  (« Épée de fer + Garde haute (Le guerrier, ligne de front) : 2,97 (5934) »), puis les échanges de commandants.
  Avec `--statistiques`, le match du POC donne aussi ce bloc. Sans l'option, sa sortie est identique à l'octet près.
- **Mesures**, embuscade, 2 000 parties par ligne (graines 1 à 2 000), aucun nul, aucune erreur, 0,2 % au plus de
  parties de plus de 16 tours. Un seul changement par ligne, à partir de l'équipement de départ :

  | Ce qui change | Proposition, section 2 | Mesuré | Activations par partie |
  | --- | --- | --- | --- |
  | Rien (équipement de départ) | 75,7 % | 75,6 % (1 513) | Épée de bois 2,69 ; Trousse 0,65 |
  | Épée de fer au front du guerrier | 82,8 % | 82,8 % (1 657) | 2,97 |
  | Arc de bois au front du guerrier | 67,7 % | 67,5 % (1 350) | 0,96 |
  | Arc de fer au front du guerrier | 70,0 % | 69,8 % (1 396) | 1,36 |
  | Main douce (soin de 2) | 75,8 % | 75,8 % (1 516) | 0,63 |
  | Bouclier de bois à l'arrière du lettré | 75,7 % | 75,5 % (1 511) | 1,04 |
  | Bouclier de fer à l'arrière du lettré | 75,7 % | 75,4 % (1 508) | 1,12 |
  | Longue-vue à l'arrière du lettré | 75,0 % | 75,0 % (1 501) | 5,21 |
  | Feinte à l'arrière du lettré | 81,8 % | 81,7 % (1 633) | 1,40 |
  | Garde haute | non mesurée | 75,1 % (1 502) | 2,83 |
  | Longue-vue à l'arrière du lettré et Œil vif | non mesurée | 74,5 % (1 490) | 5,22 |
  | Épée de fer, Garde haute et Feinte à l'arrière du lettré | non mesurée | 88,9 % (1 779) | 2,97 et 1,14 |

  Toutes les lignes de la section 2 qui correspondent à un objet ou à une maîtrise sont retrouvées à 0,3 point près
  (incertitude : 2 points). Les lignes « coût 0 » de l'épée et « coût 1 » de l'Arc de fer ne sont pas des objets : non
  rejouées. L'IA joue un peu autrement qu'au moment de la proposition (boucliers, Feinte) : les résultats ne sont
  plus identiques graine à graine à ceux d'avant T49, y compris avec l'équipement de départ, mais l'écart reste dans
  le bruit (sur 500 parties : 76,6 % → 77,0 % en embuscade, 92,0 % → 91,8 % en attaque).
- **Ce que les mesures disent déjà**, pour T51 : la meilleure tenue essayée atteint 88,9 %, sous le plafond de 90 % ;
  Garde haute, Œil vif, les boucliers et Main douce ne changent rien contre des bandits ; l'IA n'échange jamais ses
  héros en embuscade (les effets de la ligne où ils ne se tiennent pas : 0 activation).
- **Vérifications** : 1 533 tests passent (84 scripts), dont 46 dans `tests/test_ai_equipment.gd` (chaque objet et
  chaque maîtrise, cas où il sert et cas où il ne sert pas, les deux lignes, les deux héros, parties entières) et 28
  dans `tests/test_simulation_outfit.gd`. POC : 1 000 parties (graines 1 à 1 000, `--statistiques`, huit lots de 125)
  comparées à la référence d'avant l'epic : toutes les anciennes lignes sont identiques, durée mise à part ; seul le
  bloc « Effets des commandants » s'ajoute. Une relecture du diff par un agent neuf n'a trouvé ni bloquant, ni
  chemin qui change l'IA du POC, ni triche ; corrigés d'après elle : les activations d'une partie en erreur ne
  comptent plus, un effet jamais utilisé est cité, les demandes contradictoires de l'option sont refusées.
- **Fichiers partagés** : aucun dans `src/core`, `src/data`, `src/ui` ni `data/`. `CLAUDE.md` : le paragraphe de la
  simulation.
- **Faiblesses connues de l'IA**, qui pèseront sur T51 :
  - Elle paie un bouclier, ou Garde haute, contre un ennemi qu'elle va tuer au même tour, et ignore que les bandits
    volent souvent au lieu de frapper : l'usage des boucliers est surestimé, leur effet reste nul.
  - L'épée et Feinte sont payées pour un seul dégât de plus, sans mise à mort (comportement de T43).
  - Feinte compte une cible pour un seul attaquant : elle peut être payée pour une mort que deux attaques
    obtenaient déjà.
  - La Trousse soigne le premier blessé venu, pas le plus en danger (avec Main douce : le plus blessé).
  - L'échange des héros repose sur des valeurs fixes par effet, pas sur le plateau : entre deux dispositions
    pleines, elle n'échange presque jamais. Les mesures ne jugent donc que la ligne où le héros commence.
  - La Longue-vue, gratuite, est activée à chaque tour ; Œil vif ne rapporte rien à l'IA, un joueur en tirera plus.
  - La simulation n'échange jamais les héros avant le combat.
- **Questions de règles** : aucune. Rien n'a été inventé, aucun chiffre du jeu n'a changé.
- **Commandes pour T51** (depuis la racine ; `--scenario=attaque_des_bandits` pour l'autre combat ; environ 4 minutes
  par ligne de 2 000 parties) :
  `godot --headless --path . -s res://src/ai/simulate.gd -- --parties=2000 --graine=1
  --scenario=embuscade_des_bandits --equipement=heros_guerrier:front:epee_de_fer --maitrises=heros_lettre:feinte:arriere`

---

## T50 — L'écran d'équipement

**Objectif** : Gabriel prépare ses héros, puis joue.

**Périmètre**
- Un bouton **Équipement** sur l'avant-combat, et sur l'écran titre pour l'embuscade.
- Les deux héros, leurs deux lignes, leur maîtrise, et les objets disponibles avec leur effet en toutes lettres.
- Le choix est gardé d'un combat à l'autre tant que le jeu reste ouvert, pas au-delà.
- Souris et doigt. Images provisoires.

**Critères d'acceptation**
- [x] On équipe un héros en deux clics : l'emplacement, puis l'objet.
- [x] Un objet déjà porté dit par qui.
- [x] En embuscade, l'avant-combat montre l'équipement sans permettre d'en changer.
- [x] Le match du POC n'a pas de bouton Équipement.
- [x] Les captures couvrent l'écran d'équipement, un choix en cours et l'embuscade.
- [ ] Contrôle par Gabriel : choisir prend moins d'une minute.

**Bilan**
- **L'écran d'équipement** (`src/ui/equipment_screen.gd`) : en haut les deux héros (portrait provisoire, la ligne
  où chacun commence, ses deux emplacements, sa maîtrise) ; au milieu les huit objets sur deux colonnes, chacun avec
  son effet en toutes lettres et, s'il est porté, par qui ; en bas l'effet de l'emplacement choisi, maîtrise
  comprise. Deux clics : l'emplacement, puis l'objet. Un objet libre se pose, un objet porté ailleurs s'échange avec
  celui de l'emplacement, « Retirer » le vide. La maîtrise se choisit de même : son emplacement, puis une des
  maîtrises que ce héros peut apprendre ; Feinte se propose une fois par ligne, puisqu'elle en occupe une.
- **Aucune règle dans l'écran** : noms et effets viennent de `data/equipment.csv` et `data/masteries.csv`, tout
  changement passe par `MatchSetup`, et un refus affiche en rouge la raison du moteur (par exemple un objet posé
  sur la ligne qu'occupe Feinte).
- **D'où on y va** : le bouton « Équipement » de l'avant-combat de l'attaque des bandits, à côté de l'échange ; et,
  sur l'écran titre, « Nouvelle partie » puis « Équipement », sous les trois combats (un cinquième bouton ne tenait
  pas dans la fenêtre du titre, comme en T44). C'est par là qu'on se prépare à l'embuscade.
- **En embuscade**, l'avant-combat n'a pas le bouton : la phrase du moteur (« C'est une embuscade : vous vous
  battez avec ce que vous portiez. ») prend sa place. Chaque héros y montre ce qu'il porte sur chaque ligne, par
  son nom et son effet, et sa maîtrise par son nom.
- **La tenue est gardée** d'un combat à l'autre, maîtrises comprises, tant que le jeu reste ouvert
  (`src/ui/hero_outfit.gd`) : ni fichier ni sauvegarde. Le match du POC n'a ni bouton ni changement.
- **Souris, doigt et clavier** : ce sont des boutons. Le clavier ne sort pas de l'écran d'équipement, et Échap le
  referme.
- **Captures** : `capture_ecran.gd`, états `t50_titre_equipement`, `t50_equipement`, `t50_choix_en_cours`,
  `t50_equipement_change`, `t50_refus`, `t50_maitrises`, `t50_avant_combat_attaque`,
  `t50_avant_combat_embuscade`. `capture_animations.gd --etats=t50_partie_equipee --scenario=embuscade` joue une
  escarmouche entière avec une tenue changée par l'écran, et compare l'écran au moteur.
- **Choix pris, à confirmer par Gabriel** :
  - en embuscade, pas de bouton du tout sur l'avant-combat (plutôt qu'un écran d'équipement en lecture seule) ;
  - l'avant-combat nomme la maîtrise sans redire son effet : avec lui, les encadrés des héros débordaient de
    l'écran. L'effet complet se lit sur l'écran d'équipement, et pendant le combat sur le commandant ;
  - cliquer un objet porté ailleurs l'échange avec celui de l'emplacement choisi, sans demander ;
  - les maîtrises qu'un héros ne peut pas apprendre ne lui sont pas proposées ;
  - pas d'image par objet : seuls les portraits provisoires des héros.

---

## T51 — Mesures et essai de l'équipement

**Objectif** : mesurer chaque équipement contre les bandits, puis faire jouer Gabriel.

**Périmètre**
- L'embuscade et l'attaque des bandits. L'invasion reste le combat du POC, avec Torita et Litoria (décision de Gabriel).
- 2 000 parties par équipement comparé et par combat.

**Critères d'acceptation**
- [x] Embuscade : 75 à 80 % de victoires avec l'équipement de départ, 90 % au plus avec le meilleur.
- [x] Le bilan dit ce que vaut chaque équipement et chaque maîtrise, et lesquels attendent un combat de défense.
- [ ] Gabriel valide tout changement de chiffre avant qu'il entre dans `data/` ou le GDD.
- [ ] Contrôle par Gabriel : il a changé d'équipement entre deux combats pour une bonne raison, et a eu envie de
      rejouer un combat autrement.

**Bilan** (30 décembre 2026) : `docs/propositions/T51_equipement_mesures.md`. Embuscade : 75,6 % au départ, 88,9 % avec la
meilleure tenue essayée. Attaque : 90,1 % et 98,2 %, trop facile. Aucun chiffre changé. Restent l'essai de Gabriel et ses
décisions (seuil de Butin de l'attaque, choix à confirmer).

---

## Ensuite, non découpé

- Le RPG (`docs/propositions/RPG_vision.md`, section 7) : équipement et maîtrises, decks et sauvegarde, puis
  exploration. À découper si l'escarmouche est amusante.
- La tranche verticale : un chapitre complet avec introduction narrative, Oracle, écran de
  deckbuilding et carte gagnée en récompense, 2 ou 3 combats dont une quête facultative
  « risque/récompense ».
- L'export automatique du tableau des cartes vers les CSV de `data/`.
- La trame narrative : un plan léger des 25 chapitres, et les 3 premiers détaillés.
