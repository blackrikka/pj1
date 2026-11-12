#!/usr/bin/env bash
# 홍보 영상 만들기: Godot 무비 메이커로 녹화 → 배경음 합성 · 믹스 → mp4
# 사용법 (godot 폴더에서): tools/make_trailer.sh <godot 실행 파일> <출력 폴더>
# 화면이 없는 서버에서는 xvfb-run -a 를 앞에 붙입니다.
set -euo pipefail
GODOT="$1"; OUT="$2"
mkdir -p "$OUT"
[ "${SKIP_RECORD:-}" = 1 ] || "$GODOT" --path . --write-movie "$OUT/raw.avi" --fixed-fps 30 --quit-after 3600 res://tools/trailer.tscn
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT/raw.avi")
# 배경음: 낮은 드론 두 음 + 느린 맥박 + 희미한 고음 (전부 합성, 외부 음원 없음)
ffmpeg -v error -y -f lavfi -i "aevalsrc='0.16*sin(2*PI*55*t)*(0.6+0.4*sin(2*PI*0.07*t))+0.11*sin(2*PI*82.41*t)*(0.6+0.4*sin(2*PI*0.05*t+1))+0.05*sin(2*PI*110*t+2*sin(2*PI*0.3*t))+0.30*sin(2*PI*46*t)*exp(-9*mod(t,1.8))+0.018*sin(2*PI*659.3*t)*(0.5+0.5*sin(2*PI*0.11*t))|0.16*sin(2*PI*55.3*t)*(0.6+0.4*sin(2*PI*0.07*t+0.5))+0.11*sin(2*PI*82.6*t)*(0.6+0.4*sin(2*PI*0.05*t+2))+0.05*sin(2*PI*110.4*t+2*sin(2*PI*0.3*t))+0.30*sin(2*PI*46*t)*exp(-9*mod(t,1.8))+0.018*sin(2*PI*987.8*t)*(0.5+0.5*sin(2*PI*0.13*t))':s=48000:d=$DUR" \
  -af "lowpass=f=1800,aecho=0.6:0.5:400:0.25,afade=t=in:d=3,afade=t=out:st=$(echo "$DUR-4" | bc):d=4" "$OUT/music.wav"
ffmpeg -v error -y -i "$OUT/raw.avi" -i "$OUT/music.wav" \
  -filter_complex "[0:a]volume=1.0[g];[1:a]volume=0.8[m];[g][m]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000,alimiter=limit=0.72:level=false[a];[0:v]fade=t=out:st=$(echo "$DUR-0.8" | bc):d=0.8,format=yuv420p[v]" \
  -map "[v]" -map "[a]" -c:v libx264 -preset slow -crf 22 -c:a aac -b:a 192k -movflags +faststart "$OUT/TheModerator-trailer.mp4"
echo "$OUT/TheModerator-trailer.mp4"
