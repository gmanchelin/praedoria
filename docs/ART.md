# Praedoria — Bible artistique

> **Premier jet**, rédigé par Claude à partir des deux portraits de `data/images/praedoria-art/` et des
> gabarits de `data/images/gabarits/`. Gabriel le réécrit librement. Ce qui est marqué
> **(proposition)** n'existe encore dans aucune image : c'est une piste à valider ou à remplacer.

---

## 1. Intention

**Le ton** (GDD, Univers et ton) : des dessins mignons au service d'une histoire mature. À l'image :

- **Le mignon** : des proportions rondes et trapues, de grands yeux expressifs, des silhouettes simples.
- **Le sérieux** : des tenues, des insignes et des regards qui disent le rang et l'enjeu ; des couleurs
  sourdes plutôt que vives.
- **La violence se suggère (proposition)** : des plumes qui volent, une ombre, un regard.

**Un monde médiéval-fantastique** (décidé par Gabriel) : les deux peuples vivent dans le même monde.

- **Les Batraciens** (Peuple du Grand-Étang, décidé par Gabriel) : un royaume des marais, très
  médiéval-fantastique. Les soldats et les guerriers portent des armures et des armes exagérées ; les
  magiciens, les prêtres et les archers, des tenues de tissu et de cuir, avec leurs bâtons magiques et
  leurs arcs. Des peaux colorées et variées, selon l'espèce de batracien. Magie de l'étang (lueur bleue,
  nénuphars) ; l'or seulement en petites touches.
- **Les Oiseaux** (Peuple des Prédateurs Aériens, décidé par Gabriel) : un style divin et majestueux.
  Des armures très fines, ciselées, de métal gris clair ; un plumage noir et blanc ; des tissus rouges
  qui drapent finement leurs armures et leurs serres. Ils tiennent leurs armes dans leurs serres. La
  plupart ont le visage en partie caché par un casque ou un tissu.

**Les deux portraits de Gabriel** (`data/images/praedoria-art/`) restent la référence de technique :
contour, lumière, rampes, texture de la peau, construction des yeux, densité de détail.

- **Tritus, Général Batracien** : l'uniforme d'inspiration Empire (bicorne, épaulettes) est abandonné.
  Tritus est redessiné (`data/images/portraits/general_batracien.png`, par Claude, proposition) avec le
  même visage : chapel de fer cabossé cerclé d'or, gorgerin, épaulière, cotte de mailles, cape bleu-gris
  fermée par deux agrafes d'or. Un vieux commandant d'un royaume des marais, mignon mais sérieux.
- **L'Oracle** : une capuche violette, une peau grise et un orbe qui l'éclaire par en dessous. La magie
  est une source de lumière. Sa capuche reste.
- **Le cadrage** : en buste, face au joueur.

**L'esprit des Trois Royaumes** (GDD) : chaque peuple a une identité visuelle forte (tenues, insignes,
couleurs), reconnaissable de loin, même sur une mini-carte.

---

## 2. Format technique

1 pixel natif = 3 pixels d'écran en 1080p. Les images sont livrées à leur taille native ; c'est Godot
qui les agrandit, sans lissage.

| Élément | Taille native | Remarques |
|---|---|---|
| Écran | 640×360 | Le décor fait 640×400, pour couvrir aussi les écrans 16:10 |
| Emplacement du plateau | 44×60 | La carte 40×56 s'y pose avec 2 px de marge |
| Mini-carte (plateau, main, défausse, zone de résolution) | 40×56 | Dos de carte au même format |
| Vignette de la mini-carte | ≈ 36×36 | Une par carte |
| Carte zoomée (panneau de droite) | 120×168 | Sorts : pas de bandeau de stats, l'illustration peut descendre |
| Grande illustration | ≈ 112×96 | Une par carte, sur la carte zoomée |
| Portrait de commandant | 64×64 | Comme les deux portraits existants |
| Icônes (stats, ressource, statuts) | 8×8 | |
| Compteurs d'objectif (Paix, Conquête) | 12×12 | Un état éteint, un état allumé |
| Cadre de fenêtre | 24×24 | Coins 8×8 jamais étirés ; bords et centre étirés |
| Bouton | 16×16 | Coins 4×4 ; états normal, survol, appuyé |

**Règles de livraison** :

- PNG à la taille native, fond transparent.
- Chaque pixel est soit opaque, soit totalement transparent : jamais de semi-transparence. Les deux
  portraits respectent déjà cette règle.
- Aucun lissage, ni à l'export ni dans le logiciel de dessin.
- Aucun texte ni chiffre dans les images : Godot les écrit par-dessus.

**Où ranger les images (fixé en T14)** : le jeu les retrouve par leur nom, sans toucher au code.
Déposer le fichier suffit, même sans passer par l'éditeur de Godot ; tant qu'une image manque, le jeu
dessine à sa place une image provisoire de la bonne taille.

| Dossier | Fichiers |
|---|---|
| `data/images/interface/` | `carte_mini_<peuple>.png` 40×56, `carte_zoom_<peuple>.png` 120×168, leurs variantes de sort `carte_mini_<peuple>_sort.png` et `carte_zoom_<peuple>_sort.png`, `carte_dos_<peuple>.png` 40×56, `emplacement.png` 44×60, `fenetre_cadre.png` 24×24, `bouton_normal.png`, `bouton_survol.png`, `bouton_appuye.png`, `bouton_desactive.png` 16×16, `fond_portrait_<peuple>.png` 112×96 ; ajoutés en T18a : `emplacement_surbrillance.png` 44×60 (claire, teintée par le code), `panneau_texte.png` 12×12 (boîtes de texte, coins 4×4), `bandeau_phase.png` 32×12 (bouts de 8 px, bords de 3 px), `embleme_<peuple>.png` 16×16 (pas encore affiché) |
| `data/images/interface/cellules/` | `mini_cout_<peuple>.png`, `mini_portee_<peuple>.png` 10×10 (posées par-dessus la vignette, qui chevauche ces cases), `mini_vide_<peuple>.png` 10×10 et `zoom_vide_<peuple>.png` 16×16 (une stat que la carte n'a pas, l'Attaque et la Portée d'un artéfact) |
| `data/images/interface/icones/` | 8×8 : `attaque`, `defense`, `pv`, `portee`, `ressource`, `ressource_vide`, `vol`, `poison`, `hemorragie`, `engage` (`.png`) |
| `data/images/interface/compteurs/` | 12×12 : `paix_eteint`, `paix_allume`, `conquete_eteint`, `conquete_allume` (`.png`) |
| `data/images/decors/` | `<terrain>.png` 640×400 (`marecage.png`), posé en haut à gauche : l'écran en montre les 360 premières lignes |
| `data/images/cartes/` | `<id>.png` 112×96 et `<id>_vignette.png` 36×36 (section 7) |
| `data/images/portraits/` | `<id du commandant>.png` 64×64 et `<id>_vignette.png` 36×36 (section 7) |

`<peuple>` vaut `batraciens`, `oiseaux` ou `neutre` (les jetons, qui n'ont pas de variante de sort).
Les rectangles exacts de l'écran et des cartes sont ceux du gabarit, recopiés dans
`src/ui/screen_layout.gd`.

---

## 3. Palette

Une seule palette pour tout le jeu : [`docs/art/praedoria.gpl`](art/praedoria.gpl). Elle se charge
directement dans Aseprite ou Pixelorama. Sa planche, [`docs/art/palette.png`](art/palette.png), se
redessine avec `python docs/art/make_palette.py` après chaque modification.

![Palette de Praedoria](art/palette.png)

**Les règles** :

- Toute couleur d'une image vient de la palette. Pour une couleur nouvelle, on l'ajoute d'abord à la
  palette.
- **Rampes en décalage de teinte**, comme sur la peau de Tritus, qui passe du vert sombre au jaune pâle :
  les ombres tirent vers le froid, les lumières vers le chaud. On évite les rampes qui ne font que
  foncer ou éclaircir une même teinte.
- **Nombre de couleurs** : un portrait en utilise au plus 32 (les deux existants en ont 25 et 29). Une
  grande illustration, au plus 32 (proposition). Une vignette, au plus 16 (proposition). Une icône 8×8,
  4 ou 5.

**Les groupes existants**, tirés des portraits (54 couleurs) :

| Groupe | Usage |
|---|---|
| Contours et ombres | Contours, ombres les plus profondes |
| Peau sauge | Peau des Batraciens (Tritus) |
| Peau grise | Peau âgée ou terne (l'Oracle) |
| Bleu marine, rouge, or et ocre | Tissus nobles, insignes, métal précieux |
| Violet, magie | Tissus sombres, magie de l'Oracle |
| Eau et orbe | Eau, lumière magique, reflets |
| Gris et blancs | Métal, tissus clairs, yeux, éclats |

**Ajoutés pour les illustrations (T18b, propositions)** :

| Groupe | Usage |
|---|---|
| Étoffes des Batraciens | Tissus bleu-gris-vert ternes : capes, gambisons, boucliers peints |
| Bois et cuir usés | Hampes, boucliers, ceintures, brigandines, rouille |

Deux paires sont presque identiques : deux ors, `#cc922c` (Or 3) et `#cc9630` (Or 4), et deux blancs
bleutés, `#dee0e6` (Gris 8) et `#e0e2e6` (Gris 9). On peut les fusionner (en retouchant les images qui
utilisent la seconde couleur de chaque paire) ou les garder. C'est à Gabriel de décider.

**Les couleurs par peuple** :

- **Batraciens** (décidé par Gabriel) : des peaux colorées et variées selon l'espèce de batracien ;
  des fonds verdâtres, bleutés, gris, plutôt ternes, qui rappellent le marécage.
- **Oiseaux** (décidé par Gabriel) : un plumage noir et blanc ; le métal gris clair des armures ; l'or et
  l'ocre pour les becs et les serres ; des tissus rouges qui drapent finement les armures, les serres et
  les armes qu'elles tiennent.
- **Marécage (proposition)** : l'eau et la vase, les roseaux et la mousse, la brume.
- Sur le plateau, le vert sauge d'un côté, le roux et l'acier de l'autre : on distingue les deux camps
  d'un coup d'œil.

**Les couleurs de l'interface** reprennent les codes des gabarits :

| Élément | Couleur | Groupe |
|---|---|---|
| Attaque | Rouge | Rouge |
| Défense | Bleu | Bleu marine |
| PV | Vert | Interface : PV (proposition) |
| Portée | Cyan | Interface : portée (proposition) |
| Ressource et coût des cartes | Le même orange clair pour les deux (décidé par Gabriel) | Or et ocre |
| Paix et Conquête | Orange allumé, brun éteint | Roux (proposition) |

---

## 4. Formes et silhouettes

- **Les proies sont rondes** : cercles, courbes, ventres, membres courts, postures ancrées au sol.
- **Les prédateurs sont anguleux** : triangles et V, becs, serres, épaules pointues, postures en hauteur
  ou en piqué (proposition).
- **Le test de la silhouette** : remplie d'une seule couleur, la créature reste reconnaissable dans sa
  vignette de 36×36. Si ce n'est pas le cas, on simplifie la pose, on ne rajoute pas de détails.
- **Le contraste** : la créature se détache toujours de son fond, en valeur (clair sur sombre ou
  l'inverse), pas seulement en teinte.
- **Le point focal** : les yeux. C'est la petite zone la plus claire et la plus saturée de l'image ; un
  casque ou une armure reste plus sombre que le visage. Quand un casque ou un tissu cache le visage d'un
  Oiseau, c'est l'éclat de son regard dans l'ombre du casque (proposition).

---

## 5. Règles de dessin

Ce qui suit est observé sur les deux portraits, sauf mention contraire.

- **Contour** : sombre, mais jamais noir pur (`#14141a`, `#0e0c16`). Par endroits, il prend la couleur
  sombre de la matière qu'il entoure (vert foncé autour de la peau, marine autour de l'habit).
- **Lumière** : la lumière principale vient du haut à gauche. Une source locale est permise et éclaire
  ses alentours, comme l'orbe de l'Oracle.
- **Ombrage** : 3 à 6 tons par matière, sans dégradé lisse. On évite l'ombrage « coussin », où l'ombre
  suit simplement le contour.
- **Anti-aliasing** : à la main seulement, avec des couleurs de la palette ; jamais de lissage
  automatique.
- **Tramage (proposition)** : réservé aux grandes surfaces du décor (ciel, eau), jamais sur les
  personnages.
- **Lignes propres** : pas de pixels isolés, pas de marches irrégulières dans les courbes. Les bords
  droits suivent des pentes nettes (1:1, 2:1, 1:2).
- **Les métaux** : le fer des Batraciens est terne (ombrage doux, quelques éclats, bosses et rayures) ;
  l'acier des Oiseaux est gris clair, finement ciselé et poli (reflet du ciel en haut, du sol en bas,
  ligne d'horizon nette, éclat).

---

## 6. Cartes et interface

**Anatomie d'une carte** (décidé par Gabriel le 20 décembre ; les cadres de T14 et T18a suivent encore
l'ancienne anatomie, T21 les refait) :

- **Mini-carte** : coût en haut à gauche, PV en haut à droite, vignette au centre, bandeau Attaque,
  Défense, Portée en bas. La carte est debout quand elle est dégagée, couchée (tournée de 90° dans le
  sens horaire) quand elle est engagée (T20).
- **Carte zoomée** : coût en haut à gauche, PV en haut à droite, le nom en haut entre les deux ; la
  grande illustration ; le type et la race, sur deux lignes s'il le faut, quitte à rogner un peu
  l'illustration et le bandeau du bas ; l'Attaque et la Défense regroupées dans un petit cartouche en
  bas à gauche, la Portée en bas à droite.
- **Sort** : pas de bandeau de stats ; l'illustration peut descendre jusqu'en bas.

**Le reste de l'interface** :

- **Un cadre de carte par peuple** (proposition) : bois et ocre avec un liseré sauge pour les
  Batraciens, acier avec un liseré roux pour les Oiseaux.
- **Un seul dos de carte**, le même pour toutes les cartes des deux peuples (décidé par Gabriel).
- **Les icônes 8×8** (décidé par Gabriel) : une épée (attaque), un bouclier (défense), un cœur (PV), un
  œil (portée). La ressource est un rond orange clair, de la même couleur et de la même forme que la
  case du coût des cartes. Il faut aussi une icône pour Vol.
- **Les statuts** (décidé par Gabriel) : un crâne pour le poison, dans un cercle vert ; une goutte de
  sang pour l'hémorragie, dans un cercle noir. Ils doivent ressortir sur la carte zoomée, quitte à les
  animer légèrement : le sang qui goutte ; des bulles de poison violettes qui remontent, passent dans
  le crâne et ressortent par ses yeux.
- **Les compteurs 12×12** : un nénuphar pour la Paix ; pour la Conquête, une serre à trois griffes (deux
  côte à côte, une en dessous) ou une double griffure. La première serre de T18a ressemblait à un ver
  de terre (Gabriel).
- **Les fenêtres et les boutons** (proposition) : des cadres découpés en 9 morceaux (coins fixes, bords
  et centre étirés), dans les couleurs du peuple du joueur.
- **Les boutons carrés de l'en-tête** (T20) : 16×16, le bouton 9 morceaux avec une icône 8×8 au centre,
  sans texte : le journal du combat (une feuille de parchemin écrite, `icones/journal.png`) et le menu
  (un rouage d'acier, `icones/reglages.png`).

**Ce que Godot pose sur les cadres (T14, à revoir en T21)**, dans cet ordre : le cadre, l'illustration
dans sa fenêtre, les icônes, puis les chiffres et les textes.

- Sur la mini-carte, les cases du coût et de la portée chevauchent la fenêtre de la vignette : Godot
  pose par-dessus la vignette les cases de `interface/cellules/` (`mini_cout_<peuple>.png`,
  `mini_portee_<peuple>.png`, T18a), puis leur chiffre.
- Sur la carte zoomée (T18a), le chiffre de chaque stat s'écrit dans sa pastille et son icône au-dessus,
  dans la bande unie du haut du bandeau (y 132 à 139). Le nom s'écrit en sombre dans la partie unie de
  son bandeau, de x 24 à 111 (`ScreenLayout.BIG_NAME_TEXT`) : le cadre n'y met ni lien, ni rivet, ni
  coin, et un nom plus long y défile (`tests/test_images.gd` le vérifie sur chaque cadre zoomé).
- Les icônes de statut (poison, hémorragie, vol ; engagée sur la carte zoomée seulement) s'alignent en
  bas à gauche de l'illustration : à partir de (2, 29) tous les 9 px sur la mini-carte, de (6, 106) tous
  les 10 px sur la carte zoomée. Une carte engagée a aussi son illustration assombrie. Sur le plateau,
  la mini-carte engagée (et le commandant engagé) est couchée, tournée de 90° dans le sens horaire
  autour du centre de son emplacement : 56×40, elle déborde de 6 px de chaque côté, sans toucher sa
  voisine (T20) ; elle n'a plus l'icône engagée, la carte couchée la dit.
- Un artéfact n'a que Défense et PV : Godot couvre ses cases d'Attaque et de Portée d'une case vide,
  creusée (`interface/cellules/mini_vide_<peuple>.png`, `zoom_vide_<peuple>.png`, T18a). Un sort n'a
  pas de bandeau ; les cadres de sort servent aussi aux commandants, qui n'ont pas de stats.
- Les commandants : leur vignette 36×36 sur la mini-carte ; sur la carte zoomée, le fond de portrait du
  peuple (112×96) et le portrait 64×64 centré, posé sur le bas de la fenêtre.
- Les chiffres sont blancs à la valeur de la carte, dorés au-dessus (un bonus), orangés en dessous (un
  malus), rouges pour les PV d'une créature blessée ; tous cernés d'un pixel sombre (section 9).

---

## 7. Illustrations

- **Deux images par carte** : la grande illustration (≈ 112×96) et la vignette (≈ 36×36).
- **La vignette est redessinée**, jamais réduite automatiquement : réduire du pixel art le détruit. Elle
  se cadre serré sur la tête ou le buste.
- **Le fond** : une scène simple, aux couleurs du terrain ou du peuple, sur laquelle la créature
  ressort au premier plan. Batraciens (décidé par Gabriel) : un fond marécageux, avec des roches
  blanches qui ressortent et de la mousse *(phrase à compléter par Gabriel)*. Oiseaux (décidé par
  Gabriel) : des reliefs escarpés et montagneux, dans un clair-obscur marqué.
- **L'orientation est libre** : les deux camps n'ont pas à se faire face d'une carte à l'autre
  (décidé par Gabriel).
- **Les huit illustrations de la nuit du 20 décembre** (scripts de `tools/art/`) suivent l'ancienne
  direction (Oiseaux roux et ardoise) et sont en dessous de la qualité voulue : elles seront refaites,
  avec une méthode de création que Gabriel cherche (génération par IA, puis reprise à la main).
- **La vignette sur la mini-carte** : Godot redessine les cases du coût et de la portée dans les deux coins
  du haut (section 6). Rien d'important dans les 9 premiers pixels de ces coins.
- **Les portraits des commandants** : 64×64, en buste, fond transparent, comme les deux existants. Sur la
  carte zoomée, le portrait est posé, centré et calé en bas, sur le fond de portrait du peuple (112×96,
  `data/images/interface/fond_portrait_<peuple>.png`). Chaque commandant a aussi une vignette 36×36
  redessinée, opaque, pour sa mini-carte.
- **Le nommage (fixé en T14)** : `data/images/cartes/<id>.png` pour la grande illustration et
  `data/images/cartes/<id>_vignette.png` pour la vignette ; l'id est celui de la carte dans `data/`
  (colonne `id` des decks et des jetons). Les commandants : `data/images/portraits/<id>.png` pour le
  portrait 64×64 et `data/images/portraits/<id>_vignette.png` pour la vignette 36×36 de leur
  mini-carte ; l'id est celui de `data/commanders.csv`.
- **Les scripts** : les illustrations de la nuit du 20 décembre 2026 sont dessinées par des scripts Python,
  comme les portraits de Gabriel : un script par image dans `tools/art/` (mode d'emploi :
  `tools/art/README.md`). On régénère tout avec `python tools/art/build.py` et on vérifie avec
  `python tools/art/check.py`.

---

## 8. Animations

- **Godot anime le combat** (T15) : déplacements, bonds, secousses, clignotements, fondus. Les
  illustrations restent fixes : aucune créature n'est animée image par image. C'est ce qui garde la
  production de l'art réaliste.
- **Animé image par image (proposition)** :
  - le décor : l'eau, les lucioles, les roseaux, en 4 à 8 images à 8 ou 12 images par seconde ;
  - les icônes de statut, si besoin : 2 à 4 images ;
  - les particules (T19) : 3 à 6 images.
- **Tout bouge par pixels entiers** : aucune position à mi-pixel, sinon l'image tremble ou se déforme.

---

## 9. Typographie

Godot écrit tous les textes avec trois polices pixel sous licence libre, choisies en T14. Elles sont
rangées dans `data/fonts/` avec leur licence ; leurs crédits sont dans `data/fonts/CREDITS.md`.

| Police | Usage | Taille native | Licence |
|---|---|---|---|
| m5x7 (Daniel Linssen) | Tout le texte : cartes, consignes, journal, boutons, chiffres | 16 px | CC0 |
| monogram extended (datagoblin) | Secours de m5x7, pour les signes qui lui manquent : ’ … – — − | 16 px | CC0 |
| Jacquard 12 (The Soft Type Project) | Les grands titres seulement : l'écran d'avant-combat, Victoire et Défaite | 21 px | SIL OFL 1.1 |

- **Toujours à la taille native**, ou à un multiple entier (le titre de fin du match : Jacquard à
  42 px). Une taille intermédiaire déforme les lettres.
- **Une ligne de texte fait 11 px** : m5x7 est remontée de 2 px pour tenir dans les cases ; ses
  capitales font 7 px de haut.
- **Import dans Godot** : anticrénelage *None*, hinting *None*, positionnement au sous-pixel
  *Disabled*, sans police du système en secours. Les fichiers `.import` gardent ces réglages ; un test
  les vérifie, et vérifie que chaque caractère des textes du jeu existe dans ces polices.
- **Les chiffres** sur les cartes et les compteurs sont cernés d'un pixel sombre, lisibles sur
  n'importe quel fond ; leur couleur dit leur état (section 6).
- **L'italique** (la prédiction de l'Oracle) : m5x7 penchée par Godot, sans police de plus.

---

## 10. Outils et licences

- **Dessin** : Aseprite (payant) ou Pixelorama (gratuit, open source). Les deux chargent la palette
  `praedoria.gpl`.
- **Générateurs d'images** spécialisés en pixel art (PixelLab, Retro Diffusion…) :
  - leur résultat est toujours repris à la main : remis sur la grille, ramené à la palette, nettoyé ;
  - vérifier que la licence permet un usage commercial ;
  - noter quelles images sont générées par IA. Steam demande de le déclarer : à revérifier au moment de
    publier.
- **Sons, musiques et polices** : la source, l'auteur et la licence de chacun sont notés dans les
  crédits (T16). Les polices le sont déjà, dans `data/fonts/CREDITS.md`.
- **Images** : `data/images/CREDITS.md` dit qui a fait quoi. Les illustrations générées par Claude (IA)
  avec les scripts de `tools/art/` y sont déclarées comme telles.
- **Le ton** : décrit par Gabriel dans les sections 1 et 7 (peuples, tenues, fonds).
- **Références visuelles** : des œuvres existantes (jeux, illustrateurs, planches) à regarder pour le
  ton. *À choisir par Gabriel.*

---

## 11. Avant de livrer une image

- [ ] Taille native exacte (voir la section 2).
- [ ] Fond transparent ; chaque pixel opaque ou totalement transparent.
- [ ] Toutes les couleurs dans la palette.
- [ ] Contour et lumière conformes à la section 5.
- [ ] Silhouette lisible en vignette 36×36.
- [ ] Aucun texte, aucun chiffre.
- [ ] Nom du fichier : l'id de la carte (section 7).

---

## Questions ouvertes

- ~~Les Oiseaux : quel style de tenue ?~~ Répondu par Gabriel (section 1).
- ~~Quelle icône pour la ressource ?~~ Un rond orange clair, comme la case du coût (section 6).
- Fusionner ou garder les deux paires de couleurs presque identiques (section 3) ?
- ~~Faut-il que les deux camps se fassent face dans les illustrations ?~~ Non (Gabriel).
- Les deux groupes de couleurs ajoutés (Étoffes, Bois) : à garder, ajuster ou remplacer ?
- Les fonds des Batraciens : la phrase s'arrête après « de la mousse » (section 7).
- La palette vient des deux portraits de Gabriel, faits pour le plaisir : faut-il en changer pour la
  nouvelle direction (Oiseaux noir, blanc et rouge, peaux variées des Batraciens) ?
- Quelles œuvres servent de références visuelles ?
