#!/usr/bin/env python3
"""게임 안 효과음과 공간음을 만듭니다. → audio/fx/*.ogg  (타이틀 음악 audio/bgm_title.ogg 는 건드리지 않음)

모든 소리는 실제 녹음입니다. 사인파나 잡음을 계산해서 만든 소리는 쓰지 않습니다.
 - 재료: tools/sfx_src/<묶음>/<이름>.mp3 (CC0, 출처는 tools/sfx_src/LICENSE.txt)
 - 하는 일: 필요한 부분만 자르기 · 높낮이 조금 바꾸기 · 두세 개 겹치기 · 먼 소리에만 울림 더하기 · 크기 맞추기

  pip install numpy scipy soundfile
  python3 tools/gen_sfx.py [이름 …]      # godot/ 에서 실행. ffmpeg 필요
"""
import os, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "sfx_src")
OUT = os.path.join(HERE, "..", "audio", "fx")
PACK = {"o": "opengameart", "f": "freesound", "r": "rpg-audio", "i": "impact-sounds", "u": "ui-audio", "c": "casino-audio", "n": "interface-sounds"}
USED = set()


# ---------------------------------------------------------------- 도구
def flt(x, f, kind, o=2): return sosfilt(butter(o, f, kind, fs=SR, output="sos"), x)
def lp(x, f, o=2): return flt(x, f, "low", o)
def hp(x, f, o=2): return flt(x, f, "high", o)
def bp(x, lo, hi, o=2): return flt(x, [lo, hi], "band", o)
def norm(x): return x / (np.max(np.abs(x)) + 1e-9)

def fade(x, a=0.001, r=0.02):
    x = x.copy(); n = max(1, min(len(x), int(SR * a))); m = max(1, min(len(x), int(SR * r)))
    x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 2
    return x

CACHE = {}
def raw(name):
    """"o/typewriter-1" → 녹음 전체 (모노, 최대 1)"""
    if name not in CACHE:
        p, n = name.split("/"); USED.add(PACK[p] + "/" + n)
        x, sr = sf.read(os.path.join(SRC, PACK[p], n + ".mp3"))
        if x.ndim > 1: x = x.mean(1)
        CACHE[name] = norm(x if sr == SR else resample_poly(x, SR, sr))
    return CACHE[name]

def rec(name, a=0.0, b=None, speed=1.0, r=0.03, at=0.001):
    """녹음에서 a~b초를 잘라 speed 배로 돌림. 앞의 빈 곳은 자름"""
    x = raw(name)[int(a * SR):None if b is None else int(b * SR)]
    if a == 0: x = x[max(0, np.argmax(np.abs(x) > .04 * np.max(np.abs(x))) - 60):]
    if speed != 1: x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    return norm(fade(x, at, r))

def strikes(name, gap=.07, thr=.22):
    """타자 · 연필처럼 이어지는 녹음에서 한 번 한 번의 시작 위치(초)"""
    x = np.abs(raw(name)); w = int(.004 * SR); e = np.sqrt((x[:len(x) // w * w].reshape(-1, w) ** 2).mean(1)); out = []
    for i in range(1, len(e)):
        if e[i] > thr * e.max() and e[i] > 2.2 * e[max(0, i - 4):i].min() and (not out or i * w / SR - out[-1] > gap): out.append(i * w / SR)
    return [max(0, t - .006) for t in out]

def mix(*parts):
    """parts = (시작 초, 신호, 크기)"""
    out = np.zeros(max(int(SR * at) + len(x) for at, x, g in parts))
    for at, x, g in parts: i = int(SR * at); out[i:i + len(x)] += x * g
    return out

def _ir(d, dark):
    n = int(SR * d); t = np.arange(n) / SR; q = np.random.default_rng(7)
    ir = hp(lp(q.normal(0, 1, n) * np.exp(-t / (d / 5.5)), dark), 220); ir[:int(.006 * SR)] = 0
    return ir / np.sqrt(np.sum(ir ** 2))
ROOM, HALL = _ir(.45, 4200), _ir(1.9, 2400)

def air(x, wet=.12, ir=ROOM, tail=.25):
    """같은 방 안에서 난 것처럼 옅은 울림. 먼 소리는 HALL"""
    y = np.concatenate([x, np.zeros(int(SR * tail))]); w = fftconvolve(y, ir)[:len(y)]
    return fade(norm(y) + norm(w) * wet, .0005, min(tail, .4) * .8)

def distant(x, cut=1200, wet=.5, tail=1.2): return air(lp(x, cut), wet, HALL, tail)
def tinny(x): return norm(bp(np.tanh(norm(x) * 1.6), 380, 3400))      # 벽에 달린 확성기 · 전화기


# ---------------------------------------------------------------- 단말기
def key(i):                                                            # 자판 한 번
    t = strikes("o/typing-1", .1); k = t[(3 + 3 * i) % len(t)]
    return hp(rec("o/typing-1", k, k + .11, r=.05), 160)
def hover(i): return lp(rec("u/switch%d" % [13, 14, 12][i], speed=.8), 5000)
def confirm(i):                                                        # 마우스 누름 · 뗌
    return lp(mix((0, rec("u/mouseclick1", speed=[.82, .88, .78][i]), 1), (.075, rec("u/mouserelease1", speed=[.85, .8, .9][i]), .55)), 7500)
def blip(i): return lp(rec("u/switch%d" % [10, 17, 18][i], speed=.95), 5200)
def beep(i): return lp(rec("o/alarm-1", 0, .11, speed=.6), 4200)
def error(i): return air(mix((0, rec("u/switch11", speed=.8), .8), (.0, rec("i/impactTin_medium_001", speed=.8), .9), (.13, rec("i/impactTin_medium_001", speed=.72), .8)), .1)
def disk(i): return air(mix((0, rec("r/beltHandle1", speed=.8), .25), (.1, rec(["r/metalLatch", "r/metalClick"][i], speed=.8), .9), (.36, rec("u/switch38", speed=.85), .7)), .08)
def static(i): a = [.3, 1.4, 2.6, 3.7][i]; return lp(rec("o/electric-1", a, a + [.22, .16, .3, .2][i], r=.08, at=.004), 6500)
def power(i): return mix((0, rec("o/lever-1", speed=.75), 1), (.05, lp(rec("o/electric-1", 1.0, 1.35, r=.25, at=.01), 5000), .28), (.12, lp(rec("f/generator-2", 2, 3.7, at=.5, r=1.0), 700), .35))
def power_off(i): return mix((0, rec("o/lever-2", speed=.68), 1), (0, lp(rec("f/generator-2", 5, 5.8, r=.7, at=.002), 600), .4))

# ---------------------------------------------------------------- 종이 · 필기 · 타자
def paper(i): return rec("o/page_turn-%d" % [1, 2, 3, 4][i], speed=.95)
def pen(i):
    t = strikes("o/pencil-1", .09, .3); a = t[[0, 2, 4][i] % len(t)]; return lp(rec("o/pencil-1", a, a + .34, r=.08, at=.006), 7000)
def write(i):
    t = strikes("o/pencil-1", .07, .25); a = t[(1 + 2 * i) % len(t)]; return lp(rec("o/pencil-1", a, a + .1, r=.05, at=.004), 6500)
def tele(i):                                                           # 타자기 활자 한 번
    n = "o/typewriter-%d" % [1, 2, 3, 4][i]; t = strikes(n)[0]; return lp(rec(n, t, t + .13, speed=.92, r=.07), 7500)
def print_(i):                                                         # 타자기로 줄줄이 친 뒤 종이를 뽑음
    s = [tele(k % 4) for k in range(9)]; ts = np.cumsum([0, .1, .085, .12, .08, .1, .09, .14, .08])
    return air(mix(*[(t, x, .55 + .3 * ((k * 7) % 3) / 2) for k, (t, x) in enumerate(zip(ts, s))], (.95, rec("o/lever-1"), .6), (1.08, rec("o/paper-2"), .9)), .1)
def stamp(i): return air(mix((0, rec("r/bookPlace%d" % (i + 1)), 1), (.02, rec("i/impactWood_medium_00%d" % (i + 1)), .55)), .12)
def ink(i): return air(mix((0, rec("o/lever-2", speed=.8), .7), (.12, rec("o/page_turn-5"), .9), (.95, rec("o/page_turn-3"), .7), (1.3, rec("o/lever-1", speed=.85), .6)), .12)

# ---------------------------------------------------------------- 판정
def v_ok(i): return air(mix((0, rec("u/switch7", speed=.8), .8), (.05, rec("r/bookPlace3"), .7), (.12, rec("o/page_turn-1", speed=1.05), .75)), .1)
def v_no(i): return air(mix((0, rec("r/bookPlace2", speed=.85), .95), (0, rec("i/impactWood_medium_000", speed=.9), .5), (.09, rec("o/paper-4", speed=.95), .85)), .1)
def v_rep(i): return air(mix((0, rec("o/camera-2"), .85), (.42, lp(rec("r/doorClose_4", speed=.78), 3500), 1)), .3, HALL, 1.1)
def credit(i): return lp(rec("r/handleCoins2", speed=1.0), 7500)
def wrong(i): return air(mix((0, rec("i/impactPlate_heavy_000", speed=.8), 1), (.03, lp(rec("o/electric-1", 1.9, 2.3, r=.25, at=.002), 4200), .45), (.2, rec("o/lever-1", speed=.6), .5)), .18)
def omen(i): return fade(lp(rec("o/sting-4", 0, 3.6, r=1.6, at=.05), 900), .05, 1.4)

# ---------------------------------------------------------------- 알림
def chime(i): return air(rec("o/chime-3"), .14, HALL, .8)
def mail(i): return air(rec("o/ding-1", speed=.9), .1)
def queue(i): return air(mix((0, rec("u/switch33", speed=.75), .55), (.3, rec("o/ding-4", r=.4), .8)), .16, HALL, .8)
def pa(i): return air(mix((0, tinny(rec("u/switch16", speed=.7)), .5), (.25, tinny(rec("o/doorbell-1", speed=.85)), .9)), .3, HALL, .9)
def siren(i): return distant(rec("o/siren-1", 0, 4.6, speed=.92, at=.6, r=1.6), 1100, .7, 1.4)
def shift(i): return distant(rec("o/steam_whistle-1", speed=.8, at=.08, r=.4), 1700, .7, 1.6)
def ring(i):
    x = tinny(rec("o/phone_ring-1", 0, 3.3, r=.3)); return air(lp(x, 2200), .12)
def lamp(i): return lp(rec("o/alarm-1", speed=.62), 3000)
def link(i): return mix((0, rec("u/switch19", speed=.8), .8), (.16, tinny(rec("o/electric-1", 3.2, 3.75, at=.03, r=.2)), .35), (.78, rec("u/switch16", speed=.8), .8))
def tape(i): return mix((0, rec("r/metalLatch", speed=.75), .9), (.12, lp(rec("f/generator-1", 1, 2.2, at=.1, r=.6), 1600), .18), (.3, rec("u/switch34", speed=.8), .4))

# ---------------------------------------------------------------- 사건 · 장면
def foot(k, sp=.95): return mix((0, rec("i/footstep_concrete_00%d" % (k % 5), speed=sp), 1), (0, rec("r/footstep0%d" % (k % 8), speed=sp), .8))
def step(i): return air(foot(i * 2, .9), .3, HALL, .6)
def boots_in(i):
    ev = []
    for m, (o, g) in enumerate([(0, 1), (.09, .7), (.17, .6)]):        # 세 사람, 발이 조금씩 어긋남
        for k in range(6): ev.append((o + k * .5, foot(k + m * 2, .85 + .05 * m), g * (.25 + .15 * k)))
    return air(lp(mix(*ev), 3200), .4, HALL, 1.0)
def boots_halt(i): return air(lp(mix(*[(k * .5, foot(k, .86), .45 + .15 * k) for k in range(4)], (2.0, foot(4, .8), 1), (2.07, foot(1, .8), .9)), 3400), .35, HALL, .9)
def flask(i): return air(mix((0, rec("o/clang-4", speed=.6), .8), (.03, rec("r/metalPot3", speed=.95), .9), (.8, rec("i/impactMetal_light_001", speed=.8), .3)), .2)
def chair(i): return air(mix((0, rec("r/creak2", speed=.9), .6), (.72, rec("i/impactWood_heavy_000"), 1), (.72, rec("o/hammer-1", speed=.8), .5)), .18)
def drawer(i): return air(mix((0, rec("r/doorOpen_1", .05, .6, r=.15), .6), (.45, rec("o/paper-3"), .8), (1.05, rec("r/doorClose_2", speed=1.05), .7)), .12)
def door(i): return distant(rec("f/gate-2", 0, 2.4, r=.8, speed=.85), 1500, .6)
def knock(i): return air(mix(*[(t, rec("i/impactWood_medium_00%d" % k, speed=1.05), g) for t, k, g in [(0, 2, .8), (.21, 0, .9), (.42, 4, 1)]]), .18)
def desk(i): return air(mix((0, rec("i/impactWood_light_000"), .9), (.16, rec("i/impactWood_light_002"), 1)), .1)
def dish(i): return air(mix((0, rec("f/porcelain-1"), .8), (.35, rec("o/dishes-2"), .7)), .1)
def metal(i): return air(rec("i/impactMetal_light_003", speed=.85), .1)
def locker(i): return air(mix((0, rec("r/metalLatch", speed=.8), .5), (.16, rec("r/doorClose_1", speed=.9), 1), (.36, rec("i/impactPlate_medium_001", speed=.8), .5)), .2)
def horn(i): return distant(tinny(rec("f/trumpet-2", speed=.9, r=.3)), 1500, .8, 1.4)
def box(i): return air(rec("o/chime-1"), .15, HALL, .7)
def coin(i): return lp(rec("o/cash-1", speed=.97, r=.2), 7500)
def g_filter(i): return air(mix((0, rec("i/impactTin_medium_003", speed=.9), .8), (.13, rec("r/metalClick", speed=.85), .7)), .1)
def g_heat(i): return air(mix((0, rec("i/impactTin_medium_004", speed=.75), .9), (.12, lp(rec("o/pour-2", .1, 1.1, r=.4), 2600), .5)), .1)
def g_food(i): return air(mix((0, rec("i/impactTin_medium_000", speed=1.0), .8), (.18, lp(rec("o/plastic-2"), 6500), .7)), .08)
def g_rent(i): return mix((0, rec("o/paper-2"), .8), (.34, lp(rec("r/handleCoins", speed=.95, r=.2), 7000), .55))

# ---------------------------------------------------------------- 엔딩: 음악 대신 그 자리에서 날 법한 소리
def end_warm(i): return air(mix((0, rec("o/chime-1", speed=.8), .7), (1.05, rec("o/chime-1", speed=1.0), .6), (2.1, rec("o/chime-1", speed=.9), .7)), .3, HALL, 1.6)
def end_ink(i): return air(mix((0, print_(0), 1), (1.9, rec("o/page_turn-5"), .8), (2.7, rec("o/typewriter-3"), .7), (3.3, rec("o/bell-3", speed=1.2), .35)), .15, HALL, 1.0)
def end_state(i): return air(lp(mix((0, rec("i/impactBell_heavy_001", speed=.62), 1), (2.0, rec("i/impactBell_heavy_001", speed=.62), .9)), 2600), .4, HALL, 1.8)
def end_bad(i): return air(mix((0, rec("i/impactPlate_heavy_002", speed=.6), 1), (.0, lp(rec("o/clang-1", speed=.6), 1400), .6), (.9, rec("o/lever-2", speed=.55), .4)), .5, HALL, 1.8)
def end_plain(i): return air(mix((0, rec("o/lever-1", speed=.75), .8), *[(.8 + k * .56, lp(foot(k), 3200 - 380 * k), .6 - .09 * k) for k in range(5)], (3.9, lp(rec("r/doorClose_4", speed=.85), 1100), .5)), .35, HALL, 1.2)


# ---------------------------------------------------------------- 공간음 (끊김 없이 반복, 스테레오)
def loop(x, c):
    n = int(SR * c); u = np.linspace(0, 1, n) * np.pi / 2; y = x[n:].copy()
    y[-n:] = x[-n:] * np.cos(u) + x[:n] * np.sin(u)
    return y

def field(name, d, cut, c=1.5, lo=40):
    """긴 녹음을 좌우가 다른 자리에서 시작하게 펼쳐 넓은 배경으로. 짧은 녹음은 겹쳐 이음"""
    x = hp(lp(raw(name)[int(.3 * SR):-int(.6 * SR)], cut), lo); x = loop(x, min(c, len(x) / SR / 4))
    k = int(np.ceil((d + c) * SR / len(x))) + 1; y = np.tile(x, k); n = int((d + c) * SR); s = len(x) // 2
    out = np.stack([loop(y[:n], c), loop(y[s:s + n], c)], 1)
    return out / np.sqrt(np.mean(out ** 2)) * .1

def place(bed, *evs):
    """evs = (시작 초, 신호, 크기, 왼쪽 0 ~ 오른쪽 1). 끝을 넘으면 앞으로 이어짐"""
    n = len(bed)
    for at, x, g, p in evs:
        idx = (int(at * SR) + np.arange(len(x))) % n
        for ch, w in [(0, 1 - p), (1, p)]: np.add.at(bed[:, ch], idx, norm(x) * g * w * 1.4)
    return bed

def room_office():       # 환풍기와 기계실 · 옆 칸에서 가끔 치는 타자 · 멀리 닫히는 문
    b = field("f/generator-2", 24, 620) + .5 * field("f/fridge-1", 24, 900)
    ty = lp(air(hp(rec("o/typing-1", .2, 3.2, r=.3, at=.1), 160), .6, HALL, 1), 1300)
    return place(b, (4, ty, .26, .8), (14.5, distant(rec("r/doorClose_4", speed=.85), 700), .26, .2), (18, ty[:int(1.8 * SR)] * np.linspace(1, .2, int(1.8 * SR)), .18, .7))
def room_hall():         # 줄 선 사람들의 웅성거림 · 발소리
    b = field("o/crowd-1", 13, 900)
    return place(b, *[(2 + .6 * k, lp(step(k % 2), 1300), .17 + .05 * (k % 3), .2 + .07 * k) for k in range(7)], (9.5, distant(rec("r/doorClose_2"), 900), .2, .75))
def room_home():         # 창밖 바람 · 벽시계
    b = .75 * field("o/wind-4", 13, 520); c = lp(rec("o/clock_tick-3"), 2600)
    return place(b, *[(k * 1.0, c if k % 2 else c * .8, .13 if k % 2 else .10, .66) for k in range(13)])
def room_cold(): return field("o/wind-4", 13, 1300)
def room_street():       # 먼 차 소리 · 바람 · 까마귀
    b = .8 * field("f/traffic-2", 13, 700) + .5 * field("o/wind-4", 13, 800)
    return place(b, (5.2, distant(rec("o/crow-1"), 1900), .17, .75), (6.1, distant(rec("o/crow-1", speed=.95), 1700), .12, .78))
def room_tension():      # 경고가 쌓일수록 커지는 기계의 떨림 (심사실 위에 겹침)
    x = field("f/generator-1", 12, 420); n = len(x); return x * (.7 + .3 * np.sin(np.linspace(0, 4 * np.pi, n) - np.pi / 2))[:, None]
def room_heart():        # 한 번만 더 틀리면 끝일 때 · 리나가 위독할 때
    t = strikes("o/heartbeat-1", .2, .3); h = rec("o/heartbeat-1", t[0], t[0] + .62, r=.15, at=.01); n = int(.92 * SR); y = np.zeros(n * 12)
    for k in range(12): y[k * n:k * n + len(h)] += h[:n]
    return np.stack([y, y], 1)


# 이름: (만드는 함수, 가짓수, 크기 dB = 가장 큰 50ms 구간의 A가중 세기)
FX = {
    "key": (key, 6, -31), "hover": (hover, 3, -47), "confirm": (confirm, 3, -34), "blip": (blip, 3, -34),
    "beep": (beep, 1, -31), "error": (error, 1, -27), "chime": (chime, 1, -26), "mail": (mail, 1, -28),
    "queue": (queue, 1, -29), "paper": (paper, 4, -29), "print": (print_, 1, -28), "stamp": (stamp, 2, -25),
    "disk": (disk, 2, -31), "v_ok": (v_ok, 1, -25), "v_no": (v_no, 1, -25), "v_rep": (v_rep, 1, -23),
    "siren": (siren, 1, -27), "pa": (pa, 1, -26), "static": (static, 4, -31), "power": (power, 1, -26),
    "power_off": (power_off, 1, -26), "coin": (coin, 1, -28), "step": (step, 2, -28), "pen": (pen, 3, -32),
    "credit": (credit, 1, -31), "wrong": (wrong, 1, -23), "tele": (tele, 4, -31), "write": (write, 4, -33), "omen": (omen, 1, -30),
    "shift": (shift, 1, -28), "boots_in": (boots_in, 1, -27), "boots_halt": (boots_halt, 1, -27), "flask": (flask, 1, -27), "chair": (chair, 1, -27), "drawer": (drawer, 1, -29),
    "door": (door, 1, -28), "knock": (knock, 1, -26), "ring": (ring, 1, -29), "tape": (tape, 1, -30), "desk": (desk, 1, -28),
    "link": (link, 1, -30), "ink": (ink, 1, -28), "lamp": (lamp, 1, -31), "dish": (dish, 1, -30), "metal": (metal, 1, -30),
    "locker": (locker, 1, -28), "horn": (horn, 1, -31), "box": (box, 1, -29),
    "g_filter": (g_filter, 1, -29), "g_heat": (g_heat, 1, -29), "g_food": (g_food, 1, -29), "g_rent": (g_rent, 1, -29),
    "end_warm": (end_warm, 1, -27), "end_ink": (end_ink, 1, -28), "end_state": (end_state, 1, -26), "end_bad": (end_bad, 1, -26), "end_plain": (end_plain, 1, -27),
}
BEDS = {"room_office": (room_office, -50), "room_hall": (room_hall, -47), "room_home": (room_home, -51),
    "room_cold": (room_cold, -47), "room_street": (room_street, -47), "room_tension": (room_tension, -46), "room_heart": (room_heart, -52)}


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
    if not is_bed: x = hp(x, 65)          # 작은 스피커에서 뭉치는 아주 낮은 소리 정리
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
            if not only or n in only: save("%s_%d" % (n, i + 1) if c > 1 else n, f(i), l)
    for n, (f, l) in BEDS.items():
        if not only or n in only: save(n, f(), l, True)
    if not only:             # 쓰지 않는 재료가 남아 있으면 알려 줌
        have = {os.path.join(os.path.basename(d), f[:-4]) for d, _, fs in os.walk(SRC) for f in fs if f.endswith(".mp3")}
        print("재료 %d개 · 안 쓰는 것: %s" % (len(USED), sorted(have - USED) or "없음"))
