#!/usr/bin/env bash
# 베타 체험판 암호화 빌드.
#   PCK 를 AES-256 으로 암호화해 내보냅니다. 암호화 키로 직접 컴파일한 내보내기 템플릿이 필요합니다.
#
# 준비물:
#   - godot/.encryption_key : 64자리 16진수 AES 키 (git 에 커밋되지 않음)
#   - 그 키로 컴파일한 Windows template_release 실행 파일
#     (godot 소스에서  SCRIPT_AES256_ENCRYPTION_KEY=<키> scons platform=windows target=template_release use_mingw=yes)
#
# 사용법 (godot 폴더에서):
#   tools/build_beta_encrypted.sh <godot_실행파일> <암호화_템플릿.exe>
#
# 결과: ../build/beta/TheModerator-beta.exe  (단일 파일, 암호화된 PCK 내장)
set -euo pipefail
GODOT="${1:?godot 실행 파일 경로}"
TEMPLATE="${2:?암호화 template_release exe 경로}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
KEY_FILE="$HERE/.encryption_key"
PRESET="$HERE/export_presets.cfg"
[ -f "$KEY_FILE" ] || { echo "암호화 키 없음: $KEY_FILE"; exit 1; }
[ -f "$TEMPLATE" ] || { echo "템플릿 없음: $TEMPLATE"; exit 1; }
KEY="$(tr -d '[:space:]' < "$KEY_FILE")"
TEMPLATE_ABS="$(cd "$(dirname "$TEMPLATE")" && pwd)/$(basename "$TEMPLATE")"

# export_presets.cfg 백업 후, 베타 프리셋(preset.2)에 키와 커스텀 템플릿을 임시 주입
BACKUP="$(mktemp)"; cp "$PRESET" "$BACKUP"
cleanup() { cp "$BACKUP" "$PRESET"; rm -f "$BACKUP"; }
trap cleanup EXIT
python3 - "$PRESET" "$KEY" "$TEMPLATE_ABS" <<'PY'
import sys
path, key, template = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path, encoding="utf-8").read().split("\n")
out, sec = [], None
for ln in lines:
    s = ln.strip()
    if s.startswith("[preset."):
        sec = s
    # 베타 프리셋에 암호화 키 추가
    if sec == "[preset.2]" and s.startswith("script_export_mode="):
        out.append('script_encryption_key="%s"' % key.lower())
    # 베타 프리셋 옵션에 커스텀 템플릿 경로 주입
    if sec == "[preset.2.options]" and s.startswith("custom_template/release="):
        out.append('custom_template/release="%s"' % template)
        continue
    out.append(ln)
open(path, "w", encoding="utf-8").write("\n".join(out))
print("injected key + template into preset.2")
PY

mkdir -p "$HERE/../build/beta"
echo "=== exporting beta (encrypted) ==="
"$GODOT" --headless --path "$HERE" --export-release "Windows Desktop (beta)" "$HERE/../build/beta/TheModerator-beta.exe"
echo "=== done: build/beta/TheModerator-beta.exe ==="
ls -la "$HERE/../build/beta/"
