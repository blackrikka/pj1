"""일본어 글꼴을 게임에 쓰이는 글자(+가나 · 기호 전체)만 남기도록 줄입니다.
사용법: python subset_ja_fonts.py <원본 TTF 폴더> <출력 폴더>  (fontTools 필요)
번역을 바꾸면 다시 실행해야 새 글자가 들어갑니다."""
import json, os, sys
from fontTools import subset
from fontTools.ttLib import TTFont

HERE = os.path.dirname(os.path.abspath(__file__))
src, dst = sys.argv[1], sys.argv[2]
ja = json.load(open(os.path.join(HERE, "..", "..", "data", "lang", "ja.json"), encoding="utf-8"))
text = json.dumps(ja, ensure_ascii=False)
chars = set(text)
chars |= {chr(c) for c in range(0x20, 0x7F)}            # ASCII
chars |= {chr(c) for c in range(0x3000, 0x30FF + 1)}    # 기호 · 히라가나 · 가타카나
chars |= {chr(c) for c in range(0xFF01, 0xFF5F)}        # 전각 영숫자
chars |= set("・…—–―‘’“”「」『』【】〜×÷→←↑↓▲▶◆●▣▤⚑✓◇")
unicodes = sorted(ord(c) for c in chars)
for name in ["NotoSansJP", "Yomogi"]:   # Noto: 갈무리에 없는 일본어 글자 · Yomogi: 일본어 손글씨 게시글
    f = TTFont(os.path.join(src, name + "-full.ttf"))
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    s = subset.Subsetter(opts)
    s.populate(unicodes=unicodes)
    s.subset(f)
    # 줄 높이를 Pretendard 와 같게 (0.952 / -0.241 em): 한국어 화면과 같은 배치에 들어가도록
    upm = f["head"].unitsPerEm
    asc, desc = round(0.952 * upm), round(-0.241 * upm)
    f["hhea"].ascent, f["hhea"].descent, f["hhea"].lineGap = asc, desc, 0
    os2 = f["OS/2"]
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = asc, desc, 0
    os2.usWinAscent, os2.usWinDescent = asc, -desc
    os2.fsSelection |= 1 << 7   # USE_TYPO_METRICS
    out = os.path.join(dst, name + ".ttf")
    f.save(out)
    print(name, os.path.getsize(out) // 1024, "KB")
