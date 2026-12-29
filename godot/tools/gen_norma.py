#!/usr/bin/env python3
"""총괄 AI 노르마의 도트 초상 (48×48 네 표정을 가로로 이어 붙임) → images/norma.png
표정 순서: 평소 · 눈 감음 · 말함 · 지적. 화면에서는 인사 창 4배, 안내 상자 1배로 씁니다.
사용: python3 tools/gen_norma.py   (Pillow 필요)"""
import math, os
from PIL import Image

N = 48
PAL = ["#0c1512", "#13231c", "#1d382b", "#2d553e", "#47785a", "#73a57a", "#a8cf9a", "#d9efc4"]
PAL = [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in PAL]
AMBER, AMBER_D = (232, 178, 86), (150, 98, 40)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def tone(x, y, v):
    """0~7 밝기를 4×4 디더로 단계 나눔"""
    v = max(0.0, min(7.0, v))
    lo = int(v)
    return PAL[min(7, lo + (1 if (v - lo) * 16 > BAYER[y % 4][x % 4] + 0.5 else 0))]


def ell(x, y, cx, cy, rx, ry):
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2


def face(kind):
    im = Image.new("RGB", (N, N))
    px = im.load()
    c = 23.5
    for y in range(N):
        for x in range(N):
            dx = abs(x - c)
            # 배경: 어두운 유리 + 회사의 눈 문양 (머리 뒤 후광)
            r = math.hypot(x - c, y - 20)
            flat = False
            v = 0.55 - r * 0.012
            eye = abs(ell(x, y, c, 20, 23, 15.5) - 1)
            if eye < 0.085:
                v = 2.6
            if abs(r - 18.5) < 0.6:
                v = 2.0
            # 어깨 · 제복
            sh = 37.5 + (dx / 21.0) ** 2.4 * 9
            if y >= sh:
                v = 2.1 - (y - sh) * 0.05 - (0.5 if x > c else 0)
                if y - sh < 1:
                    v = 3.4
            # 목
            if dx < 4.6 and 31 <= y < 40:
                v = 4 - (1 if x > c else 0) - (1 if y < 35 else 0)
                flat = True
            # 옷깃: 목을 감싸는 높은 깃
            if 36 <= y < 42 and 3.2 + (y - 36) * 0.3 <= dx < 7.2 + (y - 36) * 0.5:
                v = 5 if x < c else 4
                flat = True
            # 단발머리 (뒤)
            hair = ell(x, y, c, 18.5, 13.2, 13.8) < 1 or (dx < 13.0 and 18 <= y < 31 - (dx < 9) * 0)
            if hair and not (dx < 4.6 and y >= 31):
                # 정수리를 가로지르는 윤기 한 줄 + 왼쪽 가장자리의 빛
                band = abs(y - 9.5 - (dx / 13.0) ** 2 * 5)
                v = 2.0 if x < c + 6 else 1.6
                if band < 1.3 and dx < 11:
                    v = 3.6 if x < c + 3 else 2.8
                if ell(x, y, c, 18.5, 12.2, 12.8) >= 1 and dx > 11 or ell(x, y, c, 18.5, 12.2, 12.8) >= 1 and y < 18:
                    v = 4.0 if x < c else 3.0
                flat = True
            # 얼굴: 거의 대칭, 왼쪽 위에서 비추는 빛
            jaw = 9.1 - max(0, y - 25) ** 1.7 * 0.17
            if 13 <= y < 34 and dx < jaw and ell(x, y, c, 21, 9.6, 13) < 1:
                v = 6 if x < 27 - max(0, y - 25) * 0.7 else 5   # 두 단계로 딱 끊은 명암
                if dx > jaw - 1.3 and y > 24:
                    v -= 1
                flat = True
            # 앞머리: 자로 자른 듯 반듯함
            if y in (13, 14, 15) and dx < 9.4:
                v = 2.0 if y < 15 else 1.0
                flat = True
            if y == 16 and dx < 9:
                v, flat = 4.0, True
            px[x, y] = PAL[int(round(v))] if flat else tone(x, y, v)

    def put(x, y, col):   # 좌우 대칭으로 찍음
        px[x, y] = col
        px[47 - x, y] = col

    dark, mid, lit = PAL[1], PAL[3], PAL[7]
    # 눈썹
    for x in range(16, 21):
        put(x, 18 if kind != 3 else 17 + (x > 18), PAL[2])
    # 눈
    if kind == 1:
        for x in range(16, 21):
            put(x, 22, dark)
    else:
        for x in range(16, 21):
            put(x, 20, dark)
            put(x, 21, lit)
            put(x, 22, lit)
        put(16, 22, mid)
        put(20, 21, PAL[6])
        for y in (21, 22):
            for x in (18, 19):
                put(x, y, AMBER if kind == 3 or y == 21 else AMBER_D)
        if kind == 3:
            put(18, 21, (255, 226, 150))
        for x in range(17, 20):
            put(x, 23, PAL[5])
    # 코
    px[24, 25] = PAL[4]
    px[24, 26] = PAL[4]
    px[23, 27] = PAL[4]
    px[24, 27] = PAL[3]
    # 입: 눈은 웃지 않고 입꼬리만 늘 똑같이 올라가 있음
    if kind == 2:
        for x in range(21, 24):
            put(x, 29, PAL[2])
            put(x, 30, dark)
        put(22, 31, PAL[3])
        put(23, 31, PAL[3])
        put(20, 29, PAL[3])
    else:
        for x in range(21, 24):
            put(x, 30, PAL[2])
        put(20, 29, PAL[2])
        put(19, 28, PAL[4])
        put(22, 31, PAL[5])
        put(23, 31, PAL[5])
    # 깃의 이름표 (켜져 있다는 표시등)
    px[31, 44] = AMBER
    px[32, 44] = AMBER
    px[33, 44] = AMBER_D
    return im


def main():
    out = Image.new("RGB", (N * 4, N))
    for i in range(4):
        out.paste(face(i), (N * i, 0))
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "images", "norma.png")
    out.save(p)
    print(os.path.normpath(p), out.size)


if __name__ == "__main__":
    main()
