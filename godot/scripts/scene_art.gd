class_name SceneArt
extends RefCounted
## 이야기 장면(프롤로그 · 퇴근 후)의 도트 삽화 고르기. 그림은 images/scenes/<이름>.png
## (tools/gen_scenes.py 로 생성 · 128×112, 화면에서는 3배)

const DIR := "res://images/scenes/"

## 가계부에서 거른 항목별 그림
const SKIP := {"food": "table", "heat": "home_cold", "filter": "home_red", "rent": "underdoor"}

## world.gd EVENING (날짜별 장면)
const DAY := {7: "song", 9: "home_sleep", 11: "omni", 12: "drawing", 13: "home_green", 14: "desk", 16: "desk", 18: "desk",
	19: "table", 20: "song", 23: "home_sleep", 26: "drawing"}

## 엔딩별 그림
const ENDING := {"correction": "terminal", "flawless": "omni", "silent": "locker", "warmroom": "home_green", "ink": "types", "nextissue": "underdoor",
	"eye": "street", "winter": "home_red", "warmth": "home_sleep", "exception": "home_sleep", "handtomouth": "shop", "drawing": "drawing",
	"loyal": "omni", "normal": "desk", "filter": "home_red", "frozen": "terminal", "evicted": "alley", "reeducation": "interview"}

## EVENING_GENERIC + World.EVENING_GENERIC 순서와 같음
const GENERIC := ["shop", "song", "home_sleep", "terminal", "home_green", "alley",
	"street", "locker", "street", "home_sleep", "omni", "home_cold", "terminal", "types"]


static func get_texture(name: String) -> Texture2D:
	var path := DIR + name + ".png"
	return load(path) if name != "" and ResourceLoader.exists(path) else null
