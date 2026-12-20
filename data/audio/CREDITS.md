# Crédits audio

Une ligne par fichier de `data/audio/` et de `data/audio/sfx/` (le test `tests/test_audio_credits.gd`
le vérifie). CC0 1.0 = domaine public : aucune obligation, mais Kenney, RandomMind et Robin Lamb
apprécient d'être cités.

Les sons repris ont été préparés par `tools/audio/fabriquer_sons.py` : coupe du silence en tête et
en queue, fondus d'entrée et de sortie (pas de clic), passage en mono pour les bruitages, retrait du
continu, intensité ramenée à un niveau cohérent (crête à −3 dBFS au plus). Les sons « générés » sont
synthétisés par `tools/audio/synthese.py` (aucun échantillon extérieur). Pour refaire un son ou en
choisir un autre : lire l'en-tête de `fabriquer_sons.py`.

| Fichier | Source | Auteur | Licence | Modifications |
|---|---|---|---|---|
| `battle_music.ogg` | « Medieval: Battle », fichier `battle.wav`, https://opengameart.org/content/medieval-battle | RandomMind | CC0 1.0 | mise en boucle : de la mesure 0 (2,02 s, après l'anacrouse) jusqu'à juste avant l'accord final (68,31 s), les 40 dernières ms fondues dans ce qui précède la mesure 0 (le point de reprise est dans l'import) ; intensité ramenée à −18 LUFS ; encodée en Ogg Vorbis |
| `avant_combat.ogg` | « Medieval: The Bard's Tale », fichier `Loop_The_Bards_Tale.wav`, https://opengameart.org/content/medieval-the-bards-tale | RandomMind | CC0 1.0 | version en boucle de l'auteur, gardée entière ; intensité ramenée à −18 LUFS ; encodée en Ogg Vorbis |
| `victoire.ogg` | « Medieval: Victory Theme », fichier `victory.wav`, https://opengameart.org/content/medieval-victory-theme | RandomMind | CC0 1.0 | extrait : l'introduction (0 à 6,75 s), fondu de sortie de 0,5 s ; normalisé ; encodé en Ogg Vorbis |
| `defaite.ogg` | « Game Over Sad Short Music Clips », fichier `sadending1.wav`, https://opengameart.org/content/game-over-sad-short-music-clips | Robin Lamb | CC0 1.0 | extrait : 0 à 6,6 s, fondu de sortie de 1,4 s sur la note tenue finale ; normalisé ; encodé en Ogg Vorbis |
| `sfx/carte_piochee.wav` | Kenney, pack « Casino Audio », fichier `card-slide-1.ogg`, https://kenney.nl/assets/casino-audio | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, mono, normalisé |
| `sfx/carte_jouee.wav` | Kenney, pack « Casino Audio », fichier `card-place-1.ogg`, https://kenney.nl/assets/casino-audio | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, mono, normalisé |
| `sfx/invocation.wav` | Kenney, pack « RPG Audio », fichier `bookPlace1.ogg`, https://kenney.nl/assets/rpg-audio | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, mono, normalisé |
| `sfx/sort.wav` | généré par `tools/audio/synthese.py` (fonction `sort`) : souffle filtré montant et étincelles de clochettes | Claude (IA), pour Praedoria | CC0 1.0 | généré, puis coupé et normalisé |
| `sfx/coup_blesse.wav` | Kenney, pack « Impact Sounds », fichier `impactPunch_medium_001.ogg`, https://kenney.nl/assets/impact-sounds | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, mono, normalisé |
| `sfx/coup_sans_degat.wav` | Kenney, pack « Impact Sounds », fichier `impactPlate_medium_004.ogg`, https://kenney.nl/assets/impact-sounds | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, mono, attaque rognée par un limiteur, normalisé |
| `sfx/creature_tuee.wav` | Kenney, pack « Impact Sounds », fichier `impactPunch_heavy_002.ogg`, https://kenney.nl/assets/impact-sounds, mêlé à Kenney, pack « RPG Audio », fichier `dropLeather.ogg` (canal gauche, −10 dB, 80 ms plus tard), https://kenney.nl/assets/rpg-audio | Kenney (kenney.nl) | CC0 1.0 | deux sons mêlés, coupé, fondus, mono, limiteur léger, normalisé |
| `sfx/poison.wav` | généré par `tools/audio/synthese.py` (fonction `poison`) : bulles | Claude (IA), pour Praedoria | CC0 1.0 | généré, puis coupé et normalisé |
| `sfx/soin.wav` | généré par `tools/audio/synthese.py` (fonction `soin`) : arpège de harpe montant | Claude (IA), pour Praedoria | CC0 1.0 | généré, puis coupé et normalisé |
| `sfx/compteur_objectif.wav` | généré par `tools/audio/synthese.py` (fonction `compteur_objectif`) : deux notes de glockenspiel | Claude (IA), pour Praedoria | CC0 1.0 | généré, puis coupé et normalisé |
| `sfx/bouton.wav` | Kenney, pack « Interface Sounds », fichier `click_001.ogg`, https://kenney.nl/assets/interface-sounds | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, normalisé |
| `sfx/survol.wav` | Kenney, pack « UI Audio », fichier `rollover5.ogg`, https://kenney.nl/assets/ui-audio | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, mono, normalisé (très bas) |
| `sfx/phase.wav` | Kenney, pack « RPG Audio », fichier `cloth4.ogg`, https://kenney.nl/assets/rpg-audio | Kenney (kenney.nl) | CC0 1.0 | coupé, fondus, mono, normalisé |
| `sfx/plume.wav` | Kenney, pack « RPG Audio », fichier `bookFlip2.ogg`, https://kenney.nl/assets/rpg-audio | Kenney (kenney.nl) | CC0 1.0 | coupé, adouci (passe-bas 7 kHz), fondus, mono, normalisé |
