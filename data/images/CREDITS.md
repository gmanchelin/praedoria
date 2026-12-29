# Crédits des images

## Interface et décor du Marécage (T18a)

- Fichiers : `interface/` (cadres de cartes, dos, emplacements, fenêtres, boutons, icônes, compteurs,
  emblèmes, fonds de portrait) et `decors/marecage.png`.
- Auteur : générées par Claude (IA, Anthropic) avec les scripts de `tools/art/interface/`, pour Praedoria.
- Licence : celle du projet Praedoria.
- Palette : `docs/art/praedoria.gpl`, aucune couleur ajoutée.
- Pour les refaire : `python tools/art/interface/generer.py`, puis vérifier avec
  `python tools/art/interface/verifier.py`.
- Ajouts de T20 (mêmes auteur, licence et palette) : `interface/icones/journal.png` et
  `interface/icones/reglages.png` (les boutons du journal et du menu) ; `decors/marecage.png` suit le
  plateau recentré (dalle et pierre déplacées, mêmes éléments de décor).
- Refaits en T21, selon l'anatomie de la bible (mêmes auteur, licence et palette, aucune couleur
  ajoutée ; scripts `cartes.py`, `cellules.py`, `icones.py` et le nouveau `statuts.py`) : les cadres de
  carte (variantes `_commandant` et `_2lignes` en plus), le dos unique `interface/carte_dos.png` (il
  remplace `carte_dos_batraciens.png` et `carte_dos_oiseaux.png`), les cases et les cartouches de
  `interface/cellules/` (`mini_cout.png`, `zoom_cout.png`, `zoom_pv.png`, `mini_<stat>_<peuple>.png`,
  `zoom_<stat>_<peuple>.png`, `cartouche_double_<peuple>.png`, `cartouche_simple_<peuple>.png` ; les
  anciennes cases `mini_cout_<peuple>`, `mini_vide_<peuple>` et `zoom_vide_<peuple>` sont retirées), les
  icônes `portee` (un œil), `ressource` et `ressource_vide` (le rond orange clair du coût), `poison` (un
  crâne dans un cercle vert) et `hemorragie` (une goutte dans un cercle noir), et les marqueurs animés
  de la carte zoomée, `interface/statuts/poison.png`, `hemorragie.png` (4 images chacun), `vol.png` et
  `engage.png`.

## Village, intérieurs, carte du monde et habitants (T46, ébauche)

- Fichiers : `monde/*.png` (le sol, et `_dessus` pour ce qui passe devant les personnages) et
  `monde/personnages/*.png` (96×128 : trois images de 32×32 dans quatre sens).
- Auteur : générés par Claude (IA, Anthropic) avec les scripts de `tools/art/monde/`, pour Praedoria, sauf le héros.
- Licence : celle du projet Praedoria.
- Palette : `docs/art/praedoria.gpl`, aucune couleur ajoutée, sauf le héros.
- Pour les refaire : `python tools/art/monde/village.py`, `monde.py`, `interieurs.py`, `personnages.py`.
- Le héros, `monde/personnages/heros_guerrier.png` : quatre images de 32×32 générées par Gabriel sur
  PixelLab (IA, décembre 2026 ; conditions plus bas, « Images générées par PixelLab »), gardées dans `docs/art/sources/heros_guerrier_*.png`, dans leurs propres couleurs (hors palette).
  Les pas de la marche en sont tirés par `tools/art/monde/heros.py`.

## Particules (T19)

- Fichiers : `particules/plumes.png`, `particules/bulles.png`, `particules/luciole.png`.
- Auteur : générées par Claude (IA, Anthropic) avec `tools/art/particules.py`, pour Praedoria.
- Licence : celle du projet Praedoria.
- Palette : `docs/art/praedoria.gpl`, aucune couleur ajoutée.
- Pour les refaire : `python tools/art/particules.py` (avec `--apercu DOSSIER` pour des aperçus ×8,
  hors du dépôt).

## Cartes, commandants et originaux de Gabriel (T18b, T24, T27)

| Image | Auteur | Source | Licence |
|---|---|---|---|
| `gabarits/*` (gabarits et planches annotées) | Gabriel Manchelin | `gabarits/make_gabarits.py` | propriété du projet |
| `portraits/general_batracien.png`, `portraits/general_batracien_vignette.png`, `portraits/general_batracien_illustration.png` (Torita, Shogun Kaeru, T27, 21 décembre 2026) | généré par PixelLab (IA) sur le prompt de Gabriel Manchelin, repris par Claude (IA, Anthropic) | `docs/art/sources/torita_pixellab.png` (la variante choisie, en haut à droite de `torita_pixellab_variantes.png`), repris par `tools/art/portraits/general_batracien.py` | propriété du projet (voir ci-dessous) |

**Images générées par IA.** Les cartes et les portraits que Claude (IA) avait dessinés par script les 20
et 21 décembre 2026 (la nuit du 20 décembre, puis les sorts et artéfacts de T33) sont tous remplacés par
des images de générateurs, reprises par les scripts de `tools/art/` ; ils restent dans l'historique de
git. Chaque image se régénère à l'identique avec `python tools/art/build.py <id>`. Steam demande de
déclarer le contenu généré par IA : voir `docs/ART.md`, section 10.

**Images générées par PixelLab (T27, T36).** Torita et la Grenouille Sentinelle (remplacée en T37) ont été générés le
21 décembre 2026 sur [PixelLab](https://www.pixellab.ai) par Gabriel, puis repris par Claude : cadre
retiré, couleurs ramenées à la palette, recadrages à l'échelle d'origine (`tools/art/reprise.py`). Les conditions
de PixelLab (version du 23 novembre 2025, section 3.3) laissent à l'utilisateur la propriété de ce qu'il
crée ; elles interdisent d'entraîner un modèle sur les images générées, et PixelLab peut garder une
copie des images. L'usage commercial n'y est pas écrit noir sur blanc : à revérifier, avec l'offre du
compte, avant de publier le jeu.

## Créatures, Têtard, commandants et Oracle venus de Perchance (T37)

| Image | Auteur | Source | Licence |
|---|---|---|---|
| `cartes/grenouille_sentinelle.png`, `cartes/grenouille_sentinelle_vignette.png` (Grenouille Sentinelle, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/grenouille_sentinelle_perchance.jfif`, pixelisé en `grenouille_sentinelle_natif.png` (et `grenouille_sentinelle_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/grenouille_sentinelle.py` | à vérifier (voir ci-dessous) |
| `cartes/crapaud_a_peau_toxique.png`, `cartes/crapaud_a_peau_toxique_vignette.png` (Crapaud à Peau Toxique, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/crapaud_a_peau_toxique_perchance.jfif`, pixelisé en `crapaud_a_peau_toxique_natif.png` (et `crapaud_a_peau_toxique_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/crapaud_a_peau_toxique.py` | à vérifier (voir ci-dessous) |
| `cartes/rainette_lanceuse.png`, `cartes/rainette_lanceuse_vignette.png` (Magicienne Rainette, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/rainette_lanceuse_perchance.jfif`, pixelisé en `rainette_lanceuse_natif.png` (et `rainette_lanceuse_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/rainette_lanceuse.py` | à vérifier (voir ci-dessous) |
| `cartes/salamandre_gardienne.png`, `cartes/salamandre_gardienne_vignette.png` (Salamandre Gardien, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/salamandre_gardienne_perchance.jfif`, pixelisé en `salamandre_gardienne_natif.png` (et `salamandre_gardienne_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/salamandre_gardienne.py` | à vérifier (voir ci-dessous) |
| `cartes/troubadour_batracien.png`, `cartes/troubadour_batracien_vignette.png` (Troubadour Batracien, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/troubadour_batracien_perchance.jfif`, pixelisé en `troubadour_batracien_natif.png` (et `troubadour_batracien_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/troubadour_batracien.py` | à vérifier (voir ci-dessous) |
| `cartes/axolotl_regenerant.png`, `cartes/axolotl_regenerant_vignette.png` (Axolotl Régénérant, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/axolotl_regenerant_perchance.jfif`, pixelisé en `axolotl_regenerant_natif.png` (et `axolotl_regenerant_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/axolotl_regenerant.py` | à vérifier (voir ci-dessous) |
| `cartes/dendrobate.png`, `cartes/dendrobate_vignette.png` (Archer Dendrobate, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/dendrobate_perchance.jfif`, pixelisé en `dendrobate_natif.png` (et `dendrobate_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/dendrobate.py` | à vérifier (voir ci-dessous) |
| `cartes/pretresse_de_la_couveuse.png`, `cartes/pretresse_de_la_couveuse_vignette.png` (Guérisseuse de la Couveuse, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/pretresse_de_la_couveuse_perchance.jfif`, pixelisé en `pretresse_de_la_couveuse_natif.png` (et `pretresse_de_la_couveuse_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/pretresse_de_la_couveuse.py` | à vérifier (voir ci-dessous) |
| `cartes/crapaud_buffle.png`, `cartes/crapaud_buffle_vignette.png` (Hoplite Crapaud-Buffle, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/crapaud_buffle_perchance.jfif`, pixelisé en `crapaud_buffle_natif.png` (et `crapaud_buffle_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/crapaud_buffle.py` | à vérifier (voir ci-dessous) |
| `cartes/grande_salamandre_ancestrale.png`, `cartes/grande_salamandre_ancestrale_vignette.png` (Soldat Salamandre Ancestrale, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/grande_salamandre_ancestrale_perchance.jfif`, pixelisé en `grande_salamandre_ancestrale_natif.png` (et `grande_salamandre_ancestrale_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/grande_salamandre_ancestrale.py` | à vérifier (voir ci-dessous) |
| `cartes/crecerelle_eclaireuse.png`, `cartes/crecerelle_eclaireuse_vignette.png` (Crécerelle Éclaireuse, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/crecerelle_eclaireuse_perchance.jfif`, pixelisé en `crecerelle_eclaireuse_natif.png` (et `crecerelle_eclaireuse_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/crecerelle_eclaireuse.py` | à vérifier (voir ci-dessous) |
| `cartes/pie_grieche_ecorcheuse.png`, `cartes/pie_grieche_ecorcheuse_vignette.png` (Pie-grièche Assassine, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/pie_grieche_ecorcheuse_perchance.jfif`, pixelisé en `pie_grieche_ecorcheuse_natif.png` (et `pie_grieche_ecorcheuse_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/pie_grieche_ecorcheuse.py` | à vérifier (voir ci-dessous) |
| `cartes/buse_chasseresse.png`, `cartes/buse_chasseresse_vignette.png` (Buse Chasseresse, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/buse_chasseresse_perchance.jfif`, pixelisé en `buse_chasseresse_natif.png` (et `buse_chasseresse_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/buse_chasseresse.py` | à vérifier (voir ci-dessous) |
| `cartes/faucon_pelerin.png`, `cartes/faucon_pelerin_vignette.png` (Chevalier Faucon Pèlerin, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/faucon_pelerin_perchance.jfif`, pixelisé en `faucon_pelerin_natif.png` (et `faucon_pelerin_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/faucon_pelerin.py` | à vérifier (voir ci-dessous) |
| `cartes/balbuzard_pecheur.png`, `cartes/balbuzard_pecheur_vignette.png` (Grand Balbuzard Pêcheur, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/balbuzard_pecheur_perchance.jfif`, pixelisé en `balbuzard_pecheur_natif.png` (et `balbuzard_pecheur_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/balbuzard_pecheur.py` | à vérifier (voir ci-dessous) |
| `cartes/chouette_tacticienne.png`, `cartes/chouette_tacticienne_vignette.png` (Chouette Tacticienne, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/chouette_tacticienne_perchance.jfif`, pixelisé en `chouette_tacticienne_natif.png` (et `chouette_tacticienne_vignette_natif.png` pour la vignette), repris par `tools/art/cartes/chouette_tacticienne.py` | à vérifier (voir ci-dessous) |
| `cartes/milan_depeceur.png`, `cartes/milan_depeceur_vignette.png` (Saigneur Milan, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/milan_depeceur_perchance.jfif`, pixelisé en `milan_depeceur_natif.png`, repris par `tools/art/cartes/milan_depeceur.py` | à vérifier (voir ci-dessous) |
| `cartes/hibou_grand_duc.png`, `cartes/hibou_grand_duc_vignette.png` (Hibou Grand-Duc, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/hibou_grand_duc_perchance.jfif`, pixelisé en `hibou_grand_duc_natif.png`, repris par `tools/art/cartes/hibou_grand_duc.py` | à vérifier (voir ci-dessous) |
| `cartes/aigle_royal.png`, `cartes/aigle_royal_vignette.png` (Aigle Royal, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/aigle_royal_perchance.jfif`, pixelisé en `aigle_royal_natif.png`, repris par `tools/art/cartes/aigle_royal.py` | à vérifier (voir ci-dessous) |
| `portraits/pretresse_du_grand_etang.png`, `portraits/pretresse_du_grand_etang_vignette.png`, `portraits/pretresse_du_grand_etang_illustration.png` (Litoria, Prêtresse du Grand-Étang, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/pretresse_du_grand_etang_perchance.jfif`, pixelisé en `pretresse_du_grand_etang_natif.png` (et `pretresse_du_grand_etang_vignette_natif.png` pour la vignette), repris par `tools/art/portraits/pretresse_du_grand_etang.py` | à vérifier (voir ci-dessous) |
| `portraits/seigneur_des_serres.png`, `portraits/seigneur_des_serres_vignette.png`, `portraits/seigneur_des_serres_illustration.png` (Eprex, Seigneur des Serres, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/seigneur_des_serres_perchance.jfif`, pixelisé en `seigneur_des_serres_natif.png`, repris par `tools/art/portraits/seigneur_des_serres.py` | à vérifier (voir ci-dessous) |
| `portraits/grand_duc_stratege.png`, `portraits/grand_duc_stratege_vignette.png`, `portraits/grand_duc_stratege_illustration.png` (Bubos, Grand-Duc Stratège, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/grand_duc_stratege_perchance.jfif`, pixelisé en `grand_duc_stratege_natif.png` (et `grand_duc_stratege_vignette_natif.png` pour la vignette), repris par `tools/art/portraits/grand_duc_stratege.py` | à vérifier (voir ci-dessous) |
| `portraits/crapaud_oracle.png`, `portraits/crapaud_oracle_vignette.png` (le Crapaud Oracle, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/crapaud_oracle_perchance.jfif`, pixelisé en `crapaud_oracle_natif.png` (et `crapaud_oracle_vignette_natif.png` pour la vignette), repris par `tools/art/portraits/crapaud_oracle.py` | à vérifier (voir ci-dessous) |

**Images générées sur Perchance (T37).** Gabriel a généré ces 24 images (dont le Têtard, refait depuis :
voir « Têtard, sorts et artéfacts venus de Perchance », plus bas) dans la nuit du 21 au 22
décembre 2026 sur le générateur gratuit [Perchance](https://perchance.org/ai-pixel-art-generator), format carré
768×768 (JFIF), à partir des prompts de `docs/art/prompts_pixellab.md` (l'Oracle avec sa capuche,
voir la note de son prompt). Claude les a ramenées à de vrais pixels (`tools/art/pixelise.py --largeur 128
--couleurs 48`, et un échantillonnage plus grossier de la même image pour les vignettes des visages trop
larges), puis reprises : couleurs ramenées à la palette (8 couleurs ajoutées, `docs/ART.md` section 3),
recadrages à l'échelle native, portraits détourés (`tools/art/reprise.py`). Les originaux sont gardés
tels quels dans `docs/art/sources/`. **Les conditions d'usage commercial de Perchance ne sont pas
claires** : à vérifier avant toute sortie, et à déclarer comme contenu généré par IA (Steam, `docs/ART.md`
section 10). Elles remplacent les images dessinées par Claude la nuit du 20 décembre (Crapaud Buffle,
Faucon Pèlerin, Crécerelle Éclaireuse, Litoria, Eprex, Bubos), la Grenouille Sentinelle de PixelLab
(T36, dont l'original reste dans `docs/art/sources/`) et le portrait de test de l'Oracle dessiné par
Gabriel (`praedoria-art/`, retiré).

## Grappe d'Œufs du Grand-Étang, venue de Perchance

| Image | Auteur | Source | Licence |
|---|---|---|---|
| `cartes/grappe_d_oeufs_du_grand_etang.png`, `cartes/grappe_d_oeufs_du_grand_etang_vignette.png` (Grappe d'Œufs du Grand-Étang, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, sur son prompt (ci-dessous), repris par Claude (IA, Anthropic) | `docs/art/sources/grappe_d_oeufs_du_grand_etang_perchance.jfif`, pixelisé en `grappe_d_oeufs_du_grand_etang_natif.png` (112×112) et `grappe_d_oeufs_du_grand_etang_vignette_natif.png` (52×52, pour la vignette), repris par `tools/art/cartes/grappe_d_oeufs_du_grand_etang.py` | à vérifier (voir la section de T37) |

Gabriel a généré cette image le 22 décembre 2026 sur [Perchance](https://perchance.org/ai-pixel-art-generator),
format carré 768×768 (JFIF). Elle remplace la grappe dessinée par Claude en T33. Son prompt :

> Pixel art on a 128×128 grid, large clean pixels, flat colors, limited palette. A single object or a
> small scene, large and centered, filling the middle of the image and still readable as a tiny 36×36
> icon cropped from the center; strong value contrast between the subject and the background. greenish
> underwater background. A big cluster of around twenty perfectly round shaped white translucent frog
> eggs with all the same extra tiny size, each with a single small dark dot at its heart, gathered and
> wrapped together in a sacred shimenawa rope of braided straw wraps around the cluster like a relic.

Son « anti description » (le champ des exclusions de Perchance) :

> No characters,no gradients, no text, no anti-aliasing,no animal, no species, no other shape than
> perfectly round (360° circle) eggs, not more or less than 1 dark dot on each egg

Claude l'a ramenée à de vrais pixels (`tools/art/pixelise.py --largeur 112 --couleurs 48`, et
`--largeur 52 --couleurs 32` pour la vignette), puis reprise : couleurs ramenées à la palette (3 couleurs
ajoutées, les blancs menthe des œufs, réservées à cette image : `docs/ART.md` section 3), recadrages sans
réduction. L'original est gardé tel quel dans `docs/art/sources/`. Comme pour T37, **les conditions
d'usage commercial de Perchance sont à vérifier** avant toute sortie, et l'image est à déclarer comme
contenu généré par IA (Steam, `docs/ART.md` section 10).

## Têtard, sorts et artéfacts venus de Perchance

| Image | Auteur | Source | Licence |
|---|---|---|---|
| `cartes/tetard.png`, `cartes/tetard_vignette.png` (Têtard, le jeton, 23 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/tetard_perchance.jfif`, pixelisé en `tetard_natif.png` (128×128) et `tetard_vignette_natif.png` (44×44, pour la vignette), repris par `tools/art/cartes/tetard.py` | à vérifier (voir la section de T37) |
| `cartes/brume_du_marais.png`, `cartes/brume_du_marais_vignette.png` (Brume du Marais, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/brume_du_marais_perchance.jfif`, pixelisé en `brume_du_marais_natif.png` (112×112) et `brume_du_marais_vignette_natif.png` (48×48, pour la vignette), repris par `tools/art/cartes/brume_du_marais.py` | à vérifier (voir la section de T37) |
| `cartes/repli_dans_le_grand_etang.png`, `cartes/repli_dans_le_grand_etang_vignette.png` (Repli dans le Grand-Étang, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/repli_dans_le_grand_etang_perchance.jfif`, pixelisé en `repli_dans_le_grand_etang_natif.png` (128×128) et `repli_dans_le_grand_etang_vignette_natif.png` (56×56, pour la vignette), repris par `tools/art/cartes/repli_dans_le_grand_etang.py` | à vérifier (voir la section de T37) |
| `cartes/eclosion.png`, `cartes/eclosion_vignette.png` (Éclosion, 23 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/eclosion_perchance.jfif`, pixelisé en `eclosion_natif.png` (128×128) et `eclosion_vignette_natif.png` (56×56, pour la vignette), repris par `tools/art/cartes/eclosion.py` | à vérifier (voir la section de T37) |
| `cartes/palissade_de_roseaux.png`, `cartes/palissade_de_roseaux_vignette.png` (Palissade de Roseaux, 22 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/palissade_de_roseaux_perchance.jfif`, pixelisé en `palissade_de_roseaux_natif.png` (112×112) et `palissade_de_roseaux_vignette_natif.png` (72×72, pour la vignette), repris par `tools/art/cartes/palissade_de_roseaux.py` | à vérifier (voir la section de T37) |
| `cartes/nid_de_guet.png`, `cartes/nid_de_guet_vignette.png` (Nid de Guet, 23 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/nid_de_guet_perchance.jfif`, pixelisé en `nid_de_guet_natif.png` (128×128) et `nid_de_guet_vignette_natif.png` (80×80, pour la vignette), repris par `tools/art/cartes/nid_de_guet.py` | à vérifier (voir la section de T37) |
| `cartes/autel_des_serres_lacerantes.png`, `cartes/autel_des_serres_lacerantes_vignette.png` (Autel des Serres Lacérantes, 23 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/autel_des_serres_lacerantes_perchance.jfif`, pixelisé en `autel_des_serres_lacerantes_natif.png` (112×112) et `autel_des_serres_lacerantes_vignette_natif.png` (64×64, pour la vignette), repris par `tools/art/cartes/autel_des_serres_lacerantes.py` | à vérifier (voir la section de T37) |
| `cartes/cri_de_chasse.png`, `cartes/cri_de_chasse_vignette.png` (Cri de Chasse, 23 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/cri_de_chasse_perchance.jfif` (le fichier de Gabriel s'appelait `cri_de_guerre.jfif`), pixelisé en `cri_de_chasse_natif.png` (128×128) et `cri_de_chasse_vignette_natif.png` (80×80, pour la vignette), repris par `tools/art/cartes/cri_de_chasse.py` | à vérifier (voir la section de T37) |
| `cartes/serres_lacerantes.png`, `cartes/serres_lacerantes_vignette.png` (Serres Lacérantes, 23 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/serres_lacerantes_perchance.jfif`, pixelisé en `serres_lacerantes_natif.png` (128×128) et `serres_lacerantes_vignette_natif.png` (56×56, pour la vignette), repris par `tools/art/cartes/serres_lacerantes.py` | à vérifier (voir la section de T37) |
| `cartes/curee.png`, `cartes/curee_vignette.png` (Curée, 23 décembre 2026) | généré sur perchance.org (IA) par Gabriel Manchelin, d'après le prompt de `docs/art/prompts_pixellab.md`, repris par Claude (IA, Anthropic) | `docs/art/sources/curee_perchance.jfif`, pixelisé en `curee_natif.png` (112×112) et `curee_vignette_natif.png` (48×48, pour la vignette), repris par `tools/art/cartes/curee.py` | à vérifier (voir la section de T37) |

Gabriel a généré ces dix images les 22 et 23 décembre 2026 sur
[Perchance](https://perchance.org/ai-pixel-art-generator), format carré 768×768 (JFIF), d'après les prompts
de `docs/art/prompts_pixellab.md` (pour la Palissade, la date est celle du fichier téléchargé). Elles
remplacent le Têtard de T37 (une autre image de Perchance, du 22 décembre) et les neuf sorts et artéfacts
que Claude avait dessinés en T33 : avec la Grappe d'Œufs (section précédente), plus aucune carte n'est
dessinée par le calcul. L'original de l'Autel porte une petite marque en bas à droite, comme une
signature : ni son illustration ni sa vignette ne la gardent. Claude les a ramenées à de vrais pixels
(`tools/art/pixelise.py --couleurs 48` à la largeur du tableau, `--couleurs 32` pour la vignette), puis
reprises : couleurs ramenées à la palette, aucune couleur ajoutée (le Têtard reçoit les blancs menthe
réservés de la Grappe : `docs/ART.md` section 3 ; les retouches de teinte sont dans chaque script),
recadrages sans réduction. Les originaux sont gardés tels quels dans `docs/art/sources/` (celui du Têtard de
T37, que le nouveau remplace sous le même nom, reste dans l'historique git). Comme pour T37, **les
conditions d'usage commercial de Perchance sont à vérifier** avant toute sortie, et ces images sont
à déclarer comme contenu généré par IA (Steam, `docs/ART.md` section 10).

## Icônes de lancement Android

- Fichiers : `icones/android_principale_192.png`, `icones/android_premier_plan_432.png`,
  `icones/android_fond_432.png`.
- Auteur : composées par Claude (IA, Anthropic) avec `tools/art/icones.py`, à partir du portrait de
  Torita (`portraits/general_batracien.png`, généré par PixelLab sur le prompt de Gabriel, T27) et du fond
  de portrait des Batraciens (`interface/fond_portrait_batraciens.png`, Claude, T18a), agrandis sans
  retouche.
- Licence : celle de leurs deux images d'origine.
