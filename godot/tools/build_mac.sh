#!/usr/bin/env bash
# 맥 빌드 (인텔 · 애플 실리콘 겸용). 결과: ../build/macos/TheModerator-mac.zip
# - 공식 내보내기 템플릿(macos.zip)이 설치돼 있어야 함. 리눅스 · 윈도우에서도 만들 수 있음
# - 공식 템플릿에는 우리 암호화 키가 없으므로 데이터가 암호화되지 않음 → 확인용. 판매 · 배포용으로 쓰지 말 것
# - 애플 개발자 서명 · 공증이 없는 임시 서명이라 처음 열 때 허용이 필요함 (압축 안의 안내 참고)
# 사용법 (godot 폴더에서): tools/build_mac.sh <godot_실행파일> <godot 소스 폴더>
set -euo pipefail
GODOT="${1:?godot 실행 파일}"; SRC="${2:?godot 소스 폴더 (라이선스 문서)}"
cd "$(dirname "$0")/.."
OUT=../build/macos; mkdir -p "$OUT"; Z="$OUT/TheModerator-mac.zip"
"$GODOT" --headless --path . --export-release "macOS" "$Z" > /dev/null
python3 - "$Z" "$SRC" <<'P'
import glob, os, sys, zipfile
z, src = sys.argv[1:]
lic = "".join("==================== %s ====================\n\n%s\n\n" % (f, open(f, encoding="utf-8").read())
    for f in sorted(glob.glob("fonts/*LICENSE.txt")) + ["audio/LICENSE.txt", src + "/LICENSE.txt", src + "/COPYRIGHT.txt"]).replace(src + "/", "godot/")
guide = """THE MODERATOR 맥에서 여는 법

macOS 11 이상 (인텔 맥은 10.13 이상)

1. THE MODERATOR 앱을 응용 프로그램 폴더로 옮깁니다.
2. 앱을 두 번 누릅니다. 확인할 수 없는 앱이라는 경고가 나오면 '완료'를 누릅니다. ('휴지통으로 이동'은 누르지 마세요)
3. 시스템 설정 > 개인정보 보호 및 보안 을 열고 아래쪽의 '그래도 열기'를 누릅니다.
4. 암호나 지문으로 확인하면 열립니다. 다음부터는 그냥 두 번 누르면 됩니다.

macOS 14 이하에서는 앱을 Control 누른 채 클릭하고 '열기'를 골라도 됩니다.

그래도 안 열리면 터미널에 아래 줄을 붙여 넣고 다시 여세요.
xattr -dr com.apple.quarantine "/Applications/THE MODERATOR.app"

전체 화면 단축키 F11은 맥에서 fn 키와 함께 눌러야 할 수 있습니다. 게임 설정에서 전체 화면을 켜거나 단축키를 바꿔도 됩니다.
"""
def put(f, name, data, mode):      # 실행 권한을 그대로 옮기며 압축을 새로 씀
    i = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0)); i.create_system = 3; i.external_attr = mode << 16
    f.writestr(i, data, zipfile.ZIP_DEFLATED, 6)
with zipfile.ZipFile(z) as a, zipfile.ZipFile(z + ".new", "w") as f:
    for i in a.infolist(): put(f, i.filename, a.read(i), i.external_attr >> 16)
    put(f, "ThirdPartyLicenses.txt", lic, 0o100644); put(f, "먼저_읽어주세요.txt", guide, 0o100644)
os.replace(z + ".new", z)
P
ls -la "$Z"
