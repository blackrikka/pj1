#!/usr/bin/env python3
"""게임 아이콘 생성 (32×32 도트 → 256×256). icon.png / icon.ico / icon.svg 를 갱신합니다."""
import os
from PIL import Image, ImageDraw

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
N = 32
def C(h): return tuple(int(h[i:i+2], 16) for i in (1, 3, 5)) + (255,)
NAVY, NAVY2, AMBER, AMBER_B, COOL = C("#11161e"), C("#19222c"), C("#d9a84e"), C("#f1d393"), C("#7fa3c2")
FACE, FACE_L, FACE_D, TITLE, INK = C("#b3ad97"), C("#d8d3bd"), C("#736d59"), C("#3d5457"), C("#2d2a22")

im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
# 바탕 (모서리를 깎은 네이비)
d.rectangle([0, 2, 31, 29], fill=NAVY); d.rectangle([2, 0, 29, 31], fill=NAVY); d.rectangle([1, 1, 30, 30], fill=NAVY)
# OS 창
d.rectangle([3, 4, 28, 27], fill=FACE)
d.line([3, 4, 28, 4], fill=FACE_L); d.line([3, 4, 3, 27], fill=FACE_L)
d.line([3, 27, 28, 27], fill=FACE_D); d.line([28, 4, 28, 27], fill=FACE_D)
d.rectangle([4, 5, 27, 8], fill=TITLE)
for x in (23, 25):
    d.rectangle([x, 6, x + 1, 7], fill=FACE)
d.rectangle([5, 6, 12, 7], fill=C("#8fa9a6"))
# 어두운 화면
d.rectangle([5, 10, 26, 25], fill=NAVY2)
for y in range(11, 25, 2):
    d.line([5, y, 26, y], fill=C("#1d2833"))
# 감시하는 눈
eye = [(16, 17, 9, 5)]
cx, cy = 15.5, 17.5
for y in range(10, 26):
    for x in range(5, 27):
        dx, dy = (x + 0.5 - 16) / 9.5, (y + 0.5 - 17.5) / 5.2
        r = dx * dx + dy * dy
        if r <= 1.0:
            d.point((x, y), fill=AMBER if r > 0.62 else C("#0c1117"))
for y in range(13, 23):
    for x in range(12, 21):
        r = ((x + 0.5 - 16) ** 2 + (y + 0.5 - 17.5) ** 2) ** 0.5
        if r <= 3.6:
            d.point((x, y), fill=COOL if r > 1.7 else C("#0c1117"))
d.point((14, 16), fill=AMBER_B); d.point((15, 16), fill=AMBER_B)
# 눈꼬리 선
d.line([4, 17, 5, 17], fill=AMBER); d.line([26, 17, 27, 17], fill=AMBER)
# 아래 상태 점
d.rectangle([6, 23, 8, 24], fill=C("#c9553f"))
big = im.resize((256, 256), Image.NEAREST)
big.save(os.path.join(HERE, "icon.png"))
big.save(os.path.join(HERE, "icon.ico"), sizes=[(256, 256), (128, 128), (64, 64), (48, 48), (32, 32), (16, 16)])
# SVG (도트를 사각형으로)
rects = []
for y in range(N):
    for x in range(N):
        r, g, b, a = im.getpixel((x, y))
        if a:
            rects.append('<rect x="%d" y="%d" width="8" height="8" fill="#%02x%02x%02x"/>' % (x * 8, y * 8, r, g, b))
open(os.path.join(HERE, "icon.svg"), "w").write('<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256" shape-rendering="crispEdges">\n' + "\n".join(rects) + "\n</svg>\n")
print("ok")
