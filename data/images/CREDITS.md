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

## Particules (T19)

- Fichiers : `particules/plumes.png`, `particules/bulles.png`, `particules/luciole.png`.
- Auteur : générées par Claude (IA, Anthropic) avec `tools/art/particules.py`, pour Praedoria.
- Licence : celle du projet Praedoria.
- Palette : `docs/art/praedoria.gpl`, aucune couleur ajoutée.
- Pour les refaire : `python tools/art/particules.py` (avec `--apercu DOSSIER` pour des aperçus ×8,
  hors du dépôt).

## Cartes, commandants et originaux de Gabriel (T18b, T24)

| Image | Auteur | Source | Licence |
|---|---|---|---|
| `praedoria-art/portrait_crapaud_oracle.png` (l'Oracle) | Gabriel Manchelin | dessiné par script : `praedoria-art/portrait_crapaud_oracle.py` | propriété du projet |
| `gabarits/*` (gabarits et planches annotées) | Gabriel Manchelin | `gabarits/make_gabarits.py` | propriété du projet |
| `portraits/general_batracien.png`, `portraits/general_batracien_vignette.png`, `portraits/general_batracien_illustration.png` (Torita, Shogun Kaeru, T27, 21 décembre 2026) | généré par PixelLab (IA) sur le prompt de Gabriel Manchelin, repris par Claude (IA, Anthropic) | `docs/art/sources/torita_pixellab.png` (la variante choisie, en haut à droite de `torita_pixellab_variantes.png`), repris par `tools/art/portraits/general_batracien.py` | propriété du projet (voir ci-dessous) |
| `cartes/crapaud_buffle.png`, `cartes/crapaud_buffle_vignette.png` | Claude (IA, Anthropic) | `tools/art/cartes/crapaud_buffle.py` | propriété du projet |
| `cartes/faucon_pelerin.png`, `cartes/faucon_pelerin_vignette.png` | Claude (IA, Anthropic) | `tools/art/cartes/faucon_pelerin.py` | propriété du projet |
| `portraits/pretresse_du_grand_etang.png`, `portraits/pretresse_du_grand_etang_vignette.png` (Litoria) | Claude (IA, Anthropic) | `tools/art/portraits/pretresse_du_grand_etang.py` | propriété du projet |
| `portraits/seigneur_des_serres.png`, `portraits/seigneur_des_serres_vignette.png` (Eprex) | Claude (IA, Anthropic) | `tools/art/portraits/seigneur_des_serres.py` | propriété du projet |
| `portraits/grand_duc_stratege.png`, `portraits/grand_duc_stratege_vignette.png` (Bubos) | Claude (IA, Anthropic) | `tools/art/portraits/grand_duc_stratege.py` | propriété du projet |
| `cartes/grenouille_sentinelle.png`, `cartes/grenouille_sentinelle_vignette.png` (T36, 21 décembre 2026) | généré par PixelLab (IA) sur le prompt de Gabriel Manchelin (`docs/art/prompts_pixellab.md`), repris par Claude (IA, Anthropic) | `docs/art/sources/grenouille_sentinelle_pixellab.png` (la variante choisie, en bas à gauche de `grenouille_sentinelle_pixellab_variantes.png`), repris par `tools/art/cartes/grenouille_sentinelle.py` | propriété du projet (voir ci-dessous) |
| `cartes/crecerelle_eclaireuse.png`, `cartes/crecerelle_eclaireuse_vignette.png` | Claude (IA, Anthropic) | `tools/art/cartes/crecerelle_eclaireuse.py` | propriété du projet |
| `cartes/grappe_d_oeufs_du_grand_etang.png`, `cartes/grappe_d_oeufs_du_grand_etang_vignette.png` (Grappe d'Œufs du Grand-Étang, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/grappe_d_oeufs_du_grand_etang.py` (briques : `tools/art/estampe.py`) | propriété du projet |
| `cartes/palissade_de_roseaux.png`, `cartes/palissade_de_roseaux_vignette.png` (Palissade de Roseaux, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/palissade_de_roseaux.py` (briques : `tools/art/estampe.py`) | propriété du projet |
| `cartes/brume_du_marais.png`, `cartes/brume_du_marais_vignette.png` (Brume du Marais, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/brume_du_marais.py` (briques : `tools/art/estampe.py`) | propriété du projet |
| `cartes/repli_dans_le_grand_etang.png`, `cartes/repli_dans_le_grand_etang_vignette.png` (Repli dans le Grand-Étang, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/repli_dans_le_grand_etang.py` (briques : `tools/art/estampe.py`) | propriété du projet |
| `cartes/eclosion.png`, `cartes/eclosion_vignette.png` (Éclosion, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/eclosion.py` (briques : `tools/art/estampe.py`) | propriété du projet |
| `cartes/nid_de_guet.png`, `cartes/nid_de_guet_vignette.png` (Nid de Guet, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/nid_de_guet.py` (et `tools/art/estampe.py`) | propriété du projet |
| `cartes/autel_des_serres_lacerantes.png`, `cartes/autel_des_serres_lacerantes_vignette.png` (Autel des Serres Lacérantes, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/autel_des_serres_lacerantes.py` (et `tools/art/estampe.py`) | propriété du projet |
| `cartes/cri_de_chasse.png`, `cartes/cri_de_chasse_vignette.png` (Cri de Chasse, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/cri_de_chasse.py` (et `tools/art/estampe.py`) | propriété du projet |
| `cartes/serres_lacerantes.png`, `cartes/serres_lacerantes_vignette.png` (Serres Lacérantes, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/serres_lacerantes.py` (et `tools/art/estampe.py`) | propriété du projet |
| `cartes/curee.png`, `cartes/curee_vignette.png` (Curée, T33, 21 décembre 2026) | Claude (IA, Anthropic) | `tools/art/cartes/curee.py` (et `tools/art/estampe.py`) | propriété du projet |

**Images générées par IA.** Les images signées Claude ont été produites les 20 et 21 décembre 2026 par
Claude (IA), qui a écrit les scripts Python de `tools/art/` ; chaque image se régénère à l'identique avec
`python tools/art/build.py <id>`. Ce sont des propositions : Gabriel peut les reprendre ou les redessiner
à la main quand il le souhaite. Steam demande de déclarer le contenu généré par IA : voir `docs/ART.md`,
section 10.

**Images générées par PixelLab (T27, T36).** Torita et la Grenouille Sentinelle ont été générés le
21 décembre 2026 sur [PixelLab](https://www.pixellab.ai) par Gabriel, puis repris par Claude : cadre
retiré, couleurs ramenées à la palette, recadrages à l'échelle d'origine (`tools/art/reprise.py`). Les conditions
de PixelLab (version du 23 novembre 2025, section 3.3) laissent à l'utilisateur la propriété de ce qu'il
crée ; elles interdisent d'entraîner un modèle sur les images générées, et PixelLab peut garder une
copie des images. L'usage commercial n'y est pas écrit noir sur blanc : à revérifier, avec l'offre du
compte, avant de publier le jeu.
