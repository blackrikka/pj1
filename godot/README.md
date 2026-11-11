# THE MODERATOR — Godot 4 버전

`index.html` 웹 버전을 Godot 4.3으로 옮긴 데스크톱 판입니다. UI는 `main.gd`가 코드로 구성하고,
게시물·규정·사건 데이터는 `data/*.json`에서 읽습니다.

## 실행 / 편집
- Godot 4.3 에디터에서 `godot/project.godot`를 열고 F5.

## 조작
| 키 | 동작 |
|---|---|
| A / R / F | 승인 / 기각 / 고발 |
| Space | 문서 타이핑 건너뛰기 |
| 1 · 2 | 공지·사건 창의 선택지 |
| Enter | 공지 창의 기본 버튼 |
| F9 | 브라운관(CRT) 효과 켜기·끄기 |
| F11 | 전체 화면 전환 |

저장 파일: `%APPDATA%\Godot\app_userdata\THE MODERATOR\save_v2.json`

## Windows exe 빌드
에디터: 프로젝트 → 내보내기 → *Windows Desktop* → 프로젝트 내보내기 (내보내기 템플릿 4.3 필요).

명령줄:
```bash
godot --headless --path godot --export-release "Windows Desktop" ../build/windows/TheModerator.exe
```
PCK가 exe에 내장되어 파일 하나로 실행됩니다.

## 데이터 갱신
`index.html`의 게시물이나 사건을 고쳤다면 저장소 루트에서 다시 추출합니다.
```bash
node godot/tools/export_data.js
```

## 자동 플레이 테스트 (개발용)
3일 캠페인을 끝까지 자동으로 진행하며 스크린샷을 남깁니다. 내보내기에는 포함되지 않습니다.
```bash
godot --path godot res://tools/autotest.tscn -- /tmp/shots
```
