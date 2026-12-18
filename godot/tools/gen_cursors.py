#!/usr/bin/env python3
"""마우스 커서 도트 이미지 생성 → images/cursors/*.png (흰 바탕 + 검은 윤곽 + 2배 확대, 어두운 화면에서도 잘 보임)"""
import os
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "images", "cursors")
os.makedirs(OUT, exist_ok=True)
ART = {
"arrow": ["k..........","kk.........","kwk........","kwwk.......","kwwwk......","kwwwwk.....","kwwwwwk....","kwwwwwwk...","kwwwwwwwk..","kwwwwwwwwk.","kwwwwwkkkkk","kwwkwwk....","kwk.kwwk...","kk..kwwk...","k....kwwk..",".....kwwk..","......kk..."],
"hand": ["....kk.......","...kwwk......","...kwwk......","...kwwk......","...kwwkkk....","...kwwkwwkkk.","kk.kwwkwwkwwk","kwkkwwwwwkwwk","kwwkwwwwwwwwk",".kwwwwwwwwwwk",".kwwwwwwwwwwk","..kwwwwwwwwk.","..kwwwwwwwwk.","...kwwwwwwk..","...kwwwwwwk..","....kkkkkk..."],
"ibeam": ["kkk.kkk","kwwkwwk","kkwwwkk","..kwk..","..kwk..","..kwk..","..kwk..","..kwk..","..kwk..","..kwk..","kkwwwkk","kwwkwwk","kkk.kkk"],
"cross": ["......kkk......","......kwk......","......kwk......","......kwk......","......kwk......","......kwk......","kkkkkkkwkkkkkkk","kwwwwwwwwwwwwwk","kkkkkkkwkkkkkkk","......kwk......","......kwk......","......kwk......","......kwk......","......kwk......","......kkk......"],
}
COL = {"k": (16, 20, 28, 255), "w": (245, 240, 220, 255)}
for name, rows in ART.items():
    h, w = len(rows), max(len(r) for r in rows)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in COL:
                im.putpixel((x, y), COL[c])
    im.resize((w * 2, h * 2), Image.NEAREST).save(os.path.join(OUT, name + ".png"))
print("ok")
