# THE MODERATOR — Godot 4 버전

`index.html` 웹 버전을 Godot 4.3으로 옮긴 데스크톱 판입니다. UI는 `main.gd`가 코드로 구성하고,
게시물·규정·사건 데이터는 `data/*.json`에서 읽습니다.

## 실행 / 편집
- Godot 4.3 에디터에서 `godot/project.godot`를 열고 F5.

## 구성
| 파일 | 역할 |
|---|---|
| `title.tscn` · `scripts/title.gd` | 부팅 연출 · 타이틀 메뉴 (이어하기 / 새 게임 / 불러오기 / 설정 / 정보 / 종료) |
| `game.tscn` · `scripts/game.gd` | 심사 화면 · 수습 기간 튜토리얼 · 일시 정지 · 정산 · 엔딩 |
| `scripts/ui.gd` | 글꼴 · 색상 · 테마 · 공용 패널(설정, 저장 슬롯) |
| `scripts/saves.gd` | 자동 저장 + 수동 슬롯 3칸 (`user://save_*.json`) |
| `scripts/settings.gd` | 볼륨 · 화면 효과(끔·약함·강함) · 텍스트 속도 · 화면 모드 |
| `scripts/crt.gd` · `crt.gdshader` | 브라운관 후처리 · 지직임 · 전원 켜짐/꺼짐 |
| `scripts/sfx.gd` | 코드로 합성한 효과음 |

## 수습 기간 (튜토리얼)
새 게임에서 선택합니다. DAY 1~3 동안 규정이 하나씩 늘어나며 화면 안내가 해당 영역을 짚어 줍니다.
실습 게시물은 안내대로 판정해야 넘어가고, 오답은 경고·벌금으로 이어지지 않습니다.
건너뛰면 모든 규정이 적용된 DAY 04부터 시작합니다.

## 조작
| 키 | 동작 |
|---|---|
| A / R / F | 승인 / 기각 / 고발 |
| Space | 문서 타이핑 건너뛰기 · 안내 다음 |
| 1 · 2 | 공지·사건 창의 선택지 |
| Esc | 일시 정지 (저장 · 불러오기 · 설정 · 타이틀로) |
| F11 | 전체 화면 전환 |

저장 위치: `%APPDATA%\Godot\app_userdata\THE MODERATOR\`

## 문서 양식
게시물 종류마다 다른 양식으로 표시됩니다 (판정 규칙에는 영향 없음).
| 종류 | 양식 |
|---|---|
| 사내 게시판 · 공지 · 안내 | 사내 공문: 명조체, 붉은 이중선, ‘확인필’ 직인 |
| 도움 요청 · 일상 | 줄 노트에 손글씨 (오타가 더 눈에 덜 띔) |
| 익명 게시물 · 제보 · 신고 | 타자기체, ‘익명 · 발신 추적 중’ 도장, 가려진 발신 경로 |
| 거주지 변경 | 신청서 서식 (신청 구분 · 처리 상태 · 접수 번호) |
| 분실물 | ‘찾습니다’ 전단, 뜯는 안내 쪽지 |
| 사진이 어울리는 글 | 코드로 그린 픽셀 사진 첨부 (`scripts/pixel_art.gd`) |

근무 기록부의 항목을 누르면 「판정 검토 보고서」가 인쇄되어 나옵니다: 대상 게시물, 규정 대조표(적합 · 위반 · 미적용), 정답 · 심사원 판정, 결재란과 판정 도장(적정 · 오판 · 예외 승인).

## 글꼴
`fonts/`의 글꼴은 모두 SIL Open Font License 1.1이며 라이선스 전문이 함께 들어 있습니다.
- Galmuri — Lee Minseo
- Pretendard — Kil Hyung-jin
- 나눔손글씨 펜, 나눔명조 — NAVER Corporation (펜 글꼴은 fontsource 분할본을 하나로 합친 것)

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
타이틀 → 새 게임(수습 기간 포함, 7일) → 저장 → 엔딩까지 자동으로 진행하며 스크린샷을 남깁니다. 내보내기에는 포함되지 않습니다.
```bash
godot --path godot res://tools/autotest.tscn -- /tmp/shots
```
