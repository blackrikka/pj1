class_name Build
## 빌드 종류. 베타 체험판 빌드는 내보내기 기능 태그 "beta" 로 구분합니다.
## (export_presets.cfg 의 custom_features="beta") 에디터·테스트에서는 FORCE_BETA 환경변수로 켤 수 있습니다.

const BETA_DAYS := 5   # 체험판 근무 기간 (수습 1~3일 + 4~5일)


static func is_beta() -> bool:
	return OS.has_feature("beta") or OS.get_environment("FORCE_BETA") != ""
