"""Measures sounds and draws them, because nobody here can hear them.

    python measure.py OUT.png a.wav b.wav [--title=...] [--names=A,B] [--seconds=1.2] [--cols=2]
"""
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")  # Draws straight to a file, so no window can open.
import matplotlib.pyplot as plt
import numpy as np
import soundfile as sf
from scipy import signal

BANDS = [(20, 60), (60, 120), (120, 250), (250, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 16000)]


def quieter(folder):
    """What a recorded match is worth today. The whole mix went down by 3 dB on 25 December, after some were made."""
    return 10 ** (-3 / 20) if (Path(folder).parent / "3dB-louder").exists() else 1.0


def load(path):
    data, rate = sf.read(str(path), always_2d=True)
    return rate, data


def db(x):
    return 20 * np.log10(np.maximum(np.abs(x), 1e-7))


def weighted(data, rate):
    """BS.1770 K-weighting, worked out for whatever rate the file uses."""
    def biquad(b, a):
        return signal.lfilter(b, a, data, axis=0)
    f0, g, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k = np.tan(np.pi * f0 / rate); vh = 10 ** (g / 20); vb = vh ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    data = biquad([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
                  [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0])
    f0, q = 38.13547087602444, 0.5003270373238773
    k = np.tan(np.pi * f0 / rate); a0 = 1 + k / q + k * k
    return biquad([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0])


def curve(data, rate, window=0.1, hop=0.005):
    """Loudness over time. Returns times (window centres) and LUFS."""
    if data.shape[1] == 1:
        data = np.repeat(data, 2, axis=1)
    power = (weighted(data, rate) ** 2).sum(axis=1)
    n, step = int(window * rate), max(1, int(hop * rate))
    total = np.concatenate([[0], np.cumsum(np.concatenate([power, np.zeros(n)]))])
    starts = np.arange(0, len(power), step)
    ends = starts
    begins = np.maximum(0, starts - n)
    return ends / rate, -0.691 + 10 * np.log10((total[ends] - total[begins]) / n + 1e-12)


def loud(data, rate, window=0.1):
    return float(curve(data, rate, window, 0.002)[1].max())


def integrated(data, rate):
    """Whole-programme loudness with the standard's two gates."""
    _, m = curve(data, rate, 0.4, 0.1)
    m = m[m > -70]
    if not len(m):
        return -99.0
    mean = lambda v: 10 * np.log10(np.mean(10 ** (v / 10)))
    return float(mean(m[m > mean(m) - 10]))


def small(data, rate, cutoff=250):
    """Roughly what a laptop speaker lets through."""
    return signal.sosfilt(signal.butter(4, cutoff, "high", fs=rate, output="sos"), data, axis=0)


def envelope(data, rate, window=0.001):
    n = max(1, int(window * rate))
    power = (data ** 2).mean(axis=1)
    return np.sqrt(np.convolve(power, np.ones(n) / n)[: len(power)])


def facts(data, rate):
    env = envelope(data, rate)
    top = env.max()
    peak = int(env.argmax())
    start = int(np.argmax(env > top * 0.1))
    ready = int(np.argmax(env > top * 0.9))
    slow = db(envelope(data, rate, 0.02))
    at = int(slow.argmax())
    def until(drop):
        below = np.nonzero(slow[at:] < slow[at] - drop)[0]
        # The last moment it was still above the line, so a late splash counts.
        above = np.nonzero(slow[at:] >= slow[at] - drop)[0]
        return (above[-1] / rate) if len(above) and len(below) else (len(slow) - at) / rate
    spectrum = np.abs(np.fft.rfft(data.sum(axis=1) / data.shape[1])) ** 2
    freqs = np.fft.rfftfreq(len(data), 1 / rate)
    whole = spectrum[(freqs > 20) & (freqs < 16000)].sum() + 1e-20
    share = [spectrum[(freqs >= a) & (freqs < b)].sum() / whole for a, b in BANDS]
    full, thin = loud(data, rate), loud(small(data, rate), rate)
    return {
        "attack_ms": (ready - start) / rate * 1000, "peak_ms": (peak - start) / rate * 1000,
        "fall20_ms": until(20) * 1000, "fall40_ms": until(40) * 1000,
        "loud": full, "small": thin, "lost": full - thin, "peak": float(db(np.abs(data).max())),
        "clipped": int((np.abs(data) >= 0.999).sum()), "bands": share,
        "centroid": float((freqs * spectrum).sum() / (spectrum.sum() + 1e-20)),
    }


def spectrogram(ax, data, rate, seconds=None, floor=-75, start=0.0, top=None):
    mono = data.mean(axis=1)
    if seconds:
        mono = mono[int(start * rate): int((start + seconds) * rate)]
        mono = np.pad(mono, (0, max(0, int(seconds * rate) - len(mono))))
    size = 2048
    f, t, power = signal.spectrogram(np.pad(mono, (size // 2, size // 2)), rate, "hann", size, size - 160, scaling="spectrum", mode="psd")
    level = 10 * np.log10(power + 1e-14)
    ax.pcolormesh(t - size / 2 / rate, f[1:], level[1:], cmap="magma", vmin=floor + (top or -12), vmax=(top or -12), shading="nearest", rasterized=True)
    ax.set_yscale("log"); ax.set_ylim(40, 16000)
    ax.set_yticks([50, 100, 250, 500, 1000, 2000, 4000, 8000]); ax.set_yticklabels(["50", "100", "250", "500", "1k", "2k", "4k", "8k"])
    ax.minorticks_off()


def describe(name, f):
    low, mid, high = sum(f["bands"][:3]), sum(f["bands"][3:6]), sum(f["bands"][6:])
    return (f"{name}\nattack {f['attack_ms']:.1f} ms, -20 dB after {f['fall20_ms']:.0f} ms, -40 dB after {f['fall40_ms']:.0f} ms\n"
            f"{f['loud']:.1f} LUFS (100 ms), {f['small']:.1f} on small speakers (>250 Hz), peak {f['peak']:.1f} dB, clipped {f['clipped']}\n"
            f"energy <250 Hz {low:.0%}, 250-2k {mid:.0%}, >2k {high:.0%}")


def sheet(out, items, title="", seconds=None, cols=1, floor=-75):
    """One waveform and one spectrogram for each (name, data, rate)."""
    rows = -(-len(items) // cols)
    fig, axes = plt.subplots(rows * 2, cols, figsize=(8.2 * cols, 4.1 * rows + 0.3), squeeze=False,
                             gridspec_kw={"height_ratios": [1, 2.4] * rows}, layout="constrained")
    for ax in axes.flat:
        ax.set_visible(False)
    for i, (name, data, rate) in enumerate(items):
        r, c = divmod(i, cols)
        wave, spec = axes[r * 2][c], axes[r * 2 + 1][c]
        wave.set_visible(True); spec.set_visible(True)
        span = seconds or len(data) / rate
        t = np.arange(len(data)) / rate
        for ch, color in zip(range(data.shape[1]), ["#0b7285", "#e8590c"]):
            wave.plot(t, data[:, ch], lw=0.5, color=color, alpha=0.8)
        wave.set_xlim(0, span); wave.set_ylim(-1.02, 1.02); wave.set_xticks([])
        wave.set_title(describe(name, facts(data, rate)), fontsize=8.5, loc="left", family="monospace")
        spectrogram(spec, data, rate, span, floor)
        spec.set_xlabel("seconds", fontsize=8); spec.set_xlim(0, span)
        spec.tick_params(labelsize=7); wave.tick_params(labelsize=7)
    if title:
        fig.suptitle(title, fontsize=11)
    fig.savefig(out, dpi=100)
    plt.close(fig)


if __name__ == "__main__":
    flags = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
    paths = [Path(a) for a in sys.argv[1:] if not a.startswith("--")]
    names = flags.get("names", "").split(",") if flags.get("names") else [p.stem for p in paths[1:]]
    items = []
    for name, path in zip(names, paths[1:]):
        rate, data = load(path)
        items.append((name, data, rate))
        f = facts(data, rate)
        print(describe(name, f).replace("\n", " | "))
    sheet(paths[0], items, flags.get("title", ""), float(flags["seconds"]) if "seconds" in flags else None, int(flags.get("cols", 2)))
