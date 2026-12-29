"""번역 키 추출: 코드의 UI.t("...") 인자 + 화면에 쓰이는 상수 문자열 (한국어 원문)."""
import re, json, glob, os
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
LIT = re.compile(r'"((?:[^"\\]|\\.)*)"')
HANGUL = re.compile(r'[가-힣]')

def unescape(s):
    return s.encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8") if "\\" in s else s

# 기존 순서를 유지하고 새 키는 뒤에 붙임 (ui_en.py / ui_ja.py 가 번호로 대응하므로)
KEYS_PATH = os.path.join(os.path.dirname(__file__), "keys.json")
keys = json.load(open(KEYS_PATH, encoding="utf-8")) if os.path.exists(KEYS_PATH) else []
found = set()
def add(k):
    k = unescape(k)
    if HANGUL.search(k):
        found.add(k)
        if k not in keys:
            keys.append(k)

# 1) UI.t("...") 인자
for f in sorted(glob.glob(os.path.join(ROOT, "scripts", "*.gd"))):
    src = open(f, encoding="utf-8").read()
    for m in re.finditer(r'UI\.t\("((?:[^"\\]|\\.)*)"', src):
        add(m.group(1))

# 2) 화면용 상수 (이야기 게시물 본문 · 픽셀 그림 키워드 · 판정용 비교 문자열은 제외)
CONST_FILES = {"game.gd": None, "lina_events.gd": None, "achievements.gd": None, "citizen.gd": None, "title.gd": None, "settings.gd": ["KEY_ACTIONS"], "saves.gd": ["DIFF_LABEL"], "mail_data.gd": None, "extra_rules.gd": None, "household.gd": None, "world.gd": None, "watch.gd": None, "title.gd": None, "endings.gd": None, "notebook.gd": None, "incidents.gd": None, "norma.gd": None}
EXCLUDE = {"STORY_POSTS", "STORY_NET"}
for fname, only in CONST_FILES.items():
    lines = open(os.path.join(ROOT, "scripts", fname), encoding="utf-8").read().split("\n")
    name = None; depth = 0
    for line in lines:
        st = line.strip()
        m = re.match(r'const (\w+)', st)
        if m and name is None:
            name = m.group(1); depth = 0
        if name:
            if name not in EXCLUDE and (only is None or name in only):
                for lm in LIT.finditer(line):
                    add(lm.group(1))
            bare = LIT.sub('""', line)
            depth += bare.count("[") + bare.count("{") + bare.count("(") - bare.count("]") - bare.count("}") - bare.count(")")
            if depth <= 0:
                name = None
# 3) 함수 안의 목록형 표시 문자열 (UI.t 를 쓰는 곳에서 꺼내 씀)
for k in ["옴니코프", "보안팀", "규정 개정 공지 · 새 규정 %02d", "오늘부터 새 규정이 시행됩니다. 규정집의 [color=#dbb66d]NEW[/color] 항목을 확인하십시오.\n\n[b]%s[/b]", "오늘의 감시 대상 명단", "오늘의 감시 대상: [b]%s[/b]\n명단의 게시자가 올린 글은 내용과 상관없이 고발하십시오.", "감사관 포스", "감사관 포스의 메모", "전체.txt", "단서.txt", "인상.txt", "직접_적음.txt", "감사관 메모", "감사 부서", "담당", "검토", "승인", "일반", "단축키", "이어하기", "새 게임", "불러오기", "엔딩 기록", "설정", "정보", "종료",
          "7일", "짧은 근무", "10일", "기본 · 권장", "30일", "최종 감사까지"]:
    add(k)
json.dump(keys, open(KEYS_PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
unused = [k for k in keys if k not in found]
print(len(keys), "keys,", sum(len(k) for k in keys), "chars;", len(unused), "no longer used")
