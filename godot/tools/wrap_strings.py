"""GDScript 의 한국어 문자열 리터럴을 UI.t("...") 로 감쌉니다 (번역용).
const 선언, 데이터 비교(find/replace/begins_with/==/in [...]) 줄은 건드리지 않습니다."""
import re, sys
SKIP_LINE = re.compile(r'\.find\(|\.rfind\(|begins_with\(|ends_with\(|\.replace\(|\bin \[|== "|!= "|\.has\(|preload\(|load\(|res://|UI\.t\(|print\(|push_error|class_name|extends')
LIT = re.compile(r'"((?:[^"\\]|\\.)*)"')
HANGUL = re.compile(r'[가-힣]')

def process(path):
    out = []
    depth = 0          # const 블록 괄호 깊이
    in_const = False
    for line in open(path, encoding="utf-8").read().split("\n"):
        # 주석 분리: 문자열 밖의 # 만
        code, comment = split_comment(line)
        stripped = code.strip()
        if stripped.startswith("const ") or in_const:
            if stripped.startswith("const "):
                in_const = True
                depth = 0
            bare = LIT.sub('""', code)   # 문자열 안의 괄호([b] 등)는 세지 않음
            depth += bare.count("[") + bare.count("{") + bare.count("(") - bare.count("]") - bare.count("}") - bare.count(")")
            if depth <= 0:
                in_const = False
            out.append(line)
            continue
        if SKIP_LINE.search(code) or not HANGUL.search(code):
            out.append(line)
            continue
        def rep(m):
            return 'UI.t("%s")' % m.group(1) if HANGUL.search(m.group(1)) else m.group(0)
        out.append(LIT.sub(rep, code) + comment)
    open(path, "w", encoding="utf-8").write("\n".join(out))

def split_comment(line):
    inq = False; esc = False
    for i, ch in enumerate(line):
        if esc: esc = False; continue
        if ch == "\\": esc = True; continue
        if ch == '"': inq = not inq
        elif ch == "#" and not inq:
            return line[:i], line[i:]
    return line, ""

for p in sys.argv[1:]:
    process(p)
