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
| `scripts/settings.gd` | 볼륨 · 화면 효과(끔·약함·강함) · 지직임(끔·가끔·자주) · 텍스트 속도 · 화면 모드 · 언어 · 단축키 |
| `scripts/crt.gd` · `crt.gdshader` | 브라운관 질감(화면 효과) · 지직임(질감과 별개로 켜고 끔) · 전원 켜짐/꺼짐 |
| `scripts/mail_data.gd` | 회사 메일 · 오늘의 특별 수칙 · ‘잉크’ 메시지 내용 |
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

## 언어 (한국어 · English · 日本語)
설정 › 일반 › 언어에서 바꿉니다 (게임 중에도 가능, 진행 상황 유지). 처음 실행할 때는 운영체제 언어를 따릅니다.
- **판정은 언제나 한국어 원본 데이터로 계산**하고 화면에만 번역본을 보여 줍니다. 그래서 언어를 바꿔도 정답이 같습니다.
- 번역문에도 그 언어의 금지어(riot / 暴動 …)와 필수 문구 오타(prosperty / でず …)가 그대로 들어 있어야 합니다.
  `tools/i18n/build_lang.py`가 454개 게시물 전부를 번역문으로 판정해 원본과 같은지 검사합니다.
- 번역 원본: `tools/i18n/ui_en.py`, `ui_ja.py` (화면 문구, `keys.json` 번호와 대응), `data_en.py`, `data_ja.py` (게시물 · 규정 · 사건 · 이야기)
- 일본어는 한자까지 있는 Noto Sans JP · Noto Serif JP · Yomogi(손글씨)로 글꼴을 바꿔 끼웁니다. 게임에 쓰이는 글자만 남긴 부분 글꼴이라 번역을 고치면 다시 만들어야 합니다.

번역을 고친 뒤:
```bash
python3 tools/i18n/extract_keys.py   # 코드의 새 문구를 keys.json 뒤에 추가
python3 tools/i18n/build_lang.py     # data/lang/*.json 생성 + 검사
python3 tools/i18n/subset_ja_fonts.py <원본 JP 글꼴 폴더> fonts   # 일본어 글자가 늘었을 때 (fontTools 필요)
```
코드에 새 화면 문구를 넣을 때는 `UI.t("한국어 원문")`으로 감싸면 됩니다.

## 이야기
- **프롤로그**: 국가가 종이 신문을 ‘불필요한 정보’로 지정해 인쇄소 ‘한빛’이 문을 닫고, 국가는 게시물 심사를 옴니코프에 맡깁니다. 딸 리나의 의료 필터 값을 벌기 위해 주인공은 정보정화국 심사원이 됩니다.
- **옛 동료 에즈라**: DAY 4 안부 글 → DAY 6 지하 소식지 ‘잉크’(배급 불만 · 규정상 고발 대상) → DAY 8 선택에 따라 여동생 마라의 실종 신고 또는 에즈라의 마지막 호. 엔딩에 결말이 붙습니다.
- **감사관 보스**: 정해진 날의 근무 지침에 메모를 남깁니다.
- **퇴근 후 장면**: 하루가 끝날 때마다 리나와의 짧은 장면. 아이 구호 · 고발 · 에즈라에 대한 선택과 가족 건강에 따라 달라집니다.

## 회사 메일 · 메시지
오른쪽 패널의 [오늘의 규정집 | 메일함] 탭 (기본 키 **M**). 내용은 `scripts/mail_data.gd`.
- **업무 메일**: 매일 아침 부서 공지(인사팀 · 보안팀 …)와 감사관 보스의 메모.
- **오늘의 특별 수칙**: 날마다 바뀌는 보너스 과제. 정답 규칙은 그대로이고 조건에 맞는 정확한 판정에 수당이 붙습니다.
  (무결점 근무 +$6 · 구역 N 집중 점검 +$1 · 고발 장려 +$2 · 필수 문구 / 반체제 표현 단속 +$1). 규정집 맨 위에도 표시.
- **알 수 없는 번호**: 근무 중 알림으로 오는 지하 조직 ‘잉크’의 문자. 답장 · 무시 · 보안팀 신고(보상)를 고릅니다.
  DAY 4 첫 연락 → DAY 5 “내일 ‘연락망 안내’ 글을 통과시켜 달라” → DAY 6 그 글이 실제로 올라옴(규정상 기각 대상) →
  DAY 7 반응 → DAY 9 감사 전날 “고발 기록을 지우는 코드” (경고 +2). 선택에 따라 엔딩에 결말이 붙습니다.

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
- Noto Sans JP, Noto Serif JP — Adobe / Google, Yomogi — The Yomogi Project Authors (일본어, 부분 글꼴)

## Windows exe 빌드
에디터: 프로젝트 → 내보내기 → *Windows Desktop* → 프로젝트 내보내기 (내보내기 템플릿 4.3 필요).

명령줄:
```bash
godot --headless --path godot --export-release "Windows Desktop" ../build/windows/TheModerator.exe
```
PCK가 exe에 내장되어 파일 하나로 실행됩니다.

백신이 exe를 막는 경우(내장 PCK가 오탐되는 일이 있음) 데이터를 따로 둔 빌드를 씁니다:
```bash
godot --headless --path godot --export-release "Windows Desktop (pck)" ../build/windows_pck/TheModerator.exe
```
`TheModerator.exe`와 `TheModerator.pck`를 같은 폴더에 두고 실행합니다. 서명되지 않은 exe라 SmartScreen 경고는 뜰 수 있습니다(“추가 정보 → 실행”).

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
