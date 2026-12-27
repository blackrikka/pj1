#!/usr/bin/env python3
"""게임 안 효과음과 공간음을 만듭니다. → audio/fx/*.ogg  (타이틀 음악 audio/bgm_title.ogg 는 건드리지 않음)

낡은 관공서 단말기실 하나에서 나는 소리로 통일합니다.
 - 재료: tools/trailer_audio/ 의 실제 녹음(Kenney CC0)을 느리게 돌리고 깎아서 쓰고, 울림 · 전기 소리 · 종이는 계산해서 더함
 - 전자음은 모두 같은 '작은 스피커'(speaker)를, 모든 소리는 같은 '방'(room)을 거침

  pip install numpy scipy soundfile
  python3 tools/gen_sfx.py          # godot/ 에서 실행. ffmpeg 필요
"""
import os, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "trailer_audio")
OUT = os.path.join(HERE, "..", "audio", "fx")
rng = np.random.default_rng(2089)


# ---------------------------------------------------------------- 도구
def T(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
def norm(x, p=1.0): return x / (np.max(np.abs(x)) + 1e-9) * p
def sat(x, k=1.5): return np.tanh(x * k) / np.tanh(k)

def fade(x, a=0.001, r=0.01):
    x = x.copy(); n = max(1, int(SR * a)); m = max(1, int(SR * r))
    x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 2
    return x

def mix(d, *parts):
    """parts = (시작 초, 신호, 크기)"""
    out = np.zeros(int(SR * d))
    for at, x, g in parts:
        i = int(SR * at); n = min(len(x), len(out) - i)
        if n > 0: out[i:i + n] += x[:n] * g
    return out

def modes(d, fs, decs, amps=None):
    """단단한 물체가 울리는 소리: 주파수 · 감쇠 시간(초) · 세기"""
    t = T(d); amps = amps or [1.0] * len(fs)
    return norm(sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / c) for f, c, a in zip(fs, decs, amps)))

def rec(name, speed=1.0, d=None):
    """실제 녹음을 읽어 앞쪽 빈 곳을 자르고 speed 배로 돌림 (낮을수록 무겁고 느림)"""
    x, sr = sf.read(os.path.join(SRC, name + ".ogg"))
    if x.ndim > 1: x = x.mean(1)
    if sr != SR: x = resample_poly(x, SR, sr)
    x = x[max(0, np.argmax(np.abs(x) > np.max(np.abs(x)) * 0.05) - 40):]
    x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    if d: x = x[:int(SR * d)]
    return norm(fade(x, 0.0005, 0.02))

def _ir(d, dark):
    n = int(SR * d); t = np.arange(n) / SR
    ir = lp(rng.normal(0, 1, n) * np.exp(-t / (d / 5)), dark)
    ir = hp(ir, 190)          # 낮은 소리는 울리지 않게 (웅웅거림 방지)
    ir[:int(SR * 0.004)] = 0
    for at, g in [(0.007, 0.5), (0.013, 0.35), (0.021, 0.3)]: ir[int(SR * at)] += g * np.max(np.abs(ir)) * 4
    return ir / np.sqrt(np.sum(ir ** 2))
IR_ROOM, IR_HALL = _ir(0.35, 3200), _ir(2.4, 1900)

def room(x, wet=0.16, tail=0.25, ir=None):
    y = np.concatenate([x, np.zeros(int(SR * tail))])
    w = fftconvolve(y, IR_ROOM if ir is None else ir)[:len(y)]
    return fade(y + w * wet * (np.max(np.abs(x)) / (np.max(np.abs(w)) + 1e-9)) * 2.0, 0.0003, min(0.05, tail / 2 + 0.005))

def speaker(x, lo=260, hi=4200, k=1.4):
    """모니터 옆에 달린 작은 스피커"""
    return norm(bp(sat(norm(x), k), lo, hi) + 0.25 * bp(x, 900, 1500))

def tone(f, d, a=0.004, r=0.03, tri=0.3):
    t = T(d); s = np.sin(2 * np.pi * f * t) + tri * np.sin(6 * np.pi * f * t) / 3 + tri * np.sin(10 * np.pi * f * t) / 6
    return fade(s * (1 - 0.35 * t / d), a, r)

def clack(p=1.0, metal=0.3):
    """계전기가 붙는 소리"""
    d = 0.09
    return norm(modes(d, [410 * p, 930 * p, 1720 * p, 2900 * p], [.016, .010, .006, .003], [1, .7, .5, metal])
        + 0.7 * bp(noise(d), 700, 5200) * np.exp(-T(d) / 0.0022))

def thump(f=78, d=0.3, drop=0.35):
    t = T(d); ph = 2 * np.pi * np.cumsum(f * (1 + drop * np.exp(-t / 0.018))) / SR
    return np.sin(ph) * np.exp(-t / (d / 4.5))


# ---------------------------------------------------------------- 소리
def s_key(i):       # 활자 하나: 두꺼운 키보드 · 낮고 짧게
    k = rec(["switch16", "switch19", "switch20", "switch22", "switch23", "switch25"][i], rng.uniform(.72, .84), .075)
    b = modes(.06, [rng.uniform(195, 240), rng.uniform(440, 520)], [.012, .007], [1, .5])
    return room(lp(mix(.09, (0, k, .8), (.001, b, .5)), 4600), .10, .06)

def s_hover(i):
    d = .03
    return lp(modes(d, [1250 + 140 * i, 2300 + 90 * i], [.005, .003], [1, .4]) + .5 * bp(noise(d), 1500, 5000) * np.exp(-T(d) / .0012), 5200)

def s_confirm(i):   # 누르는 단추: 들어갈 때 · 나올 때
    sp = [.62, .67, .58][i]
    a = rec(["switch35", "switch19", "switch22"][i], sp, .07); b = rec(["switch20", "switch16", "switch25"][i], sp * 1.35, .05)
    return room(lp(mix(.17, (0, a, 1), (0, modes(.06, [165, 330], [.016, .009]), .55), (.062 + .006 * i, b, .38)), 5000), .12, .08)

def s_blip(i):      # 창이 열림: 계전기 + 아주 짧은 낮은 음
    return room(mix(.13, (0, clack(.9 + .06 * i), .75), (.012, speaker(tone(392, .055, .003, .03)), .32)), .14, .1)

def s_beep(i): return room(speaker(tone(587, .085, .003, .03, .5)), .10, .09)

def s_error(i):     # 낮은 버저 두 번
    def bz(d):
        t = T(d); return fade(np.sign(np.sin(2 * np.pi * 98 * t)) * .6 + np.sign(np.sin(2 * np.pi * 147.5 * t)) * .4, .003, .02)
    return room(mix(.36, (0, clack(.6), .7), (.005, speaker(lp(bz(.11), 1500), 140, 2200, 2), .8), (.17, speaker(lp(bz(.17), 1500), 140, 2200, 2), .8)), .14, .15)

def bell(f, d):
    return modes(d, [f, f * 2.01, f * 2.98, f * 4.2], [d * .32, d * .2, d * .1, d * .05], [1, .38, .2, .08])

def s_chime(i):     # 청사 안내음: 내려가는 두 음
    return room(speaker(mix(1.25, (0, fade(bell(440, .9), .004, .2), .9), (.26, fade(bell(349.2, .98), .004, .3), 1)), 230, 3000, 1.1), .3, .7, IR_HALL)

def s_mail(i):      # 새 메일: 계전기 + 짧은 두 음
    return room(mix(.36, (0, clack(1.1), .55), (.03, speaker(tone(523.3, .07)), .6), (.13, speaker(tone(698.5, .12, .003, .08)), .6)), .14, .15)

def s_queue(i):     # 배급소 번호판이 넘어감
    fl = [(0.028 * k, clack(1.5 + .1 * rng.uniform(-1, 1)), .35 + .1 * (k == 4)) for k in range(5)]
    return room(mix(.75, *fl, (.17, fade(bell(622, .55), .003, .15), .5)), .3, .5, IR_HALL)

def s_paper(i):     # 종이 한 장: 스치고 놓임
    d = [.30, .36, .26, .33][i]; t = T(d); x = np.zeros(len(t))
    for _ in range(95):
        at = min(max(rng.beta(1.7, 2.6), .01), .93) * d; n = int(SR * rng.uniform(.002, .012)); k = int(at * SR)
        g = rng.normal(0, 1, n) * np.hanning(n) * rng.uniform(.15, 1) ** 2; m = min(n, len(x) - k); x[k:k + m] += g[:m]
    x = bp(x, 900, 7000, 1) + .32 * bp(noise(d), 1400, 5200) * np.sin(np.pi * t / d) ** 2
    return room(norm(mix(d + .05, (0, norm(x), 1), (d * .8, lp(noise(.05), 700) * np.exp(-T(.05) / .012), .7))), .10, .08)

def s_print(i):     # 도트 프린터: 머리가 세 번 지나가고 종이가 올라감
    d = .62; t = T(d); x = np.zeros(len(t)); at = 0
    pin = modes(.012, [1450, 2650, 3900], [.0028, .0018, .001], [1, .7, .35])
    while at < d - .02:
        ps = (at % .2) / .2
        if ps < .82 and rng.random() < .86:
            k = int(at * SR); m = min(len(pin), len(x) - k); x[k:k + m] += pin[:m] * rng.uniform(.45, 1)
        at += 1 / 215
    motor = sat(np.sin(2 * np.pi * 172 * t) + .5 * np.sin(2 * np.pi * 344 * t), 2) * (np.mod(t, .2) < .165) * .16
    feed = [(.165 + .2 * k, clack(.75), .4) for k in range(3)]
    return room(lp(mix(.68, (0, norm(x), .8), (0, motor, 1), *feed), 5200), .16, .15)

def s_stamp(i):     # 고무 도장을 책상에 내리침 (서류 출력 · 영수증)
    a = rec(["impactSoft_heavy_000", "impactSoft_heavy_001"][i], .8, .3); w = rec("impactWood_heavy_000", .7, .25)
    return room(sat(mix(.4, (0, a, .8), (0, w, .8), (0, thump(104, .2), .6), (0, lp(noise(.03), 3200) * np.exp(-T(.03) / .006), .7)), 1.3), .2, .25)

def s_disk(i):      # 디스크에 기록하는 소리
    n = 9 + 2 * i; st = [(.045 * k + rng.uniform(-.008, .008) + .01, lp(clack(.55 + .25 * (rng.random() > .5)), 2600), rng.uniform(.35, .9)) for k in range(n)]
    d = .045 * n + .08; t = T(d); spin = bp(noise(d), 180, 700) * np.sin(np.pi * t / d) * .28
    return room(mix(d, *st, (0, spin, 1)), .12, .1)

def s_v_ok(i):      # 승인: 접점이 붙고 등이 켜짐
    return room(mix(.42, (0, clack(.72), .9), (0, thump(105, .16), .6), (.05, speaker(tone(392, .07)), .32), (.13, speaker(tone(523.3, .16, .004, .11)), .36)), .17, .2)

def s_v_no(i):      # 기각: 더 무겁고 음이 내려감
    p = rec("impactPlate_heavy_000", .62, .3)
    return room(mix(.48, (0, lp(p, 2400), .55), (0, thump(82, .24), .9), (0, clack(.55), .6), (.06, speaker(tone(311.1, .08)), .3), (.15, speaker(tone(233.1, .19, .004, .13)), .4)), .19, .25)

def s_v_rep(i):     # 고발: 철문이 닫히고 자물쇠가 걸림
    m = rec("impactMetal_heavy_001", .5, .6); dr = rec("doorOpen_000", .62, .6)
    return room(sat(mix(1.0, (0, thump(74, .42), .7), (0, lp(m, 2300), .85), (.03, lp(dr, 2600), .35), (.34, clack(.5, .6), .75), (.42, clack(.66, .6), .5)), 1.2), .34, .9, IR_HALL)

def s_siren(i):     # 멀리서 도는 경보: 벽 너머로 들림
    d = 2.1; t = T(d); f = 250 + 175 * np.clip(t / .8, 0, 1) ** .7 * (1 - .55 * np.clip((t - 1.2) / .9, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR; s = sat(np.sin(ph) + .55 * np.sin(2 * ph) + .3 * np.sin(3 * ph) + .5 * np.sin(1.189 * ph), 1.6)
    s = lp(s, 1300) * np.clip(t / .3, 0, 1) * np.clip((d - t) / .8, 0, 1) * (1 + .12 * np.sin(2 * np.pi * 7 * t))
    return room(norm(s), .7, 1.3, IR_HALL)

def s_pa(i):        # 구내 방송이 켜짐: 접점 · 잡음 · 세 음
    d = 1.75; t = T(d); hiss = bp(noise(d), 500, 3400) * .11 * np.clip(t / .05, 0, 1) * np.clip((d - t) / .3, 0, 1)
    hum = np.sin(2 * np.pi * 120 * t) * .10 * np.clip((d - t) / .3, 0, 1)
    x = mix(d, (0, clack(.6), .8), (0, hiss + hum, 1), *[(.16 + .3 * k, fade(bell(f, .75), .006, .2), .75) for k, f in enumerate([392, 329.6, 261.6])])
    return room(speaker(x, 300, 2800, 2.0), .42, 1.0, IR_HALL)

def s_static(i):    # 화면이 지직거림
    d = [.42, .5, .36, .46][i]; t = T(d); g = np.repeat(rng.random(int(d * 90) + 2) ** 2.2, SR // 90 + 1)[:len(t)]
    x = bp(noise(d), 500, 6000, 1) * lp(g, 400) + .22 * sat(np.sin(2 * np.pi * 60 * t) * 4, 3) * lp(g, 60)
    for _ in range(14):
        k = int(rng.uniform(0, d * .85) * SR); m = min(130, len(x) - k); x[k:k + m] += rng.uniform(.4, 1.1) * rng.choice([-1, 1]) * np.exp(-np.arange(m) / 22)
    return room(speaker(x * np.clip((d - t) / .16, 0, 1), 300, 5200, 1.3), .08, .06)

def s_power(i):     # 브라운관 켜짐: 스위치 · 소자(degauss) · 정전기 · 팬
    d = 1.9; t = T(d); w = .62 + .38 * np.cos(2 * np.pi * 9 * t)
    dg = sat(np.sin(2 * np.pi * 60 * t) + .6 * np.sin(2 * np.pi * 120 * t) + .3 * np.sin(2 * np.pi * 180 * t), 2) * np.exp(-t / .24) * w
    x = mix(d, (0, rec("switch35", .45, .16), .9), (0, clack(.5), .7), (.05, thump(52, .5), .9), (.06, dg, .5))
    cr = np.zeros(len(t)); ks = (.12 + rng.exponential(.22, 150)) * SR
    for k in ks.astype(int):
        if k < len(cr) - 60: cr[k:k + 60] += rng.uniform(.1, .6) * np.exp(-np.arange(60) / 9) * rng.choice([-1, 1])
    fan = bp(noise(d), 150, 900) * np.clip((t - .2) / .9, 0, 1) * np.clip((d - t) / .7, 0, 1) * .22
    return room(x + hp(cr, 1800) * .4 + fan, .18, .2)

def s_power_off(i):
    d = .7; t = T(d); f = 60 + 420 * np.exp(-t / .07); z = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .13)
    return room(mix(d, (0, rec("switch35", .5, .14), .9), (0, clack(.55), .6), (.01, z, .45), (.02, thump(60, .3), .6), (.03, hp(noise(.3), 2500) * np.exp(-T(.3) / .06), .10)), .16, .2)

def s_coin(i):      # 계산대 서랍 + 거스름돈
    c = lambda p: modes(.22, [2350 * p, 4010 * p, 5890 * p, 7600 * p], [.045, .03, .018, .01], [1, .7, .5, .25])
    cs = [(.26 + a, c(p), g) for a, p, g in [(0, 1, .34), (.055, 1.13, .26), (.12, .93, .3), (.16, 1.06, .16), (.215, 1.0, .1)]]
    return room(mix(.75, (0, lp(rec("doorOpen_000", .95, .3), 3200), .5), (.02, thump(120, .15), .5), (.05, clack(.8, .6), .4), *cs), .2, .3)

def s_step(i):      # 복도의 구둣발
    return room(mix(.2, (0, lp(rec(["impactSoft_heavy_000", "impactSoft_heavy_001"][i], .7, .16), 900), .8), (0, thump(118, .11), .45), (0, bp(noise(.05), 500, 2400) * np.exp(-T(.05) / .005), .5), (.05, bp(noise(.06), 300, 1500) * np.exp(-T(.06) / .015), .25)), .6, 1.0, IR_HALL)

def s_pen(i):       # 서명: 펜이 종이를 긁음
    d = .38; t = T(d); x = np.zeros(len(t))
    for a, b in [(0, .1), (.115, .17), (.185, .30), (.31, .375)]:
        n = int((b - a) * SR); k = int(a * SR); u = np.linspace(0, 1, n)
        x[k:k + n] = rng.normal(0, 1, n) * np.sin(np.pi * u) ** .6 * (.65 + .35 * np.sin(2 * np.pi * (3 + i) * u)) * rng.uniform(.6, 1)
    return room(norm(bp(x, 1700, 5200) + .25 * bp(x, 350, 900)), .07, .05)


# ---------------------------------------------------------------- 공간음 (끊김 없이 반복, 스테레오)
def loop(x, c=1.5):
    n = int(SR * c); u = np.linspace(0, 1, n); y = x[n:].copy()
    y[-n:] = x[-n:] * np.cos(u * np.pi / 2) + x[:n] * np.sin(u * np.pi / 2)
    return y

def bed(seconds, make):
    return np.stack([loop(make(seconds + 1.5, ch)) for ch in range(2)], 1)

def slow(n, per, lo, hi):
    k = max(3, int(n / SR / per) + 2); return np.interp(np.arange(n), np.linspace(0, n, k), rng.uniform(lo, hi, k))

EV = {}
def shared(key, f):      # 좌우가 같은 사건을 쓰게
    if key not in EV: EV[key] = f()
    return EV[key]

def far(x, d, evs, pan):
    y = np.zeros(int(SR * d))
    for at, s, g, p in evs:
        k = int(at * SR); m = min(len(s), len(y) - k); y[k:k + m] += s[:m] * g * (1 - p if pan == 0 else p) * 1.4
    return x + y

def a_office(d, ch):     # 심사실: 환풍기 · 전원 울림 · 멀리서 가끔 나는 프린터와 문
    n = int(SR * d); t = np.arange(n) / SR
    v = norm(lp(noise(d), 420, 1) + .5 * bp(noise(d), 90, 190)) * .5 * slow(n, 4, .75, 1)
    h = .055 * np.sin(2 * np.pi * 60 * t) + .04 * np.sin(2 * np.pi * 120 * t + ch) + .008 * np.sin(2 * np.pi * 360 * t)
    ev = shared("o", lambda: [(4.2, lp(room(s_print(0), .8, 1, IR_HALL), 900), .09, .75), (11.6, lp(room(s_v_rep(0), .8, 1, IR_HALL), 420), .11, .2), (17.5, lp(room(s_print(0), .8, 1, IR_HALL), 800), .06, .6)])
    return far(v + h, d, ev, ch)

def a_hall(d, ch):       # 배급소: 넓은 홀 · 형광등 · 멀리 오가는 발소리
    n = int(SR * d); t = np.arange(n) / SR
    v = norm(bp(noise(d), 120, 700, 1)) * .33 * slow(n, 3, .7, 1)
    fl = .02 * sat(np.sin(2 * np.pi * 120 * t) * 3, 2) + .009 * np.sin(2 * np.pi * 240 * t + ch)
    ev = shared("h", lambda: [(2 + .62 * k, lp(s_step(k % 2), 1100), .07 * np.sin(np.pi * (k + 1) / 9), .15 + .08 * k) for k in range(8)] + [(12.4, lp(room(s_coin(0), .9, 1, IR_HALL), 2200), .06, .7), (15.2, lp(s_v_rep(0), 600), .06, .3)])
    return far(v + fl, d, ev, ch)

def a_home(d, ch):       # 집: 창밖 바람 · 라디에이터가 식는 소리
    n = int(SR * d)
    w = noise(d); lo = lp(w, 260, 1); hi = bp(w, 380, 760)
    s = shared("hw", lambda: slow(n, 2.6, .25, 1))
    ev = shared("he", lambda: [(at, lp(room(modes(.12, [p, p * 2.7, p * 4.1], [.03, .015, .008], [1, .5, .3]), .5, .5), 3000), g, q) for at, p, g, q in [(3.1, 640, .05, .7), (3.42, 655, .03, .7), (9.7, 610, .045, .72), (14.9, 690, .035, .68), (15.3, 640, .05, .7)]])
    return far(norm(lo) * .30 * (.5 + .5 * s) + norm(hi) * .13 * s ** 2, d, ev, ch)


# 이름: (만드는 함수, 가짓수, 크기 dB = 가장 큰 50ms 구간의 A가중 세기)
FX = {
    "key": (s_key, 6, -29), "hover": (s_hover, 3, -42), "confirm": (s_confirm, 3, -31), "blip": (s_blip, 3, -30),
    "beep": (s_beep, 1, -27), "error": (s_error, 1, -24), "chime": (s_chime, 1, -23), "mail": (s_mail, 1, -27),
    "queue": (s_queue, 1, -29), "paper": (s_paper, 4, -29), "print": (s_print, 1, -27), "stamp": (s_stamp, 2, -23),
    "disk": (s_disk, 2, -30), "v_ok": (s_v_ok, 1, -24), "v_no": (s_v_no, 1, -23), "v_rep": (s_v_rep, 1, -21),
    "siren": (s_siren, 1, -25), "pa": (s_pa, 1, -24), "static": (s_static, 4, -27), "power": (s_power, 1, -23),
    "power_off": (s_power_off, 1, -24), "coin": (s_coin, 1, -27), "step": (s_step, 2, -28), "pen": (s_pen, 3, -32),
}
BEDS = {"room_office": (a_office, 20, -51), "room_hall": (a_hall, 18, -50), "room_home": (a_home, 18, -52)}


def aweight(x):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6; q = f * f
    A = (12194 ** 2 * q * q) / ((q + 20.6 ** 2) * np.sqrt((q + 107.7 ** 2) * (q + 737.9 ** 2)) * (q + 12194 ** 2)) * 1.2589
    return np.fft.irfft(X * A, len(x))

def loud(x, bed=False):
    if x.ndim > 1: x = x.mean(1)
    if bed: return 10 * np.log10(np.mean(aweight(x) ** 2) + 1e-12)
    w = int(SR * .05); y = np.concatenate([aweight(np.concatenate([x, np.zeros(w)])) ** 2, np.zeros(w)])
    c = np.cumsum(y); return 10 * np.log10(np.max(c[w:] - c[:-w]) / w + 1e-12)

def save(name, x, target, is_bed=False):
    x = x - np.mean(x, 0)
    if not is_bed: x = hp(x, 32)
    x = x * 10 ** ((target - loud(x, is_bed)) / 20)
    pk = np.max(np.abs(x))
    if pk > .89: x = np.tanh(x / pk * 1.1) / np.tanh(1.1) * .89
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "a.wav"); sf.write(w, x, SR, subtype="FLOAT")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", os.path.join(OUT, name + ".ogg")], check=True)
    print("%-14s %5.2fs  peak %6.1f dB  loud %6.1f" % (name, len(x) / SR, 20 * np.log10(np.max(np.abs(x))), loud(x, is_bed)))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]
    for n, (f, c, l) in FX.items():
        for i in range(c):
            rng = np.random.default_rng(abs(hash((len(n), ord(n[0]), ord(n[-1]), i))) % 2 ** 32)
            if not only or n in only: save("%s_%d" % (n, i + 1) if c > 1 else n, f(i), l)
    for n, (f, d, l) in BEDS.items():
        rng = np.random.default_rng(len(n) * 7 + ord(n[-1])); EV.clear()
        if not only or n in only: save(n, bed(d, f), l, True)
