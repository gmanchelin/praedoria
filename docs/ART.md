# Praedoria — Bible artistique

> Rédigée par Claude, réécrite par Gabriel. Depuis T24, les Batraciens suivent une direction japonaise
> (section 1). Ce qui est marqué **(proposition)** n'existe encore dans aucune image : c'est une piste
> à valider ou à remplacer.

---

## 1. Intention

**Le ton** (GDD, Univers et ton) : des dessins mignons au service d'une histoire mature. À l'image :

- **Le mignon** : des proportions rondes et trapues, de grands yeux expressifs, des silhouettes simples.
- **Le sérieux** : des tenues, des insignes et des regards qui disent le rang et l'enjeu.
- **La violence se suggère** : des plumes qui volent, une ombre, un regard. Le sang est permis, jamais
  en effusion : des taches ou des marques, sur certaines cartes ou à certains endroits.

**Un monde majoritairement médiéval-fantastique, aux inspirations très variées** : les deux peuples
vivent dans le même monde ; leurs esthétiques différentes disent aussi la différence et la richesse de
leurs cultures.

**Les Batraciens** (Peuple du Grand-Étang, décidé par Gabriel) : un royaume des marais dans un Japon
médiéval.

- **Les peaux** : des espèces variées de batraciens, aux couleurs vives, qui détonnent sur des fonds aux
  couleurs sourdes du marécage.
- **Les tatouages** : des lignes de couleur élégantes parcourent leur corps comme des tatouages. Elles
  peuvent être épaisses (2 pixels ou plus) : elles n'ont pas à être fines.
- **Les soldats** : des katanas, de grosses armures de samouraï (plaques laquées, laçages de soie
  colorés), parfois un casque (kabuto).
- **Les magiciens** : de longs tissus et des bâtons magiques.
- **Les prêtres** : de longs tissus plus fins, qui laissent voir davantage le corps, des colliers de
  perles de moine et, pour arme, un long bâton (comme le nyoibō).
- **Les archers** : vêtus comme des archers de kyūdō, armés d'un yumi.
- **La magie de l'étang** : une lueur bleue, des nénuphars. L'or en petites touches.
- **Les références d'ambiance** : `docs/art/references/` (section 10).

**Les Oiseaux** (Peuple des Prédateurs Aériens, décidé par Gabriel) : un style divin et majestueux.

- **Ce qui ne varie jamais** : des armures très fines, ciselées, de métal gris clair ; des tissus rouges
  qui drapent finement leurs armures. C'est ce qui les fait reconnaître de loin. Les gros Oiseaux (coût 4
  et plus) ont un plumage noir et blanc ; les petits (coût 1 à 3) gardent le plumage de leur espèce, et
  chacun a sa silhouette, sa pose, sa scène et sa lumière (décidé par Gabriel le 21 décembre : en noir et
  blanc, perchés sur des montagnes grises, ils se ressemblaient trop). La plupart ont le visage en
  partie caché par un casque ou un tissu.
- **Ce qui varie, c'est l'anatomie** : certains sont humanoïdes, d'autres ressemblent à de vrais
  oiseaux (comme l'archétype des Ailes Noires de Yu-Gi-Oh!). Les plus grosses créatures (coût et stats
  élevés) sont humanoïdes ; armées, elles tiennent leurs armes dans leurs mains. Les autres sont de
  vrais oiseaux ; armés, ils tiennent leurs armes dans leurs serres (proposition).

**Les personnages** :

- **Torita, Shogun Kaeru** (décidé par Gabriel, T27 ; anciennement Tritus, Général Batracien) : un
  crapaud à la peau orange foncé, en armure de shogun rouge bordée d'or, un kabuto rouge et or aux
  cornes dorées, un roseau au coin de la bouche, l'air ferme, les mains sur la poignée de son katana.
  Son image vient de PixelLab, sur le prompt de Gabriel (section 7). Les Tritus dessinés par Claude
  (le fer occidental, le samouraï de face de T24, la peau brune de T26) sont abandonnés.
- **Litoria, Prêtresse du Grand-Étang** : une prêtresse-moine (tissus fins, collier de perles, long
  bâton). La capuche violette qu'elle tenait de l'Oracle disparaît. Son image vient de Perchance (T37).
- **L'Oracle** : il garde son orbe, une boule de cristal qui l'éclaire par en dessous ; la magie est une
  source de lumière. Il garde aussi sa capuche bleu nuit (décidé par Gabriel le 22 décembre) : le
  générateur ne savait pas dessiner le crâne chauve de kappa prévu. Son image vient de Perchance (T37) :
  un portrait 64×64 pour l'écran d'avant-combat (`data/images/portraits/crapaud_oracle.png`) et une
  vignette 36×36 ; il n'est pas une carte, il n'a pas d'illustration. Le portrait de test de Gabriel
  (`praedoria-art/`) est retiré.
- **Le cadrage des commandants** (décidé par Gabriel, T26) : jamais raides ni de face. Une pose
  dynamique, qui dit leur caractère ; de trois quarts ; une contre-plongée pour les chefs ; dans une
  scène, un décor qui situe le personnage (pour Torita, un matin de brume au marais et un temple
  japonais au loin).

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
| Illustration de commandant | 112×96 | En scène, opaque, 32 couleurs au plus (T26) |
| Portrait de commandant | 64×64 | En buste, fond transparent ; recadré de l'illustration quand elle existe |
| Icônes (stats, ressource, statuts) | 8×8 | |
| Compteurs d'objectif (Paix, Conquête) | 12×12 | Un état éteint, un état allumé |
| Cadre de fenêtre | 24×24 | Coins 8×8 jamais étirés ; bords et centre étirés |
| Bouton | 16×16 | Coins 4×4 ; états normal, survol, appuyé |

**Règles de livraison** :

- PNG à la taille native, fond transparent.
- Chaque pixel est soit opaque, soit totalement transparent : jamais de semi-transparence.
- Aucun lissage, ni à l'export ni dans le logiciel de dessin.
- Aucun texte ni chiffre dans les images : Godot les écrit par-dessus.

**Où ranger les images (fixé en T14)** : le jeu les retrouve par leur nom, sans toucher au code.
Déposer le fichier suffit, même sans passer par l'éditeur de Godot ; tant qu'une image manque, le jeu
dessine à sa place une image provisoire de la bonne taille.

| Dossier | Fichiers |
|---|---|
| `data/images/interface/` | `carte_mini_<peuple>.png` 40×56, `carte_zoom_<peuple>.png` 120×168, leurs variantes de sort (`_sort`) et de commandant (`_commandant`), et pour chaque cadre zoomé sa variante au type sur deux lignes (`carte_zoom_<peuple>_2lignes.png`, `carte_zoom_<peuple>_sort_2lignes.png`…, T21), `carte_dos.png` 40×56 (le dos unique, T21), `emplacement.png` 44×60, `fenetre_cadre.png` 24×24, `bouton_normal.png`, `bouton_survol.png`, `bouton_appuye.png`, `bouton_desactive.png` 16×16, `fond_portrait_<peuple>.png` 112×96 ; ajoutés en T18a : `emplacement_surbrillance.png` 44×60 (claire, teintée par le code), `panneau_texte.png` 12×12 (boîtes de texte, coins 4×4), `bandeau_phase.png` 32×12 (bouts de 8 px, bords de 3 px), `embleme_<peuple>.png` 16×16 (pas encore affiché) |
| `data/images/interface/cellules/` | T21 : `mini_cout.png` 10×10 et `zoom_cout.png` 14×14 (le coût, un rond orange clair pour tous), `zoom_pv.png` 14×14 (les PV de la carte zoomée, un cœur vert), `mini_<stat>_<peuple>.png` 10×10 (`pv`, `attaque`, `defense`, `portee`), `zoom_<stat>_<peuple>.png` 16×16 (`attaque`, `defense`, `portee`), `cartouche_double_<peuple>.png` 59×20 et `cartouche_simple_<peuple>.png` 31×20 |
| `data/images/interface/statuts/` | T21 : les marqueurs de statut de la carte zoomée, 16×16 par image, côte à côte : `poison.png` et `hemorragie.png` 64×16 (4 images), `vol.png` et `engage.png` 16×16 |
| `data/images/interface/icones/` | 8×8 : `attaque`, `defense`, `pv`, `portee`, `ressource`, `ressource_vide`, `vol`, `poison`, `hemorragie`, `engage`, `journal`, `reglages`, `verrou` (T29) (`.png`) |
| `data/images/interface/compteurs/` | 12×12 : `paix_eteint`, `paix_allume`, `conquete_eteint`, `conquete_allume` (`.png`) |
| `data/images/decors/` | `<terrain>.png` 640×400 (`marecage.png`), posé en haut à gauche : l'écran en montre les 360 premières lignes |
| `data/images/cartes/` | `<id>.png` 112×96 et `<id>_vignette.png` 36×36 (section 7) |
| `data/images/portraits/` | `<id du commandant>.png` 64×64, `<id>_vignette.png` 36×36 et, s'il l'a, `<id>_illustration.png` 112×96 (section 7) |

`<peuple>` vaut `batraciens`, `oiseaux` ou `neutre` (les jetons, qui n'ont ni sort ni commandant).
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
- **Rampes en décalage de teinte**, comme la peau vert feuille (Jade), qui passe du vert bleuté sombre
  au jaune-vert pâle : les ombres tirent vers le froid, les lumières vers le chaud. On évite les rampes
  qui ne font que foncer ou éclaircir une même teinte.
- **Nombre de couleurs** : un portrait en utilise au plus 32. Une grande illustration, au plus 32
  (proposition). Une vignette, au plus 16 (proposition). Une icône 8×8, 4 ou 5.

**Les groupes du premier jet** (54 couleurs), tirés des premiers portraits :

| Groupe | Usage |
|---|---|
| Contours et ombres | Contours, ombres les plus profondes |
| Peau sauge | Peaux ternes des premières illustrations |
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

**Ajoutés pour la direction japonaise (T24)** : les couleurs vives des Batraciens.

| Groupe | Usage |
|---|---|
| Jade (6) | Peau vert feuille |
| Rainette (5) | Peau orange de rainette, laque vermillon des armures, tissus rouges |
| Dendrobate (5) | Peau bleue de dendrobate, indigo des laçages et des tissus |
| Jaune (4) | Peau jaune, ventres et gorges, motifs |
| Tatouage (3) | Turquoise des tatouages, qui tranche sur la plupart des peaux |
| Laque (4) | Laque noire des armures, avec son reflet froid |

**Ajoutés pour Tritus (T26)** (le Tritus dessiné par Claude, abandonné ; plus aucune image ne s'en sert) :

| Groupe | Usage |
|---|---|
| Brun (6) | Peau brune de crapaud, du contour au reflet |
| Bordeaux (3) | Traits bordeaux de la peau, ceintures et tissus bordeaux |

**Ajoutés pour Torita (T27)**, repris de son image PixelLab : les couleurs qui s'écartaient trop de la
palette (écart perçu de 3,5 à 6) et qui font l'identité de l'image.

| Groupe | Usage |
|---|---|
| Orange (3) | Peau orange de crapaud |
| Dorure (3) | Or des cornes du kabuto et des bordures d'armure |
| Matin (4) | Ciel gris clair et brume turquoise d'un matin au marais |

**Ajoutés pour la Grenouille Sentinelle (T36)**, reprise de son image PixelLab : sans eux, son armure
virait à l'orange ou au mauve (écart perçu de 5,5 à 7,5) et sa peau au vert gris (5,1).

| Groupe | Usage |
|---|---|
| Laque rouge (4) | Laque rouge passée, rose saumon, des armures de fantassin, de l'ombre au reflet |
| Vert tendre (1) | Peau vert tendre de la Sentinelle, entre Jade et Sauge |

**Ajoutés pour les images de Perchance (T37)** : les couleurs qui font un personnage et qui
s'écartaient de plus de 6 de la palette (écart perçu de 6 à 13). Sans elles, la peau rose de l'axolotl
virait au saumon, le bleu vif de la dendrobate au bleu ciel pâle, les tatouages toxiques au violet
bleuté terne, le turquoise du Têtard au vert d'eau, l'orbe de l'Oracle au mauve, et les tissus rouges
des Oiseaux (le soleil du Milan, les capes et les écharpes) au rouge saumoné.

| Groupe | Usage |
|---|---|
| Axolotl (2) | Peau rose de l'Axolotl Régénérant ; aussi le ciel d'aube de la Crécerelle |
| Cobalt (1) | Bleu vif de la peau de la Dendrobate |
| Toxique (2) | Violet vif des tatouages du Crapaud à Peau Toxique |
| Turquoise (1) | Turquoise des tatouages du Têtard |
| Rouge vif (1) | Rouge saturé des tissus des Oiseaux (capes, écharpes, soleil du Milan), des yeux de la Rainette |
| Orbe (1) | Violet de l'orbe de l'Oracle |

**Ajoutés pour la Grappe d'Œufs du Grand-Étang (Perchance, 22 décembre 2026)** : les trois tons clairs
des œufs blanc menthe. Ils ne s'écartaient que de 3,2 à 3,4 de la palette, mais tous du même côté :
l'ombre tombait sur le cyan de la Portée, le blanc sur un blanc bleuté, et la grappe virait au bleu glacé.
Ces couleurs sont **réservées** (`RESERVED` dans `tools/art/reprise.py`) : une reprise ne les reçoit
que si elle les demande. Sans cela, des tons de 30 images déjà livrées y tombaient et ces images
changeaient. Le Têtard (Perchance, 23 décembre 2026), qui sort de ces œufs, les demande aussi : sans
elles, le bord translucide de sa queue virait au jaune.

| Groupe | Usage |
|---|---|
| Œuf (3) | Les œufs blanc menthe de la Grappe d'Œufs, de l'ombre au blanc ; la queue translucide du Têtard |

Deux paires sont presque identiques : deux ors, `#cc922c` (Or 3) et `#cc9630` (Or 4), et deux blancs
bleutés, `#dee0e6` (Gris 8) et `#e0e2e6` (Gris 9). On peut les fusionner (en retouchant les images qui
utilisent la seconde couleur de chaque paire) ou les garder. C'est à Gabriel de décider.

**Les couleurs par peuple** :

- **Batraciens** (décidé par Gabriel) : des peaux vives et variées selon l'espèce de batracien ;
  des tatouages qui tranchent sur la peau (Tatouage, ou une couleur vive complémentaire) ; des armures
  de laque vermillon et noire aux laçages vifs ; l'or en petites touches. Les fonds restent verdâtres,
  bleutés, gris, sourds, ceux du marécage : le personnage vif ressort sur le fond sourd.
- **Oiseaux** (décidé par Gabriel) : un plumage noir et blanc (celui de leur espèce pour les petits
  Oiseaux, section 1) ; le métal gris clair des armures ; l'or et
  l'ocre pour les becs et les serres ; des tissus rouges qui drapent finement les armures et les armes.
- **Marécage (proposition)** : l'eau et la vase, les roseaux et la mousse, la brume.
- Sur le plateau, les couleurs vives des Batraciens d'un côté, le noir, le blanc, l'acier et le rouge
  des Oiseaux de l'autre : on distingue les deux camps d'un coup d'œil.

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

**L'esprit des estampes et des tatouages japonais** (T24, proposition) : un contour franc et continu
autour du personnage, de grands aplats de couleur, peu de tons, des motifs graphiques (vagues, nuages,
laçages). C'est ce que le pixel art fait le mieux.

- **Contour** : sombre, mais jamais noir pur (`#14141a`, `#0e0c16`). Par endroits, il prend la couleur
  sombre de la matière qu'il entoure (vert foncé autour de la peau, marine autour de l'habit).
- **Lumière** : la lumière principale vient du haut à gauche. Une source locale est permise et éclaire
  ses alentours, comme l'orbe de l'Oracle.
- **Ombrage** : 2 à 4 tons par matière, en aplats, sans dégradé lisse (T24, proposition : les premières
  illustrations, à 6 tons calculés, paraissaient molles). On évite l'ombrage « coussin », où l'ombre
  suit simplement le contour.
- **Anti-aliasing** : à la main seulement, avec des couleurs de la palette ; jamais de lissage
  automatique.
- **Tramage (proposition)** : réservé aux grandes surfaces du décor (ciel, eau), jamais sur les
  personnages.
- **Lignes propres** : pas de pixels isolés, pas de marches irrégulières dans les courbes. Les bords
  droits suivent des pentes nettes (1:1, 2:1, 1:2).
- **Les armures** : celles des Batraciens sont japonaises : plaques laquées (vermillon, noir, indigo) au
  reflet franc, laçages de soie colorés, bords et rivets d'or. L'acier des Oiseaux est gris clair,
  finement ciselé et poli (reflet du ciel en haut, du sol en bas, ligne d'horizon nette, éclat).

---

## 6. Cartes et interface

**Anatomie d'une carte** (décidé par Gabriel le 20 décembre ; les cadres refaits en T21 la suivent) :

- **Mini-carte** : coût en haut à gauche, PV en haut à droite, vignette au centre, bandeau Attaque,
  Défense, Portée en bas. La carte est debout quand elle est dégagée, couchée (tournée de 90° dans le
  sens horaire) quand elle est engagée (T20).
- **Carte zoomée** : coût en haut à gauche, PV en haut à droite, le nom en haut entre les deux ; la
  grande illustration ; le type et la race, sur deux lignes s'il le faut, quitte à rogner un peu
  l'illustration et le bandeau du bas ; l'Attaque et la Défense regroupées dans un petit cartouche en
  bas à gauche, la Portée en bas à droite.
- **Sort** : pas de bandeau de stats ; l'illustration peut descendre jusqu'en bas.

**Le reste de l'interface** :

- **Un cadre de carte par peuple** : bois et ocre avec un liseré sauge pour les Batraciens ; pour les
  Oiseaux (T25, proposition : le cadre brun-roux d'avant déplaisait à Gabriel), l'acier clair et poli,
  un liseré rouge, le noir et le blanc : contour noir, liseré rouge (Rouge 1 et 2) autour de la carte et
  de l'illustration, plaque d'acier clair (Acier 3 à 7, reflet blanc), bandeau du type noir, cartouches
  noirs aux rivets rouges, émail rouge des coins et plume rouge au bas du cadre ; le sort, l'écu rouge à
  l'aigle blanc ; l'emblème, une tête d'aigle blanche cernée de noir au bec d'or ; le fond des portraits,
  une bannière rouge. Le sort et le commandant gardent leur liseré d'or. Aucun brun-roux sur les cartes
  des Oiseaux, sauf le code couleur des cases de stats, commun aux deux peuples (le coût orange clair).
- **Un seul dos de carte**, le même pour toutes les cartes des deux peuples (décidé par Gabriel).
- **Les icônes 8×8** (décidé par Gabriel) : une épée (attaque), un bouclier (défense), un cœur (PV), un
  œil (portée). La ressource est un rond orange clair, de la même couleur et de la même forme que la
  case du coût des cartes. Il faut aussi une icône pour Vol.
- **Les statuts** (décidé par Gabriel) : un crâne pour le poison, dans un cercle vert ; une goutte de
  sang pour l'hémorragie, dans un cercle noir. Ils doivent ressortir sur la carte zoomée, quitte à les
  animer légèrement : le sang qui goutte ; des bulles de poison qui remontent, passent dans le crâne et
  ressortent par ses yeux. Le poison est vert partout (décidé par Gabriel, T28) : ses bulles, d'abord
  violettes, sont vertes comme son icône et ses particules.
- **Les compteurs 12×12** : un nénuphar pour la Paix ; pour la Conquête, une serre à trois griffes (deux
  côte à côte, une en dessous) ou une double griffure. La première serre de T18a ressemblait à un ver
  de terre (Gabriel).
- **Les fenêtres et les boutons** (proposition) : des cadres découpés en 9 morceaux (coins fixes, bords
  et centre étirés), dans les couleurs du peuple du joueur.
- **La fenêtre d'un nom survolé** (T22) : la race ou l'allégeance survolée dans le texte d'une carte
  s'explique dans une petite fenêtre, le panneau des boîtes de texte (9 morceaux), le nom en or puis le
  texte, coupé à 150 px au plus. Elle se pose au pixel entier juste au-dessus de la ligne du type, qu'elle
  ne cache jamais (même coupée en deux lignes), son texte aligné sur le nom, toujours dans l'écran et
  jamais sous la souris ; elle se ferme quand la souris quitte le nom. Depuis T29, un clic sur le nom
  l'épingle : elle reste ouverte (le nom reste clair) jusqu'au prochain clic ailleurs ou Échap, et suit le
  nom quand le texte défile.
- **La carte verrouillée** (T29) : un clic qui n'a rien à faire (lire une carte), ou un appui long au doigt,
  verrouille une carte dans le panneau de droite ; le clic qui joue ou choisit ne verrouille pas (T38). Elle
  a un liseré clair d'un pixel (le blanc du texte, `PixelTheme.LOCKED`) juste autour d'elle, par-dessus sa
  surbrillance (dans la fenêtre du Grand-Duc, au-delà de sa surbrillance) ; un petit cadenas
  (`icones/verrou.png` : l'anse d'acier, le corps de laiton et sa serrure) s'allume dans la marge à droite de
  la carte zoomée, à la hauteur de ses PV (`ScreenLayout.ZOOM_LOCK_ICON`).
- **Les boutons carrés de l'en-tête** (T20) : 16×16, le bouton 9 morceaux avec une icône 8×8 au centre,
  sans texte : le journal du combat (une feuille de parchemin écrite, `icones/journal.png`) et le menu
  (un rouage d'acier, `icones/reglages.png`).

**Ce que Godot pose sur les cadres (T21)**, dans cet ordre : le cadre du genre de la carte, l'illustration
dans sa fenêtre, les cases des stats que la carte a (`interface/cellules/`), leurs icônes, puis les chiffres
et les textes. Les cadres n'ont plus aucune case peinte : une stat absente n'a pas de case du tout. Les
rectangles vivent dans `src/ui/screen_layout.gd` ; `tests/test_card_anatomy.gd` vérifie chaque genre sur
les deux cartes.

- **Les genres de cadre** : la carte (créature, artéfact), le sort (`_sort`), le commandant
  (`_commandant`), et le jeton, qui prend le cadre neutre. Le commandant a son propre cadre : un liseré
  doré, le nom dans un bandeau doré sur toute la largeur, une couronne dans le bandeau de la mini-carte
  et, sur la carte zoomée, l'emblème du peuple entre deux couronnes ; ni coût, ni PV, ni stats. Le jeton
  n'a pas de coût : son nom part du bord gauche. Le sort n'a ni PV ni stats : son nom va jusqu'au bord
  droit et sa plaque du bas porte l'emblème du peuple (l'étang et son nénuphar pour les Batraciens,
  l'écu rouge à l'aigle blanc pour les Oiseaux).
- **Mini-carte 40×56** : le coût en haut à gauche (1, 1) et les PV en haut à droite (29, 1), deux cases
  10×10 posées sur les coins de la vignette 36×36 (2, 2) ; le bandeau du bas (2, 40, 36×14) tient
  l'Attaque (3, 42), la Défense (15, 42) et la Portée (27, 42). Un artéfact n'y a que sa Défense, au
  milieu ; un sort, son seul coût. Le coût est un rond orange clair, le même pour tous les peuples et le
  même que l'icône de la ressource (`mini_cout.png`) ; les autres cases sont rondes chez les Batraciens
  et les jetons, taillées chez les Oiseaux (`mini_<stat>_<peuple>.png`).
- **Carte zoomée 120×168** : le coût (4, 4) et les PV (102, 4) en cases 14×14 (un rond orange clair, un
  cœur vert : `zoom_cout.png`, `zoom_pv.png`), le nom entre les deux (20, 4, 80×14 ; il s'écrit à 4 px
  des bords, dans la partie unie du bandeau, et défile s'il est trop long) ; l'illustration (4, 20,
  112×96) ; le type et la race sous l'illustration, sur une ligne de 12 px (« Créature · Batracien ») ou
  sur deux si « type · race » ne tient pas en 108 px (« Jeton » / « Bébé Batracien », « Artéfact » /
  « technologique ») ; la plaque du bas jusqu'à y 164. L'Attaque et la Défense sont dans un cartouche
  double 59×20 en bas à gauche (x 6), la Portée dans un cartouche simple 31×20 en bas à droite (fin en
  x 114), centrés dans la hauteur de la plaque ; dans un cartouche, chaque stat a son icône 8×8 puis sa
  pastille 16×16 où s'écrit le chiffre (`zoom_<stat>_<peuple>.png`, `cartouche_double_<peuple>.png`,
  `cartouche_simple_<peuple>.png`). Un artéfact n'a que sa Défense, dans un cartouche simple à gauche.
- **Le type sur deux lignes** : chaque cadre zoomé a sa variante `_2lignes`. Le bandeau du type passe à
  24 px, la fenêtre de l'illustration perd 4 px (112×92) et la plaque du bas 8 (24 px). L'illustration
  112×96 n'est jamais réduite : Godot n'en montre que le haut (rognée par le bas, ancrée en haut au
  centre), les visages restent. Les vignettes 36×36 gardent leur taille.
- **Les statuts** : sur la mini-carte, les icônes 8×8 (poison, hémorragie, vol) en bas à gauche de la
  vignette, à partir de (2, 29) tous les 9 px. Sur la carte zoomée, des marqueurs 16×16
  (`interface/statuts/<nom>.png`, les images côte à côte) en bas à gauche de l'illustration, à 6 px du
  bord et 2 px au-dessus du bas de la fenêtre, tous les 18 px : le crâne dans son cercle vert, la goutte
  dans son cercle noir, l'aile du Vol dans un cercle bleu, le sablier d'une carte engagée dans un cercle
  d'acier. Le poison et l'hémorragie s'animent, 4 images dessinées d'avance, posées au pixel près, un pas
  toutes les 0,125 s (`AnimationSettings.STATUS_TICK_SECONDS`, les cycles dans `STATUS_CYCLES`) : les
  bulles vertes (T28 : vert acide `Jade 5` sur le cercle, vert profond `PV 2` dans l'os) montent sous la
  mâchoire, passent par le nez, ressortent par les yeux et s'envolent au-dessus du crâne (1 s par
  tour) ; la goutte reste au repos, puis une perle de sang gonfle, tombe et s'écrase (1,25 s par tour).
  Le temps suit l'échelle de la file d'animations : à l'échelle 0 (les tests, les captures), les
  marqueurs restent sur leur première image ; la carte ne compte le temps que si elle montre un statut
  animé, et ne se redessine que quand une image change.
- Une carte engagée a son illustration assombrie. Sur le plateau, la mini-carte engagée (et le
  commandant engagé) est couchée, tournée de 90° dans le sens horaire autour du centre de son
  emplacement : 56×40, elle déborde de 6 px de chaque côté, sans toucher sa voisine (T20) ; ses cases et
  ses chiffres tournent avec elle, et elle n'a plus l'icône engagée : la carte couchée la dit. Elle se
  couche et se redresse en pivotant (section 8, T23).
- Les commandants : leur vignette 36×36 sur la mini-carte ; sur la carte zoomée, leur illustration en
  scène (112×96, rognée comme celle d'une carte) ; un commandant qui ne l'a pas encore montre le fond de
  portrait du peuple et son portrait 64×64 centré, posé sur le bas de la fenêtre. Leur nom dans le
  bandeau du nom, leur titre dans celui du type.
- **Le dos de carte** : un seul, `carte_dos.png`, pour les deux peuples : une rose des vents dorée dans
  un médaillon, sur un fond violet encré, des liserés et des fleurons dorés.
- Les chiffres sont blancs à la valeur de la carte, dorés au-dessus (un bonus), orangés en dessous (un
  malus), rouges pour les PV d'une créature blessée ; tous cernés d'un pixel sombre (section 9). Un
  nombre à deux chiffres déborde d'une case 10×10 en restant centré, et se décale vers l'intérieur
  quand son contour sortirait de la carte (`ScreenLayout.fit_number`).
- Les gabarits de Gabriel, dans `data/images/gabarits/`, restent tels quels : ils montrent encore
  l'ancienne anatomie (la Portée en haut à droite, quatre pastilles dans le bandeau). Ce sont les
  rectangles ci-dessus, dans `screen_layout.gd`, qui font foi.

---

## 7. Illustrations

- **Deux images par carte** : la grande illustration (≈ 112×96) et la vignette (≈ 36×36).
- **La vignette est redessinée ou recadrée** dans l'image à son échelle d'origine, jamais réduite
  automatiquement : réduire du pixel art le détruit. Elle se cadre serré sur la tête ou le buste.
- **Le fond** : une scène simple, aux couleurs du terrain ou du peuple, sur laquelle la créature
  ressort au premier plan. Batraciens (décidé par Gabriel) : un fond marécageux aux couleurs sourdes,
  avec des roches blanches qui ressortent et de la mousse ; Gabriel aime le marécage actuel du plateau.
  Claude proposera des fonds dessinés à la manière des estampes (nuages en bandes, lignes d'eau
  stylisées), sans le papier crème des références (proposition). Oiseaux (décidé par Gabriel) : des
  reliefs escarpés et montagneux, dans un clair-obscur marqué.
- **L'orientation est libre** : les deux camps n'ont pas à se faire face d'une carte à l'autre
  (décidé par Gabriel).
- **Les illustrations de la nuit du 20 décembre** (scripts de `tools/art/`) suivaient l'ancienne
  direction (Oiseaux roux et ardoise, Batraciens en fer occidental) et étaient en dessous de la qualité
  voulue : depuis T37, toutes sont remplacées par les images de Perchance (les sorts et les artéfacts
  l'avaient été par ceux que Claude a dessinés en T33).
- **Les sorts et les artéfacts** viennent eux aussi de Perchance, générés par Gabriel les 22 et 23
  décembre 2026 : les dix images dessinées par le calcul en T33 sont remplacées (la Grappe d'Œufs, la
  Brume du Marais, le Repli dans le Grand-Étang, l'Éclosion et la Palissade de Roseaux pour les
  Batraciens ; le Nid de Guet, l'Autel des Serres Lacérantes, le Cri de Chasse, les Serres Lacérantes et
  la Curée pour les Oiseaux). **Plus aucune carte n'est dessinée par le calcul.** Le Têtard aussi a une
  nouvelle image de Perchance depuis le 23 décembre. Quand le sujet remplit tout le carré de l'image (la
  grappe, la brume, l'autel, l'anneau de la Curée, la palissade), l'illustration se cadre dans un
  échantillonnage à 112×112 (et non 128), pour qu'il tienne en entier dans 112×96.
- **Les personnages viennent d'un générateur** (décidé par Gabriel, T27) : dessiner un personnage par
  le calcul a échoué trois fois (la nuit du 20 décembre, le Tritus de T24, celui de T26). Gabriel génère
  l'image à partir d'un prompt (pixel art, la pose, la tenue, le fond) ; Claude la reprend (section 10)
  et en tire les images de la carte. Torita (T27) vient de PixelLab. Depuis T37, toutes les créatures,
  le Têtard, les trois autres commandants (Litoria, Eprex, Bubos) et l'Oracle viennent de
  [Perchance](https://perchance.org/ai-pixel-art-generator), un générateur gratuit : une image carrée
  768×768 de faux pixel art, ramenée à de vrais pixels 128×128 par `tools/art/pixelise.py`, puis reprise
  comme une image de PixelLab. Quand une tête est trop large pour la vignette 36×36 à 128×128, la
  vignette se cadre dans un second échantillonnage, plus grossier, de la même image du générateur
  (96, 80, 72 ou 64 cases de large) : un nouvel échantillonnage, pas une réduction de notre pixel art.
  Les prompts des créatures et, depuis T32, des sorts, des artéfacts, des commandants et de l'Oracle :
  `docs/art/prompts_pixellab.md`.
- **La vignette sur la mini-carte** : Godot redessine les cases du coût et des PV dans les deux coins
  du haut (section 6). Rien d'important dans les 9 premiers pixels de ces coins.
- **Les commandants (T26)** : trois images. L'illustration en scène, 112×96, opaque, celle de la carte
  zoomée (cadrage de la section 1). Le portrait 64×64, en buste, fond transparent, pour l'écran
  d'avant-combat : recadré dans le personnage de l'illustration (un recadrage, jamais une réduction).
  La vignette 36×36, redessinée ou recadrée, opaque, pour sa mini-carte. Tant qu'un commandant n'a pas son
  illustration, sa carte zoomée pose son portrait, centré et calé en bas, sur le fond de portrait du
  peuple (`data/images/interface/fond_portrait_<peuple>.png`).
- **Le nommage (fixé en T14)** : `data/images/cartes/<id>.png` pour la grande illustration et
  `data/images/cartes/<id>_vignette.png` pour la vignette ; l'id est celui de la carte dans `data/`
  (colonne `id` des decks et des jetons). Les commandants : `data/images/portraits/<id>.png` pour le
  portrait 64×64, `data/images/portraits/<id>_vignette.png` pour la vignette 36×36 de leur mini-carte
  et `data/images/portraits/<id>_illustration.png` pour l'illustration en scène (T26) ; l'id est celui
  de `data/commanders.csv`.
- **Les scripts** : les illustrations et les portraits sont dessinés, ou repris d'une image générée,
  par des scripts Python, un script par carte dans `tools/art/` (mode d'emploi :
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
- **Une seule rotation : la carte qui se couche et se redresse** (T23). Rien d'autre ne tourne à l'écran :
  ni carte en vol, ni icône, ni particule. Une carte (ou un commandant) qui s'engage pivote de 90° dans
  le sens horaire jusqu'à être couchée ; qui se dégage, dans le sens inverse jusqu'à être debout. Elle
  tourne autour du centre de son emplacement, par 3 images intermédiaires (22,5°, 45°, 67,5°), chacune
  tenue 0,05 s, puis se pose à l'angle droit : 0,15 s en tout (`AnimationSettings.PIVOT_SECONDS` et
  `PIVOT_STEPS`). Les images tournées sont dessinées dans la grille 640×360, au plus proche, sans
  lissage : leurs bords en escalier sont voulus. Une rotation continue fait scintiller ces bords ; trois
  angles se lisent comme un geste.
  - L'attaquant se couche pendant que la flèche de son attaque s'allonge, puis bondit couché :
    l'attaque ne dure pas plus longtemps.
  - Au début du tour, toutes les cartes engagées du joueur se redressent ensemble, en un seul pivot.
  - Une créature qui change de ligne se couche à sa place, puis glisse couchée jusqu'à la nouvelle.
  - Un commandant qui active son pouvoir se couche, puis clignote.
  - Pendant le pivot, le survol, le clic, la flèche et les particules visent déjà la carte dans sa
    position finale.
  - À 45°, la carte déborde un instant sur ses voisines et sur le bandeau : c'est accepté, le temps
    d'une image.

---

## 9. Typographie

Godot écrit tous les textes avec trois polices pixel sous licence libre, choisies en T14. Elles sont
rangées dans `data/fonts/` avec leur licence ; leurs crédits sont dans `data/fonts/CREDITS.md`.

| Police | Usage | Taille native | Licence |
|---|---|---|---|
| m5x7 (Daniel Linssen) | Tout le texte : cartes, consignes, journal, boutons, chiffres | 16 px | CC0 |
| monogram extended (datagoblin) | Secours de m5x7, pour les signes qui lui manquent : ’ … – — − | 16 px | CC0 |
| Jacquard 12 (The Soft Type Project) | Les grands titres seulement : l'écran titre (« Praedoria », à 42 px), l'écran d'avant-combat, Victoire et Défaite | 21 px | SIL OFL 1.1 |

- **Toujours à la taille native**, ou à un multiple entier (le titre de fin du match et celui de
  l'écran titre : Jacquard à 42 px). Une taille intermédiaire déforme les lettres.
- **Une ligne de texte fait 11 px** : m5x7 est remontée de 2 px pour tenir dans les cases ; ses
  capitales font 7 px de haut.
- **Import dans Godot** : anticrénelage *None*, hinting *None*, positionnement au sous-pixel
  *Disabled*, sans police du système en secours. Les fichiers `.import` gardent ces réglages ; un test
  les vérifie, et vérifie que chaque caractère des textes du jeu existe dans ces polices.
- **Les chiffres** sur les cartes et les compteurs sont cernés d'un pixel sombre, lisibles sur
  n'importe quel fond ; leur couleur dit leur état (section 6).
- **L'italique** (la prédiction de l'Oracle) : m5x7 penchée par Godot, sans police de plus.
- **Les couleurs du texte** (T22) : blanc par défaut ; gris (Gris 5) pour ce qui est secondaire (la
  ligne du type, l'effet de la ligne où le commandant ne se tient pas) ; or (Or 5) pour les noms et les
  titres ; rouge (Rouge 3) pour les statuts et les PV d'une créature blessée. Un nom à survoler (la race
  et l'allégeance) est bleu (Eau 4), souligné d'un pixel plus sombre (Eau 3) sur la dernière rangée de
  sa ligne, un pixel sous le pied des lettres : un trait dessiné par le jeu, net et opaque, pas celui de
  Godot (à demi transparent, 3 px plus bas). Quand la souris est dessus, le nom et son trait
  s'éclaircissent (Eau 5, Eau 4).

---

## 10. Outils et licences

- **Dessin** : Aseprite (payant) ou Pixelorama (gratuit, open source). Les deux chargent la palette
  `praedoria.gpl`.
- **Générateurs d'images** spécialisés en pixel art (PixelLab, Retro Diffusion…) :
  - leur résultat est toujours repris : remis sur la grille, ramené à la palette, nettoyé. L'image
    d'origine est gardée telle quelle dans `docs/art/sources/` ; `tools/art/reprise.py` retire son cadre,
    fond ses couleurs presque identiques, donne à chacune la plus proche de la palette (les couleurs
    qui s'en écartent trop et font l'identité de l'image sont d'abord ajoutées à la palette), puis le
    script de la carte la recadre à son échelle d'origine (illustration, portrait détouré, vignette) ;
  - vérifier que la licence permet un usage commercial ;
  - noter quelles images sont générées par IA. Steam demande de le déclarer : à revérifier au moment de
    publier.
- **Générateurs gratuits généralistes** (Google Gemini, Adobe Firefly, ChatGPT…, T35) : leurs images
  « à l'air pixel art » (environ 1024 pixels, de faux pixels flous, souvent en JPEG) passent d'abord par
  `tools/art/pixelise.py`, qui en tire une image native (`docs/art/sources/<id>_natif.png`), puis par
  `reprise.py` comme une image de PixelLab (mode d'emploi : `tools/art/README.md`). Les licences :
  - **lire les conditions de chaque générateur** avant de garder une image : l'usage commercial, la
    propriété de l'image, les droits que le service garde, les restrictions de l'offre gratuite (une
    offre gratuite peut interdire l'usage commercial quand l'offre payante le permet). Les conditions
    changent : noter dans `data/images/CREDITS.md`, pour chaque image, le générateur, la date et l'offre
    utilisée, et relire les conditions au moment de publier ;
  - **déclarer le contenu généré par IA sur Steam** (le questionnaire de la page du jeu : contenu
    pré-généré), comme pour PixelLab et les illustrations dessinées par Claude ;
  - une image de référence donnée au générateur est l'une des nôtres (Torita, la Sentinelle) : jamais
    l'œuvre d'un autre artiste (les planches de `docs/art/references/` restent une inspiration).
- **Sons, musiques et polices** : la source, l'auteur et la licence de chacun sont notés dans les
  crédits (T16). Les polices le sont déjà, dans `data/fonts/CREDITS.md`.
- **Images** : `data/images/CREDITS.md` dit qui a fait quoi. Les illustrations générées par Claude (IA)
  avec les scripts de `tools/art/` y sont déclarées comme telles.
- **Le ton** : décrit par Gabriel dans les sections 1 et 7 (peuples, tenues, fonds).
- **Références visuelles** : `docs/art/references/`, des planches d'ambiance choisies par Gabriel
  (batraciens dans l'esprit des estampes et des tatouages japonais). Ce sont des œuvres d'autres
  artistes : elles servent d'inspiration, on n'en recopie rien. Un fichier `.gdignore` empêche Godot de
  les importer (elles ne partent pas avec le jeu).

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
- Les deux groupes de couleurs ajoutés en T18b (Étoffes, Bois) : à garder, ajuster ou remplacer ?
- ~~Les fonds des Batraciens : la phrase s'arrête après « de la mousse ».~~ Le marécage actuel plaît ;
  Claude propose une version à la manière des estampes (section 7).
- ~~Faut-il changer la palette pour la nouvelle direction ?~~ Oui : six groupes vifs ajoutés (T24).
- ~~Quelles œuvres servent de références visuelles ?~~ `docs/art/references/` (section 10).
- Les petits Oiseaux armés, de vrais oiseaux, tiennent-ils leurs armes dans leurs serres (section 1,
  proposition) ?
