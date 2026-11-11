"""citizen_src.py → data/citizen_posts.json (한국어 원문 · 판정 정보). 사용법 (godot 폴더에서): python3 tools/i18n/make_citizen.py"""
import json, os, runpy
HERE = os.path.dirname(os.path.abspath(__file__))
src = runpy.run_path(os.path.join(HERE, "citizen_src.py"))
FIRST = ["Ada", "Bram", "Cora", "Dmitri", "Edda", "Finn", "Gale", "Hugo", "Ines", "Jory", "Kira", "Lev", "Maya", "Nils", "Olga", "Petra", "Quinn", "Rosa", "Sven", "Tess", "Ugo", "Vera", "Wim", "Yara"]
LAST = ["Abbott", "Brook", "Crane", "Dale", "Ember", "Frost", "Grieve", "Holt", "Ivers", "Joss", "Kemp", "Lowe", "Marr", "Nash", "Orr", "Pratt"]
# 종류가 고르게 섞이도록 순서를 엮음
groups = {}
for i, row in enumerate(src["POSTS"]):
    groups.setdefault(row[0], []).append(i)
pattern = ["ok", "word", "ok", "typo", "ration", "ok", "ip", "ok", "typo", "word"]
order, ptr = [], {k: 0 for k in groups}
while len(order) < len(src["POSTS"]):
    for k in pattern:
        if ptr[k] < len(groups[k]):
            order.append(groups[k][ptr[k]]); ptr[k] += 1
out = []
for n, i in enumerate(order):
    kind, sector, ip_sector, tags, cat, slo, t, body = src["POSTS"][i][:8]
    slogan = src["SLOGANS"][slo][0]
    ip = "%d%02d.%d.%02d" % (ip_sector, (n * 17 + 3) % 100, 11 + (n * 23) % 88, (n * 41) % 100)
    out.append({"id": "C%02d" % (n + 1), "src": i, "kind": kind, "author": "USR-%04d" % (6000 + n * 53),
                "name": "%s %s" % (FIRST[n % len(FIRST)], LAST[(n * 5) % len(LAST)]), "ip": ip, "sector": sector,
                "title": t, "content": body + (" " + slogan if slogan else ""), "category": cat, "tags": tags})
json.dump(out, open(os.path.join(HERE, "..", "..", "data", "citizen_posts.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(out), "posts:", " ".join(p["kind"][0] for p in out))
