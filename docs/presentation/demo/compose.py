# 앞(hook, 문제 슬라이드) + 녹화 프레임(자막 띠) + 뒤(구조, 파이프라인, 실험 슬라이드)를 이어 demo.mp4를 만든다
import json, pathlib, subprocess, glob, shutil
from PIL import Image, ImageDraw, ImageFont
D = pathlib.Path(__file__).resolve().parent.parent; W = D / "demo"; C = W / "comp"
shutil.rmtree(C, ignore_errors=True); C.mkdir()
def font(weight, size):
    hits = [p for root in (pathlib.Path.home() / "Library/Fonts", pathlib.Path("/Library/Fonts")) for p in root.glob(f"Pretendard*{weight}*") ]
    if hits: return ImageFont.truetype(str(hits[0]), size)
    v = [p for root in (pathlib.Path.home() / "Library/Fonts", pathlib.Path("/Library/Fonts")) for p in root.glob("Pretendard*Variable*")]
    f = ImageFont.truetype(str(v[0]), size); f.set_variation_by_name(weight); return f
BIG, SMALL = font("Bold", 40), font("Regular", 24)
bands = {}
def band(cap):
    if cap not in bands:
        im = Image.new("RGB", (1920, 108), "#1a1c20"); d = ImageDraw.Draw(im)
        d.text((960, 54), cap, font=BIG, fill="#ffffff", anchor="mm")
        d.text((1888, 54), "예시 데이터", font=SMALL, fill="#9aa0ab", anchor="rm")
        bands[cap] = im
    return bands[cap]
items = []  # (파일, 초)
frames = json.loads((W / "frames.json").read_text())
for i, fr in enumerate(frames):
    nxt = frames[i + 1] if i + 1 < len(frames) else None
    dur = min((nxt["t"] - fr["t"]) / 1000, 0.6) if nxt and nxt["seg"] == fr["seg"] else 0.1
    canvas = Image.new("RGB", (1920, 1080), "white")
    canvas.paste(Image.open(W / "frames" / fr["f"]).convert("RGB").resize((1920, 972), Image.LANCZOS), (0, 0))
    canvas.paste(band(fr["cap"]), (0, 972))
    out = C / fr["f"]; canvas.save(out, quality=92); items.append((out, dur))
V = sorted(glob.glob(str(D / "exports/v*")), key=lambda p: int(p.rsplit("v", 1)[1]))[-1]
deck = [s["id"] for s in json.loads((D / "deck.json").read_text())["slides"]]
def slide(sid, sec): return (pathlib.Path(V) / f"slide-{deck.index(sid) + 1:02d}.png", sec)
# 모든 조각을 같은 색 범위(tv)로 맞춘다. 섞이면 슬라이드가 회색으로 보인다
VF = "scale=1920:1080:out_range=tv,fps=30,format=yuv420p"
def part(name, seq):
    lst = W / f"{name}.txt"
    lst.write_text("".join(f"file '{p}'\nduration {d:.3f}\n" for p, d in seq) + f"file '{seq[-1][0]}'\n")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst), "-vf", VF, "-c:v", "libx264", "-crf", "20", "-color_range", "tv", str(W / f"{name}.mp4")], check=True)
    return W / f"{name}.mp4"
intro = part("p1-intro", [slide("01-cover", 4), slide("02-scattered", 7), slide("04-before-after", 9)])
app = part("p2-app", items)
outro = part("p3-outro", [slide("09-architecture", 10), slide("10-pipeline", 12), slide("11-exp-search", 8), slide("13-exp-model", 7), slide("14-exp-read", 7), slide("20-closing", 5)])
hook = W / "p0-hook.mp4"
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(D / "hook/hook.mp4"), "-vf", VF, "-c:v", "libx264", "-crf", "20", "-color_range", "tv", "-an", str(hook)], check=True)
lst = W / "all.txt"
lst.write_text("".join(f"file '{p}'\n" for p in [hook, intro, app, outro]))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst), "-c", "copy", "-movflags", "+faststart", str(D / "세종캠퍼스_시연영상.mp4")], check=True)
print("done", len(items))
