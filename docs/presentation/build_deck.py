import json, shutil, pathlib
D = pathlib.Path(__file__).resolve().parent
A = D / "assets"

THEME = """
:root{--ink:#1a1c20;--muted:#5b6270;--accent:#c3002f;--soft:#fbe9ed;--line:#dfe2e6;--font-family:"Pretendard","Apple SD Gothic Neo",sans-serif}
section.slide{position:relative;width:1920px;height:1080px;overflow:hidden;background:#fff;color:var(--ink);font-family:var(--font-family);word-break:keep-all}
section.slide *{box-sizing:border-box;margin:0;padding:0;line-height:1.4}
.tag{position:absolute;left:120px;top:76px;font-size:26px;font-weight:700;color:var(--accent)}
h1{position:absolute;left:120px;top:118px;width:1680px;font-size:60px;font-weight:800;letter-spacing:-.02em}
.page{position:absolute;right:120px;bottom:40px;font-size:22px;color:var(--muted)}
.note{position:absolute;left:120px;bottom:40px;width:1560px;font-size:22px;color:var(--muted)}
.abs{position:absolute}
.accent{color:var(--accent)}
.muted{color:var(--muted)}
.mid{text-align:center}
section.slide table{position:absolute;border-collapse:collapse;border-top:3px solid var(--ink);table-layout:fixed}
section.slide th,section.slide td{text-align:left;vertical-align:middle;border-bottom:1px solid var(--line);padding:24px 24px 24px 0;font-size:30px}
section.slide th{font-size:26px;color:var(--muted);font-weight:700;padding:16px 24px 16px 0}
.rows{position:absolute}
.rows>div{border-top:1px solid var(--line);padding:24px 0;display:flex;gap:26px;align-items:flex-start}
.rows b{display:block;font-size:34px;font-weight:800}
.rows span{display:block;font-size:27px;color:var(--muted);margin-top:4px}
.crop{position:absolute;overflow:hidden;border:1px solid var(--line);border-radius:16px}
.crop img{position:absolute;max-width:none}
.big{font-weight:800;letter-spacing:-.04em;line-height:1.1!important}
svg{display:block;overflow:visible}
section.slide svg *{line-height:normal}
"""

# 24x24 선 아이콘. 직접 그린 벡터
I = {
 "board": '<rect x="3" y="4" width="18" height="16" rx="2.5"/><path d="M7 9h10M7 13h10M7 17h6"/>',
 "search": '<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5 21 21"/>',
 "chat": '<path d="M4 5.5A2.5 2.5 0 0 1 6.5 3h11A2.5 2.5 0 0 1 20 5.5v8a2.5 2.5 0 0 1-2.5 2.5H11l-5 4.5V16h.5A2.5 2.5 0 0 1 4 13.5z"/><path d="M8.5 8h7M8.5 11.5h4"/>',
 "star": '<path d="m12 3 2.7 5.6 6.1.8-4.5 4.2 1.2 6-5.5-3-5.5 3 1.2-6L3.2 9.4l6.1-.8z"/>',
 "check": '<circle cx="12" cy="12" r="9"/><path d="m8 12.5 2.8 2.8L16.5 9.5"/>',
 "brain": '<circle cx="12" cy="12" r="2.6"/><circle cx="4.5" cy="6" r="1.8"/><circle cx="19.5" cy="6" r="1.8"/><circle cx="5" cy="18.5" r="1.8"/><circle cx="19" cy="18.5" r="1.8"/><path d="M6 7.2 10 10.4M18 7.2l-4 3.2M6.4 17.3l3.7-3.6M17.6 17.3l-3.7-3.6"/>',
 "clock": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5.5l3.5 2"/>',
 "pin": '<path d="M12 21s-7-6.2-7-11.5a7 7 0 0 1 14 0C19 14.800 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/>',
 "person": '<circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7"/>',
 "bookmark": '<path d="M6 4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v17l-6-4.5L6 21z"/>',
 "db": '<ellipse cx="12" cy="5.5" rx="8" ry="2.8"/><path d="M4 5.5v13c0 1.5 3.6 2.8 8 2.8s8-1.3 8-2.8v-13M4 12c0 1.5 3.6 2.8 8 2.8s8-1.3 8-2.8"/>',
 "spark": '<path d="M12 3c.8 4.600 2.400 6.200 7 7-4.600.8-6.200 2.400-7 7-.8-4.600-2.400-6.200-7-7 4.600-.8 6.200-2.400 7-7z"/><path d="M19 16.5v4M17 18.500h4"/>',
 "globe": '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18"/>',
 "server": '<rect x="4" y="4" width="16" height="7" rx="2"/><rect x="4" y="13" width="16" height="7" rx="2"/><path d="M8 7.500h.01M8 16.500h.01"/>',
 "screen": '<rect x="3" y="4" width="18" height="13" rx="2"/><path d="M9 21h6M12 17v4"/>',
 "gear": '<circle cx="12" cy="12" r="3.2"/><path d="M12 2.500v3M12 18.500v3M2.500 12h3M18.500 12h3M5.300 5.300l2.1 2.100M16.600 16.600l2.1 2.100M18.700 5.300l-2.100 2.100M7.400 16.600l-2.100 2.100"/>',
 "lock": '<rect x="5" y="11" width="14" height="10" rx="2.500"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
 "doc": '<path d="M6 3h8l5 5v13H6z"/><path d="M14 3v5h5M9 13h7M9 17h5"/>',
 "vector": '<circle cx="6" cy="17" r="2"/><circle cx="17" cy="7" r="2"/><circle cx="17" cy="17" r="2"/><path d="M7.500 15.600 15.600 8.400M8 17h7"/>',
 "merge": '<path d="M4 5c6 0 6 7 12 7M4 19c6 0 6-7 12-7h4"/><path d="m17 9 3 3-3 3"/>',
 "coin": '<circle cx="12" cy="12" r="9"/><path d="m7.500 9 2 7 2.500-6 2.500 6 2-7M6.500 11.500h11"/>',
 "school": '<path d="m2 9 10-5 10 5-10 5z"/><path d="M6 11.500V17c3 2.500 9 2.500 12 0v-5.500M22 9v6"/>',
 "cap": '<path d="M5 20V9l7-5 7 5v11z"/><path d="M10 20v-5h4v5"/>',
 "calendar": '<rect x="3.500" y="5" width="17" height="15.500" rx="2.500"/><path d="M3.500 10h17M8 3v4M16 3v4"/>',
}
def icon(n, size=72, color="var(--accent)", sw=1.6):
    return f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" style="flex:none">{I[n]}</svg>'
def at(x, y, inner, w=None, cls="", style=""):
    ws = f"width:{w}px;" if w else ""
    return f'<div class="abs {cls}" style="left:{x}px;top:{y}px;{ws}{style}">{inner}</div>'
def node(cx, y, ic, title, sub="", size=76, w=300, color="var(--accent)"):
    s = f'<p class="muted" style="font-size:23px;margin-top:4px">{sub}</p>' if sub else ""
    return at(cx - w // 2, y, f'<div style="display:flex;justify-content:center">{icon(ic, size, color)}</div><p style="font-size:30px;font-weight:800;margin-top:12px">{title}</p>{s}', w, "mid")
def arrow(pts, color="#9aa0ab", dash="", both=False):
    d = "M" + " L".join(f"{x} {y}" for x, y in pts)
    def head(a, b):
        import math
        g = math.atan2(b[1]-a[1], b[0]-a[0]); L = 13
        p = [(b[0]-L*math.cos(g+s), b[1]-L*math.sin(g+s)) for s in (0.5, -0.5)]
        return f'<path d="M{p[0][0]:.1f} {p[0][1]:.1f} L{b[0]} {b[1]} L{p[1][0]:.1f} {p[1][1]:.1f}" fill="none" stroke="{color}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
    out = f'<path d="{d}" fill="none" stroke="{color}" stroke-width="3" stroke-dasharray="{dash}"/>' + head(pts[-2], pts[-1])
    if both: out += head(pts[1], pts[0])
    return out
def wires(*a):
    return f'<svg class="abs" style="left:0;top:0" width="1920" height="1080">{"".join(a)}</svg>'

def crop(f, nw, x, y, w, h, left, top, width):
    s = width / w
    return (f'<div class="crop" style="left:{left}px;top:{top}px;width:{width}px;height:{round(h*s)}px">'
            f'<img src="{f}" style="width:{nw*s:.1f}px;left:{-x*s:.1f}px;top:{-y*s:.1f}px"></div>')
def head(tag, title):
    return f'<p class="tag">{tag}</p><h1>{title}</h1>'
def rows(left, top, width, items):
    return (f'<div class="rows" style="left:{left}px;top:{top}px;width:{width}px">'
            + "".join(f"<div>{icon(c, 56)}<div><b>{a}</b><span>{b}</span></div></div>" for c, a, b in items) + "</div>")
def table(top, widths, header, body, left=120):
    cols = "".join(f'<col style="width:{w}px">' for w in widths)
    h = "".join(f"<th>{c}</th>" for c in header)
    b = "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in body)
    return f'<table style="left:{left}px;top:{top}px;width:{sum(widths)}px"><colgroup>{cols}</colgroup><tr>{h}</tr>{b}</table>'
def bars(x, y, w, h, groups, maxv=100, gap=46):
    """groups: (이름, [(값, 표시, 강조여부)])"""
    out = ""; gw = (w - gap * (len(groups) - 1)) / len(groups)
    for i, (name, vals) in enumerate(groups):
        bw = gw / len(vals) - 12
        for j, (v, label, hot) in enumerate(vals):
            bh = h * v / maxv; bx = x + i * (gw + gap) + j * (bw + 12)
            out += at(round(bx), round(y + h - bh - 48), f'<p style="font-size:30px;font-weight:800;color:{"var(--accent)" if hot else "var(--muted)"}">{label}</p>', round(bw), "mid")
            out += at(round(bx), round(y + h - bh), "", round(bw), "", f'height:{round(bh)}px;background:{"var(--accent)" if hot else "#cfd3da"}')
        out += at(round(x + i * (gw + gap)), y + h + 16, f'<p style="font-size:28px;font-weight:700">{name}</p>', round(gw), "mid")
    return out + at(x, y + h, "", w, "", "height:2px;background:var(--ink)")

EXCH = "issue89_20261223-163918_exchange-answer.png"
BEFORE = "qa1223e_20261223-141059_qa7-ai.png"
AFTER = "qa1223g_20261223-143748_qa9-week.png"
MAPL = "map-light.png"
ELIG = "issue_20261223-130849_03_s1_gpa38_375.png"
KNOW = "knowledge.jpg"

# ── 표지 ──
COVER = ("01-cover", """
<div class="abs" style="left:0;top:0;width:24px;height:1080px;background:var(--accent)"></div>
<p class="abs accent" style="left:120px;top:110px;font-size:28px;font-weight:700">2026 세종대학교 AI·SW 해커톤 예선</p>
<p class="abs big" style="left:120px;top:330px;font-size:150px">세종캠퍼스</p>
<p class="abs" style="left:120px;top:540px;font-size:54px;font-weight:700">흩어진 세종대 소식을 한곳에</p>
<p class="abs muted" style="left:120px;top:630px;font-size:36px">공지를 모아 두고, 물어보면 출처와 함께 답해요</p>
<p class="abs" style="left:120px;bottom:90px;font-size:30px;font-weight:700">추석이팀 <span class="muted" style="font-weight:500;margin-left:24px">백지훈 · 홍의민 · 김재현</span></p>
<p class="abs muted" style="right:120px;bottom:90px;font-size:30px">www.sejong-campus.chuseok22.com</p>
""", [])

# ── hook ──
def center(body): return f'<div class="abs" style="left:0;top:0;width:1920px;height:1080px;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center">{body}</div>'
def typed(line, short, x=390, fs=160): return f'<p class="abs" style="left:{x}px;top:300px;font-size:{fs}px;font-weight:800;white-space:pre">{line}</p><p class="abs big accent" style="left:390px;top:560px;font-size:260px">{short}</p>'
OLD = '<s class="muted" style="text-decoration-color:var(--accent);text-decoration-thickness:12px">새내기</s>'
HOOK = [
 ("h1-question", center('<p class="accent" style="font-size:48px;font-weight:800">새내기분들,</p><p style="font-size:88px;font-weight:800;margin-top:30px;letter-spacing:-.02em">건물 이름만 보고<br>찾아가기 어려우셨죠?</p>'), []),
 ("h2-map", f'<img src="{MAPL}" style="position:absolute;left:0;top:0;width:1920px;height:1080px">', [MAPL]),
 ("h3-saecam", typed("새내기 캠퍼스", "새캠."), []),
 ("h4-secam", typed(OLD + ' <span class="accent">세종대</span> 캠퍼스', "세캠.", 150, 150), []),
]

S = []  # (id, html, images)

S.append(("02-scattered", head("문제 인식과 필요성", "공지가 게시판 88곳에 흩어져 있어요")
  + "".join(at(130 + (i % 9) * 92, 300 + (i // 9) * 92, icon("board", 66, "var(--accent)" if i % 7 == 3 else "#b9bec7", 1.4)) for i in range(54))
  + at(130, 870, '<p class="big" style="font-size:58px"><span class="accent">88곳</span>, 약 <span class="accent">24,853건</span></p>', 800)
  + rows(1060, 320, 740, [("globe", "저마다 따로 올려요", "본교, 대학원, 학과 게시판"), ("person", "모두에게 똑같이 보여요", "내가 지원할 수 있는지는 읽어야 알아요"), ("clock", "놓치면 끝이에요", "장학금, 교환학생, 기숙사 마감")])
  + '<p class="note">88곳은 저희가 정한 수집 대상 게시판, 24,853건은 게시판 목록에서 센 어림값이에요.</p>', []))

S.append(("03-conflict", head("문제 인식과 필요성", "찾아도, 공지 안의 날짜가 서로 다를 때가 있어요")
  + '<p class="abs muted" style="left:120px;top:240px;font-size:32px">2027 가을학기 아웃바운드 교환학생 모집 공고(2차) 원문</p>'
  + at(120, 320, f'{icon("doc", 80, "var(--ink)")}<p style="font-size:34px;font-weight:700;margin-top:20px">국문 안내의 접수 마감</p><p class="big" style="font-size:170px">12/25</p><p class="muted" style="font-size:32px">금요일 18시</p>', 700)
  + at(890, 500, '<p class="big accent" style="font-size:150px">≠</p>', 140, "mid")
  + at(1100, 320, f'{icon("doc", 80)}<p style="font-size:34px;font-weight:700;margin-top:20px">같은 글, 영문 안내</p><p class="big accent" style="font-size:170px">12/24</p><p class="muted" style="font-size:32px">목요일 18시</p>', 700)
  + '<p class="abs" style="left:120px;top:850px;width:1680px;font-size:40px;font-weight:800;border-top:1px solid var(--line);padding-top:30px">한쪽만 읽은 학생은 하루 늦게 낼 수 있어요</p>'
  + '<p class="note">출처: 세종대학교 누리집 공지(articleNo=898059), 2026-12-23 확인</p>', []))

def flow(y, steps, color):
    out = ""; xs = [240 + i * 340 for i in range(len(steps))]
    for x, (ic, t) in zip(xs, steps): out += node(x, y, ic, t, color=color)
    return out + wires(*[arrow([(a + 90, y + 40), (b - 90, y + 40)], color if color != "#9aa0ab" else "#c4c8d0") for a, b in zip(xs, xs[1:])])
S.append(("04-before-after", head("왜 세종캠퍼스인가 · 주제 적합성", "찾아다니던 다섯 단계가, 질문 한 번이 돼요")
  + '<p class="abs muted" style="left:120px;top:236px;font-size:30px">해커톤 주제 “일상 속 시간과 자원의 낭비를 줄여라”</p>'
  + '<p class="abs muted" style="left:120px;top:320px;font-size:34px;font-weight:800">BEFORE</p>'
  + flow(390, [("board", "게시판 돌기"), ("search", "하나씩 검색"), ("doc", "긴 글 읽기"), ("person", "자격 따져 보기"), ("calendar", "마감 적어 두기")], "#9aa0ab")
  + at(120, 620, "", 1680, "", "height:2px;background:var(--line)")
  + '<p class="abs accent" style="left:120px;top:660px;font-size:34px;font-weight:800">AFTER</p>'
  + flow(740, [("chat", "한 번 묻기"), ("spark", "정리된 답"), ("doc", "출처 확인"), ("check", "지원 가능 여부"), ("bookmark", "저장하면 끝")], "var(--accent)"), []))

feats = [("chat", "출처 달린 질문 답변", "문장마다 원문 번호"), ("star", "맞춤 추천", "공지·공모전·대외활동"), ("check", "지원 자격 판정", "원문 근거와 함께"), ("brain", "내 지식", "관심·자격·서류·마감"),
         ("clock", "오늘 마감, 지금 신청", "홈에서 바로"), ("pin", "3D 캠퍼스 지도", "행사와 가는 길"), ("person", "교수·연구실 찾기", "616명"), ("gear", "관리자", "모델·지침·의심 공지")]
S.append(("05-features", head("주요 기능", "모으기에서 끝나지 않고, 나에게 맞춰 챙겨 줘요")
  + "".join(node(330 + (i % 4) * 420, 320 + (i // 4) * 310, ic, t, s, 110, 400) for i, (ic, t, s) in enumerate(feats)), []))

S.append(("06-answer", head("주요 기능 · 참신성", "요약만 하지 않고, 서로 어긋난 부분까지 알려 줘요")
  + crop(EXCH, 2000, 655, 170, 690, 670, 120, 236, 760)
  + rows(1010, 270, 790, [("search", "어긋난 마감일을 찾았어요", "국문 12/25, 영문 12/24"), ("check", "안전한 행동을 권해요", "이른 날짜인 12/24 18시 전에"), ("doc", "문장마다 출처", "번호를 누르면 원문"), ("clock", "지난 공고는 구분", "“확인이 필요해요”라고 말해요")])
  + '<p class="note">2026-12-23 운영 서비스의 실제 답변이에요. 질문: “교환학생 정보 관련해서 정리해줘”</p>', [EXCH]))

fit_rows = [("star", "맞춤 추천", "관심 분야, 지원 조건, 마감을 보고 이유와 함께"), ("check", "지원 자격 판정", "가능 / 확인 필요 / 대상 아님, 원문 근거"), ("brain", "내 지식", "관심, 지원 자격, 낼 서류, 마감을 한눈에"), ("lock", "학교 계정 로그인", "비밀번호는 저장하지 않아요")]
fit_img = crop(ELIG, 375, 0, 72, 375, 752, 150, 240, 375)
fit_files = [ELIG]
if (A / KNOW).exists():
    fit_img = crop(KNOW, 1920, 0, 100, 1920, 872, 120, 300, 900); fit_files = [KNOW]
S.append(("07-fit", head("주요 기능", "나에게 맞는 공지를 고르고, 지원할 수 있는지 알려 줘요") + fit_img
  + rows(1080 if fit_files == [KNOW] else 660, 270, 720 if fit_files == [KNOW] else 1140, fit_rows)
  + ('<p class="note">왼쪽은 확인용 예시 공지로 찍은 화면이에요.</p>' if fit_files == [ELIG] else '<p class="note">왼쪽은 예시 데이터로 찍은 “내 지식” 화면이에요.</p>'), fit_files))

S.append(("08-map", head("주요 기능", "행사와 공지를 캠퍼스 지도에서 봐요")
  + crop(MAPL, 2560, 0, 150, 2560, 1290, 120, 236, 1100)
  + rows(1270, 290, 530, [("cap", "건물을 누르면", "행사와 관련 공지"), ("pin", "가는 길까지", "역, 정문, 후문에서"), ("vector", "2D와 3D", "돌려 보고 확대해요")])
  + '<p class="note">지도 자료 © OpenStreetMap contributors</p>', [MAPL]))

S.append(("09-architecture", head("시스템 구조도", "세 개의 서비스와 데이터베이스 하나로 운영해요")
  + node(230, 270, "board", "학교 게시판", "88곳 대상") + node(230, 480, "globe", "링커리어", "공모전·대외활동") + node(230, 690, "person", "교수진 페이지", "616명")
  + node(700, 480, "spark", "Python 워커", "FastAPI · 수집, 분석, 답변", 110, 340)
  + node(1170, 480, "server", "Spring 서버", "Java 21 · API, 로그인", 110, 340)
  + node(1640, 480, "screen", "Next.js 화면", "학생 · 관리자", 110)
  + node(700, 790, "brain", "Claude API", "답변 Sonnet, 분석 Haiku", 76, 380) + node(700, 240, "vector", "SUH-AI", "embeddinggemma 임베딩", 76, 380)
  + node(1170, 790, "db", "PostgreSQL", "pgvector · 저장소 하나", 76, 380) + node(1170, 240, "school", "학교 포털", "계정 인증, 비밀번호 저장 안 함", 76, 400)
  + wires(arrow([(330, 320), (560, 500)]), arrow([(330, 525), (560, 535)]), arrow([(330, 730), (560, 575)]),
          arrow([(840, 535), (1030, 535)], "#c3002f", both=True), arrow([(1310, 535), (1530, 535)], "#c3002f", both=True),
          arrow([(700, 470), (700, 414)], both=True), arrow([(700, 696), (700, 775)], both=True),
          arrow([(1170, 470), (1170, 414)], both=True), arrow([(1170, 696), (1170, 775)], both=True))
  + '<p class="note">DB는 Spring만 접근해요. main에 병합하면 GitHub Actions가 화면, 서버, 워커를 배포해요.</p>', []))

S.append(("10-pipeline", head("AI 파이프라인", "미리 읽어 두고, 물어보면 두 갈래로 찾아요")
  + '<p class="abs accent" style="left:120px;top:260px;font-size:32px;font-weight:800">① 미리 해 두는 일</p>'
  + "".join(node(x, 320, ic, t, s) for x, ic, t, s in [(260, "board", "수집", "주기적 크롤링"), (610, "spark", "마감·분야 읽기", "Haiku 5.5"), (960, "check", "근거 확인", "원문에 있는 문장만"), (1310, "vector", "청킹·임베딩", "embeddinggemma"), (1660, "db", "저장", "pgvector")])
  + at(120, 540, "", 1680, "", "height:2px;background:var(--line)")
  + '<p class="abs accent" style="left:120px;top:575px;font-size:32px;font-weight:800">② 물어볼 때</p>'
  + node(230, 730, "chat", "질문", "“이번 주 마감 장학금”", 90, 320)
  + node(640, 620, "vector", "뜻으로 찾기", "벡터 검색", 76) + node(640, 850, "calendar", "날짜로 찾기", "Haiku가 기간·분야를 읽고 DB 검색", 76, 440)
  + node(1060, 730, "merge", "합치기", "", 90) + node(1390, 730, "brain", "답변 생성", "Sonnet 5.6", 90) + node(1700, 730, "doc", "출처 달린 답", "없으면 “못 찾았어요”", 90, 320)
  + wires(*[arrow([(a, 360), (b, 360)]) for a, b in [(350, 520), (700, 870), (1050, 1220), (1400, 1570)]],
          arrow([(310, 760), (550, 670)], "#c3002f"), arrow([(310, 800), (550, 890)], "#c3002f"),
          arrow([(730, 670), (990, 760)], "#c3002f"), arrow([(730, 890), (990, 800)], "#c3002f"),
          arrow([(1130, 775), (1310, 775)], "#c3002f"), arrow([(1470, 775), (1610, 775)], "#c3002f")), []))

S.append(("11-exp-search", head("실험 ① · 참신성", "“없어요”의 원인은 모델이 아니라 검색이었어요")
  + '<p class="abs muted" style="left:120px;top:240px;font-size:30px;font-weight:700">답에 나온 정답 (21건 중)</p>'
  + bars(130, 340, 720, 440, [("그대로", [(2, "2", False)]), ("비싼 모델", [(2, "2", False)]), ("프롬프트", [(2, "2", False)]), ("검색 교체", [(20, "최대 20", True)])], 21)
  + '<p class="abs muted" style="left:1040px;top:240px;font-size:30px;font-weight:700">날짜 조건 질문의 정답 (41건 중)</p>'
  + bars(1050, 340, 700, 440, [("BEFORE", [(4, "4건", False)]), ("AFTER", [(35, "35건", True)])], 41, 120)
  + '<p class="abs" style="left:120px;top:900px;width:1680px;font-size:36px;font-weight:800">질문에서 기간과 분야를 읽어 <span class="accent">마감일로 직접 찾게</span> 바꿨어요</p>'
  + '<p class="note">검색 교체 막대는 정답을 직접 넣어 준 최대치예요. 4건은 검색이 찾아온 정답, 35건은 답에 나온 정답을 센 값이에요.</p>', []))

S.append(("12-exp-screen", head("실험 ① · 실제 화면", "같은 질문, 고치기 전과 후")
  + '<p class="abs muted" style="left:120px;top:250px;font-size:40px;font-weight:800">BEFORE · “마감되는 공지는 없어요”</p>'
  + '<p class="abs accent" style="left:980px;top:250px;font-size:40px;font-weight:800">AFTER · 2건을 찾았어요</p>'
  + crop(BEFORE, 1440, 370, 90, 700, 448, 120, 340, 820) + crop(AFTER, 1440, 370, 90, 700, 448, 980, 340, 820)
  + '<p class="note">2026-12-23 실제 화면. 질문: “이번 주에 마감하는 장학금 알려줘”</p>', [BEFORE, AFTER]))

S.append(("13-exp-model", head("실험 ② · 모델 고르기", "Sonnet 5.6: 정확도는 비슷하고, 비용은 Opus의 절반")
  + '<p class="abs muted" style="left:120px;top:240px;font-size:30px;font-weight:700">정답 (42문항 중)</p>'
  + bars(130, 350, 720, 440, [("Haiku 5.5", [(36, "36", False)]), ("Sonnet 5.6", [(42, "41~42", True)]), ("Opus 5.6", [(41, "41", False)])], 42)
  + '<p class="abs muted" style="left:1040px;top:240px;font-size:30px;font-weight:700">질문 1개 비용</p>'
  + bars(1050, 350, 700, 440, [("Haiku 5.5", [(0.0015, "$0.0015", False)]), ("Sonnet 5.6", [(0.026, "$0.026", True)]), ("Opus 5.6", [(0.0506, "$0.051", False)])], 0.0506)
  + '<p class="abs" style="left:120px;top:900px;width:1680px;font-size:32px">응답 시간 중앙값은 6.0초 · <b class="accent">4.6초</b> · 4.8초. 벤치마크가 있어서, 답이 나빠진 변경을 배포 전에 잡았어요.</p>'
  + '<p class="note">정답 공지를 넣어 준 조건이라 서비스 전체의 정확도가 아니에요. 채점은 AI가 했고, 비용은 API 정가로 계산했어요.</p>', []))

S.append(("14-exp-read", head("실험 ③ · 공지 읽기", "규칙 대신, 원문 근거를 확인하는 AI로")
  + at(120, 240, '<p style="font-size:28px"><span style="display:inline-block;width:22px;height:22px;background:#cfd3da;margin-right:10px"></span>BEFORE 규칙만<span style="display:inline-block;width:22px;height:22px;background:var(--accent);margin:0 10px 0 40px"></span>AFTER 근거를 확인한 AI</p>', 900)
  + bars(150, 380, 1620, 430, [("홈에 보일 공지 고르기", [(43/75*100, "43/75", False), (73/75*100, "73/75", True)]), ("마감일 읽기", [(71/77*100, "71/77", False), (100, "77/77", True)]), ("분야 읽기", [(69/80*100, "69/80", False), (76/80*100, "76/80", True)])], 100, 140)
  + '<p class="abs" style="left:120px;top:910px;font-size:32px;font-weight:800">12/16 마감을 2/24로 보여 주던 문제를 이렇게 없앴어요</p>'
  + '<p class="note">실제 공지 80건. 50건은 지침을 다듬을 때 본 공지이고, 처음 본 30건은 마감일 29/29, 분야 28/30이에요. 마감일과 분야는 로컬에서 쟀어요.</p>', []))

S.append(("15-exp-recur", head("실험 ④ · 다음 단계 연구", "지난 공지로, 다음 장학 공지 시기를 맞힐 수 있을까요?")
  + node(380, 300, "calendar", "2011년부터", "장학 게시판 약 810건", 110, 440) + node(960, 300, "merge", "반복 공지 묶기", "적중 93.3%", 110, 440) + node(1540, 300, "clock", "다음 게시 시기", "최근 5년 자료로 87%", 110, 440)
  + wires(arrow([(540, 355), (800, 355)], "#c3002f"), arrow([(1120, 355), (1380, 355)], "#c3002f"))
  + rows(120, 640, 1680, [("check", "합격 기준을 먼저 정했어요", "14일 안에 80% 이상, 평가 대상 20개 이상"), ("search", "아직 서비스에 넣지 않았어요", "평가 대상이 15개라 합격으로 보지 않아요. 자료가 쌓이면 다시 재요")]), []))

pts = [("12:05", 873), ("12:31", 5119), ("12:44", 6471), ("13:13", 9164), ("13:45", 10701), ("14:13", 11698), ("15:20", 14550), ("17:00", 17736)]
px = [160 + i * 135 for i in range(len(pts))]; py = [820 - v / 18000 * 460 for _, v in pts]
chart = (f'<polyline points="{" ".join(f"{x},{y:.0f}" for x, y in zip(px, py))}" fill="none" stroke="#c3002f" stroke-width="5" stroke-linejoin="round"/>'
         + "".join(f'<circle cx="{x}" cy="{y:.0f}" r="8" fill="#c3002f"/><text x="{x}" y="{y-24:.0f}" text-anchor="middle" font-size="24" font-weight="700" fill="#1a1c20">{v:,}</text><text x="{x}" y="862" text-anchor="middle" font-size="22" fill="#5b6270">{t}</text>' for x, y, (t, v) in zip(px, py, pts))
         + '<path d="M130 830 H1140" stroke="#1a1c20" stroke-width="2"/>')
S.append(("16-running", head("구현과 적용 가능성", "지금 운영 중이고, 하루 만에 17,736건을 모았어요")
  + f'<svg class="abs" style="left:0;top:0" width="1920" height="1080">{chart}</svg>'
  + rows(1240, 290, 560, [("db", "17,736건", "게시판 72곳 16,891 + 링커리어 845"), ("vector", "임베딩 100%", "모은 자료 전부"), ("check", "통합 테스트", "배포 사이트에서 111개 항목 확인 중"), ("clock", "답변 11~13초", "로그인 2.7초")])
  + '<p class="note">2026-12-23 운영 API 값(17:00 기준). 14:13부터는 외부 공모전이 포함돼요.</p>', []))

S.append(("17-limits", head("보완할 점", "아직 부족한 점과, 이렇게 채울게요")
  + table(280, [360, 660, 660], ["영역", "지금", "앞으로"], [[f'<div style="display:flex;gap:20px;align-items:center">{icon(c, 48)}<b>{a}</b></div>', b, d] for c, a, b, d in [
      ("board", "수집 범위", "학교 공지의 약 68%를 모았어요", "남은 게시판과 사이트를 계속 모아요"),
      ("search", "정확도 측정", "정답 공지를 준 조건에서만 쟀어요", "검색까지 포함한 전체 정확도를 재요"),
      ("lock", "개인정보 보호", "질문 속 개인정보 가리기는 개발 중이에요", "외부 AI로 보내기 전에 가려요"),
      ("calendar", "틀린 날짜", "의심 공지를 관리자가 고쳐요", "학생이 바로 알려 줄 수 있게 해요"),
      ("person", "사용자 검증", "팀 밖 학생의 사용 결과가 아직 없어요", "써 보게 하고, 줄어든 시간을 재요")]]), []))

S.append(("18-scale", head("확장성", "한 학교의 공지에서, 대학 생활 전체로")
  + node(330, 330, "check", "졸업 요건 검사", "내 성적으로 남은 학점", 100, 380) + node(750, 330, "calendar", "시간표 맞춤", "갈 수 있는 특강·비교과", 100, 380)
  + node(1170, 330, "brain", "연구실 매칭", "진로에 맞는 대학원 연구실", 100, 380) + node(1590, 330, "clock", "반복 공지 알림", "올라올 시기를 미리", 100, 380)
  + at(120, 600, "", 1680, "", "height:2px;background:var(--line)")
  + node(420, 680, "school", "세종대학교", "게시판 88곳", 120, 380) + node(960, 680, "globe", "다른 대학", "게시판만 새로 연결", 120, 380) + node(1500, 680, "cap", "지역·공공기관", "흩어진 안내를 한곳에", 120, 380)
  + wires(arrow([(580, 740), (800, 740)], "#c3002f"), arrow([(1120, 740), (1340, 740)], "#c3002f")), []))

S.append(("19-business", head("사업성", "학생에게는 무료, 학교와 기관이 내는 서비스로")
  + node(300, 270, "school", "① 대학 구독", "공지 검색·안내를 학교 서비스로", 100, 440) + node(300, 500, "globe", "② 다른 대학 도입", "게시판 연결 + 운영", 100, 440) + node(300, 730, "star", "③ 기관 홍보", "공모전·채용 노출, 광고 표시", 100, 440)
  + '<p class="abs muted" style="left:700px;top:270px;font-size:30px;font-weight:700">운영 비용 (답변 API, 모두가 하루 10번 다 쓸 때)</p>'
  + table(330, [380, 340, 380], ["하루 이용자", "하루 비용", "30일"], [["100명", "$25.95", "약 $779"], ["1,000명", "$259.49", "약 $7,785"], ["10,000명", "약 $2,595", "약 $77,850"]], 700)
  + rows(700, 700, 1100, [("coin", "비용의 83%는 공지 본문 입력", "넘기는 공지를 줄이면 가장 크게 낮아져요"), ("spark", "쉬운 질문은 싼 모델로", "Haiku 5.5는 질문당 $0.0015")])
  + '<p class="note">수익 모델은 아직 계획이에요. 비용은 질문 1개 $0.026(API 정가)으로 계산한 상한이고, 임베딩·서버 비용은 뺐어요.</p>', []))

S.append(("20-closing", center(f'<div style="display:flex;justify-content:center">{icon("chat", 130)}</div><p style="font-size:64px;font-weight:800;margin-top:44px">흩어진 세종대 소식을 한곳에</p><p class="big accent" style="font-size:170px;margin-top:20px">세종캠퍼스</p><p class="muted" style="font-size:34px;margin-top:44px">www.sejong-campus.chuseok22.com</p>'), []))

# ── 쓰기 ──
ORDER = [COVER] + HOOK + S
shutil.rmtree(D / "slides", ignore_errors=True)
for n, (sid, body, imgs) in enumerate(ORDER, 1):
    d = D / "slides" / sid; d.mkdir(parents=True)
    for i in imgs: shutil.copy(A / i, d / i)
    num = "" if n == 1 or sid.startswith("h") or sid == "20-closing" else f'<p class="page">{n}</p>'
    (d / "slide.html").write_text(f'<section class="slide">{body}{num}</section>\n')
(D / "theme.css").write_text(THEME)
j = json.loads((D / "deck.json").read_text())
j.update(language="ko", slides=[{"id": o[0], "kind": "cover"} for o in ORDER])
(D / "deck.json").write_text(json.dumps(j, ensure_ascii=False, indent=2))
print(len(ORDER), "slides")
