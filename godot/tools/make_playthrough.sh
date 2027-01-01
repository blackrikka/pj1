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
in=(); graph=""; n=0
for k in a b c; do
	while read -r _ from to; do
		len=$(awk "BEGIN{print ($to-$from)/30}")
		in+=(-ss "$(awk "BEGIN{print $from/30}")" -t "$len" -i "$OUT/$k.avi")   # 입력 쪽에서 잘라야 아래 페이드 시각이 0초부터 맞음
		graph+="[$n:v]setpts=PTS-STARTPTS[v$n];[$n:a]asetpts=PTS-STARTPTS,afade=t=in:d=0.3,afade=t=out:st=$(awk "BEGIN{print $len-0.6}"):d=0.6[a$n];"
		n=$((n + 1))
	done < <(grep "^CUT " "$OUT/$k.txt")
done
for ((i = 0; i < n; i++)); do graph+="[v$i][a$i]"; done
graph+="concat=n=$n:v=1:a=1[v][a];[a]loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000[l]"
# 화면 질감(주사선 · 잡티) 때문에 용량이 커지므로 비트레이트를 제한
ffmpeg -v error -y "${in[@]}" -filter_complex "$graph" -map "[v]" -map "[l]" -c:v libx264 -preset "${PRESET:-medium}" -crf 23 -maxrate "${RATE:-5000k}" -bufsize 10000k \
	-pix_fmt yuv420p -r 30 -c:a aac -b:a 192k -movflags +faststart "$MP4"
ffprobe -v error -show_entries format=duration,size -of default=nw=1 "$MP4"
