#!/bin/sh
# 덱 생성 → PDF → 눈 확인용 모음 이미지
set -e
cd "$(dirname "$0")"
S=$(mktemp -d)
python3 build_deck.py
PYTHONIOENCODING=utf-8 python3 ~/.projectops/bin/projectops_cli.py presentation export --deck "$PWD" --pdf > $S/export.json || { head -c 600 $S/export.json; exit 1; }
V=$(ls -d exports/v* | sort -V | tail -1); cp "$V/세종캠퍼스 예선 발표 자료.pdf" 세종캠퍼스_예선_발표자료.pdf
rm -f $S/g*.png
for f in $V/slide-??.png; do n=$(basename $f .png | cut -c7-); sips -Z 640 $f --out $S/g$n.png >/dev/null; done
ffmpeg -y -loglevel error -start_number 1 -i $S/g%02d.png -vf "pad=646:366:3:3:gray,tile=3x4" -fps_mode vfr $S/grid%d.png
ls -lh 세종캠퍼스_예선_발표자료.pdf; ls $S/grid*.png
