# PPTX 발표본: 표지 → hook 영상(자동 재생) → 본문. 먼저 build_deck.py, PDF 내보내기, hook/render.sh를 실행한다.
import glob, pathlib
from pptx import Presentation
from pptx.util import Emu
from pptx.oxml.ns import qn
from pptx.oxml import parse_xml

D = pathlib.Path(__file__).parent
v = max(glob.glob(str(D / "exports" / "v*")), key=lambda p: int(p.rsplit("v", 1)[1]))
png = sorted(p for p in glob.glob(v + "/slide-*.png") if "picture" not in p)
assert len(png) == 24, len(png)  # 표지 1 + hook 4 + 본문 19

prs = Presentation()
prs.slide_width, prs.slide_height = Emu(12192000), Emu(6858000)
W, H = prs.slide_width, prs.slide_height

def blank():
    return prs.slides.add_slide(prs.slide_layouts[6])

blank().shapes.add_picture(png[0], 0, 0, W, H)

# hook 영상: 슬라이드에 들어오면 바로 재생
poster = D / "hook" / "frames" / "0060.jpg"
sl = blank()
movie = sl.shapes.add_movie(str(D / "hook" / "hook.mp4"), 0, 0, W, H, poster_frame_image=str(poster), mime_type="video/mp4")
P = 'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"'
timing = f"""<p:timing {P}><p:tnLst><p:par><p:cTn id="1" dur="indefinite" restart="never" nodeType="tmRoot"><p:childTnLst>
<p:seq concurrent="1" nextAc="seek"><p:cTn id="2" dur="indefinite" nodeType="mainSeq"><p:childTnLst>
<p:par><p:cTn id="3" fill="hold"><p:stCondLst><p:cond delay="indefinite"/><p:cond evt="onBegin" delay="0"><p:tn val="2"/></p:cond></p:stCondLst><p:childTnLst>
<p:par><p:cTn id="4" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst>
<p:par><p:cTn id="5" presetID="1" presetClass="mediacall" presetSubtype="0" fill="hold" nodeType="afterEffect"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst>
<p:cmd type="call" cmd="playFrom(0.0)"><p:cBhvr><p:cTn id="6" dur="15000" fill="hold"/><p:tgtEl><p:spTgt spid="{movie.shape_id}"/></p:tgtEl></p:cBhvr></p:cmd>
</p:childTnLst></p:cTn></p:par></p:childTnLst></p:cTn></p:par></p:childTnLst></p:cTn></p:par>
</p:childTnLst></p:cTn>
<p:prevCondLst><p:cond evt="onPrev" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:prevCondLst>
<p:nextCondLst><p:cond evt="onNext" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:nextCondLst></p:seq>
<p:video><p:cMediaNode vol="80000"><p:cTn id="7" fill="hold" display="0"><p:stCondLst><p:cond delay="indefinite"/></p:stCondLst></p:cTn><p:tgtEl><p:spTgt spid="{movie.shape_id}"/></p:tgtEl></p:cMediaNode></p:video>
</p:childTnLst></p:cTn></p:par></p:tnLst></p:timing>"""
old = sl._element.find(qn("p:timing"))
sl._element.replace(old, parse_xml(timing))

for p in png[5:]:
    blank().shapes.add_picture(p, 0, 0, W, H)

out = D / "세종캠퍼스_발표용.pptx"
prs.save(out)
print(len(prs.slides), "slides", out)
