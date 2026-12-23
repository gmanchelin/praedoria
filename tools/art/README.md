# Dessiner l'art de Praedoria avec `tools/art/`

Les illustrations des cartes et les portraits sont dessinés **par des scripts Python** (Pillow) : on
construit l'image pixel par pixel, à sa taille native, avec les seules couleurs de la palette. Rien n'est lissé, rien n'est réduit. La bible
(`docs/ART.md`) fixe les règles ; ce dossier donne les outils et la méthode.

## Lancer

Depuis la racine du projet :

```
python tools/art/build.py                                  # régénère toutes les images
python tools/art/build.py crapaud_buffle                   # une seule carte (ou plusieurs ids)
python tools/art/build.py crapaud_buffle --apercu C:/tmp/apercus   # + aperçus, HORS du dépôt
python tools/art/check.py                                  # vérifie toutes les images livrées
python tools/art/check.py --manquantes                     # + liste ce qui reste à dessiner
```

`build.py` refuse d'écrire une image hors des règles (taille, couleur hors palette, alpha autre que 0 ou
255, trop de couleurs) ; avec `--apercu`, les aperçus sont écrits **avant** ce contrôle : on voit même un
brouillon refusé. Une image inchangée n'est pas réécrite (pas de faux changement pour git). Le fichier
`tools/art/.gdignore` empêche Godot d'importer quoi que ce soit de ce dossier. Après une **nouvelle** image,
lancer `godot --headless --path . --import` et commiter son `.png.import` avec elle.

Pour chaque id, `--apercu` écrit :

| Fichier | Pour juger |
|---|---|
| `<id>_x4.png`, `<id>_x8.png` | l'illustration agrandie (au plus proche voisin) |
| `<id>_vignette_x8.png` | la vignette agrandie |
| `<id>_silhouette.png`, `<id>_silhouette_illustration.png` | le sujet rempli d'une seule couleur |
| `<id>_maquette.png` | la carte zoomée et la mini-carte ×3, puis les deux à la taille réelle |
| `<id>_comparaison.png` | **le contrôle obligatoire** : l'image livrée jusqu'ici (avant) ×4 à côté de la nouvelle ×4, la vignette et la silhouette |
| `planche.png` | toutes les images construites, côte à côte |

Après avoir ajouté des PNG : `godot --headless --path . --import`, puis commiter les `.import` générés.

## Les fichiers

| Fichier | Rôle |
|---|---|
| `px.py` | La boîte à outils : palette, toile, formes, lumière, contour, nettoyage, export strict |
| `kit.py` | Les briques communes : fonds (marais, ciel), yeux, acier, épaulière, ailes d'oiseau |
| `estampe.py` | Les briques des objets et des scènes (T33), dans le style du décor : bandes tramées, reflets, roseaux, lisières ; et, pour les Oiseaux, ciel en bandes (`sky()`), nuages, chaînes de pics en clair-obscur (`Range`), ombrage en aplats d'après la silhouette (`flat()`), `View` (un dessin, deux échelles) |
| `preview.py` | Agrandissements, silhouette, planche, maquettes dans des cadres de remplacement (le portrait d'un commandant, sur le vrai fond de portrait du peuple) |
| `build.py` | Construit une ou toutes les images, avec ou sans aperçus |
| `check.py` | Vérifie toutes les images de `data/images/cartes` et `data/images/portraits` |
| `cartes/<id>.py` | Une carte : `illustration()` 112×96 et `vignette()` 36×36 |
| `portraits/<id>.py` | Un commandant : `portrait()` 64×64, `vignette()` 36×36 et, depuis T26, `illustration()` 112×96, sa scène |
| `reprise.py` | Reprendre une image générée (PixelLab, T27 ; Perchance, T37) : cadre retiré, couleurs ramenées à la palette, recadrages, détourage |
| `pixelise.py` | Pixeliser une image d'un générateur gratuit (T35) : grille des faux pixels retrouvée, chaque case lue en son centre, bruit fondu ; écrit `docs/art/sources/<id>_natif.png` pour `reprise.py` |

**Depuis T27, les personnages viennent d'un générateur** (voir plus bas, « Reprendre une image
générée »). Dessiner un personnage par le calcul a échoué trois fois (la nuit du 20 décembre, les deux
Tritus de T24 et T26) : des marionnettes raides. Torita (`portraits/general_batracien.py`) vient de
PixelLab ; depuis T37, toutes les créatures, le Têtard, Litoria, Eprex, Bubos et l'Oracle viennent de
Perchance (« Le chemin de Perchance », plus bas) : chaque script de `cartes/` qui reprend une créature, et
chaque script de `portraits/`, est un script de reprise. Seuls les sorts et les artéfacts (T33) sont
encore dessinés par le calcul, sauf la Grappe d'Œufs du Grand-Étang, la Brume du Marais, le Repli dans le
Grand-Étang et l'Éclosion, eux aussi venus de Perchance (et le Têtard, refait le 23 décembre 2026) ; les
outils de `px.py` et `kit.py` restent valables pour un détail ou une retouche.

## Les conventions

| Image | Taille | Fond | Couleurs | Fichier |
|---|---|---|---|---|
| Illustration | 112×96 | opaque | ≤ 32 | `data/images/cartes/<id>.png` |
| Vignette de carte | 36×36 | opaque | ≤ 16 | `data/images/cartes/<id>_vignette.png` |
| Portrait de commandant | 64×64 | transparent | ≤ 32 | `data/images/portraits/<id>.png` |
| Vignette de commandant | 36×36 | opaque | ≤ 16 | `data/images/portraits/<id>_vignette.png` |
| Illustration de commandant (T26) | 112×96 | opaque | ≤ 32 | `data/images/portraits/<id>_illustration.png` |

- `<id>` : l'id de la carte dans `data/deck_batrachians.csv`, `data/deck_birds.csv`, `data/tokens.csv`,
  ou du commandant dans `data/commanders.csv`.
- **Orientation** : les Batraciens regardent vers la droite, les Oiseaux vers la gauche. Ne retournez
  jamais une créature entière en miroir : la lumière viendrait de la droite.
- **Lumière** principale en haut à gauche (`px.LIGHT`). Une source locale est permise (`px.PointLight`).
- **Contour** sombre, jamais noir pur, teinté par la matière : `Sauge 1` autour de la peau, `Bois 1`
  autour du cuir, `Contour 1` ou `Contour 2` autour du métal.
- **Vignette** : un gros plan sur la tête ou le buste, jamais une réduction. Trois façons :
  reconstruire les mêmes formes à une autre échelle et reposer les yeux à la main (le Hoplite),
  recomposer à l'échelle native une tête déjà grande (le Faucon), ou recadrer une image générée à son
  échelle (Torita, T27). Sur la mini-carte, Godot écrit le coût et les PV dans les coins du haut (cases de 10×10 à (1,1) et (29,1)) : rien d'important dans
  les 9 premiers pixels des deux coins du haut.
- **Peuples** (`docs/ART.md`, section 1) : Batraciens = royaume des marais dans un Japon médiéval, peaux
  vives (`Jade`, `Rainette`, `Dendrobate`, `Jaune`), tatouages (`Tatouage`, ou une couleur vive
  complémentaire), armures de laque vermillon et noire (`Rainette`, `Laque`) aux laçages indigo
  (`Dendrobate`), l'or en petites touches, sur des fonds sourds ; Oiseaux = plumage noir et blanc, acier
  gris clair (`Acier`), tissus rouges, or et ocre pour les becs et les serres.

## Les sorts et les artéfacts (T33)

Des objets et des scènes, pas des personnages : Claude les dessine par script, dans le style du décor du
Marécage (`interface/decor_marecage.py`) que Gabriel aime. Des Batraciens, il ne reste que la Palissade
(`cartes/palissade_de_roseaux.py`) : la Grappe d'Œufs, la Brume du Marais, le Repli dans le Grand-Étang
et l'Éclosion viennent depuis de Perchance.

- **Une idée par carte, lisible d'un coup d'œil, qui dit l'effet** : la Palissade a tenu (des griffures de
  serres, une plume prise entre les pieux).
- **Pas de personnage en pied** : une serre, deux pattes qui plongent, une silhouette d'oiseau.
- **Les aplats d'abord** (`estampe.py`) : un objet rond a trois tons (l'ombre en croissant en bas à
  droite, le ton propre, le reflet en haut à gauche) ; une surface plane en a un ou deux. Le
  tramage de Bayer ne sert qu'aux frontières des grands fonds (`bands`, `dither=2` : quatre lignes de
  passage ; plus large, il fait des bandes de damier visibles).
- **Des ambiances différentes, une même famille** : la brume du matin (les tons `Matin` de Torita, les
  `Brume`), la nuit (`Vase`), sous l'eau (des rayons tramés). Les verts vifs (`Jade`) et le turquoise
  des tatouages (`Tatouage`) signent les Batraciens.
- **Ce qui n'a pas marché** : des bandes de brume ombrées comme des cylindres (des tuyaux) ; un halo
  tramé sur une grande surface (du bruit) ; un emblème en croix sur une bannière (la Croix-Rouge) ; des
  pieux verts (des crayons). Un contour sur une tige de 2 pixels la noircit entière : contourer le sujet
  sans les tiges (`outline(mask=...)`).

**Les cinq des Oiseaux** (T33b : `cartes/nid_de_guet.py`, `autel_des_serres_lacerantes.py`,
`cri_de_chasse.py`, `serres_lacerantes.py`, `curee.py`), dans le même style : de grands aplats, 2 à 3 tons par matière posés d'après la silhouette (`flat()`),
un contour franc, la lumière en haut à gauche, aucun ombrage calculé pixel par pixel. Pas de personnage
en pied : une serre, un bec, des silhouettes lointaines au plus. Les fonds des Oiseaux : des pics
escarpés aux faces éclairées franches et aux faces d'ombre presque noires (`estampe.Range`), un ciel en
aplats, des nuages en bandes (`cloud_band()`) ; pas de tramage en bandes horizontales (il fait des
lignes de pointillés). Le sujet (un objet clair, cerné de sombre) se pose là où le fond est sombre, ou
devant une trouée claire s'il est sombre. Modèles : `cartes/serres_lacerantes.py`, `cartes/curee.py`.

## Reprendre une image générée (PixelLab, T27)

Gabriel génère l'image sur PixelLab (en pixel art, de préférence assez grande pour y découper une
illustration 112×96 à son échelle : 128×128 convient) et choisit une variante. Les prompts des
créatures, des sorts, des artéfacts, des commandants et de l'Oracle, en français et en anglais :
`docs/art/prompts_pixellab.md`. Ensuite :

1. **Garder l'original** tel quel dans `docs/art/sources/` (un `.gdignore` l'écarte de Godot), et la
   planche des variantes s'il y en a une. Une image collée dans la conversation peut avoir été agrandie
   d'un facteur non entier : retrouver sa grille (des colonnes et des lignes en double, régulièrement ;
   `pixelise.py --largeur 128` le fait pour des faux pixels d'au moins 3 pixels), ou mieux, demander le
   fichier exporté.
2. **Mesurer ses couleurs** : `Source(...).report()` donne, pour chaque couleur d'origine, sa couleur de
   palette et l'écart perçu (OKLab ×100 : sous 2 on ne le voit pas, au-dessus de 5 si). Ajouter à
   `docs/art/praedoria.gpl` les couleurs qui s'écartent trop **et** font l'identité de l'image (la peau,
   l'or, le ciel), dans un groupe nommé, puis `python docs/art/make_palette.py` et la bible (section 3).
   Le noir pur devient `Contour 1` : la bible n'en veut pas.
3. **Écrire le script de la carte** (`cartes/<id>.py` ou `portraits/<id>.py`) : la zone utile de
   l'image (sans le cadre), les cadrages (`Box` : x, y, largeur, hauteur, en pixels de l'image d'origine),
   les zones de fond pur qui servent au détourage, puis `crop()` et `limit_colors()`. Modèle :
   `portraits/general_batracien.py`.
4. **Jamais réduire** : chaque image est un morceau de l'original à son échelle. Une illustration
   112×96 garde le sujet entier en haut (la carte zoomée rogne par le bas) ; une vignette 36×36 se cadre
   sur le visage (les yeux et la bouche) ; un portrait 64×64 est détouré.
5. **Le détourage** (`subject_mask`) : le fond part des bords de l'image et ne traverse que les
   couleurs vues dans les zones de fond pur. Un élément du sujet aux couleurs du fond (le roseau vert
   de Torita devant la brume verte) se protège à la main, ligne par ligne (`keep`). Quand le fond a
   partout les couleurs du sujet (la Sentinelle verte dans le marais vert, T36), `outlined_mask(zone)`
   prend plutôt ce que le contour sombre du sujet enferme dans une zone autour de lui. Vérifier la
   silhouette dans les aperçus. À 16 couleurs, `limit_colors` peut fondre une couleur rare mais
   importante dans une autre (la gorge claire de la Sentinelle dans le ciel) : la garder avec `keep`.
6. `build.py <id> --apercu …`, `check.py`, l'import Godot, et les crédits
   (`data/images/CREDITS.md` : généré par PixelLab, le prompt de Gabriel, la reprise de Claude).

## Pixeliser une image d'un générateur gratuit (T35)

PixelLab a une limite gratuite. Les générateurs gratuits généralistes (Google Gemini, Adobe Firefly,
ChatGPT…) font des images « à l'air pixel art » d'environ 1024 pixels : leurs faux pixels sont de gros
carrés flous, sur une grille un peu irrégulière, souvent en JPEG, jamais sur notre palette.
`pixelise.py` en tire une vraie image native (128×128 si tout va bien), que `reprise.py` reprend
ensuite exactement comme une image de PixelLab.

1. **Le prompt** : partir du prompt de la carte (`docs/art/prompts_pixellab.md`, la version anglaise)
   et remplacer sa première phrase (« Pixel art, 128×128 pixels, limited palette… ») par :
   *« Pixel art on a 128×128 grid, large clean square pixels, flat colors, no gradients, no
   anti-aliasing, no blur, no dithering, no border, no text. »* Garder tout le reste (le style commun,
   le personnage, le fond). Un généraliste respecte mal la taille : c'est la grille régulière et les
   aplats qui comptent, `pixelise.py` compte lui-même les pixels quand l'image a de vrais faux pixels.
2. **Une image de référence**, pour que la troupe se ressemble : donner au générateur Torita
   (`docs/art/sources/torita_pixellab.png`) et la Sentinelle (la variante en bas à gauche de
   `docs/art/sources/grenouille_sentinelle_pixellab_variantes.png`) en disant « same pixel art style,
   palette and proportions as the reference images ». Les donner agrandies ×8 au plus proche voisin
   (sinon le générateur voit une vignette floue de 128 pixels) :
   `python tools/art/pixelise.py --references C:/chemin/hors/du/depot` les écrit.
3. **Exporter en PNG**, pas en JPEG, si le générateur le permet (le JPEG décale les couleurs des petits
   détails rouges et verts) ; un `.jpg` ou un `.jfif` (perchance.org ne donne que cela) se lit quand
   même. Garder l'image telle quelle dans `docs/art/sources/<id>_generateur.png` (ou `.jfif`).
   Vérifier la licence du générateur (`docs/ART.md`, section 10).
4. **Pixeliser** :

   ```
   python tools/art/pixelise.py docs/art/sources/<id>_generateur.png --nom <id> --apercu C:/chemin/hors/du/depot
   ```

   Sans `--largeur`, le script compte lui-même les faux pixels (l'écart entre deux bords voisins vaut
   toujours un nombre entier de cases) ; avec `--largeur 128` (et `--hauteur`, sinon des pixels carrés),
   il pose exactement ce nombre de cases. Chaque ligne de la grille se pose sur un vrai bord, même si la
   grille est irrégulière. Chaque case est lue en son centre (la médiane du tiers du milieu), jamais à
   travers son bord flou, puis les couleurs presque identiques à l'œil se fondent (`--fusion`, défaut 2).
   `--zone x,y,l,h` écarte une marge ou un cadre ajouté par le générateur (la grille doit couvrir toute
   la zone) ; `--couleurs 48` limite les couleurs ; `--palette` ramène tout à la palette (inutile avant
   `reprise.py`, qui le fait et mesure l'écart de chaque couleur). Il écrit
   `docs/art/sources/<id>_natif.png`.

   **Une image sans grille** : certains générateurs (perchance.org, 768×768) dessinent des marches
   d'escalier sans aucune grille dessous. Le compte n'y vaut rien (mesuré sur quatre images : 190×169,
   161×207… pour une image carrée) : le script le dit, n'écrit rien et sort avec le code 1. Donner alors
   `--largeur 128 --couleurs 48` : l'image est découpée en 128 cases égales, chacune lue en son centre.
   Le résultat est moins net qu'une image de PixelLab (les contours bavent d'une case) : à juger sur
   l'aperçu, et à retoucher dans le script de la carte.
5. **Regarder l'aperçu** (`<id>_natif_x4.png`) : un trait doublé ou mangé sur toute une colonne (ou
   une ligne) dit une case de trop ou de moins. Le script le signale quand la grille est irrégulière ;
   donner alors `--largeur` et `--hauteur` après avoir compté sur l'image.
6. **Reprendre** : `Source("<id>_natif.png", (0, 0, 128, 128))` dans le script de la carte, puis la
   méthode de PixelLab (« Reprendre une image générée », étapes 2 à 6). Créditer le générateur dans
   `data/images/CREDITS.md`.

**La preuve** : `python tools/art/pixelise.py --essai --apercu C:/chemin/hors/du/depot` abîme Torita et
la Sentinelle comme un générateur (agrandies ×7,7, floutées, en JPEG qualité 75), les pixelise et compte
les pixels retrouvés (écart perçu sous 3) : 99,3 % pour Torita et 99,8 % pour la Sentinelle, que le
nombre de pixels soit donné ou compté (exigé : 95 %, sinon le code de sortie est 1). Pour information :
une grille irrégulière (des cases de 6 à 10 pixels au hasard) est retrouvée à 99 % quand la taille est
donnée, mais le compte peut se tromper d'une colonne (1 fois sur 64 mesurées) ; des cases de 5 pixels
très floues en JPEG 55 ne sont retrouvées qu'à 57–76 % (le JPEG fort change les couleurs des petits
détails : préférer le PNG). Les aperçus montrent l'original, l'image abîmée, le résultat et, en rouge,
les pixels manqués.

### Le chemin de Perchance (T37)

Le chemin qui a marché pour les 24 images de T37 (toutes les créatures, le Têtard, trois commandants et
l'Oracle), générées par Gabriel sur [perchance.org](https://perchance.org/ai-pixel-art-generator), puis
pour la Grappe d'Œufs (22 décembre 2026), la Brume du Marais, le Repli dans le Grand-Étang, un nouveau
Têtard et l'Éclosion (22 et 23 décembre 2026) :

1. **Générer en carré, 768×768.** Perchance dessine de faux pixels d'environ 6 px sans grille : on
   garde le JFIF tel quel, `docs/art/sources/<id>_perchance.jfif`. Pour un objet (la Grappe d'Œufs),
   ce qui a marché d'après Gabriel : un prompt court et très concret (le nombre, la forme, la taille, un
   seul point par œuf), et tout ce qu'on ne veut pas rangé dans l'« anti description » de Perchance (son
   prompt négatif). Ses deux textes sont dans `data/images/CREDITS.md`.
2. **Pixeliser en 128×128** : `python tools/art/pixelise.py docs/art/sources/<id>_perchance.jfif --nom
   <id> --largeur 128 --couleurs 48`, qui écrit `docs/art/sources/<id>_natif.png`. Le résultat est propre.
3. **L'illustration 112×96** se cadre dans cette image native (`Source("<id>_natif.png", content=(0, 0,
   128, 128))`, sans cadre à effacer) : le personnage le plus entier possible, le haut du sujet gardé
   (chapeau, crête, pointe de la lance), les pieds qui sortent par le bas. Un objet qui remplit tout le
   carré (la Grappe d'Œufs : 120×105 pixels à 128) ne tient pas dans 112×96 : on pixelise alors à 112
   (`--largeur 112`), un autre échantillonnage de la même image, comme pour les vignettes, et l'objet
   tient en entier.
4. **La vignette 36×36** : à 128×128, la tête fait souvent 40 à 52 px de large et ne tient pas. On fait
   alors une **version native plus grossière de la même image du générateur**, pour la vignette
   seulement : `python tools/art/pixelise.py docs/art/sources/<id>_perchance.jfif --nom <id>_vignette
   --largeur 96 --couleurs 32` (ou 80, 72, 64), qui écrit `<id>_vignette_natif.png`, et on y cadre le
   visage. C'est un nouvel échantillonnage de l'image d'origine, pas une réduction de notre pixel art :
   le dire dans la docstring du script. Comparer les largeurs et garder la plus lisible ; les yeux hors
   des deux carrés 9×9 des coins du haut (le coût et les PV). Une image très sombre, dont chaque case
   tombe sur un trait fin, se lit mieux par la moyenne des cases (`Image.resize(..., Image.BOX)` puis
   `quantize(32)`, la Grande Salamandre Ancestrale) ; une tête qui touche le haut de l'image peut être
   descendue en prolongeant la ligne de fond du haut (le Crapaud à Peau Toxique, `TOP_PAD`).
5. **Le détourage** : les contours de Perchance sont doux et ouverts, `subject_mask` et
   `outlined_mask` fuient souvent. Les cartes sont opaques, le masque ne sert qu'aux silhouettes des
   aperçus ; pour un portrait 64×64, qui est détouré, tracer le buste à la main (`px.polygon`) quand les
   masques fuient (Litoria, Bubos, l'Oracle).
6. **Les couleurs** : `SOURCE.report()`. Une couleur qui fait le personnage (une peau, des yeux, un tissu
   signature) et s'écarte de plus de 6 rejoint la palette (T37 : Axolotl, Cobalt, Toxique, Turquoise,
   Rouge vif, Orbe). Une teinte de fond qui vire (des montagnes mauves) se corrige dans le script
   (`RETINT`, `Canvas.recolor`), sans toucher la palette. À 16 couleurs, `keep` garde une couleur rare
   mais importante (l'ombre bleue de la Dendrobate, le rouge d'une écharpe).
   `limit_colors` ne compte pas les pixels : une couleur très présente peut se fondre dans une voisine
   rare (le plumage noir de la Pie-grièche, 3 000 pixels, virait au brun ; la crête du Milan, au
   bordeaux de son écharpe ; les joues de la Sentinelle, au gris). Comparer chaque image à son
   original, côte à côte, et garder (`keep`) les couleurs du sujet qui ont viré.
   Des tons proches (écart de 3 à 4) qui virent tous du même côté changent aussi tout le sujet : les
   œufs blanc menthe de la Grappe devenaient bleu glacé (« Gris 10 », « Portée 3 »). Ils ont rejoint
   la palette (« Œuf 1 » à « Œuf 3 »), **réservés à leur image** : `RESERVED` dans `reprise.py`, et
   `Source(..., reserved=...)` dans le script qui les demande. Une couleur ajoutée sans réserve devient
   la plus proche de tons d'autres images, qui changent à leur prochain `build.py` (30 images pour les
   trois blancs menthe) : après un ajout, `build.py` puis `git status` ne doit montrer que l'image visée.
   Une autre image peut demander les mêmes tons réservés s'ils lui sont fidèles : le Têtard, dont la
   queue translucide virait au jaune (« Jade 6 ») sans eux.
   Une eau qui tombe sur deux teintes de la palette (un milieu vert franc, une nappe bleue) alors que
   l'image n'en a qu'une se ramène à une seule famille par `RETINT` : l'eau verte de l'Éclosion prend les
   « Vase », où tombe déjà toute l'eau de sa vignette ; la rivière grise de la Brume, le bleu-vert de la
   « Portée ».

## La structure d'un script de carte

```python
"""Hoplite Crapaud-Buffle : ce que montre l'image, en une ou deux phrases (pose, tenue, décor)."""
from px import BELLY, IRON, SKIN, WOOD, Canvas, Ellipsoids, band, border, compose, despeckle
import kit

PEUPLE = "batraciens"            # cadre de la maquette : batraciens, oiseaux ou neutre
W, H = 112, 96
S0, S1, S2, S3, S4, S5 = SKIN    # nommer les tons une fois, en tête de fichier
HEAD = [(56, 30, 24, 14), (72, 35, 12, 9), (56, 44.5, 21, 6.5)]   # formes principales, en constantes


def draw_head(fg: Canvas) -> None:
    form = Ellipsoids(HEAD)                       # relief : union d'ellipsoïdes
    head = form.mask()
    fg.paint(head, lambda x, y: band(form.lit(x, y), [S1, S2, S3, S4, S5], [0.08, 0.36, 0.64, 0.88]),
             S0, S0, tag="peau")                  # remplissage + contour intérieur
    despeckle(fg, head - border(head), keep=(S0,))
    ...                                           # puis les détails à la main : bouche, pustules, yeux


def illustration() -> Canvas:
    bg = kit.swamp(W, H, horizon=58, seed=3)      # le fond, peu contrasté
    fg = Canvas(W, H)                             # le sujet, sur un calque transparent
    draw_legs(fg)                                 # de l'arrière vers l'avant
    draw_body(fg)
    draw_head(fg)
    ...
    fg.outline({"peau": S0, "cuir": "Bois 1"}, default="Contour 2")   # contour teinté par matière
    return compose(bg, fg)                        # compose() retient le sujet pour la silhouette


def vignette() -> Canvas:
    bg = Canvas(36, 36, "Brume 1")
    fg = Canvas(36, 36)
    ...                                           # le gros plan, redessiné
    fg.outline({"peau": S0}, default="Contour 2")
    return compose(bg, fg)
```

Un portrait suit le même modèle avec `portrait()` (fond transparent, `cv.subject = cv.opaque()`). Un
commandant qui a sa scène (T26) dessine son personnage seul dans `figure()`, le pose sur son fond dans
`illustration()`, et recadre `figure()` en 64×64 pour `portrait()`.

## La méthode, pas à pas

1. **Lire la carte** (nom, race, effet) et décider de ce que l'image doit dire en un coup d'œil :
   l'espèce, le rôle, l'attitude. Le Hoplite provoque (on doit l'attaquer d'abord) : il campe derrière
   son bouclier. Le Faucon a « Piqué » : il fond sur sa proie.
2. **Composer la silhouette** avant tout détail : grandes formes, proportions chibi (tête aussi grosse
   que le corps, grands yeux), une diagonale ou une verticale qui porte le mouvement, du vide devant le
   regard. Lancer `build.py --apercu` dès les grandes formes et regarder la silhouette.
3. **Ombrer par la forme** : `Ellipsoids` pour l'organique, `Cylinder` pour les membres et les hampes,
   `Relief` pour une plaque quelconque, `Plane` pour une facette, `band()` pour passer d'un éclairement
   (-1 à 1) aux tons d'une rampe. Seuils serrés vers le haut : peu de pixels très clairs.
4. **Nettoyer** : `despeckle()` après chaque ombrage calculé, puis regarder l'agrandissement ×8.
5. **Les détails à la main** : bouche, yeux (`kit.frog_eye`, `kit.raptor_eye`), pustules, rivets,
   usure. Petits dessins en grille de texte avec `sprite()`, listes de points pour les traits.
6. **Le contour** : `outline()` à la fin du calque du sujet, couleur par étiquette de matière.
7. **Le fond** : `kit.swamp()` ou `kit.sky()` (ou un fond propre au sujet, comme le ciel du Faucon),
   puis `compose()`.
8. **Juger** : ×8 pour la propreté, la maquette ×3 et 1:1 pour la lecture. Critiquer honnêtement
   (l'espèce se lit-elle ? la pose ? la lumière ? des zones boueuses ? des marches irrégulières ?),
   corriger, recommencer. Comptez cinq à dix passes par image.
9. **La vignette**, puis `check.py`.

## Le fond

- Valeurs moyennes à claires, **peu de contraste**, formes simples ; le sujet, cerné de sombre, passe
  toujours devant. 5 à 7 couleurs, si possible partagées avec le sujet.
- Batraciens : `kit.swamp()` — ciel de brume, deux lisières d'arbres ronds (`Étoffe 5` puis `Gris 3`),
  eau claire aux reflets brisés, touffes de roseaux et de massettes ; `kit.lily_pad()` pour un nénuphar.
- Oiseaux : ciel clair d'altitude (`Gris 7` → `Gris 8`), nuages à base plate, et le marais tout petit
  en bas quand ils fondent dessus (voir le Faucon) ; `kit.sky()` pour un ciel simple.
- Le tramage n'est permis que sur ces grands fonds, et en douceur : `gradient_bands(..., dither=4)` ou
  plus. Une transition tramée sur une seule ligne fait une couture visible.

## Les briques du kit

| Brique | Ce qu'elle fait |
|---|---|
| `kit.swamp(w, h, horizon, seed)` | Le marais dans la brume (6 couleurs) |
| `kit.treeline`, `kit.reed_clump`, `kit.lily_pad` | Lisière d'arbres ronds, roseaux, nénuphar |
| `kit.sky(w, h, seed)` | Ciel pâle et nuages |
| `kit.frog_eye(cv, x, y, "grand" ou "petit", SKIN)` | L'œil ambré à paupière lourde des Batraciens |
| `kit.raptor_eye(cv, x, y)` | L'œil sombre cerclé de jaune des rapaces |
| `kit.worn_iron(form)` | Fer terne (Batraciens) : peu de reflets |
| `kit.polished_steel(form)` | Acier poli (Oiseaux) : reflet du ciel, horizon net, éclat |
| `kit.pauldron(cv, cx, cy, angle)` | Épaulière d'acier poli à deux lames, liseré roux |
| `kit.bird_wing(cv, épaule, pointe, largeur, tons, ...)` | Aile d'oiseau en rangées, lames d'acier au bord d'attaque |

Les briques gardent la troupe cohérente ; chaque créature reste composée à la main autour d'elles.
Jamais une recoloration d'une autre carte.

## Ce que les références ont appris

**La barre : le décor et l'interface du jeu**, que Gabriel aime ; les huit premières illustrations,
non (trop molles : un ombrage calculé à six tons). Avant de garder une image, ouvrir
`<id>_comparaison.png` et `<id>_maquette.png`, puis la voir dans le jeu (`tools/capture_ecran.gd`,
`--etats=planche_cartes`) : noter ce qui est plus faible que le reste de l'écran (lecture, couleurs,
finition, silhouette), corriger, recommencer.

**Ce que les deux Tritus dessinés (T24, T26) ont appris** (avant le passage à PixelLab)

- **Un commandant n'est jamais raide** (T26) : le samouraï de face, symétrique, en buste, a été refusé.
  Trois quarts, contre-plongée (on voit le dessous de la mâchoire, la tête est petite au-dessus d'un
  corps massif), une attitude (le poing sur la hanche, la main sur le fourreau), un décor qui le situe.
- **La lumière suit la rondeur** (T26, `lit3()`) : trois tons limités par des ellipses décalées vers la
  lumière, pas des bandes diagonales (elles aplatissent tout en facettes).
- **Le regard ferme** : les paupières des deux yeux penchent vers le milieu du visage ; la pupille basse
  et tournée vers nous, il nous toise d'en haut. Des paupières à plat font un regard endormi.
- **Les traits sur la peau** se posent là où la peau est sûre (afficher le masque en texte pour choisir
  le chemin) : un trait qui passe surtout hors de la tête ne laisse qu'une tache, qui se lit comme une
  blessure. Deux rayures parallèles qui suivent l'arrondi de la nuque se lisent comme des rayures.
- **Un ciel d'estampe est en aplats** : une transition tramée faisait des lignes de pointillés.
- **Une seule pièce pour une jupe d'armure** : des pans séparés faisaient des briques.

- **L'estampe** : de grands aplats, 2 à 4 tons par matière, un contour franc. Le volume vient d'une
  grande forme éclairée (une ellipse en haut à gauche) et de quelques traits (crête, poches, bouche),
  pas d'un ombrage calculé pixel par pixel.
- **L'œil calculé** (`eye()`) : globe, paupière en pente (plus basse côté nez), iris orange éclairé par
  en dessous, pupille horizontale, éclat. Le globe cerclé de noir faisait des lunettes : contour vert
  sombre sous la paupière, noir seulement pour la ligne de la paupière.
- **La crête osseuse** du crapaud au-dessus de l'œil, plus basse côté nez : c'est elle qui donne le
  regard sévère.
- **Les tatouages** se posent au pixel (une grille `sprite()`) : tracés avec `stroke()`, ils sortaient
  troués ou en pointillés. Une spirale au bord du visage se lit comme un écouteur, un trait vers la
  bouche comme une griffure, une flamme sur le front comme du sang : le trait rouge qui suit le bas de
  l'œil et s'effile vers l'arrière (kumadori) se lit bien.
- **Les rayures** (laçages, plaques) se calment : un laçage sur quatre pixels, dans une couleur proche
  de la laque ; des laçages pleins font un code-barres.
- **Une grande zone claire vole le regard** : la gorge vert citron passait avant les yeux ; elle est
  redescendue d'un ton.

**À faire**

- **Le visage d'abord** : il doit avoir du caractère (paupières lourdes et sourire de Litoria, garde de
  casque qui coupe l'œil d'Eprex, monocle de Bubos). Dans un buste, la tête est grande (« chibi ») :
  `kit.View` permet de la dessiner plus grande que le corps (Eprex : `HEAD_K = 1.3`).
- **Des poses simples** : debout, perché, en buste. Pas de vol ni de piqué (le Faucon illisible). Une
  silhouette tête-épaules-aile claire, une seule arme lisible.
- **Montrer l'anatomie** : tête, buste, bras, cuisses et pieds séparés par la valeur et le contour (la
  Sentinelle dessinée de la nuit du 20 décembre). Le Hoplite derrière son bouclier n'était qu'une masse.
- **Éclairer une seule grande forme** : l'union de petits ellipsoïdes fait des taches claires partout.
  Masque = l'union ; lumière = un grand ellipsoïde (plus les bosses des yeux). Voir Litoria, `head()`.
- **Casser la silhouette** : les bosses des yeux d'une grenouille au-dessus du crâne (le voile passe
  derrière), un fleuron, un cimier, des aigrettes. Un dôme lisse (capuche, casque) fait une bulle.
- **Une aile repliée = trois masses** (couvertures, rémiges, pointes sombres), pas des plumes une à une.
- **Dessiner une fois, à deux échelles** : `kit.View(k, cx, cy, ox, oy)` ; le même code sert au
  portrait (k = 1) et à la vignette (k ≈ 0,6–0,95), les détails fins sautent quand `view.small`.

- Garder les yeux comme point focal : la petite zone la plus claire et la plus saturée de l'image.
- Mettre des matières voisines dans des teintes différentes : le gambison teal du premier Hoplite se
  confondait avec son bouclier teal ; une brigandine de cuir brun les sépare.
- Union d'ellipsoïdes : le haut de **chaque** ellipsoïde est éclairé. Une bajoue mal placée fait une
  crête claire au milieu du visage ; placez-la pour que sa partie claire tombe sur la lèvre (bouche
  lisible : mâchoire du haut dans l'ombre, lèvre du bas éclairée).
- Traits et bords droits en **pentes nettes** (1:1, 2:1, 1:2) : les marches restent régulières.
- Donner de l'épaisseur aux pièces : une pièce de moins de 5 ou 6 pixels avec un contour intérieur
  devient une simple rayure (le premier bord du chapel du Tritus de T24).
- Textures répétées (rivets, mailles, matelassage) à faible contraste : un cran de rampe, jamais des
  points blancs. Sinon on obtient des pois.
- Rapaces : un faucon a des ailes **pointues**, sans « doigts » (c'est la buse, l'aigle) ; le pèlerin se
  reconnaît à sa moustache noire sous l'œil, sa joue blanche, sa cire et son cercle orbital jaunes.
  Crapaud-buffle : énorme glande parotoïde, peau très verruqueuse, crêtes au-dessus des yeux.
- Compter les couleurs tôt (`build.py` les affiche) ; dans une vignette, fusionner les tons voisins
  avec `Canvas.recolor()` et une table (voir la vignette du Faucon).

**À éviter**

- Les polygones fins en diagonale (ailes en lamelles, plumes séparées de 3 pixels) : bords en dents de
  scie, effet « balai ». Une aile est **une masse** : `kit.bird_wing()`.
- Le fer trop clair : un casque gris clair vole la vedette au visage et se lit comme un chapeau.
- L'ombrage « coussin » (sombre tout autour, clair au milieu) : la lumière vient d'un côté.
- Le noir pur, la semi-transparence, le texte, les chiffres, les couleurs hors palette (`save()` les
  refuse de toute façon).
- Laisser un fichier temporaire dans le dépôt : les aperçus vont dans un dossier extérieur.
- Un objet pendu qui se lit comme autre chose (le cor de l'ancienne Sentinelle ressemblait à une queue) : le
  retirer plutôt que l'expliquer.

## La palette

`docs/art/praedoria.gpl`, lue par `px.PAL` ; une couleur s'appelle par son nom (`"Sauge 3"`), une rampe
par `ramp("Acier")` ou `ramp("Sauge", 1, 2, 3)`. Les rampes communes sont prêtes dans `px` : `SKIN`,
`BELLY`, `GREY_SKIN`, `IRON`, `STEEL`, `RUSSET`, `GOLD`, `CLOTH`, `WOOD`, `WATER`, `MUD`, `REED`. Pour une
couleur vraiment nouvelle : l'ajouter à la fin du `.gpl` dans un groupe nommé, puis relancer
`python docs/art/make_palette.py` pour redessiner la planche.

## Les particules (T19)

`python tools/art/particules.py [--apercu DOSSIER]` dessine les trois planches de
`data/images/particules/` : `plumes.png` (une plume penchée à gauche, à plat, penchée à droite ; une
rangée rousse, une rangée acier), `bulles.png` (petite, grosse, qui éclate ; le vert et le contour de
l'icône du poison) et `luciole.png` (faible, moyenne, forte). Les tailles des images viennent de
`src/ui/particles/particle_settings.gd` (`*_FRAME_SIZE`) : changer l'une, c'est changer l'autre. Godot
les pose pixel par pixel à des positions entières, sans rotation : une plume qui se balance change
d'image. Il utilise les outils de `tools/art/interface/pixel.py` (`save_strict` refuse toute image hors
règles).

## Les icônes de lancement Android

`python tools/art/icones.py` écrit les trois icônes que le préréglage d'export Android
(`export_presets.cfg`, `launcher_icons/…`) donne au téléphone, dans `data/images/icones/` : la tête de
Torita (son portrait 64×64) sur le fond de portrait des Batraciens (112×96), agrandis d'un facteur entier
au plus proche voisin, sans rien redessiner. `android_principale_192.png` (192×192, ×3) pour les anciens
Android ; `android_premier_plan_432.png` (432×432, transparente, Torita ×5) et `android_fond_432.png`
(432×432, le fond ×5) pour l'icône adaptative, dont Android ne montre que les 288 px du milieu, découpés
en cercle ou en carré arrondi. À relancer si le portrait de Torita change.
