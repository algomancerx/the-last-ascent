#!/usr/bin/env python3
"""
Builds all Chapter 1 audio assets for The Last Ascent:
1. Extracts & seamlessly crossfade-loops the Lyria ambient track into OGG Vorbis.
2. Synthesizes organic twilight wind loop, distant eastern sea teaser, and 11 layered SFX WAVs.
"""
import math
import os
import subprocess
import wave
from pathlib import Path
import numpy as np

REPO = Path("/working_dir/c_438773081fe897d6/the-last-ascent")
LYRIA_SRC = Path("/working_dir/c_438773081fe897d6/user_uploaded_files/ttl=63d/tool_generated/silence_at_the_sacred_gate.mp4")

MUSIC_DIR = REPO / "assets/audio/music"
AMB_DIR = REPO / "assets/audio/ambience"
SFX_DIR = REPO / "assets/audio/sfx"

SR = 44100


def ensure_dirs():
    for d in (MUSIC_DIR, AMB_DIR, SFX_DIR):
        d.mkdir(parents=True, exist_ok=True)


def write_wav_mono(path: Path, samples: np.ndarray, sr: int = SR):
    samples = np.clip(samples, -0.98, 0.98)
    pcm = (samples * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def write_wav_stereo(path: Path, left: np.ndarray, right: np.ndarray, sr: int = SR):
    interleaved = np.empty(left.size + right.size, dtype=np.float32)
    interleaved[0::2] = np.clip(left, -0.98, 0.98)
    interleaved[1::2] = np.clip(right, -0.98, 0.98)
    pcm = (interleaved * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def wav_to_ogg(wav_path: Path, ogg_path: Path, quality: int = 5):
    subprocess.run(
        [
            "ffmpeg", "-y", "-loglevel", "error",
            "-i", str(wav_path),
            "-c:a", "libvorbis", "-q:a", str(quality),
            str(ogg_path),
        ],
        check=True,
    )
    wav_path.unlink(missing_ok=True)


def write_ogg_import(ogg_path: Path, loop: bool = True):
    rel = ogg_path.relative_to(REPO).as_posix()
    imp = ogg_path.with_suffix(".ogg.import")
    imp.write_text(
        f'[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n'
        f'[deps]\n\nsource_file="res://{rel}"\n\n'
        f'[params]\n\nloop={"true" if loop else "false"}\nloop_offset=0.0\nbpm=0.0\nbeat_count=0\nbar_beats=4\n',
        encoding="utf-8",
    )


def lowpass_1pole(x: np.ndarray, cutoff_hz: float, sr: int = SR) -> np.ndarray:
    rc = 1.0 / (2.0 * math.pi * max(cutoff_hz, 1.0))
    dt = 1.0 / sr
    alpha = dt / (rc + dt)
    out = np.empty_like(x)
    y = 0.0
    for i in range(len(x)):
        y += alpha * (x[i] - y)
        out[i] = y
    return out


def bandpass_simple(x: np.ndarray, low_hz: float, high_hz: float, sr: int = SR) -> np.ndarray:
    # Fast FFT bandpass for clean organic texture
    freqs = np.fft.rfftfreq(len(x), 1.0 / sr)
    spec = np.fft.rfft(x)
    mask = np.exp(-0.5 * ((freqs - (low_hz + high_hz) * 0.5) / max((high_hz - low_hz) * 0.45, 1.0)) ** 2)
    mask *= (freqs >= low_hz * 0.4).astype(np.float32)
    return np.fft.irfft(spec * mask, n=len(x)).astype(np.float32)


def build_music_loop():
    tmp_wav = MUSIC_DIR / "_tmp_lyria.wav"
    loop_wav = MUSIC_DIR / "_tmp_ch1_loop.wav"
    out_ogg = MUSIC_DIR / "ch1_hastinapura_loop.ogg"

    if LYRIA_SRC.exists():
        # Extract 44.1kHz stereo WAV from Lyria mp4
        subprocess.run(
            [
                "ffmpeg", "-y", "-loglevel", "error",
                "-i", str(LYRIA_SRC),
                "-vn", "-ac", "2", "-ar", str(SR),
                str(tmp_wav),
            ],
            check=True,
        )
        with wave.open(str(tmp_wav), "rb") as wf:
            raw = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        stereo = raw.reshape(-1, 2)
        # Trim first 1.2s and last 3.0s to sit cleanly inside the rich D-minor drone,
        # then apply a 4.0s equal-power crossfade tail-over-head for a 100% seamless loop
        start = int(1.2 * SR)
        end = max(start + int(30 * SR), len(stereo) - int(3.0 * SR))
        core = stereo[start:end]
        xfade = int(4.0 * SR)
        body = core[:-xfade].copy()
        tail = core[-xfade:]
        t = np.linspace(0.0, math.pi * 0.5, xfade, dtype=np.float32)[:, None]
        fade_in = np.sin(t)
        fade_out = np.cos(t)
        body[:xfade] = body[:xfade] * fade_in + tail * fade_out
        # Gentle peak normalization to -1.5 dBFS
        peak = np.max(np.abs(body)) + 1e-6
        body = body * (0.84 / peak)
        write_wav_stereo(loop_wav, body[:, 0], body[:, 1], SR)
        tmp_wav.unlink(missing_ok=True)
        wav_to_ogg(loop_wav, out_ogg, quality=5)
        write_ogg_import(out_ogg, loop=True)
        print(f"Built seamless music loop: {out_ogg} ({out_ogg.stat().st_size // 1024} KB, {len(body)/SR:.1f}s)")
    else:
        raise FileNotFoundError(f"Lyria source missing: {LYRIA_SRC}")


def build_ambience():
    rng = np.random.default_rng(42)

    # 1. Twilight wind loop (28s seamless stereo)
    dur = 28.0
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    white_l = rng.standard_normal(n).astype(np.float32)
    white_r = rng.standard_normal(n).astype(np.float32)
    # Spectral pink-ish shaping + two slow howling gusts
    wind_l = bandpass_simple(white_l, 90.0, 620.0) * (0.55 + 0.45 * np.sin(2 * math.pi * t / dur * 2.0))
    wind_r = bandpass_simple(white_r, 110.0, 680.0) * (0.55 + 0.45 * np.sin(2 * math.pi * t / dur * 2.0 + 1.1))
    airy_l = bandpass_simple(white_l, 700.0, 1800.0) * 0.14 * (0.5 + 0.5 * np.sin(2 * math.pi * t / dur * 3.0 + 0.5))
    airy_r = bandpass_simple(white_r, 750.0, 1900.0) * 0.14 * (0.5 + 0.5 * np.sin(2 * math.pi * t / dur * 3.0 + 2.0))
    wl = (wind_l + airy_l)
    wr = (wind_r + airy_r)
    peak = max(np.max(np.abs(wl)), np.max(np.abs(wr))) + 1e-6
    wl *= 0.38 / peak
    wr *= 0.38 / peak
    w_wav = AMB_DIR / "_tmp_wind.wav"
    w_ogg = AMB_DIR / "amb_twilight_wind.ogg"
    write_wav_stereo(w_wav, wl, wr)
    wav_to_ogg(w_wav, w_ogg, quality=4)
    write_ogg_import(w_ogg, loop=True)

    # 2. Eastern Sea teaser (12s gentle surf wash for Beat 4)
    dur_s = 12.0
    ns = int(dur_s * SR)
    ts = np.linspace(0, dur_s, ns, endpoint=False, dtype=np.float32)
    noise_s = rng.standard_normal(ns).astype(np.float32)
    surf = bandpass_simple(noise_s, 140.0, 1400.0)
    swell = (0.35 + 0.65 * (0.5 - 0.5 * np.cos(2 * math.pi * ts / 6.0)))
    env = np.minimum(1.0, ts / 2.0) * np.minimum(1.0, (dur_s - ts) / 2.0)
    surf_out = surf * swell * env
    surf_out *= 0.42 / (np.max(np.abs(surf_out)) + 1e-6)
    s_wav = AMB_DIR / "_tmp_sea.wav"
    s_ogg = AMB_DIR / "amb_eastern_sea_teaser.ogg"
    write_wav_stereo(s_wav, surf_out, surf_out * 0.96)
    wav_to_ogg(s_wav, s_ogg, quality=4)
    write_ogg_import(s_ogg, loop=False)
    print("Built ambience loops: amb_twilight_wind.ogg, amb_eastern_sea_teaser.ogg")


def build_sfx():
    rng = np.random.default_rng(108)

    # 1. Four stone footsteps (dry sandal/barefoot on weathered sandstone + subtle dust)
    for idx in range(1, 5):
        dur = 0.22
        n = int(dur * SR)
        t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
        noise = rng.standard_normal(n).astype(np.float32)
        body_f = 135.0 + idx * 14.0
        thump = np.sin(2 * math.pi * body_f * t * np.exp(-t * 14.0)) * np.exp(-t * 28.0) * 0.65
        grit = bandpass_simple(noise, 900.0 + idx * 120.0, 3200.0) * np.exp(-t * 24.0) * 0.55
        scuff = bandpass_simple(noise, 1800.0, 4800.0) * np.exp(-((t - 0.045) / 0.025) ** 2) * 0.22
        s = thump + grit + scuff
        s *= 0.68 / (np.max(np.abs(s)) + 1e-6)
        write_wav_mono(SFX_DIR / f"sfx_step_stone_0{idx}.wav", s)

    # 2. Dog paw taps (2 variations)
    for idx in range(1, 3):
        dur = 0.12
        n = int(dur * SR)
        t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
        noise = rng.standard_normal(n).astype(np.float32)
        tap = bandpass_simple(noise, 1400.0 + idx * 200.0, 4200.0) * np.exp(-t * 48.0)
        soft_pad = np.sin(2 * math.pi * (280.0 + idx * 35.0) * t) * np.exp(-t * 55.0) * 0.4
        s = tap + soft_pad
        s *= 0.45 / (np.max(np.abs(s)) + 1e-6)
        write_wav_mono(SFX_DIR / f"sfx_dog_paw_0{idx}.wav", s)

    # 3. Jump cloth rustle
    dur = 0.34
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    noise = rng.standard_normal(n).astype(np.float32)
    cloth = bandpass_simple(noise, 550.0, 2600.0) * np.sin(math.pi * np.clip(t / dur, 0, 1)) ** 1.4
    cloth *= 0.45 / (np.max(np.abs(cloth)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_jump_cloth.wav", cloth)

    # 4. Stone landing thud
    dur = 0.30
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    noise = rng.standard_normal(n).astype(np.float32)
    sub = np.sin(2 * math.pi * 88.0 * t * np.exp(-t * 8.0)) * np.exp(-t * 18.0)
    gravel = bandpass_simple(noise, 400.0, 2200.0) * np.exp(-t * 16.0) * 0.45
    s = sub + gravel
    s *= 0.78 / (np.max(np.abs(s)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_land_stone.wav", s)

    # 5. Resonant ancient Indian bronze temple bell (Ghanta) in D minor for Crown ritual
    dur = 4.6
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    # Inharmonic bronze bell partials anchored on D3 (146.83 Hz) and D4 (293.66 Hz)
    partials = [
        (146.83, 0.50, 0.65),
        (293.66, 0.85, 0.85),
        (349.23, 0.38, 1.05),   # F4 (minor third warmth)
        (440.00, 0.45, 1.15),   # A4 (fifth)
        (587.33, 0.32, 1.45),   # D5
        (884.00, 0.16, 2.20),   # shimmer
        (1182.0, 0.10, 3.00),
    ]
    bell = np.zeros(n, dtype=np.float32)
    for freq, amp, decay in partials:
        beat = 1.0 + 0.08 * np.sin(2 * math.pi * 2.1 * t)
        bell += amp * beat * np.sin(2 * math.pi * freq * t) * np.exp(-t * decay)
    strike = bandpass_simple(rng.standard_normal(n).astype(np.float32), 1800.0, 5200.0) * np.exp(-t * 65.0) * 0.35
    attack = np.minimum(1.0, t / 0.008)
    s = (bell + strike) * attack
    s *= 0.85 / (np.max(np.abs(s)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_crown_chime.wav", s)

    # 6. Diya relight (clay flint spark + soft warm flame whoosh + warm A4/D5 harmonic)
    dur = 1.9
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    noise = rng.standard_normal(n).astype(np.float32)
    spark = bandpass_simple(noise, 3200.0, 7500.0) * np.exp(-t * 50.0) * 0.5
    whoosh = bandpass_simple(noise, 260.0, 1200.0) * np.exp(-((t - 0.28) / 0.22) ** 2) * 0.65
    bloom = (
        0.35 * np.sin(2 * math.pi * 293.66 * t)
        + 0.25 * np.sin(2 * math.pi * 440.00 * t)
        + 0.15 * np.sin(2 * math.pi * 587.33 * t)
    ) * np.clip((t - 0.12) / 0.35, 0.0, 1.0) * np.exp(-np.maximum(0.0, t - 0.2) * 1.4)
    s = spark + whoosh + bloom
    s *= 0.80 / (np.max(np.abs(s)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_diya_relight.wav", s)

    # 7. Fallen sandstone lintel slide (1.65s gritty stone grind)
    dur = 1.65
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    noise = rng.standard_normal(n).astype(np.float32)
    env = np.minimum(1.0, t / 0.18) * np.minimum(1.0, (dur - t) / 0.25)
    rumble = bandpass_simple(noise, 70.0, 260.0) * 0.8
    scrape = bandpass_simple(noise, 480.0, 1650.0) * (0.65 + 0.35 * np.sin(2 * math.pi * 6.5 * t)) * 0.5
    s = (rumble + scrape) * env
    s *= 0.82 / (np.max(np.abs(s)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_stone_slide.wav", s)

    # 8. Soft beckoning dog bark (organic formant pulse)
    dur = 0.42
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    f0 = 310.0 * np.exp(-t * 2.2) + 120.0
    phase = np.cumsum(2 * math.pi * f0 / SR)
    glottal = np.tanh(2.2 * np.sin(phase) + 0.9 * np.sin(2 * phase))
    breath = rng.standard_normal(n).astype(np.float32) * 0.22
    bark = bandpass_simple(glottal + breath, 280.0, 1350.0) * np.exp(-((t - 0.09) / 0.075) ** 2)
    bark *= 0.65 / (np.max(np.abs(bark)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_dog_bark_soft.wav", bark)

    # 9. Distant soft dog whimper (for upper-ledge Beat 3 haste path)
    dur = 0.85
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    f0 = 560.0 - 160.0 * (t / dur) + 18.0 * np.sin(2 * math.pi * 6.0 * t)
    phase = np.cumsum(2 * math.pi * f0 / SR)
    tone = np.sin(phase) * 0.6 + np.sin(2 * phase) * 0.25 + rng.standard_normal(n).astype(np.float32) * 0.08
    whimper = bandpass_simple(tone, 380.0, 1100.0) * np.sin(math.pi * t / dur) ** 1.6
    whimper *= 0.42 / (np.max(np.abs(whimper)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_dog_whimper_far.wav", whimper)

    # 10. UI stone/wood tick & Begin harmonic swell
    dur = 0.09
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    tick = np.sin(2 * math.pi * 620.0 * t) * np.exp(-t * 55.0) * 0.5 + bandpass_simple(rng.standard_normal(n).astype(np.float32), 1200, 3500) * np.exp(-t * 70.0) * 0.35
    tick *= 0.5 / (np.max(np.abs(tick)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_ui_tick.wav", tick)

    dur = 2.2
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
    swell_env = np.sin(math.pi * np.clip(t / dur, 0, 1)) ** 1.5
    swell = (
        0.45 * np.sin(2 * math.pi * 146.83 * t)
        + 0.35 * np.sin(2 * math.pi * 220.00 * t)
        + 0.28 * np.sin(2 * math.pi * 293.66 * t)
        + 0.16 * np.sin(2 * math.pi * 440.00 * t)
    ) * swell_env
    swell *= 0.65 / (np.max(np.abs(swell)) + 1e-6)
    write_wav_mono(SFX_DIR / "sfx_ui_begin_swell.wav", swell)
    print("Built all 13 SFX WAVs in", SFX_DIR)


if __name__ == "__main__":
    ensure_dirs()
    build_music_loop()
    build_ambience()
    build_sfx()
    print("AUDIO PIPELINE COMPLETE.")
