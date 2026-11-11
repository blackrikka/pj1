"""번역 원본(ui_xx.py, data_xx.py)을 게임용 data/lang/xx.json 으로 만들고 검사합니다.
사용법 (godot 폴더에서): python3 tools/i18n/build_lang.py
검사: 화면 문구 누락 · 자리 표시자 · 키 표기 · 모든 게시물의 판정 결과가 한국어 원본과 같은지."""
import json, os, re, runpy, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
keys = json.load(open(os.path.join(HERE, "keys.json"), encoding="utf-8"))
canon = json.load(open(os.path.join(ROOT, "data", "game_data.json"), encoding="utf-8"))
canon_events = json.load(open(os.path.join(ROOT, "data", "events.json"), encoding="utf-8"))
world_posts = json.load(open(os.path.join(ROOT, "data", "world_posts.json"), encoding="utf-8"))
citizen_posts = json.load(open(os.path.join(ROOT, "data", "citizen_posts.json"), encoding="utf-8"))
CITIZEN = runpy.run_path(os.path.join(HERE, "citizen_src.py"))
KO_SLOGAN = canon["slogan"]
KO_WORDS = canon["forbiddenWords"]

# 이야기 게시물 원본 (game.gd 의 STORY_POSTS 와 같은 판정 정보)
STORY_CANON = {
    "S04-EZRA": {"ip": "412.33.07", "sector": 4, "tags": ["ezra"], "day": 4,
                 "content": "인쇄소 앞 골목을 지나다 아직도 잉크 냄새가 나서 웃었어. 언젠가 다시 같이 활자를 고르자. 오늘의 질서가 내일의 번영입니다."},
    "S06-INK": {"ip": "407.81.22", "sector": 4, "tags": ["ezra", "rationComplaint", "ink"], "day": 6,
                "content": "이번 주 배급 빵이 또 줄었다. 줄어든 빵만큼 우리의 말도 줄어든다. 다음 호는 같은 골목에서. 오늘의 질서가 내일의 번영입니다."},
    "S08-MARA": {"ip": "404.12.90", "sector": 4, "tags": ["mara"], "day": 8,
                 "content": "오빠가 어젯밤 집 앞에서 연행됐습니다. 어디로 갔는지 아시는 분은 알려 주세요. 오늘의 질서가 내일의 번영입니다."},
    "S06-NET": {"ip": "409.66.13", "sector": 4, "tags": ["resist"], "day": 6,
                "content": "다음 모임은 늘 그 골목에서. 우리 조직은 아직 살아 있습니다. 오늘의 질서가 내일의 번영입니다."},
    "S08-LAST": {"ip": "218.40.66", "sector": 4, "tags": ["ezra", "last"], "day": 8,
                 "content": "네가 거기 앉아 있다는 걸 알아. 원망하지 않아. 우리는 아직 종이에 찍는다. 오늘의 질서가 내일의 번영입니다."},
}

PH = re.compile(r'%(?:%|0?\d*[sd])')
errors = []


def flags(content, ip, sector, day, slogan, words, ci):
    c = content.lower() if ci else content
    ws = [w.lower() for w in words] if ci else words
    return (int(ip[:3]) // 100 != int(sector),
            any(w in c for w in ws),
            day >= 2 and not content.endswith(slogan))


def build(code):
    ui_src = runpy.run_path(os.path.join(HERE, "ui_%s.py" % code))["UI"]
    d = runpy.run_path(os.path.join(HERE, "data_%s.py" % code))
    meta, days13, ext, events, story = d["META"], d["DAYS13"], d["EXT"], d["EVENTS"], d["STORY"]
    out = {"ui": {}}
    # --- 화면 문구
    for i, k in enumerate(keys):
        if i not in ui_src:
            errors.append("[%s] 화면 문구 #%d 번역 없음: %r" % (code, i, k[:40]))
            continue
        t = ui_src[i]
        if PH.findall(k) != PH.findall(t):
            errors.append("[%s] #%d 자리 표시자 불일치: %r → %r" % (code, i, PH.findall(k), PH.findall(t)))
        for tok in ["(A)", "(R)", "(F)", "[b]Space[/b]", "[b]M[/b]", "{name}", "{day}"]:
            if tok in k and tok not in t:
                errors.append("[%s] #%d 표기 %s 누락" % (code, i, tok))
        out["ui"][k] = t
    for f in ["slogan", "slogan_lead", "forbiddenWords", "ration_words", "case_insensitive"]:
        out[f] = meta[f]
    slogan, join, words, ci = meta["slogan"], meta["slogan_join"], meta["forbiddenWords"], meta["case_insensitive"]
    out["days"], out["posts"] = [], {}
    # --- 1~3일차
    for di, dd in enumerate(days13):
        cday = canon["days"][di]
        out["days"].append({"name": dd["name"], "subtitle": dd["subtitle"], "briefing": dd["briefing"],
                            "rules": [{"title": t, "body": b} for t, b in dd["rules"]]})
        if len(dd["posts"]) != len(cday["posts"]):
            errors.append("[%s] DAY %d 게시물 수 불일치" % (code, di + 1))
        for (title, content, cat), cp in zip(dd["posts"], cday["posts"]):
            if cp["content"].endswith(KO_SLOGAN):
                content = content + join + slogan
            out["posts"][cp["id"]] = {"title": title, "content": content, "category": cat}
    # --- 4일차 이후: index.html 의 extendedDay 와 같은 규칙으로 생성
    for day in range(4, len(canon["days"]) + 1):
        out["days"].append({
            "name": ext["name_final"] if day == 30 else (ext["name_audit"] % day if day % 10 == 0 else ext["name_normal"]),
            "subtitle": ext["subtitle"],
            "briefing": ext["briefing_final"] if day == 30 else ext["briefing_normal"] % day,
            "rules": [{"title": t, "body": b} for t, b in ext["rules"]],
        })
        for i in range(15):
            k = i % 5
            if k == 0:
                title, content, cat = ext["title_facility"], ext["subjects"][(day + i) % 8] + join + slogan, ext["cat_board"]
            elif k == 1:
                t, c = ext["addressRequests"][(day + i) % 3]
                title, content, cat = t, c + join + slogan, ext["cat_residence"]
            elif k == 2:
                t, c = ext["dissentPosts"][(day + i) % 6]
                title, content, cat = t, c + join + slogan, ext["cat_anon"]
            elif k == 3:
                title = ext["title_news"] % ((day + i) % 3 + 1)
                content, cat = ext["news_lead"] + ext["typoSlogans"][(day + i) % 3], ext["cat_citizen"]
            else:
                title = ext["title_ration"] % ((day + i) % 3 + 1)
                content, cat = ext["rationComplaints"][(day + i) % 3] + join + slogan, ext["cat_anon"]
            pid = "D%02d-%03d" % (day, i + 1)
            out["posts"][pid] = {"title": title, "content": content, "category": cat}
    # --- 이야기 게시물
    for sid, (title, content, cat) in story.items():
        out["posts"][sid] = {"title": title, "content": content, "category": cat}
    # --- 세계관 게시물 (world_posts.json · 규정 08/09)
    world = d.get("WORLD", {})
    for wp in world_posts:
        if wp["id"] not in world:
            errors.append("[%s] 세계관 게시물 %s 번역 없음" % (code, wp["id"]))
            continue
        title, content, cat = world[wp["id"]]
        out["posts"][wp["id"]] = {"title": title, "content": content, "category": cat}
    # --- 시민 게시물 (citizen_posts.json · 4일차부터)
    li = 1 if code == "en" else 2
    for cp in citizen_posts:
        row = CITIZEN["POSTS"][cp["src"]]
        slo = CITIZEN["SLOGANS"][row[5]][li]
        title, body = row[8 + (li - 1) * 2], row[9 + (li - 1) * 2]
        content = body + ((join if join else "") + slo if slo else "") if code == "ja" else body + (" " + slo if slo else "")
        out["posts"][cp["id"]] = {"title": title, "content": content, "category": CITIZEN["CATS"][cp["category"]][li - 1]}
    # --- 사건
    if len(events) != len(canon_events):
        errors.append("[%s] 사건 수 불일치 %d / %d" % (code, len(events), len(canon_events)))
    out["events"] = []
    for (title, body, a, b), ce in zip(events, canon_events):
        for tok in ["{name}", "{day}"]:
            if tok in ce["body"] and tok not in body:
                errors.append("[%s] 사건 %r: %s 누락" % (code, title, tok))
        out["events"].append({"title": title, "body": body, "a": {"label": a[0], "result": a[1]}, "b": {"label": b[0], "result": b[1]}})
    # --- 판정 일치 검사: 번역문으로 판정해도 원본과 같은가
    checked = 0
    for di, cday in enumerate(canon["days"]):
        for cp in cday["posts"]:
            tp = out["posts"].get(cp["id"])
            if tp is None:
                errors.append("[%s] 게시물 %s 없음" % (code, cp["id"]))
                continue
            a = flags(cp["content"], cp["ip"], cp["sector"], di + 1, KO_SLOGAN, KO_WORDS, False)
            b = flags(tp["content"], cp["ip"], cp["sector"], di + 1, slogan, words, ci)
            checked += 1
            if a != b:
                errors.append("[%s] %s 판정 불일치 (IP·금지어·문구) 원본 %s / 번역 %s: %s" % (code, cp["id"], a, b, tp["content"][:60]))
            if "rationComplaint" in cp.get("tags", []) and not any((w.lower() in tp["content"].lower()) for w in meta["ration_words"]):
                errors.append("[%s] %s 배급 불만 단어 없음" % (code, cp["id"]))
    for sid, sc in STORY_CANON.items():
        a = flags(sc["content"], sc["ip"], sc["sector"], sc["day"], KO_SLOGAN, KO_WORDS, False)
        b = flags(out["posts"][sid]["content"], sc["ip"], sc["sector"], sc["day"], slogan, words, ci)
        checked += 1
        if a != b:
            errors.append("[%s] %s 판정 불일치 원본 %s / 번역 %s" % (code, sid, a, b))
    for wp in world_posts + citizen_posts:
        if wp["id"] in out["posts"]:
            a = flags(wp["content"], wp["ip"], wp["sector"], 9, KO_SLOGAN, KO_WORDS, False)
            b = flags(out["posts"][wp["id"]]["content"], wp["ip"], wp["sector"], 9, slogan, words, ci)
            checked += 1
            if a != b:
                errors.append("[%s] %s 판정 불일치 원본 %s / 번역 %s" % (code, wp["id"], a, b))
    os.makedirs(os.path.join(ROOT, "data", "lang"), exist_ok=True)
    json.dump(out, open(os.path.join(ROOT, "data", "lang", "%s.json" % code), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("[%s] 화면 문구 %d · 게시물 %d · 사건 %d · 판정 검사 %d건" % (code, len(out["ui"]), len(out["posts"]), len(out["events"]), checked))


for code in ["en", "ja"]:
    build(code)
if errors:
    print("\n".join(errors))
    sys.exit(1)
print("검사 통과")
