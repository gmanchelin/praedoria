"""Outils communs aux scripts audio de Praedoria : décodage, mesures, écriture, spectrogrammes.

Dépendances : Python 3.10+, numpy, Pillow (spectrogrammes), ffmpeg sur le PATH (décodage des OGG
et encodage Vorbis). Aucun accès réseau.

Mesures (toutes sur un signal float dans [-1, 1]) :
- crête (dBFS) et crête vraie estimée (suréchantillonnage ×4) ;
- intensité « M max » (LUFS) : le maximum de l'intensité momentanée EBU R128 (pondération K,
  fenêtres de 400 ms). Un son plus court que 400 ms est mesuré complété de silence, ce qui suit la
  perception : un son très bref paraît moins fort ;
- RMS de la partie active, décalage continu, échantillons écrêtés, silence en tête et en queue,
  centroïde spectral (Hz) : la « brillance » du son.
"""
from __future__ import annotations

import math
import shutil
import subprocess
import wave
from pathlib import Path

import numpy as np

SAMPLE_RATE = 44100


def ffmpeg_exe() -> str:
    exe = shutil.which("ffmpeg")
    if exe is None:
        raise RuntimeError("ffmpeg introuvable sur le PATH")
    return exe


def native_channels(path: Path | str) -> int:
    probe = [str(Path(ffmpeg_exe()).with_name("ffprobe" + Path(ffmpeg_exe()).suffix)), "-v", "error",
             "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "csv=p=0", str(path)]
    return int(subprocess.run(probe, capture_output=True, check=True, text=True).stdout.strip())


def decode(path: Path | str, channels: int = 1, sr: int = SAMPLE_RATE) -> np.ndarray:
    """Décode n'importe quel fichier audio en float (frames, channels) via ffmpeg.

    Les canaux sont décodés tels quels puis convertis ici (mono = moyenne gauche/droite ; stéréo
    depuis mono = copie), car les mixages par défaut de ffmpeg changent le niveau."""
    native = native_channels(path)
    cmd = [ffmpeg_exe(), "-v", "error", "-i", str(path), "-ar", str(sr), "-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    data = np.frombuffer(raw, dtype="<f4").astype(np.float64).reshape(-1, native)
    if channels == 1:
        return data.mean(axis=1, keepdims=True)
    if native == 1:
        return np.repeat(data, channels, axis=1)
    return data[:, :channels]


def to_mono(x: np.ndarray) -> np.ndarray:
    return x if x.ndim == 1 else x.mean(axis=1)


def _as_played(x: np.ndarray) -> np.ndarray:
    """Un son mono est joué par Godot à l'identique sur les deux haut-parleurs : on le mesure donc
    comme un double mono (+3 dB par rapport à un seul canal), pour le comparer aux fichiers stéréo."""
    xx = x if x.ndim == 2 else x[:, None]
    return np.repeat(xx, 2, axis=1) if xx.shape[1] == 1 else xx


# --- Pondération K (ITU-R BS.1770), coefficients calculés pour n'importe quelle fréquence -----

def _k_weighting_biquads(sr: int) -> list[tuple[np.ndarray, np.ndarray]]:
    f0 = 1681.974450955533
    gain_db = 3.999843853973347
    q = 0.7071752369554196
    k = math.tan(math.pi * f0 / sr)
    vh = 10.0 ** (gain_db / 20.0)
    vb = vh ** 0.4996667741545416
    a0 = 1.0 + k / q + k * k
    shelf_b = np.array([(vh + vb * k / q + k * k) / a0, 2.0 * (k * k - vh) / a0,
                        (vh - vb * k / q + k * k) / a0])
    shelf_a = np.array([1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / q + k * k) / a0])
    f0 = 38.13547087602444
    q = 0.5003270373238773
    k = math.tan(math.pi * f0 / sr)
    a0 = 1.0 + k / q + k * k
    hp_b = np.array([1.0, -2.0, 1.0])
    hp_a = np.array([1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / q + k * k) / a0])
    return [(shelf_b, shelf_a), (hp_b, hp_a)]


def _apply_biquads_fft(x: np.ndarray, sr: int, biquads: list[tuple[np.ndarray, np.ndarray]]) -> np.ndarray:
    """Filtre IIR appliqué dans le domaine fréquentiel (avec marge de zéros : pas de repliement)."""
    n = len(x)
    pad = int(sr * 0.5)
    size = 1 << int(math.ceil(math.log2(n + pad)))
    spec = np.fft.rfft(x, size, axis=0)
    w = np.exp(-1j * np.linspace(0.0, math.pi, size // 2 + 1))
    h = np.ones_like(w)
    for b, a in biquads:
        h *= (b[0] + b[1] * w + b[2] * w * w) / (a[0] + a[1] * w + a[2] * w * w)
    if spec.ndim == 2:
        h = h[:, None]
    return np.fft.irfft(spec * h, size, axis=0)[:n]


def momentary_loudness(x: np.ndarray, sr: int = SAMPLE_RATE, step_s: float = 0.01) -> np.ndarray:
    """Intensité momentanée (LUFS) par pas de 10 ms, fenêtre de 400 ms."""
    xx = _as_played(x)
    win = int(0.4 * sr)
    if len(xx) < win:
        xx = np.vstack([xx, np.zeros((win - len(xx), xx.shape[1]))])
    y = _apply_biquads_fft(xx, sr, _k_weighting_biquads(sr))
    power = (y * y).sum(axis=1)
    csum = np.concatenate([[0.0], np.cumsum(power)])
    step = max(1, int(step_s * sr))
    starts = np.arange(0, len(power) - win + 1, step)
    ms = (csum[starts + win] - csum[starts]) / win
    with np.errstate(divide="ignore"):
        return -0.691 + 10.0 * np.log10(np.maximum(ms, 1e-12))


def integrated_loudness(x: np.ndarray, sr: int = SAMPLE_RATE) -> float:
    """Intensité intégrée EBU R128 (portes absolue −70 et relative −10), en LUFS."""
    xx = _as_played(x)
    y = _apply_biquads_fft(xx, sr, _k_weighting_biquads(sr))
    power = (y * y).sum(axis=1)
    win = int(0.4 * sr)
    step = int(0.1 * sr)
    if len(power) < win:
        return float("-inf")
    csum = np.concatenate([[0.0], np.cumsum(power)])
    starts = np.arange(0, len(power) - win + 1, step)
    ms = (csum[starts + win] - csum[starts]) / win
    lk = -0.691 + 10.0 * np.log10(np.maximum(ms, 1e-12))
    gated = ms[lk > -70.0]
    if len(gated) == 0:
        return float("-inf")
    rel = -0.691 + 10.0 * math.log10(gated.mean()) - 10.0
    gated2 = ms[(lk > -70.0) & (lk > rel)]
    return -0.691 + 10.0 * math.log10(gated2.mean())


def db(v: float) -> float:
    return 20.0 * math.log10(v) if v > 0 else float("-inf")


def true_peak(x: np.ndarray) -> float:
    """Crête vraie estimée par suréchantillonnage ×4 (domaine fréquentiel)."""
    xx = x if x.ndim == 2 else x[:, None]
    n = len(xx)
    spec = np.fft.rfft(xx, axis=0)
    up = np.fft.irfft(spec, n * 4, axis=0) * 4
    return float(np.abs(up).max())


def active_bounds(x: np.ndarray, rel_db: float = -50.0) -> tuple[int, int]:
    """Premier et dernier échantillon dont l'enveloppe dépasse `rel_db` sous la crête."""
    m = np.abs(x).max(axis=1) if x.ndim == 2 else np.abs(x)
    peak = m.max()
    if peak <= 0:
        return 0, 0
    thr = peak * 10.0 ** (rel_db / 20.0)
    idx = np.nonzero(m > thr)[0]
    return int(idx[0]), int(idx[-1]) + 1


def spectral_centroid(x: np.ndarray, sr: int = SAMPLE_RATE) -> float:
    m = to_mono(x)
    n = 2048
    if len(m) < n:
        m = np.concatenate([m, np.zeros(n - len(m))])
    hop = 512
    frames = np.lib.stride_tricks.sliding_window_view(m, n)[::hop] * np.hanning(n)
    mag2 = np.abs(np.fft.rfft(frames, axis=1)) ** 2
    freqs = np.fft.rfftfreq(n, 1.0 / sr)
    tot = mag2.sum()
    return float((mag2 * freqs).sum() / tot) if tot > 0 else 0.0


def measure(x: np.ndarray, sr: int = SAMPLE_RATE) -> dict[str, float]:
    xx = x if x.ndim == 2 else x[:, None]
    m = to_mono(xx)
    a, b = active_bounds(xx)
    act = m[a:b] if b > a else m
    mm = momentary_loudness(xx, sr)
    return {
        "duree_s": len(xx) / sr,
        "crete_dbfs": db(float(np.abs(xx).max())),
        "crete_vraie_dbtp": db(true_peak(xx)),
        "m_max_lufs": float(mm.max()),
        "rms_actif_dbfs": db(float(np.sqrt(np.mean(act * act)))) if len(act) else float("-inf"),
        "dc": float(xx.mean()),
        "ecretes": int((np.abs(xx) >= 0.9999).sum()),
        "silence_tete_ms": 1000.0 * a / sr,
        "silence_queue_ms": 1000.0 * (len(xx) - b) / sr,
        "centroide_hz": spectral_centroid(xx, sr),
        "attaque_db": db(float(np.abs(m[:2]).max()) + 1e-12),
        "fin_db": db(float(np.abs(m[-2:]).max()) + 1e-12),
    }


def biquad_lowpass(cutoff_hz: float, sr: int = SAMPLE_RATE, q: float = 0.7071) -> tuple[np.ndarray, np.ndarray]:
    w0 = 2.0 * math.pi * cutoff_hz / sr
    alpha = math.sin(w0) / (2.0 * q)
    cw = math.cos(w0)
    a0 = 1.0 + alpha
    b = np.array([(1.0 - cw) / 2.0, 1.0 - cw, (1.0 - cw) / 2.0]) / a0
    a = np.array([1.0, -2.0 * cw / a0, (1.0 - alpha) / a0])
    return b, a


def lowpass(x: np.ndarray, cutoff_hz: float, sr: int = SAMPLE_RATE) -> np.ndarray:
    return _apply_biquads_fft(x, sr, [biquad_lowpass(cutoff_hz, sr)])


def limit(x: np.ndarray, ceiling: float, sr: int = SAMPLE_RATE, lookahead_s: float = 0.0015,
          release_s: float = 0.05) -> np.ndarray:
    """Limiteur à anticipation : réduit le gain juste avant les crêtes qui dépassent `ceiling`
    (linéaire), puis le relâche en douceur. Sert à rogner une attaque très pointue."""
    xx = x if x.ndim == 2 else x[:, None]
    env = np.abs(xx).max(axis=1)
    need = np.minimum(1.0, ceiling / np.maximum(env, 1e-12))
    look = max(1, int(lookahead_s * sr))
    padded = np.concatenate([need, np.ones(look)])
    gmin = np.lib.stride_tricks.sliding_window_view(padded, look + 1).min(axis=1)[: len(need)]
    rel = math.exp(-1.0 / (release_s * sr))
    g = np.empty_like(gmin)
    cur = 1.0
    for i, target in enumerate(gmin):
        cur = target if target < cur else target + (cur - target) * rel
        g[i] = cur
    # moyenne glissante (passée) sur la fenêtre d'anticipation : le gain descend en rampe, et reste
    # sous le besoin de chaque crête car chaque valeur moyennée l'a déjà anticipée
    kernel = np.ones(look) / look
    g = np.convolve(np.concatenate([np.full(look - 1, g[0]), g]), kernel, "valid")
    out = xx * g[:, None]
    return out if x.ndim == 2 else out[:, 0]


# --- Écriture -------------------------------------------------------------------------------

def write_wav16(path: Path | str, x: np.ndarray, sr: int = SAMPLE_RATE, seed: int = 0) -> None:
    """Écrit un WAV PCM 16 bits, avec tramage TPDF (graine fixe : fichier reproductible)."""
    xx = x if x.ndim == 2 else x[:, None]
    rng = np.random.default_rng(seed)
    lsb = 1.0 / 32768.0
    dither = (rng.random(xx.shape) - rng.random(xx.shape)) * lsb
    q = np.clip(np.round((xx + dither) * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(xx.shape[1])
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(q.tobytes())


def write_ogg(path: Path | str, x: np.ndarray, sr: int = SAMPLE_RATE, quality: int = 6) -> None:
    """Encode en Ogg Vorbis (ffmpeg + libvorbis) depuis un float32 brut."""
    xx = x if x.ndim == 2 else x[:, None]
    cmd = [ffmpeg_exe(), "-v", "error", "-y", "-f", "f32le", "-ar", str(sr), "-ac", str(xx.shape[1]),
           "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1",
           # flux identique d'une fabrication à l'autre (pas de numéro de série aléatoire)
           "-fflags", "+bitexact", "-flags:a", "+bitexact", "-serial_offset", "16", str(path)]
    subprocess.run(cmd, input=xx.astype("<f4").tobytes(), check=True)


# --- Spectrogramme ----------------------------------------------------------------------------

def spectrogram_png(x: np.ndarray, path: Path | str, title: str, sr: int = SAMPLE_RATE,
                    width: int = 900, height: int = 320) -> None:
    """Forme d'onde (en haut) et spectrogramme log-fréquence 50 Hz–20 kHz (en bas), en PNG."""
    from PIL import Image, ImageDraw

    m = to_mono(x)
    n_fft = 1024
    hop = max(64, len(m) // width)
    if len(m) < n_fft:
        m = np.concatenate([m, np.zeros(n_fft - len(m))])
    frames = np.lib.stride_tricks.sliding_window_view(m, n_fft)[::hop] * np.hanning(n_fft)
    mag = np.abs(np.fft.rfft(frames, axis=1))
    sdb = 20.0 * np.log10(mag + 1e-9)
    sdb = np.clip((sdb - (sdb.max() - 80.0)) / 80.0, 0.0, 1.0)
    freqs = np.fft.rfftfreq(n_fft, 1.0 / sr)
    spec_h = height - 110
    rows = np.geomspace(50.0, 20000.0, spec_h)[::-1]
    idx = np.clip(np.searchsorted(freqs, rows), 0, len(freqs) - 1)
    img_s = sdb[:, idx].T
    cols = np.linspace(0, img_s.shape[1] - 1, width).astype(int)
    img_s = img_s[:, cols]
    r = (np.clip(img_s * 3.0, 0, 1) * 255).astype(np.uint8)
    g = (np.clip(img_s * 3.0 - 1.0, 0, 1) * 255).astype(np.uint8)
    b = (np.clip(img_s * 3.0 - 2.0, 0, 1) * 255).astype(np.uint8) | (img_s * 120).astype(np.uint8)
    spec_img = Image.fromarray(np.dstack([r, g, b]), "RGB")
    img = Image.new("RGB", (width, height), (20, 20, 26))
    img.paste(spec_img, (0, 110))
    d = ImageDraw.Draw(img)
    d.text((4, 2), title, fill=(230, 230, 230))
    # forme d'onde, échelle linéaire, lignes à -3 dBFS
    wave_top, wave_h = 18, 88
    mid = wave_top + wave_h // 2
    seg = np.array_split(to_mono(x), width)
    for i, s in enumerate(seg):
        if len(s) == 0:
            continue
        lo, hi = float(s.min()), float(s.max())
        d.line([(i, mid - hi * wave_h / 2), (i, mid - lo * wave_h / 2)], fill=(120, 200, 140))
    lim = 10 ** (-3 / 20) * wave_h / 2
    d.line([(0, mid - lim), (width, mid - lim)], fill=(200, 80, 80))
    d.line([(0, mid + lim), (width, mid + lim)], fill=(200, 80, 80))
    for f in (100, 1000, 4000, 10000):
        y = 110 + int(np.searchsorted(-rows, -f))
        d.line([(0, y), (12, y)], fill=(255, 255, 255))
        d.text((14, y - 6), f"{f} Hz", fill=(255, 255, 255))
    dur = len(to_mono(x)) / sr
    d.text((width - 90, 2), f"{dur * 1000:.0f} ms", fill=(230, 230, 230))
    img.save(path)
