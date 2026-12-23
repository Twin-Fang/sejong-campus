#!/bin/sh
# 목 서버(3101)를 띄운 뒤 돌린다. 프레임과 frames.json을 이 폴더에 만든다
cd "$(dirname "$0")"
{ printf 'const ROOT = "%s";\n' "$PWD"; cat lib.js record.js; } | ego-browser nodejs
