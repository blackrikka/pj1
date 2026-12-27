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
        i = max(0, int(SR * at)); n = min(len(x), len(out) - i)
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

def s_v_ok(i):      # 승인: 접점이 붙고 글이 기송관으로 빨려 나감 (게시됨)
    d = .5; t = T(d); u = t / d
    air = bp(noise(d), 350, 1500) * np.sin(np.pi * u ** .6) ** 2 * .5 + bp(noise(d), 1500, 4200) * np.clip(u * 1.4 - .3, 0, 1) * (1 - u) * .7
    return room(mix(.66, (0, clack(.78), .8), (0, thump(115, .13), .45), (.05, air, .8), (.47, clack(1.05), .35)), .2, .25)

def s_v_no(i):      # 기각: 파쇄기에 종이가 물려 들어감
    d = .52; t = T(d); cut_ = np.zeros(len(t)); at = 0.0
    while at < d - .02:
        k = int(at * SR); g = bp(rng.normal(0, 1, 500), 1200, 6500) * np.exp(-np.arange(500) / 90); m = min(500, len(t) - k); cut_[k:k + m] += g[:m] * rng.uniform(.4, 1); at += rng.uniform(.006, .011)
    mot = sat(np.sin(2 * np.pi * np.cumsum(96 + 34 * np.clip(t / .08, 0, 1)) / SR) + .5 * np.sin(2 * np.pi * 262 * t), 2.5)
    env = np.clip(t / .03, 0, 1) * np.clip((d - t) / .14, 0, 1)
    return room(mix(.62, (0, clack(.55), .75), (0, thump(98, .18), .6), (.04, norm(cut_) * env, .55), (.03, lp(mot, 900) * env, .28)), .16, .2)

def s_v_rep(i):     # 고발: 사진이 찍히고 철문이 닫힘
    m = rec("impactMetal_heavy_001", .5, .6); dr = rec("doorOpen_000", .62, .6)
    sh = [(0, clack(1.7, .8), .7), (.055, clack(1.3, .8), .6), (.06, bp(noise(.07), 1500, 6000) * np.exp(-T(.07) / .018), .3)]
    return room(sat(mix(1.15, *sh, (.26, thump(74, .42), .75), (.26, lp(m, 2300), .9), (.29, lp(dr, 2600), .35), (.62, clack(.5, .6), .7), (.71, clack(.66, .6), .5)), 1.2), .34, .9, IR_HALL)

def s_credit(i):    # 맞힘: 수당 계수기가 한 칸 넘어감
    return room(mix(.3, (0, clack(1.35), .55), (.045, clack(1.6), .4), (.07, speaker(tone(659.3, .045)), .28), (.12, modes(.16, [2637, 5274, 7110], [.05, .025, .012], [1, .35, .2]), .22)), .12, .15)

def s_wrong(i):     # 틀림: 큰 접점이 떨어지고 거친 버저
    d = .42; t = T(d); z = np.sign(np.sin(2 * np.pi * 87 * t)) * .5 + np.sign(np.sin(2 * np.pi * 92.5 * t)) * .5
    z = z * np.clip(t / .004, 0, 1) * np.clip((d - t) / .05, 0, 1)
    p = rec("impactPlate_heavy_000", .55, .3)
    return room(mix(.6, (0, lp(p, 2200), .6), (0, thump(84, .22), .8), (.05, speaker(lp(z, 1900), 150, 2600, 2.5), .75)), .22, .3)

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


# ---------------------------------------------------------------- 상황 소리
def s_tele(i):      # 공문: 전신 타자기 활자가 때림
    k = rec(["switch19", "switch25", "switch16", "switch22"][i], rng.uniform(.95, 1.05), .06)
    return room(lp(mix(.09, (0, k, .55), (0, modes(.06, [610, 1480, 2700, 3900], [.012, .008, .005, .003], [1, .8, .6, .3]), .7)), 5600), .14, .08)

def s_write(i):     # 손글씨: 짧은 획
    d = [.075, .1, .06, .085][i]; n = int(SR * d); u = np.linspace(0, 1, n)
    x = rng.normal(0, 1, n) * np.sin(np.pi * u ** .8) * (.7 + .3 * np.sin(2 * np.pi * 2.3 * u + i))
    return room(norm(bp(x, 1500, 4800) + .3 * bp(x, 300, 800)), .06, .04)

def s_omen(i):      # 아는 이름이 올라옴: 낮은 음이 부풀었다 가라앉음
    d = 2.6; t = T(d); e = np.sin(np.pi * np.clip(t / d, 0, 1) ** .55) ** 1.6
    x = sum(a * np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * .7 * t + f)) for f, a in [(110, 1), (116.5, .8), (164.8, .45), (233, .3), (329, .12)])
    return room(norm(sat(x, .8) * e) + .10 * bp(noise(d), 300, 1100) * e, .5, 1.2, IR_HALL)

def s_shift(i):     # 근무 끝: 공장 종
    bz = np.zeros(int(SR * 1.3)); b = modes(.25, [880, 1310, 2230, 3480, 4900], [.12, .09, .06, .04, .02], [1, .8, .6, .4, .2])
    for k in range(17):
        a = int(k * .052 * SR); bz[a:a + len(b)] += b[:len(bz) - a] * (.75 + .25 * rng.random())
    return room(lp(bz, 3800), .5, 1.2, IR_HALL)

def s_boots(i):     # 군화가 다가옴 · 0: 여럿이 걸어옴  1: 두 걸음 뒤 멈춤
    p = [(0, .42), (.47, .55), (.94, .7), (1.41, .85), (1.88, 1.0)] if i == 0 else [(0, .9), (.5, 1.0), (.62, .55)]
    return mix(3.0 if i == 0 else 1.8, *[(a + rng.uniform(-.015, .015), s_step(k % 2), g) for k, (a, g) in enumerate(p)])

def s_flask(i):     # 보온병이 떨어져 구름
    c = lambda p, d: modes(d, [520 * p, 1240 * p, 2310 * p, 3650 * p], [.09, .07, .04, .02], [1, .8, .5, .3])
    r = T(.9); roll = bp(noise(.9), 380, 1500) * (.55 + .45 * np.sin(2 * np.pi * (7 - 3 * r) * r)) * np.exp(-r / .35)
    return room(mix(1.7, (0, c(1, .4), .9), (.21, c(1.04, .3), .5), (.33, c(.97, .25), .3), (.4, roll, .35)), .4, .8, IR_HALL)

def s_chair(i):     # 의자가 바닥에 끌리다 넘어짐
    d = .34; t = T(d); f = 330 + 60 * np.sin(2 * np.pi * 5 * t); sc = sat(np.sin(2 * np.pi * np.cumsum(f) / SR) * (.4 + .6 * rng.random(len(t))), 3) * np.sin(np.pi * t / d)
    w = rec("impactWood_heavy_000", .8, .3)
    return room(mix(.9, (0, bp(sc, 250, 2400), .45), (.3, w, 1), (.3, thump(105, .18), .6), (.41, w, .4)), .4, .8, IR_HALL)

def s_drawer(i):    # 서랍을 비움
    x = rec("doorOpen_000", .8, .4); return room(mix(.95, (0, lp(x, 3000), .8), (.36, clack(.6), .5), (.5, modes(.12, [1800, 3300], [.03, .015]), .15), (.62, lp(rec("impactSoft_heavy_000", 1.1, .2), 1800), .5)), .28, .4)

def s_door(i):      # 멀리서 철문
    return room(lp(mix(.8, (0, rec("impactMetal_heavy_001", .45, .6), .9), (0, thump(80, .35), .7)), 900), .8, 1.3, IR_HALL)

def s_knock(i):     # 문 두드림 · 밀어 넣는 종이
    k = lambda: mix(.12, (0, modes(.1, [185, 330, 610], [.03, .02, .01], [1, .6, .3]), 1), (0, lp(noise(.02), 1800) * np.exp(-T(.02) / .004), .4))
    return room(mix(1.35, (0, k(), .9), (.17, k(), 1), (.34, k(), .8), (.85, s_paper(1), .45)), .24, .35)

def s_ring(i):      # 이불 밑에서 울리는 듯한 전화
    b = np.zeros(int(SR * .85)); g = modes(.12, [1180, 1490, 2360], [.05, .05, .03], [1, .9, .4])
    for k in range(14):
        a = int(k * .05 * SR); b[a:a + len(g)] += g[:len(b) - a]
    return room(lp(np.concatenate([b, np.zeros(int(SR * .15)), b]), 1500), .25, .4)

def s_tape(i):      # 음성 메모: 녹음기 단추와 테이프 돌아가는 소리
    d = 1.5; t = T(d); h = bp(noise(d), 700, 4200) * .10 + bp(noise(d), 200, 600) * .12 * (1 + .4 * np.sin(2 * np.pi * 3.1 * t))
    return room(mix(1.7, (0, clack(.7), .8), (.06, clack(.95), .4), (.1, h * np.clip(t / .05, 0, 1) * np.clip((d - t) / .5, 0, 1), 1), (1.45, clack(.9), .2)), .1, .1)

def s_desk(i):      # 옆자리: 칸막이를 똑똑
    k = modes(.09, [270, 540, 980], [.022, .014, .007], [1, .6, .3])
    return room(mix(.5, (0, k, .8), (.13, k, 1), (.3, speaker(tone(784, .05)), .16)), .14, .15)

def s_link(i):      # 원격 접속: 회선이 붙음
    d = 1.1; t = T(d); f = np.repeat(rng.choice([980, 1180, 1650, 1850], int(d * 40) + 2), SR // 40 + 1)[:len(t)]
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * (t > .38) * .5 + np.sin(2 * np.pi * 1100 * t) * (t > .08) * (t < .34) * .45
    return room(mix(1.4, (0, clack(.6), .8), (0, speaker(x * np.clip((d - t) / .2, 0, 1) + .12 * noise(d), 500, 2600, 1.2), .42), (1.12, clack(.8), .5)), .16, .2)

def s_ink(i):       # 끼어든 글: 거꾸로 감긴 잡음과 등사기 한 바퀴
    st = s_static(1)[::-1]; r = T(.7); roll = bp(noise(.7), 220, 900) * np.sin(np.pi * r / .7) ** 2
    return room(mix(1.5, (0, st, .5), (.5, roll, .8), (.55, clack(.5), .4), (1.05, clack(.42), .5)), .2, .3)

def s_lamp(i):      # 필터 경고등
    return room(mix(1.5, *[(.52 * k, speaker(tone(466, .13, .006, .05, .6)), .55 - .08 * k) for k in range(3)]), .2, .3)

def s_dish(i):      # 빈 그릇과 숟가락
    c = lambda p: modes(.3, [1420 * p, 3050 * p, 4900 * p], [.08, .05, .02], [1, .6, .3])
    return room(mix(.95, (0, c(1), .5), (.24, c(1.2), .22), (.5, c(.94), .35), (.5, thump(150, .06), .3)), .18, .25)

def s_metal(i):     # 활자 한 개를 내려놓음
    c = lambda p: modes(.14, [1950 * p, 3380 * p, 5600 * p], [.03, .018, .008], [1, .8, .4])
    return room(mix(.6, (0, c(1), .7), (.09, c(1.07), .35), (.15, c(.98), .2), (0, thump(170, .05), .4)), .16, .2)

def s_locker(i):    # 사물함
    return room(mix(.8, (0, clack(.9, .8), .6), (.12, lp(rec("impactPlate_heavy_000", .8, .4), 3200), .7), (.12, modes(.3, [310, 720, 1130], [.09, .06, .04]), .3)), .28, .4)

def s_horn(i):      # 확성기 차의 행진곡 (멀리서, 조금 늘어진 테이프)
    b = .27; seq = [(196, 1), (261.6, 1), (261.6, .5), (293.7, .5), (311.1, 1), (261.6, 1), (392, 1.5), (349.2, .5), (311.1, 1), (293.7, 1), (261.6, 2)]
    x = np.zeros(int(SR * 4.2)); at = 0
    for f, l in seq:
        d = l * b * .92; t = T(d); w = f * (1 + .006 * np.sin(2 * np.pi * 4.3 * (t + at))); ph = 2 * np.pi * np.cumsum(w) / SR
        y = sum(np.sin(k * ph) / k for k in range(1, 9)) + .6 * sum(np.sin(k * ph * .5) / k for k in range(1, 7)); k = int(at * SR)
        x[k:k + len(y)] += fade(y, .02, .05)[:len(x) - k]; at += l * b
    for k in range(12): a = int(k * b * SR); n = bp(noise(.07), 200, 1800) * np.exp(-T(.07) / .02); x[a:a + len(n)] += n[:len(x) - a] * 1.6
    return room(speaker(x, 420, 2300, 2.2), .8, 1.6, IR_HALL)

def s_box(i):       # 오르골처럼 맑은 두 음 (리나의 부탁)
    c = lambda f: modes(.7, [f, f * 2, f * 5.4], [.22, .1, .02], [1, .25, .2])
    return room(mix(1.0, (0, c(783.99), .6), (.13, c(1046.5), .6)), .22, .4)

def s_g_filter(i):  # 배급품: 필터 통
    return room(mix(.4, (0, modes(.16, [240, 520, 890, 1500], [.035, .025, .015, .008], [1, .8, .5, .3]), .8), (.09, clack(.8), .5), (.02, bp(noise(.12), 400, 1600) * np.exp(-T(.12) / .04), .3)), .14, .15)

def s_g_heat(i):    # 연료통: 안에서 출렁임
    d = .4; t = T(d); sl = bp(noise(d), 260, 900) * np.abs(np.sin(2 * np.pi * 4.2 * t)) ** 2 * np.exp(-t / .16)
    return room(mix(.6, (0, lp(rec("impactMetal_heavy_001", .7, .3), 2400), .6), (0, thump(120, .14), .5), (.08, sl, .9)), .16, .2)

def s_g_food(i):    # 통조림과 빵 봉지
    c = lambda p: modes(.12, [780 * p, 1630 * p, 2900 * p], [.03, .02, .01], [1, .7, .4])
    return room(mix(.55, (0, c(1), .7), (.11, c(1.12), .5), (.14, s_paper(2), .4)), .14, .15)

def s_g_rent(i):    # 집세 봉투
    return room(mix(.55, (0, s_paper(3), .7), (.27, lp(rec("impactSoft_heavy_001", 1.1, .2), 1500), .6)), .12, .15)

def chord(fs, d, a, dk):
    t = T(d); return sum(np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t) + .15 * np.sin(6 * np.pi * f * t) for f in fs) * np.clip(t / a, 0, 1) * np.exp(-t / dk)

def s_end_warm(i):  # 엔딩: 집 (느린 오르골)
    c = lambda f, g: (modes(1.8, [f, f * 2, f * 5.4], [.6, .25, .03], [1, .22, .15]), g)
    return room(mix(4.6, *[(a, *c(f, g)) for a, f, g in [(0, 523.3, .6), (.42, 659.3, .55), (.84, 784, .55), (1.3, 1046.5, .5), (1.95, 880, .45), (2.6, 784, .5), (2.62, 523.3, .35)]]), .4, 1.2, IR_HALL)

def s_end_ink(i):   # 엔딩: 담요 밑에서 도는 등사기
    x = []
    for k in range(6): x += [(k * .62, lp(bp(noise(.42), 220, 1100) * np.sin(np.pi * T(.42) / .42) ** 2, 1600), .55), (k * .62 + .4, clack(.45), .55 + .05 * k), (k * .62 + .5, s_paper(k % 4), .3)]
    return room(mix(4.4, *x, (0, norm(chord([110, 164.8, 220], 4.4, 1.2, 4)), .22)), .25, .5)

def s_end_state(i): # 엔딩: 연방 (청사 안내음이 화음으로)
    return room(speaker(mix(4.2, *[(a, fade(norm(chord(f, d, .03, d * .6)), .01, .3), .8) for a, f, d in [(0, [130.8, 196, 261.6], .9), (.8, [116.5, 174.6, 233.1], .9), (1.6, [98, 196, 293.7, 392], 2.5)]]), 180, 2600, 1.8), .6, 1.4, IR_HALL)

def s_end_bad(i):   # 엔딩: 계약 종료 (전원이 내려가듯 가라앉음)
    d = 3.8; t = T(d); f = 38 + 72 * np.exp(-t / 1.1); ph = 2 * np.pi * np.cumsum(f) / SR
    x = sat(np.sin(ph) + .7 * np.sin(2.06 * ph) + .5 * np.sin(3.02 * ph) + .3 * np.sin(4.24 * ph), 1.2) * np.exp(-t / 1.5)
    return room(mix(4.2, (0, s_door(0), .9), (.1, x, .55)), .45, 1.2, IR_HALL)

def s_end_plain(i): # 엔딩: 형광등을 끄고 나감
    return room(mix(3.6, (0, norm(chord([146.8, 220, 261.6], 3.4, .7, 1.6)), .35), (.9, clack(.6), .7), (1.7, s_step(0), .35), (2.25, s_step(1), .28), (2.8, s_step(0), .2)), .3, .8, IR_HALL)


# ---------------------------------------------------------------- 공간음 (끊김 없이 반복, 스테레오)
def loop(x, c=1.5):
    n = int(SR * c); u = np.linspace(0, 1, n); y = x[n:].copy()
    y[-n:] = x[-n:] * np.cos(u * np.pi / 2) + x[:n] * np.sin(u * np.pi / 2)
    return y

def bed(seconds, make):
    if make is a_heart: return np.stack([make(22 * 60 / 66, 0)] * 2, 1)   # 박자가 어긋나지 않게 겹치지 않고 반복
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


def a_cold(d, ch):       # 난방을 끊은 집: 문틈으로 새는 바람 소리만
    n = int(SR * d); sw = shared("cw", lambda: slow(n, 2.1, .15, 1)); w = noise(d)
    f = shared("cf", lambda: slow(n, 1.7, 480, 640)); wh = lp(noise(d), 9) ; wh = wh / np.max(np.abs(wh))
    whistle = np.sin(2 * np.pi * np.cumsum(f) / SR) * (.4 + .6 * np.abs(wh)) * sw ** 2
    return norm(lp(w, 240, 1)) * .28 * (.5 + .5 * sw) + norm(bp(w, 420, 900)) * .22 * sw ** 2 + .035 * whistle

def a_street(d, ch):     # 구역 4의 거리: 바람 · 멀리 전차 · 확성기
    n = int(SR * d); w = norm(lp(noise(d), 330, 1)) * .4 * slow(n, 3, .5, 1)
    def tram():
        t = T(5.5); return norm(lp(bp(noise(5.5), 90, 420) * (1 + .5 * np.sign(np.sin(2 * np.pi * 3.4 * t))), 700) * np.sin(np.pi * t / 5.5) ** 2)
    ev = shared("s", lambda: [(3, tram(), .16, .35), (11.2, lp(s_horn(0), 1300), .05, .8)])
    return far(w, d, ev, ch)

def a_tension(d, ch):    # 경고가 쌓일수록 커지는 낮은 긴장음 (심사실 위에 겹침)
    n = int(SR * d); t = np.arange(n) / SR; k = lambda c: round(c * 20) / 20
    x = np.sin(2 * np.pi * k(73.4) * t) + .8 * np.sin(2 * np.pi * k(77.8) * t + ch) + .45 * np.sin(2 * np.pi * k(146.8) * t) + .35 * np.sin(2 * np.pi * k(155.6) * t + ch) + .12 * np.sin(2 * np.pi * k(311) * t)
    return x * .2 * (.75 + .25 * np.sin(2 * np.pi * .1 * t)) + norm(bp(noise(d), 180, 420)) * .12 * slow(n, 3, .3, 1)

def a_heart(d, ch):      # 한 번만 더 틀리면 끝일 때 · 리나가 위독할 때
    x = np.zeros(int(SR * d)); b = lambda f, l: thump(f, l, .25)
    p = 60 / 66
    for q in range(int(d / p)):
        for o, f, g in [(0, 66, 1), (.26, 58, .7)]:
            y = b(f, .24); a = int((q * p + o) * SR); m = min(len(y), len(x) - a)
            if m > 0: x[a:a + m] += y[:m] * g
    return x + .3 * lp(sat(x, 3), 260)


# 이름: (만드는 함수, 가짓수, 크기 dB = 가장 큰 50ms 구간의 A가중 세기)
FX = {
    "key": (s_key, 6, -29), "hover": (s_hover, 3, -42), "confirm": (s_confirm, 3, -31), "blip": (s_blip, 3, -30),
    "beep": (s_beep, 1, -27), "error": (s_error, 1, -24), "chime": (s_chime, 1, -23), "mail": (s_mail, 1, -27),
    "queue": (s_queue, 1, -29), "paper": (s_paper, 4, -29), "print": (s_print, 1, -27), "stamp": (s_stamp, 2, -23),
    "disk": (s_disk, 2, -30), "v_ok": (s_v_ok, 1, -24), "v_no": (s_v_no, 1, -23), "v_rep": (s_v_rep, 1, -21),
    "siren": (s_siren, 1, -25), "pa": (s_pa, 1, -24), "static": (s_static, 4, -27), "power": (s_power, 1, -23),
    "power_off": (s_power_off, 1, -24), "coin": (s_coin, 1, -27), "step": (s_step, 2, -28), "pen": (s_pen, 3, -32),
    "credit": (s_credit, 1, -28), "wrong": (s_wrong, 1, -21), "tele": (s_tele, 4, -28), "write": (s_write, 4, -31), "omen": (s_omen, 1, -27),
    "shift": (s_shift, 1, -27), "boots_in": (lambda i: s_boots(0), 1, -27), "boots_halt": (lambda i: s_boots(1), 1, -27), "flask": (s_flask, 1, -26), "chair": (s_chair, 1, -26), "drawer": (s_drawer, 1, -28),
    "door": (s_door, 1, -28), "knock": (s_knock, 1, -26), "ring": (s_ring, 1, -28), "tape": (s_tape, 1, -29), "desk": (s_desk, 1, -28),
    "link": (s_link, 1, -29), "ink": (s_ink, 1, -27), "lamp": (s_lamp, 1, -28), "dish": (s_dish, 1, -29), "metal": (s_metal, 1, -29),
    "locker": (s_locker, 1, -27), "horn": (s_horn, 1, -30), "box": (s_box, 1, -28),
    "g_filter": (s_g_filter, 1, -27), "g_heat": (s_g_heat, 1, -27), "g_food": (s_g_food, 1, -27), "g_rent": (s_g_rent, 1, -28),
    "end_warm": (s_end_warm, 1, -25), "end_ink": (s_end_ink, 1, -26), "end_state": (s_end_state, 1, -25), "end_bad": (s_end_bad, 1, -25), "end_plain": (s_end_plain, 1, -26),
}
BEDS = {"room_office": (a_office, 20, -51), "room_hall": (a_hall, 18, -50), "room_home": (a_home, 18, -52),
    "room_cold": (a_cold, 18, -46), "room_street": (a_street, 18, -49), "room_tension": (a_tension, 20, -46), "room_heart": (a_heart, 20, -55)}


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
            rng = np.random.default_rng(sum(map(ord, n)) * 97 + i)
            if not only or n in only: save("%s_%d" % (n, i + 1) if c > 1 else n, f(i), l)
    for n, (f, d, l) in BEDS.items():
        rng = np.random.default_rng(sum(map(ord, n)) * 7); EV.clear()
        if not only or n in only: save(n, bed(d, f), l, True)
