#!/usr/bin/env python3
"""
Synthesize rich STEREO (2-channel) reverb-washed raga music loops, layered stereo biome ambience,
and biome + surface-specific SFX WAVs for Chapters 2-6 of The Last Ascent.
"""
import math
import subprocess
import wave
from pathlib import Path
import numpy as np

SAMPLE_RATE = 44100
AUDIO_ROOT = Path("/working_dir/c_438773081fe897d6/the-last-ascent/assets/audio")


def ensure(d: Path):
    d.mkdir(parents=True, exist_ok=True)
    return d


def apply_stereo_reverb(mono: np.ndarray, wet: float = 0.36) -> np.ndarray:
    """Fast Schroeder-style multi-tap stereo delay network for warm atmospheric depth."""
    n = len(mono)
    left = mono.copy()
    right = mono.copy()
    taps_l = [(int(0.037 * SAMPLE_RATE), 0.42), (int(0.089 * SAMPLE_RATE), 0.30), (int(0.173 * SAMPLE_RATE), 0.20), (int(0.291 * SAMPLE_RATE), 0.13)]
    taps_r = [(int(0.043 * SAMPLE_RATE), 0.40), (int(0.101 * SAMPLE_RATE), 0.28), (int(0.197 * SAMPLE_RATE), 0.19), (int(0.317 * SAMPLE_RATE), 0.12)]
    rev_l = np.zeros(n, dtype=np.float64)
    rev_r = np.zeros(n, dtype=np.float64)
    for d, g in taps_l:
        if d < n:
            rev_l[d:] += mono[:-d] * g
    for d, g in taps_r:
        if d < n:
            rev_r[d:] += mono[:-d] * g
    # Soften reverb tail slightly
    rev_l = np.convolve(rev_l, np.ones(11) / 11.0, mode="same")
    rev_r = np.convolve(rev_r, np.ones(11) / 11.0, mode="same")
    left = left * (1.0 - wet * 0.4) + rev_l * wet
    right = right * (1.0 - wet * 0.4) + rev_r * wet
    return np.stack([left, right], axis=1)


def write_wav_stereo(path: Path, stereo: np.ndarray):
    pcm = np.clip(stereo, -0.95, 0.95)
    pcm16 = (pcm * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm16.tobytes())


def write_wav_mono(path: Path, data: np.ndarray):
    pcm = np.clip(data, -0.95, 0.95)
    pcm16 = (pcm * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm16.tobytes())


def wav_to_ogg(wav_path: Path, ogg_path: Path, bitrate: str = "128k"):
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", str(wav_path), "-c:a", "libvorbis", "-b:a", bitrate, str(ogg_path)],
        check=True,
    )
    wav_path.unlink(missing_ok=True)


def make_raga_loop(out_ogg: Path, root_hz: float, scale_ratios, duration: float, seed: int, brightness: float = 0.5):
    rng = np.random.default_rng(seed)
    n = int(duration * SAMPLE_RATE)
    t = np.linspace(0.0, duration, n, endpoint=False)
    sig = np.zeros(n, dtype=np.float64)

    # Rich tanpura + bowed sarangi harmonic bed (slightly detuned chorus pairs)
    for freq, amp, lfo_f in [
        (root_hz * 0.5, 0.14, 0.08),
        (root_hz, 0.22, 0.13),
        (root_hz * 1.003, 0.10, 0.17),
        (root_hz * 1.5, 0.14, 0.11),
        (root_hz * 2.0, 0.07, 0.09),
    ]:
        swell = 0.68 + 0.32 * np.sin(2.0 * math.pi * lfo_f * t)
        tone = np.sin(2.0 * math.pi * freq * t) + 0.28 * brightness * np.sin(4.0 * math.pi * freq * t) + 0.10 * brightness * np.sin(6.0 * math.pi * freq * t)
        sig += tone * swell * amp

    # Expressive bansuri phrases with gentle meend (pitch glide) & breath
    cursor = 2.0
    prev_ratio = scale_ratios[0]
    while cursor < duration - 5.0:
        ratio = float(rng.choice(scale_ratios))
        f0 = root_hz * 2.0 * prev_ratio
        f1 = root_hz * 2.0 * ratio
        prev_ratio = ratio
        note_len = float(rng.uniform(2.8, 5.6))
        s_i = int(cursor * SAMPLE_RATE)
        e_i = min(n, s_i + int(note_len * SAMPLE_RATE))
        ln = e_i - s_i
        lt = np.linspace(0.0, ln / SAMPLE_RATE, ln, endpoint=False)
        env = np.sin(math.pi * lt / (ln / SAMPLE_RATE)) ** 1.35
        glide = f0 + (f1 - f0) * np.minimum(1.0, lt / 0.28)
        vibrato = 1.0 + 0.0045 * np.sin(2.0 * math.pi * 4.4 * lt) * np.minimum(1.0, lt / 0.6)
        phase = np.cumsum(2.0 * math.pi * glide * vibrato / SAMPLE_RATE)
        flute = np.sin(phase) + 0.20 * brightness * np.sin(2.0 * phase)
        breath = rng.normal(0.0, 0.012, ln) * env
        sig[s_i:e_i] += (flute * env * 0.22) + breath
        cursor += note_len + float(rng.uniform(1.1, 2.8))

    stereo = apply_stereo_reverb(sig, wet=0.44)
    # Seamless loop crossfade
    xf = int(2.0 * SAMPLE_RATE)
    w = np.linspace(0.0, 1.0, xf)[:, None]
    stereo[:xf] = stereo[:xf] * w + stereo[-xf:] * (1.0 - w)
    stereo = stereo[:-xf]
    peak = np.max(np.abs(stereo)) + 1e-6
    stereo = (stereo / peak) * 0.64

    tmp = out_ogg.with_suffix(".wav")
    write_wav_stereo(tmp, stereo)
    wav_to_ogg(tmp, out_ogg, "128k")


def make_ambience_loop(out_ogg: Path, duration: float, mode: str, seed: int):
    rng = np.random.default_rng(seed)
    n = int(duration * SAMPLE_RATE)
    t = np.linspace(0.0, duration, n, endpoint=False)
    n_l = rng.normal(0.0, 1.0, n)
    n_r = rng.normal(0.0, 1.0, n)

    def smooth_band(arr, win):
        k = np.ones(win) / float(win)
        return np.convolve(arr, k, mode="same")

    if mode == "rain":
        # High rain hiss + low river roar + subtle distant thunder swell
        low_l = smooth_band(n_l, 85) * 0.65
        low_r = smooth_band(n_r, 85) * 0.65
        hi_l = smooth_band(n_l, 7) * 0.28
        hi_r = smooth_band(n_r, 7) * 0.28
        thunder = np.sin(2.0 * math.pi * 46.0 * t) * (np.maximum(0.0, np.sin(2.0 * math.pi * 0.06 * t)) ** 6) * 0.14
        left = low_l + hi_l + thunder
        right = low_r + hi_r + thunder * 0.85
    elif mode == "sea":
        surf = 0.45 + 0.55 * (0.5 + 0.5 * np.sin(2.0 * math.pi * 0.11 * t))
        left = smooth_band(n_l, 60) * surf + smooth_band(n_l, 14) * surf * 0.22
        right = smooth_band(n_r, 64) * surf + smooth_band(n_r, 15) * surf * 0.22
    elif mode == "blizzard":
        gust = 0.38 + 0.62 * (0.5 + 0.5 * np.sin(2.0 * math.pi * 0.095 * t))
        whistle = np.sin(2.0 * math.pi * (420.0 + 75.0 * np.sin(2.0 * math.pi * 0.14 * t)) * t) * gust * 0.045
        left = smooth_band(n_l, 22) * gust + whistle
        right = smooth_band(n_r, 25) * gust + whistle * 0.85
    elif mode == "altitude":
        shimmer = 0.6 + 0.4 * np.sin(2.0 * math.pi * 0.08 * t)
        left = smooth_band(n_l, 42) * shimmer
        right = smooth_band(n_r, 46) * shimmer
    else: # stillness
        air = 0.5 + 0.25 * np.sin(2.0 * math.pi * 0.06 * t)
        left = smooth_band(n_l, 110) * air
        right = smooth_band(n_r, 115) * air

    stereo = np.stack([left, right], axis=1)
    xf = int(1.5 * SAMPLE_RATE)
    w = np.linspace(0.0, 1.0, xf)[:, None]
    stereo[:xf] = stereo[:xf] * w + stereo[-xf:] * (1.0 - w)
    stereo = stereo[:-xf]
    peak = np.max(np.abs(stereo)) + 1e-6
    stereo = (stereo / peak) * 0.44
    tmp = out_ogg.with_suffix(".wav")
    write_wav_stereo(tmp, stereo)
    wav_to_ogg(tmp, out_ogg, "112k")


def make_sfx(sfx_dir: Path):
    rng = np.random.default_rng(777)

    def tone_decay(freqs, dur, decay=2.8, noise_amp=0.0):
        n = int(dur * SAMPLE_RATE)
        t = np.linspace(0.0, dur, n, endpoint=False)
        env = np.exp(-decay * t) * np.minimum(1.0, t / 0.012)
        sig = np.zeros(n)
        for f, a in freqs:
            sig += a * np.sin(2.0 * math.pi * f * t)
        if noise_amp > 0:
            sig += noise_amp * rng.normal(0, 1, n)
        sig *= env
        return sig / (np.max(np.abs(sig)) + 1e-6) * 0.72

    write_wav_mono(sfx_dir / "sfx_conch_bell.wav", tone_decay([(293.66, 0.7), (587.33, 0.35), (880.0, 0.18)], 2.4, 1.4))
    write_wav_mono(sfx_dir / "sfx_geyser_whoosh.wav", tone_decay([(92.0, 0.3), (145.0, 0.2)], 1.2, 1.8, noise_amp=0.45))
    write_wav_mono(sfx_dir / "sfx_water_splash.wav", tone_decay([(180.0, 0.22)], 0.65, 5.2, noise_amp=0.55))
    write_wav_mono(sfx_dir / "sfx_slate_crack.wav", tone_decay([(120.0, 0.35), (340.0, 0.18)], 0.45, 7.5, noise_amp=0.42))
    write_wav_mono(sfx_dir / "sfx_mirage_ping.wav", tone_decay([(783.99, 0.65), (1174.66, 0.35)], 1.8, 1.9))
    write_wav_mono(sfx_dir / "sfx_boulder_rumble.wav", tone_decay([(58.0, 0.75), (84.0, 0.45)], 1.9, 1.1, noise_amp=0.35))
    write_wav_mono(sfx_dir / "sfx_brazier_ignite.wav", tone_decay([(220.0, 0.25), (440.0, 0.18)], 1.1, 2.4, noise_amp=0.45))
    write_wav_mono(sfx_dir / "sfx_chariot_gong.wav", tone_decay([(110.0, 0.8), (165.0, 0.45), (330.0, 0.25)], 3.4, 0.9))
    write_wav_mono(sfx_dir / "sfx_cloud_chime.wav", tone_decay([(523.25, 0.55), (783.99, 0.32), (1046.5, 0.22)], 1.6, 2.0))
    write_wav_mono(sfx_dir / "sfx_naraka_drone.wav", tone_decay([(55.0, 0.85), (57.5, 0.42), (82.4, 0.30)], 3.2, 0.55, noise_amp=0.12))
    write_wav_mono(sfx_dir / "sfx_dawn_chord.wav", tone_decay([(261.63, 0.55), (329.63, 0.42), (392.0, 0.48), (587.33, 0.35)], 4.2, 0.70))
    write_wav_mono(sfx_dir / "sfx_shrine_whisper.wav", tone_decay([(440.0, 0.45), (659.25, 0.28)], 2.4, 1.4, noise_amp=0.06))
    # Surface-specific footsteps
    write_wav_mono(sfx_dir / "sfx_step_mud.wav", tone_decay([(95.0, 0.38), (140.0, 0.22)], 0.22, 14.0, noise_amp=0.48))
    write_wav_mono(sfx_dir / "sfx_step_ice.wav", tone_decay([(1480.0, 0.32), (2420.0, 0.18)], 0.16, 22.0, noise_amp=0.28))
    write_wav_mono(sfx_dir / "sfx_step_water.wav", tone_decay([(310.0, 0.20)], 0.26, 11.0, noise_amp=0.58))
    write_wav_mono(sfx_dir / "sfx_step_cloud.wav", tone_decay([(523.25, 0.26), (783.99, 0.14)], 0.32, 8.5, noise_amp=0.10))


if __name__ == "__main__":
    m_dir = ensure(AUDIO_ROOT / "music")
    a_dir = ensure(AUDIO_ROOT / "ambience")
    s_dir = ensure(AUDIO_ROOT / "sfx")

    make_raga_loop(m_dir / "ch2_lauhitya_loop.ogg", 130.81, [1.0, 1.125, 1.2, 1.333, 1.5, 1.667, 1.8], 42.0, 202, 0.45)
    make_raga_loop(m_dir / "ch3_dwaraka_loop.ogg", 138.59, [1.0, 1.125, 1.2, 1.333, 1.5, 1.6, 1.8], 42.0, 303, 0.58)
    make_raga_loop(m_dir / "ch4_himavat_loop.ogg", 146.83, [1.0, 1.125, 1.25, 1.5, 1.667, 2.0], 42.0, 404, 0.42)
    make_raga_loop(m_dir / "ch5_meru_loop.ogg", 138.59, [1.0, 1.067, 1.2, 1.333, 1.5, 1.6, 1.8], 42.0, 505, 0.65)
    make_raga_loop(m_dir / "ch6_svarga_loop.ogg", 164.81, [1.0, 1.125, 1.25, 1.406, 1.5, 1.688, 1.875], 42.0, 606, 0.75)

    make_ambience_loop(a_dir / "amb_monsoon_river.ogg", 22.0, "rain", 212)
    make_ambience_loop(a_dir / "amb_sea_vault.ogg", 22.0, "sea", 313)
    make_ambience_loop(a_dir / "amb_blizzard_wind.ogg", 22.0, "blizzard", 414)
    make_ambience_loop(a_dir / "amb_meru_altitude.ogg", 22.0, "altitude", 515)
    make_ambience_loop(a_dir / "amb_svarga_stillness.ogg", 22.0, "stillness", 616)

    make_sfx(s_dir)
    print("Generated stereo reverb raga loops, layered stereo ambience, and surface footsteps!")
