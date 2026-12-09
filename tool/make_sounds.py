"""Yelpaze ses efektlerini sentezler (harici dosya/lisans gerekmez).

Kullanım:  python tool/make_sounds.py <çıktı_klasörü>
Her ses 44.1 kHz, mono, 16-bit WAV olarak yazılır.

Oyuna giren adaylar (çıktı adı -> assets/sounds adı):
  turn_swipe -> turn.wav, win_fanfare -> win.wav; diğerleri aynı adla.
  tap.wav bu script'ten değil: eSports Arena Tycoon'un ses/tik.wav dosyası.
Çıktı doğrudan assets/sounds'a yazılmaz; seçilenler elle kopyalanır.
"""
import os
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(7)


# ---------- temel yapı taşları ----------
def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env(dur, attack=0.004, decay=0.15, hold=0.0):
    """Hızlı atak + üstel sönüm."""
    t = t_axis(dur)
    e = np.where(t < attack, t / max(attack, 1e-6), 1.0)
    after = np.clip(t - attack - hold, 0, None)
    e = e * np.exp(-after / max(decay, 1e-6))
    # son 5 ms'de sıfıra in (tık sesi olmasın)
    n = min(len(e), int(SR * 0.005))
    if n:
        e[-n:] *= np.linspace(1, 0, n)
    return e


def osc(freq, dur, wave_="sine", glide_to=None, glide_time=None):
    t = t_axis(dur)
    if glide_to is None:
        f = np.full_like(t, float(freq))
    else:
        gt = glide_time or dur
        k = np.clip(t / gt, 0, 1)
        f = freq * (glide_to / freq) ** k  # üstel kayma
    ph = 2 * np.pi * np.cumsum(f) / SR
    if wave_ == "sine":
        return np.sin(ph)
    if wave_ == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if wave_ == "soft":  # sinüs + biraz harmonik = sıcak ton
        return np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    raise ValueError(wave_)


def bell(freq, dur, decay=0.35, amp=1.0):
    """Cam/marimba arası, modern 'ding'."""
    t = t_axis(dur)
    s = (
        np.sin(2 * np.pi * freq * t) * np.exp(-t / decay)
        + 0.45 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / (decay * 0.5))
        + 0.18 * np.sin(2 * np.pi * freq * 3.01 * t) * np.exp(-t / (decay * 0.3))
    )
    return amp * s * env(dur, attack=0.002, decay=10)


def svf_bandpass(x, f_start, f_end, q=1.2):
    """Frekansı zamanla kayan durum-değişkenli bant geçiren filtre."""
    n = len(x)
    fc = f_start * (f_end / f_start) ** (np.arange(n) / max(n - 1, 1))
    out = np.zeros(n)
    low = band = 0.0
    damp = 1.0 / q
    for i in range(n):
        f = 2 * np.sin(np.pi * fc[i] / SR)
        high = x[i] - low - damp * band
        band += f * high
        low += f * band
        out[i] = band
    return out


def lowpass(x, fc):
    a = np.exp(-2 * np.pi * fc / SR)
    out = np.zeros_like(x)
    y = 0.0
    for i, v in enumerate(x):
        y = (1 - a) * v + a * y
        out[i] = y
    return out


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def reverb(x, size=0.6, mix=0.22):
    """Küçük, parlak oda yankısı (FFT konvolüsyonu)."""
    n_ir = int(SR * size)
    t = np.arange(n_ir) / SR
    ir = rng.standard_normal(n_ir) * np.exp(-t / (size / 5))
    ir = lowpass(ir, 6000)
    ir /= np.sqrt(np.sum(ir**2)) + 1e-9
    n = len(x) + n_ir
    wet = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    dry = np.concatenate([x, np.zeros(n_ir)])
    out = dry * (1 - mix) + wet * mix * 3
    # sondaki sessizliği kırp
    thresh = np.max(np.abs(out)) * 0.002
    idx = np.nonzero(np.abs(out) > thresh)[0]
    return out[: idx[-1] + 1] if len(idx) else out


def place(buf, sig, at):
    i = int(SR * at)
    end = min(len(buf), i + len(sig))
    buf[i:end] += sig[: end - i]
    return buf


def canvas(dur):
    return np.zeros(int(SR * dur))


def note(name):
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    base = names[name[0]]
    acc = 1 if "#" in name else (-1 if "b" in name[1:-1] else 0)
    octave = int(name[-1])
    return 440 * 2 ** ((base + acc + (octave - 4) * 12) / 12)


def finish(x, peak=0.85):
    x = x - np.mean(x)
    m = np.max(np.abs(x)) or 1
    x = x / m * peak
    n = min(len(x), int(SR * 0.004))
    x[-n:] *= np.linspace(1, 0, n)
    return x


# ---------- sesler ----------
def s_tap():
    d = 0.09
    body = osc(780, d, "sine", glide_to=520, glide_time=0.05) * env(d, 0.002, 0.03)
    click = svf_bandpass(noise(d), 4000, 4000, 2) * env(d, 0.0005, 0.004)
    return finish(body + 0.35 * click, 0.7)


def s_tick():
    d = 0.05
    s = osc(1650, d, "sine", glide_to=1450) * env(d, 0.001, 0.012)
    return finish(s, 0.45)


def s_dial():
    d = 0.03
    c = svf_bandpass(noise(d), 3200, 2600, 3) * env(d, 0.0005, 0.004)
    s = osc(2400, d) * env(d, 0.0005, 0.006)
    return finish(c + 0.5 * s, 0.35)


def s_fan_open():
    d = 0.55
    w = svf_bandpass(noise(d), 350, 3200, 1.4)
    shape = np.sin(np.pi * np.clip(t_axis(d) / d, 0, 1)) ** 1.5
    w *= shape
    shimmer = canvas(d)
    for i, n in enumerate(["G5", "B5", "D6"]):
        place(shimmer, bell(note(n), 0.35, 0.15, 0.25), 0.18 + i * 0.06)
    return finish(reverb(w + shimmer, 0.4, 0.2), 0.7)


def s_fan_close():
    d = 0.42
    w = svf_bandpass(noise(d), 2800, 300, 1.4)
    shape = np.sin(np.pi * np.clip(t_axis(d) / d, 0, 1)) ** 1.2 * np.linspace(1, 0.6, int(SR * d))
    w *= shape
    thud = osc(170, 0.15, "sine", glide_to=90) * env(0.15, 0.002, 0.04)
    out = canvas(0.5)
    place(out, w, 0)
    place(out, 0.9 * thud, 0.34)
    return finish(out, 0.65)


def s_lock():
    out = canvas(0.35)
    for at, f in [(0, 2600), (0.055, 1900)]:
        c = svf_bandpass(noise(0.04), f, f, 4) * env(0.04, 0.0005, 0.006)
        place(out, c, at)
    thump = osc(140, 0.25, "soft", glide_to=70, glide_time=0.12) * env(0.25, 0.002, 0.07)
    place(out, 1.1 * thump, 0.055)
    return finish(reverb(out, 0.25, 0.12), 0.8)


def s_reveal():
    # 0-1.3 s: gerilim yükselir, perde açılırken süpürme
    d = 1.35
    out = canvas(d)
    t = t_axis(d)
    rise = osc(110, d, "soft", glide_to=440, glide_time=d) * (t / d) ** 2 * 0.35
    out += rise * env(d, 0.3, 10)
    sw = svf_bandpass(noise(d), 200, 5000, 1.0) * (t / d) ** 2.5
    out += 0.8 * sw
    # hızlanan tıkırtılar (davul rulosu hissi)
    at, gap = 0.0, 0.14
    while at < d - 0.05:
        c = svf_bandpass(noise(0.03), 1800, 1800, 3) * env(0.03, 0.0005, 0.006)
        place(out, 0.5 * c, at)
        at += gap
        gap = max(0.035, gap * 0.86)
    return finish(reverb(out, 0.5, 0.18), 0.75)


def arp(notes, step, tail, decay=0.4, chord_at=None, chord_amp=0.5):
    total = step * len(notes) + tail
    out = canvas(total)
    for i, n in enumerate(notes):
        place(out, bell(note(n), tail + 0.2, decay), i * step)
    if chord_at is not None:
        for n in notes[-3:]:
            place(out, bell(note(n), tail, decay * 1.6, chord_amp), chord_at)
    return out


def sparkle(dur, count, lo=2500, hi=6000, amp=0.12):
    out = canvas(dur)
    for _ in range(count):
        f = rng.uniform(lo, hi)
        place(out, bell(f, 0.2, 0.05, amp), rng.uniform(0, dur - 0.2))
    return out


def s_score_2():
    return finish(reverb(arp(["E5", "A5"], 0.09, 0.45, 0.3), 0.6, 0.22), 0.7)


def s_score_3():
    return finish(reverb(arp(["E5", "A5", "C#6"], 0.08, 0.55, 0.35), 0.7, 0.24), 0.75)


def s_score_4():
    a = arp(["A4", "C#5", "E5", "A5", "C#6", "E6"], 0.06, 0.9, 0.45, chord_at=0.36, chord_amp=0.45)
    s = sparkle(len(a) / SR, 14, amp=0.1)
    return finish(reverb(a + s, 0.9, 0.28), 0.85)


def s_miss():
    d = 0.6
    out = canvas(d)
    for at, f0, f1 in [(0, 330, 300), (0.16, 262, 196)]:
        dd = 0.42 if at else 0.18
        t = t_axis(dd)
        vib = 1 + 0.012 * np.sin(2 * np.pi * 6 * t)
        tone = osc(f0, dd, "tri", glide_to=f1, glide_time=dd) * vib
        place(out, tone * env(dd, 0.01, 0.16), at)
    return finish(reverb(lowpass(out, 2500), 0.4, 0.15), 0.6)


def s_coin():
    out = canvas(0.6)
    place(out, bell(note("B5"), 0.3, 0.12, 0.8), 0)
    place(out, bell(note("E6"), 0.55, 0.3), 0.07)
    return finish(reverb(out, 0.5, 0.2), 0.7)


def s_count():
    d = 0.07
    s = osc(1320, d, "sine", glide_to=1760, glide_time=0.03) * env(d, 0.001, 0.02)
    return finish(s, 0.45)


def s_bonus():
    d = 1.1
    out = canvas(d)
    for i, n in enumerate(["C6", "D6", "E6", "G6", "A6", "C7", "D7", "E7"]):
        place(out, bell(note(n), 0.5, 0.18, 0.6 - i * 0.04), i * 0.045)
    out += sparkle(d, 18, 3000, 8000, 0.08)
    pad = osc(note("C5"), d, "sine") * env(d, 0.15, 0.4) * 0.15
    out += pad
    return finish(reverb(out, 0.9, 0.3), 0.75)


def s_turn():
    out = canvas(0.7)
    place(out, bell(note("D5"), 0.5, 0.25), 0)
    place(out, bell(note("A5"), 0.6, 0.35), 0.11)
    return finish(reverb(out, 0.6, 0.25), 0.65)


def s_win():
    notes = ["C5", "E5", "G5", "C6"]
    out = canvas(2.6)
    for i, n in enumerate(notes):
        place(out, bell(note(n), 0.6, 0.25), i * 0.11)
    # akor: C-E-G-C üst oktav + yumuşak pad
    for n in ["C5", "E5", "G5", "C6", "E6"]:
        place(out, bell(note(n), 1.9, 0.7, 0.55), 0.5)
        pad = osc(note(n) / 2, 1.9, "soft") * env(1.9, 0.08, 0.7) * 0.12
        place(out, pad, 0.5)
    out += sparkle(2.6, 30, 2500, 7500, 0.09)
    sw = svf_bandpass(noise(0.5), 400, 5000, 1.0) * np.sin(np.pi * t_axis(0.5) / 0.5) ** 2
    place(out, 0.35 * sw, 0.05)
    return finish(reverb(out, 1.2, 0.3), 0.88)


def s_back():
    d = 0.12
    s = osc(620, d, "sine", glide_to=380, glide_time=0.08) * env(d, 0.002, 0.04)
    return finish(s, 0.6)


def s_toggle_on():
    out = canvas(0.16)
    place(out, osc(880, 0.06) * env(0.06, 0.001, 0.02), 0)
    place(out, osc(1320, 0.1) * env(0.1, 0.001, 0.035), 0.05)
    return finish(out, 0.55)


def s_toggle_off():
    out = canvas(0.16)
    place(out, osc(1100, 0.06) * env(0.06, 0.001, 0.02), 0)
    place(out, osc(740, 0.1) * env(0.1, 0.001, 0.035), 0.05)
    return finish(out, 0.5)


def s_whoosh():
    d = 0.28
    w = svf_bandpass(noise(d), 600, 2400, 1.6) * np.sin(np.pi * t_axis(d) / d) ** 2
    return finish(w, 0.45)


# ---------- 2. tur: tap / turn / win alternatifleri ----------
def s_tap_bubble():
    d = 0.08
    s = osc(420, d, "sine", glide_to=980, glide_time=0.045) * env(d, 0.002, 0.022)
    return finish(s, 0.6)


def s_tap_wood():
    d = 0.12
    knock = bell(1050, d, 0.025, 1.0)
    body = osc(260, d, "sine") * env(d, 0.001, 0.03) * 0.6
    return finish(knock + body, 0.65)


def s_tap_glass():
    d = 0.08
    s = bell(2200, d, 0.02) + 0.25 * svf_bandpass(noise(d), 6000, 6000, 2) * env(d, 0.0005, 0.003)
    return finish(s, 0.5)


def s_turn_swipe():
    out = canvas(0.9)
    w = svf_bandpass(noise(0.3), 500, 2600, 1.5) * np.sin(np.pi * t_axis(0.3) / 0.3) ** 2
    place(out, 0.45 * w, 0)
    place(out, bell(note("E6"), 0.6, 0.3, 0.8), 0.2)
    return finish(reverb(out, 0.6, 0.25), 0.6)


def s_turn_marimba():
    out = canvas(0.7)
    for at, n in [(0, "G5"), (0.13, "C5")]:
        knock = bell(note(n), 0.5, 0.18)
        body = osc(note(n) / 2, 0.3) * env(0.3, 0.002, 0.08) * 0.4
        place(out, knock, at)
        place(out, body, at)
    return finish(reverb(out, 0.5, 0.18), 0.65)


def s_turn_rise():
    out = canvas(0.8)
    for i, n in enumerate(["C5", "E5", "G5"]):
        place(out, bell(note(n), 0.45, 0.2, 0.8), i * 0.07)
    return finish(reverb(out, 0.5, 0.2), 0.6)


def brass(freq, dur, amp=1.0):
    t = t_axis(dur)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.2, 0, 1)
    ph = 2 * np.pi * np.cumsum(freq * vib) / SR
    bright = np.clip(t / 0.05, 0, 1)  # açılan tını
    s = sum((1 / k) * (bright ** (k / 3)) * np.sin(k * ph) for k in range(1, 9))
    return amp * s * env(dur, 0.025, dur * 0.8, hold=dur * 0.3)


def s_win_fanfare():
    out = canvas(2.8)
    for at, n, d in [(0, "G4", 0.14), (0.16, "G4", 0.14), (0.32, "G4", 0.14), (0.48, "C5", 1.6)]:
        place(out, brass(note(n), d), at)
    for n in ["E4", "G4", "C5", "E5"]:
        place(out, brass(note(n), 1.6, 0.45), 0.48)
    place(out, osc(note("C3"), 1.6, "soft") * env(1.6, 0.02, 0.7) * 0.5, 0.48)
    out += sparkle(2.8, 20, 3000, 7500, 0.08)
    return finish(reverb(lowpass(out, 7000), 1.0, 0.28), 0.88)


def confetti(dur, count=60):
    out = canvas(dur)
    pop = svf_bandpass(noise(0.06), 1500, 900, 1.2) * env(0.06, 0.001, 0.02)
    place(out, pop, 0)
    for _ in range(count):
        at = rng.uniform(0.03, dur - 0.02) ** 1.3
        c = svf_bandpass(noise(0.012), rng.uniform(3000, 8000), 5000, 3) * env(0.012, 0.0005, 0.002)
        place(out, c * rng.uniform(0.1, 0.35), at)
    return out


def s_win_party():
    out = canvas(2.8)
    place(out, 0.9 * confetti(0.9), 0)
    notes = ["C5", "D5", "E5", "G5", "A5", "C6", "D6", "E6", "G6", "C7"]
    for i, n in enumerate(notes):
        place(out, bell(note(n), 0.4, 0.15, 0.5), 0.06 + i * 0.035)
    for n in ["C5", "E5", "G5", "C6", "E6", "G6"]:
        place(out, bell(note(n), 2.0, 0.8, 0.5), 0.45)
        place(out, osc(note(n) / 2, 2.0, "soft") * env(2.0, 0.05, 0.8) * 0.1, 0.45)
    out += sparkle(2.8, 35, 3000, 8000, 0.08)
    return finish(reverb(out, 1.2, 0.3), 0.88)


def s_win_retro():
    out = canvas(2.4)
    seq = ["C5", "E5", "G5", "C6", "E6", "G6"]
    for i, n in enumerate(seq):
        d = 0.09
        sq = np.tanh(3 * osc(note(n), d)) * env(d, 0.002, 0.06)
        place(out, 0.5 * sq, i * 0.08)
    for n in ["C6", "E6", "G6"]:
        sq = np.tanh(2.5 * osc(note(n), 1.4)) * env(1.4, 0.005, 0.5)
        place(out, 0.3 * sq, 0.5)
    bass = np.tanh(2 * osc(note("C3"), 1.4, "tri")) * env(1.4, 0.005, 0.5)
    place(out, 0.5 * bass, 0.5)
    out += sparkle(2.4, 15, 3000, 7000, 0.07)
    return finish(reverb(lowpass(out, 6000), 0.8, 0.22), 0.8)



# ---------- 3. tur: "click" hissiyatlı tap alternatifleri ----------
def transient(dur, f, q, decay):
    return svf_bandpass(noise(dur), f, f, q) * env(dur, 0.0002, decay)


def s_click_crisp():
    # fare tıkı: keskin, kuru, çok kısa
    d = 0.04
    s = transient(d, 3800, 3, 0.0025) + 0.5 * bell(2900, d, 0.006)
    return finish(s, 0.6)


def s_click_soft():
    # telefon klavyesi tıkı: yumuşak, temiz
    d = 0.05
    s = transient(d, 1500, 4, 0.004) + 0.6 * osc(1250, d) * env(d, 0.0005, 0.008)
    return finish(lowpass(s, 5000), 0.55)


def s_click_pen():
    # tükenmez kalem: bas-bırak çift tık
    out = canvas(0.09)
    place(out, transient(0.03, 3200, 4, 0.003) + 0.4 * bell(2600, 0.03, 0.005), 0)
    place(out, 0.55 * (transient(0.03, 4200, 4, 0.0025) + 0.3 * bell(3400, 0.03, 0.004)), 0.045)
    return finish(out, 0.6)


def s_click_thock():
    # mekanik klavye "thock": tok gövde + üstte tık
    d = 0.07
    body = osc(220, d, "sine", glide_to=150, glide_time=0.03) * env(d, 0.0005, 0.014)
    s = transient(d, 2600, 2.5, 0.003) + 1.1 * body
    return finish(s, 0.65)


# ---------- 4. tur: eski mouse / klavye tıkı ----------
def modes(dur, parts):
    """Sönümlü sinüs toplamı: plastik/metal gövde rezonansları. parts=[(frekans, genlik, sönüm_sn)]"""
    t = t_axis(dur)
    return sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / dc) for f, a, dc in parts)


def desk(x):
    """Masa üstü kısa yansıma: kuru ama 'odada' duyulsun."""
    return reverb(x, 0.09, 0.12)


def microswitch(dur=0.05, pitch=1.0, amp=1.0):
    snap = transient(dur, 5200 * pitch, 2.5, 0.0012) * 1.2
    ping = modes(dur, [(4300 * pitch, 0.5, 0.006), (6900 * pitch, 0.25, 0.003)])
    shell = modes(dur, [(1150 * pitch, 0.7, 0.012), (1780 * pitch, 0.4, 0.008), (640 * pitch, 0.3, 0.01)])
    return amp * (snap + ping + shell) * env(dur, 0.0002, 10)


def s_retro_mouse():
    # 90'lar toplu mouse: tek, net mikroswitch tıkı
    return finish(desk(microswitch(0.05)), 0.75)


def s_retro_mouse_double():
    # bas + bırak (bırakma daha ince ve kısık)
    out = canvas(0.12)
    place(out, microswitch(0.05), 0)
    place(out, microswitch(0.04, 1.12, 0.45), 0.065)
    return finish(desk(out), 0.75)


def s_retro_spring():
    # yaylı eski klavye: önce yayın 'tık'ı, hemen ardından tuşun dibe vurması 'tak'
    out = canvas(0.12)
    click = transient(0.04, 3600, 3, 0.0015) + modes(0.04, [(3100, 0.6, 0.02), (5400, 0.2, 0.01)])
    clack = transient(0.06, 900, 1.5, 0.004) * 1.2 + modes(0.06, [(720, 0.9, 0.018), (1340, 0.5, 0.01), (2250, 0.25, 0.006)])
    ring = modes(0.12, [(2950, 0.06, 0.05)])  # yayın hafif çınlaması
    place(out, click, 0)
    place(out, clack, 0.014)
    out += ring
    return finish(desk(out), 0.8)


def s_retro_key():
    # bej ofis klavyesi: kuru, plastik 'tak'
    d = 0.07
    s = transient(d, 2400, 2, 0.002) + modes(d, [(980, 0.8, 0.014), (1650, 0.5, 0.009), (2700, 0.2, 0.005)])
    return finish(desk(s), 0.75)


SOUNDS = {
    "tap": s_tap,
    "tick": s_tick,
    "dial": s_dial,
    "fan_open": s_fan_open,
    "fan_close": s_fan_close,
    "lock": s_lock,
    "reveal": s_reveal,
    "score2": s_score_2,
    "score3": s_score_3,
    "score4": s_score_4,
    "miss": s_miss,
    "coin": s_coin,
    "count": s_count,
    "bonus": s_bonus,
    "turn": s_turn,
    "win": s_win,
    "back": s_back,
    "toggle_on": s_toggle_on,
    "toggle_off": s_toggle_off,
    "whoosh": s_whoosh,
    # 2. tur alternatifleri (sona eklenir ki öncekilerin rastgele gürültüsü değişmesin)
    "tap_bubble": s_tap_bubble,
    "tap_wood": s_tap_wood,
    "tap_glass": s_tap_glass,
    "turn_swipe": s_turn_swipe,
    "turn_marimba": s_turn_marimba,
    "turn_rise": s_turn_rise,
    "win_fanfare": s_win_fanfare,
    "win_party": s_win_party,
    "win_retro": s_win_retro,
    "click_crisp": s_click_crisp,
    "click_soft": s_click_soft,
    "click_pen": s_click_pen,
    "click_thock": s_click_thock,
    "retro_mouse": s_retro_mouse,
    "retro_mouse2": s_retro_mouse_double,
    "retro_spring": s_retro_spring,
    "retro_key": s_retro_key,
}


def write_wav(path, x):
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


if __name__ == "__main__":
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "build/sound_candidates"
    only = set(sys.argv[2:])
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in SOUNDS.items():
        if only and name not in only:
            continue
        x = fn()
        write_wav(os.path.join(out_dir, f"{name}.wav"), x)
        print(f"{name:12s} {len(x) / SR:5.2f}s")
