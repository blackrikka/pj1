"""filler_src.txt → data/game_data.json 4일차 이후 게시물의 제목 · 본문 (작성자 · IP · 구역 · 태그는 그대로).
사용법 (godot 폴더에서): python3 tools/i18n/make_filler.py → python3 tools/i18n/build_lang.py
tools/export_data.js 를 다시 돌리면 이 내용이 지워지므로 그 뒤에 꼭 한 번 더 실행."""
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))
PATH = os.path.join(HERE, "..", "..", "data", "game_data.json")
KINDS = ["board", "home", "word", "news", "ration"]   # 하루 15건에서 5건마다 되풀이되는 순서
CATS = {"board": "부처 게시판", "home": "거주 정보", "word": "익명 게시물", "news": "시민 게시물", "ration": "익명 게시물"}
TYPOS = ["오늘의 질서가 내일의 번연입니다.", "오늘의 질서가 내일의 번엉입니다.", "오늘의 질서가 내일의 번영입니댜."]


def load():
    pool = {k: [] for k in KINDS}
    for line in open(os.path.join(HERE, "filler_src.txt"), encoding="utf-8"):
        line = line.rstrip("\n")
        if line and not line.startswith("#"):
            row = line.split("|")
            assert len(row) == 7, line
            pool[row[0]].append(row[1:])
    return pool


def pick(pool, day, i):
    """그날 i 번째(0~14) 글의 (종류, 행, 오타 번호). 같은 글이 되도록 늦게 다시 나오게 차례대로 씀."""
    kind = KINDS[i % 5]
    n = (day - 4) * 3 + i // 5
    if kind == "word" or kind == "ration":   # 셋 중 둘은 시민 게시물(CITIZEN_SLOTS)이 덮으므로 화면에 나오는 자리만 따로 셈
        shown = 0 if kind == "word" else 1
        n = (day - 4) if i // 5 == shown else (day - 4) + 5 + i // 5
    rows = pool[kind]
    return kind, rows[n % len(rows)], (day + i) % 3


if __name__ == "__main__":
    data = json.load(open(PATH, encoding="utf-8"))
    pool = load()
    for di in range(3, len(data["days"])):
        for i, p in enumerate(data["days"][di]["posts"]):
            kind, row, t = pick(pool, di + 1, i)
            assert ("rationComplaint" in p["tags"]) == (kind == "ration"), p["id"]
            p["title"], p["category"] = row[0], CATS[kind]
            p["content"] = row[1] + " " + (TYPOS[t] if kind == "news" else data["slogan"])
    json.dump(data, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print({k: len(v) for k, v in pool.items()})
