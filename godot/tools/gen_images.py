#!/usr/bin/env python3
"""게시물 첨부 사진을 OpenAI GPT Image 2.5 로 생성합니다.

결과는 godot/images/photos/<종류>_<번호>.png 로 저장되고, 게임은 이 파일이 있으면
코드로 그린 픽셀 그림 대신 이 사진을 씁니다 (없으면 픽셀 그림 그대로).

사용법 (godot 폴더에서):
  OPENAI_API_KEY=... python3 tools/gen_images.py                 # 없는 사진만 생성
  python3 tools/gen_images.py --kinds rally flyer --force        # 특정 종류 다시 생성
  python3 tools/gen_images.py --model gpt-image-2.5-sunburst      # 최고 품질 모델
  python3 tools/gen_images.py --dry-run                          # 프롬프트만 출력
  python3 tools/gen_images.py --prompts                          # ChatGPT 에 붙여 넣을 프롬프트 목록 (tools/photo_prompts.md)
  python3 tools/gen_images.py --import ~/Downloads/photos        # ChatGPT 에서 받은 이미지 가져오기

API 키가 없을 때: ChatGPT 앱(이미지 생성 = GPT Image 2.5)에 photo_prompts.md 의 프롬프트를 넣어 만들고,
파일 이름을 종류로 시작하게 저장한 뒤(flower.png, flower_2.jpg, rally-a.webp …) --import 로 가져옵니다.

모델: gpt-image-2.5-flare (빠름 · 기본값) / gpt-image-2.5-sunburst (최고 품질)
표준 라이브러리 + Pillow 만 사용합니다.
"""
import argparse, base64, io, json, os, sys, time, urllib.request, urllib.error

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "images", "photos")
API = "https://api.openai.com/v1/images/generations"
VARIANTS = 3          # 종류마다 몇 장 (게임은 게시물마다 하나를 고름)
OUT_SIZE = (320, 240) # 게임 안 사진 칸(160×120)의 2배

# 모든 사진에 공통으로 붙는 화풍: 2089년 감시 국가의 낡은 필름 사진
STYLE = ("Candid amateur snapshot taken on cheap expired 35mm film in a bleak dystopian surveillance state, year 2089. "
         "Grey smoggy sky, worn concrete, faded desaturated colours with a slight green-yellow cast, soft grain, "
         "mild light leak, slightly off-centre framing. Ordinary everyday life, quiet and tired. "
         "Absolutely no readable text, letters, logos or watermarks anywhere in the image.")

# 종류 → 장면 (PixelArt.pick 의 소재 키와 같음)
KINDS = {
    "flower": "a single small wilted flower in a glass jar on a cracked windowsill of a cramped flat, ash-grey city outside",
    "drawing": "a child's crayon drawing on lined school paper photographed on a table: a house with a green roof and a yellow window, a stick-figure adult sitting at a big screen; wobbly lines, eraser marks",
    "meal": "a dented metal canteen tray with a thin grey soup, half a slice of bread and a tin cup, on a long communal table",
    "bag": "a worn canvas shoulder bag left on a bench in a grey waiting room",
    "uniform": "identical grey work overalls hanging in a row on hooks in a dim locker room",
    "glove": "a single lost work glove lying on a wet concrete pavement next to a drain",
    "bread": "a small ration loaf of dark bread and a paper ration ticket on a bare wooden table",
    "umbrella": "a black umbrella with a bent rib leaning against a tiled wall at a tram stop in drizzle",
    "flyer": ("a crumpled underground protest leaflet taped to a brick wall at night, crude hand-printed blocky marks "
              "that are not real letters, a big printed raised-fist symbol and a red ink smear; clearly a forbidden leaflet"),
    "books": "a short stack of old shabby hardcover books with torn spines on a shelf in a dim second-hand bookshop",
    "bus": "an old boxy commuter bus at a foggy stop in the early morning, tired workers queuing in grey coats",
    "factory": "a huge grey factory hall with long rows of identical machines and a few workers in grey overalls, harsh overhead lights",
    "garden": "a tiny allotment garden patch with a few pale cabbages between concrete apartment blocks",
    "concert": "a small brass band in grey uniforms playing on a bare stage under a huge blank banner, a sparse seated audience",
    "city": "a long grey residential street of identical concrete apartment blocks, loudspeakers on poles, a few people walking",
    "rally": ("a dense crowd of protesters in a grey plaza at dusk seen from a high window, raised fists, blank cardboard placards "
              "and a long red banner with no writing; clearly an unauthorised street protest"),
}


def generate(kind: str, idx: int, model: str, key: str, quality: str) -> bytes:
    prompt = f"{KINDS[kind]}. {STYLE} (variation {idx + 1})"
    for size in ("1536x1024", "auto"):
        body = json.dumps({"model": model, "prompt": prompt, "size": size, "quality": quality, "n": 1}).encode()
        req = urllib.request.Request(API, data=body, headers={"Authorization": f"Bearer {key}", "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=300) as r:
                data = json.load(r)
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")
            if e.code == 400 and size != "auto" and "size" in msg:
                continue  # 크기를 지원하지 않으면 auto 로 다시
            raise SystemExit(f"[{kind}_{idx}] HTTP {e.code}: {msg[:400]}")
        item = data["data"][0]
        if "b64_json" in item:
            return base64.b64decode(item["b64_json"])
        with urllib.request.urlopen(item["url"], timeout=120) as r:
            return r.read()
    raise SystemExit(f"[{kind}_{idx}] 생성 실패")


def save(raw: bytes, path: str) -> None:
    from PIL import Image
    im = Image.open(io.BytesIO(raw)).convert("RGB")
    # 4:3 으로 가운데를 잘라 줄임
    w, h = im.size
    tw = min(w, int(h * 4 / 3)); th = int(tw * 3 / 4)
    im = im.crop(((w - tw) // 2, (h - th) // 2, (w - tw) // 2 + tw, (h - th) // 2 + th))
    im = im.resize(OUT_SIZE, Image.LANCZOS)
    im.save(path, optimize=True)


def write_prompts() -> None:
    path = os.path.normpath(os.path.join(ROOT, "tools", "photo_prompts.md"))
    lines = ["# 게시물 첨부 사진 프롬프트 (GPT Image 2.5 / ChatGPT)", "",
             "ChatGPT에서 이미지를 만들 때 아래 프롬프트를 그대로 붙여 넣으세요. 가로 비율(3:2 또는 4:3)을 권장합니다.",
             "종류마다 1~3장. 저장할 때 파일 이름을 **종류 이름으로 시작**하게 하면 됩니다 (예: `flower.png`, `flower_2.png`).",
             "그다음 `python3 tools/gen_images.py --import <폴더>` 로 가져오거나, 이미지를 Claude에게 올려 주세요.", ""]
    for k, scene in KINDS.items():
        lines += [f"## {k}", "", "```", f"{scene[0].upper()}{scene[1:]}. {STYLE} Landscape 4:3 photo.", "```", ""]
    open(path, "w", encoding="utf-8").write("\n".join(lines))
    print(path)


def import_dir(src: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    counts = {}
    for name in sorted(os.listdir(src)):
        low = name.lower()
        if not low.endswith((".png", ".jpg", ".jpeg", ".webp")):
            continue
        kind = next((k for k in sorted(KINDS, key=len, reverse=True) if low.startswith(k)), None)
        if kind is None:
            print(f"건너뜀 (종류를 알 수 없음): {name}")
            continue
        i = counts.get(kind, 0)  # 가져온 순서대로 _0, _1 … 을 덮어씀
        if i >= 6:
            print(f"건너뜀 (종류마다 최대 6장): {name}")
            continue
        counts[kind] = i + 1
        save(open(os.path.join(src, name), "rb").read(), os.path.join(OUT, f"{kind}_{i}.png"))
        print(f"{name} → {kind}_{i}.png")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="gpt-image-2.5-flare")
    ap.add_argument("--quality", default="medium")
    ap.add_argument("--kinds", nargs="*", default=list(KINDS))
    ap.add_argument("--variants", type=int, default=VARIANTS)
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--prompts", action="store_true")
    ap.add_argument("--import", dest="import_dir")
    a = ap.parse_args()
    if a.prompts:
        return write_prompts()
    if a.import_dir:
        return import_dir(a.import_dir)
    os.makedirs(OUT, exist_ok=True)
    key = os.environ.get("OPENAI_API_KEY", "")
    if not key and not a.dry_run:
        raise SystemExit("OPENAI_API_KEY 가 필요합니다.")
    for kind in a.kinds:
        if kind not in KINDS:
            raise SystemExit(f"알 수 없는 종류: {kind}")
        for i in range(a.variants):
            path = os.path.join(OUT, f"{kind}_{i}.png")
            if os.path.exists(path) and not a.force:
                continue
            if a.dry_run:
                print(f"{kind}_{i}: {KINDS[kind]}")
                continue
            t = time.time()
            save(generate(kind, i, a.model, key, a.quality), path)
            print(f"{kind}_{i}.png  {time.time() - t:.1f}s", flush=True)


if __name__ == "__main__":
    main()
