#!/usr/bin/env bash
# STOVE 업로드용 데모 빌드. 결과 폴더를 통째로 STOVE Studio 빌드 업로드에 올립니다.
#   ../build/stove/TheModeratorDemo/  TheModeratorDemo.exe · TheModeratorDemo.pck · ThirdPartyLicenses.txt
# - 파일 이름은 영문자만 (STOVE: 한글 · 공백 · 특수문자 금지)
# - 데이터(.pck)를 exe 와 따로 둠: STOVE 의 DRM Maker 가 exe 를 바꿔도 게임 데이터가 깨지지 않게
# 사용법 (godot 폴더에서): tools/build_stove_demo.sh <godot_실행파일> <암호화_템플릿.exe> <godot 소스 폴더>
set -euo pipefail
GODOT="${1:?godot 실행 파일}"; TEMPLATE="$(realpath "${2:?암호화 템플릿 exe}")"; SRC="${3:?godot 소스 폴더 (라이선스 문서)}"
cd "$(dirname "$0")/.."
OUT=../build/stove/TheModeratorDemo; mkdir -p "$OUT"
BACKUP="$(mktemp)"; cp export_presets.cfg "$BACKUP"; trap 'cp "$BACKUP" export_presets.cfg' EXIT
sed -i "s#custom_template/release=\".*\"#custom_template/release=\"$TEMPLATE\"#" export_presets.cfg
GODOT_SCRIPT_ENCRYPTION_KEY="$(tr -d '[:space:]' < .encryption_key)" "$GODOT" --headless --path . \
  --export-release "Windows Desktop (STOVE demo)" "$OUT/TheModeratorDemo.exe" > /dev/null
{ for f in fonts/*LICENSE.txt audio/LICENSE.txt "$SRC/LICENSE.txt" "$SRC/COPYRIGHT.txt"; do
    printf '==================== %s ====================\n\n' "$(basename "$(dirname "$f")")/$(basename "$f")"; cat "$f"; printf '\n\n'; done; } > "$OUT/ThirdPartyLicenses.txt"
BAD="$(ls "$OUT" | grep -vE '^[A-Za-z0-9]+\.(exe|pck|txt)$' || true)"; [ -z "$BAD" ] || { echo "허용되지 않는 파일 이름: $BAD"; exit 1; }
ls -la "$OUT"
