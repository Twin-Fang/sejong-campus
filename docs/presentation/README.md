# 해커톤 제출 자료

예선 발표 자료(#89)와 시연 영상(#90)이에요. 마감은 2026-12-23 20:00(KST)이고, PDF와 MP4를 함께 올려요.

| 파일 | 내용 |
|---|---|
| `세종캠퍼스_예선_발표자료.pdf` | 제출용 24장 |
| `세종캠퍼스_발표용.pptx` | 발표용 21장. hook 영상이 자동 재생돼요 |
| `세종캠퍼스_시연영상.mp4` | 시연 영상 4분 39초. 고정 응답으로 찍어 “예시 데이터”라고 표시했어요 |

## 다시 만들기

`ffmpeg`, ProjectOps CLI, `pip install python-pptx pillow`, 화면을 찍을 때는 ego lite가 필요해요.

1. 발표 자료: 문구와 배치는 `build_deck.py`에서 고쳐요. `sh hook/render.sh` → `sh export.sh` → `python3 build_pptx.py`
2. 시연 영상
   - 저장소 루트에서 `git apply docs/presentation/demo/mock-data.patch` (찍은 뒤 `git apply -R`로 되돌려요. 커밋하지 않아요)
   - `web/`에서 `NEXT_PUBLIC_MOCK=1 npx next dev -p 3101`
   - `sh docs/presentation/demo/record.sh` → `python3 docs/presentation/demo/compose.py`
   - `compose.py`는 `export.sh`와 `hook/render.sh`의 결과를 써요
