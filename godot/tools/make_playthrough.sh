#!/usr/bin/env bash
# 상점용 플레이 영상: 세 편을 녹화해 쓸 구간만 잘라 이어 붙입니다.
# 사용법: tools/make_playthrough.sh <Godot 4.3 실행 파일> <작업 폴더> <완성 파일.mp4> [해상도=1920x1080]
# 이미 녹화한 것을 다시 묶기만 할 때: SKIP_RECORD=1. 화면이 없는 곳에서는 WRAP="xvfb-run -a -s '-screen 0 1920x1080x24'"
set -euo pipefail
GODOT="$1"; OUT="$2"; MP4="$3"; RES="${4:-1920x1080}"
cd "$(dirname "$0")/.."
mkdir -p "$OUT"
if [ "${SKIP_RECORD:-}" != 1 ]; then
	for k in a b c; do
		XDG_DATA_HOME="$OUT/home_$k" bash -c "${WRAP:-} \"\$0\" --path . --resolution $RES --fixed-fps 30 --write-movie \"$OUT/$k.avi\" res://tools/playthrough.tscn -- $k" "$GODOT" > "$OUT/$k.txt" 2>&1 &
	done
	wait
fi
parts=()
for k in a b c; do
	while read -r _ from to; do
		p="$OUT/part_${#parts[@]}.mp4"
		ss=$(awk "BEGIN{print $from/30}"); len=$(awk "BEGIN{print ($to-$from)/30}")
		ffmpeg -v error -y -i "$OUT/$k.avi" -ss "$ss" -t "$len" -c:v libx264 -preset fast -crf 17 -pix_fmt yuv420p -r 30 \
			-af "afade=t=in:d=0.3,afade=t=out:st=$(awk "BEGIN{print $len-0.6}"):d=0.6" -c:a pcm_s16le -f matroska "$p" < /dev/null
		parts+=("$p")
	done < <(grep "^CUT " "$OUT/$k.txt")
done
printf "file '%s'\n" "${parts[@]}" > "$OUT/list.txt"
ffmpeg -v error -y -f concat -safe 0 -i "$OUT/list.txt" -c:v copy -af "loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000" -c:a aac -b:a 192k -movflags +faststart "$MP4"
ffprobe -v error -show_entries format=duration,size -of default=nw=1 "$MP4"
