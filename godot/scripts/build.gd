class_name Build
## 빌드 종류. 베타 체험판 빌드는 내보내기 기능 태그 "beta" 로 구분합니다.
## (export_presets.cfg 의 custom_features="beta") 에디터·테스트에서는 FORCE_BETA 환경변수로 켤 수 있습니다.

const BETA_DAYS := 5   # 체험판 근무 기간 (수습 1~3일 + 4~5일)


static func is_beta() -> bool:
	return OS.has_feature("beta") or OS.get_environment("FORCE_BETA") != ""


## 화면에 적는 이름: 상점에 올리는 데모(기능 태그 "demo") 는 DEMO, 내부 시험용은 BETA
static func tag() -> String:
	return "DEMO" if OS.has_feature("demo") or OS.get_environment("FORCE_BETA") == "demo" else "BETA"
