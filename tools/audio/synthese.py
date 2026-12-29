"""Bruitages synthétisés pour Praedoria (CC0 : générés par Claude, IA, avec ce script).

Recettes classiques et prudentes, sans échantillon extérieur :
- compteur_objectif : deux notes de glockenspiel (si5 puis mi6), partiels d'une barre libre ;
- soin : arpège de harpe montant (corde pincée Karplus-Strong), sol4 do5 mi5 sol5 do6 ;
- sort : souffle de bruit filtré qui monte, et quelques étincelles de clochettes (gamme
  pentatonique) ;
- poison : bulles (sinusoïdes amorties dont la hauteur monte, modèle de Minnaert / van den Doel).

Chaque fonction rend un signal mono float à 44,1 kHz, non normalisé : `fabriquer_sons.py` le
coupe, le fond et le normalise comme les autres sons. Graines fixes : résultat reproductible.
"""
from __future__ import annotations

import math

import numpy as np

SR = 44100


def _t(duration_s: float) -> np.ndarray:
    return np.arange(int(duration_s * SR)) / SR


def _attack(n_samples: int, attack_s: float) -> np.ndarray:
    """Montée en cosinus surélevé (pas de clic), puis 1."""
    env = np.ones(n_samples)
    a = max(1, int(attack_s * SR))
    a = min(a, n_samples)
    env[:a] = 0.5 - 0.5 * np.cos(np.linspace(0.0, math.pi, a))
    return env


def note_freq(name: str) -> float:
    names = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9,
             "A#": 10, "B": 11}
    pitch, octave = name[:-1], int(name[-1])
    midi = 12 * (octave + 1) + names[pitch]
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def glock_tone(freq: float, duration_s: float, rng: np.random.Generator) -> np.ndarray:
    """Barre de glockenspiel : partiels 1 ; 2,756 ; 5,404, les aigus s'éteignent plus vite."""
    t = _t(duration_s)
    partials = ((1.0, 1.0, 0.55), (2.756, 0.22, 0.16), (5.404, 0.06, 0.06))
    out = np.zeros_like(t)
    for ratio, amp, t60 in partials:
        f = freq * ratio
        if f > 16000:
            continue
        out += amp * np.sin(2 * math.pi * f * t + rng.uniform(0, 2 * math.pi)) * np.exp(-6.91 * t / t60)
    # petit bruit de frappe (maillet), 3 ms, très discret
    strike = rng.standard_normal(int(0.003 * SR)) * np.hanning(int(0.003 * SR)) * 0.04
    out[: len(strike)] += strike
    return out * _attack(len(t), 0.0015)


def compteur_objectif() -> np.ndarray:
    rng = np.random.default_rng(16001)
    total = _t(0.75)
    out = np.zeros_like(total)
    for start, note, gain in ((0.0, "B5", 0.8), (0.085, "E6", 1.0)):
        tone = glock_tone(note_freq(note), 0.75 - start, rng) * gain
        i = int(start * SR)
        out[i:i + len(tone)] += tone[: len(out) - i]
    return out


def karplus_strong(freq: float, duration_s: float, rng: np.random.Generator,
                   brightness: float = 0.5, decay: float = 0.996) -> np.ndarray:
    """Corde pincée : bruit filtré injecté dans une ligne à retard moyennée.

    y[n] = x[n] + decay · (h0·y[n−N] + h1·y[n−N−1] + h2·y[n−N−2]) : la moyenne de deux
    échantillons (le filtre de Karplus-Strong) combinée à une interpolation linéaire, pour que la
    période totale N + 0,5 + f tombe juste (corde accordée)."""
    n = int(duration_s * SR)
    period = SR / freq
    d = period - 0.5
    big_n = int(d)
    f = d - big_n
    h0, h1, h2 = 0.5 * (1.0 - f), 0.5, 0.5 * f
    burst = rng.uniform(-1.0, 1.0, big_n)
    # excitation adoucie : un passe-bas simple rend la corde moins métallique
    for _ in range(int(1 + (1.0 - brightness) * 4)):
        burst = 0.5 * (burst + np.roll(burst, 1))
    burst -= burst.mean()
    y = np.zeros(n)
    y[:big_n] = burst[: min(big_n, n)]
    for i in range(big_n, n):
        a = y[i - big_n]
        b = y[i - big_n - 1] if i - big_n - 1 >= 0 else 0.0
        c = y[i - big_n - 2] if i - big_n - 2 >= 0 else 0.0
        y[i] += decay * (h0 * a + h1 * b + h2 * c)
    return y * _attack(n, 0.002)


def soin() -> np.ndarray:
    rng = np.random.default_rng(16002)
    total = _t(1.3)
    out = np.zeros_like(total)
    notes = ("G4", "C5", "E5", "G5", "C6")
    for k, note in enumerate(notes):
        start = 0.06 * k
        pluck = karplus_strong(note_freq(note), 1.3 - start, rng, brightness=0.35, decay=0.9975)
        gain = 0.75 + 0.06 * k  # la dernière note un peu devant : la phrase monte
        i = int(start * SR)
        out[i:i + len(pluck)] += gain * pluck[: len(out) - i]
    # douce queue d'harmoniques (un do6 très bas, sinusoïdal) pour l'impression de « lumière »
    t = total
    shimmer = 0.05 * np.sin(2 * math.pi * note_freq("C6") * t) * np.exp(-t / 0.5) * _attack(len(t), 0.25)
    return out + shimmer


def _stft_filtered_noise(duration_s: float, center_hz: np.ndarray, width_oct: float,
                         rng: np.random.Generator) -> np.ndarray:
    """Bruit blanc filtré en bande (gaussienne en octaves) dont le centre varie dans le temps."""
    n_fft, hop = 1024, 256
    n = int(duration_s * SR)
    noise = rng.standard_normal(n + n_fft)
    win = np.hanning(n_fft)
    out = np.zeros(n + n_fft)
    norm = np.zeros(n + n_fft)
    freqs = np.fft.rfftfreq(n_fft, 1.0 / SR)
    log_f = np.log2(np.maximum(freqs, 1.0))
    frames = range(0, n, hop)
    for k, s in enumerate(frames):
        fc = center_hz[min(len(center_hz) - 1, int(s / n * len(center_hz)))]
        gain = np.exp(-0.5 * ((log_f - math.log2(fc)) / width_oct) ** 2)
        spec = np.fft.rfft(noise[s:s + n_fft] * win) * gain
        out[s:s + n_fft] += np.fft.irfft(spec, n_fft) * win
        norm[s:s + n_fft] += win * win
    out = out / np.maximum(norm, 1e-6)
    return out[:n]


def sort() -> np.ndarray:
    rng = np.random.default_rng(16003)
    dur = 0.9
    t = _t(dur)
    # souffle : le centre du filtre monte de 450 Hz à 2,6 kHz en 0,4 s puis reste
    centers = np.concatenate([np.geomspace(450.0, 2600.0, 40), np.full(50, 2600.0)])
    whoosh = _stft_filtered_noise(dur, centers, 0.45, rng)
    env = np.interp(t, [0.0, 0.32, 0.42, 0.9], [0.0, 1.0, 0.55, 0.0]) ** 1.5
    whoosh *= env / max(1e-9, np.abs(whoosh).max())
    # étincelles : clochettes courtes sur une pentatonique de do (do6 à sol7, sans les extrêmes)
    sparkle_notes = ("C6", "D6", "E6", "G6", "A6", "C7", "D7")
    sparkles = np.zeros_like(t)
    for k in range(9):
        start = 0.16 + 0.05 * k + rng.uniform(-0.015, 0.015)
        note = sparkle_notes[rng.integers(0, len(sparkle_notes))]
        tone_len = dur - start
        tt = _t(tone_len)
        tone = np.sin(2 * math.pi * note_freq(note) * tt) * np.exp(-6.91 * tt / 0.35)
        tone *= _attack(len(tt), 0.002) * rng.uniform(0.5, 1.0)
        i = int(start * SR)
        sparkles[i:i + len(tone)] += tone[: len(t) - i]
    sparkles /= max(1e-9, np.abs(sparkles).max())
    return 0.8 * whoosh + 0.32 * sparkles


def bubble(f0: float, rng: np.random.Generator, rise: float = 0.9) -> np.ndarray:
    """Une bulle : sinusoïde amortie dont la hauteur monte (bulle qui remonte et éclate)."""
    # amortissement de van den Doel (2005), forcé ×1,6 : des bulles plus brèves, moins « glissées »
    damping = 1.6 * (0.043 * f0 + 0.0014 * f0 ** 1.5)
    life = 5.0 / damping
    t = _t(life)
    freq = f0 * (1.0 + rise * t / life)  # +rise (90 %) à la fin de la vie de la bulle
    phase = 2 * math.pi * np.cumsum(freq) / SR
    return np.sin(phase) * np.exp(-damping * t) * _attack(len(t), 0.001)


def poison() -> np.ndarray:
    rng = np.random.default_rng(16004)
    dur = 0.8
    out = np.zeros(int(dur * SR))
    times = np.sort(rng.uniform(0.0, 0.45, 11))
    times[0] = 0.0
    for k, start in enumerate(times):
        f0 = float(np.exp(rng.uniform(math.log(260.0), math.log(820.0))))
        # la première bulle est franche : le son répond tout de suite au sursaut vert
        b = bubble(f0, rng) * (1.0 if k == 0 else rng.uniform(0.45, 1.0))
        i = int(start * SR)
        end = min(len(out), i + len(b))
        out[i:end] += b[: end - i]
    return out


GENERATEURS = {
    "compteur_objectif": compteur_objectif,
    "soin": soin,
    "sort": sort,
    "poison": poison,
}
