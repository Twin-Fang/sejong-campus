#!/usr/bin/env python3
"""앱 아이콘·시작 화면 생성

앱 아이콘: 캐릭터 그림(1024px PNG, <값>.png) > iOS PNG, Android PNG·WebP
시작 화면·알림 아이콘: assets/logo.svg(웹 app/icon.svg와 같은 그림)
사용법: generate_app_icons.py [캐릭터 그림 폴더]  (기본: 저장소의 docs/projectops/avatars)
필요 도구: macOS sips, Pillow (개발 때만)
"""
import json
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageChops

APP_DIR = Path(__file__).resolve().parent.parent
LOGO_PATH = APP_DIR / "assets" / "logo.svg"
AVATAR_DIR = Path(sys.argv[1]) if len(sys.argv) > 1 else APP_DIR.parent / "docs" / "projectops" / "avatars"
# 첫 값이 기본 아이콘. 바꾸면 AndroidManifest.xml, MainActivity.kt, project.pbxproj도 함께 바꾼다
AVATARS = ("GATE", "S", "E", "J", "O", "N", "G")
IOS_ASSETS_DIR = APP_DIR / "ios" / "Runner" / "Assets.xcassets"
ANDROID_RES_DIR = APP_DIR / "android" / "app" / "src" / "main" / "res"

SVG_NAMESPACE = "{http://www.w3.org/2000/svg}"
LOGO_UNITS = 64  # logo.svg viewBox 한 변
SPLASH_LOGO_POINTS = 96  # 시작 화면 로고 한 변 (iOS pt, Android dp)
LEGACY_ICON_PIXELS = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
IOS_ART_RATIO = 0.8  # 아이콘 한 변에서 그림이 차지하는 비율 (둥근 모서리에 안 걸림)
ADAPTIVE_PIXELS = 432  # 적응형 아이콘 108dp (xxxhdpi)
SAFE_RADIUS_PIXELS = 33 * 4  # 원형 마스크에서 안 잘리는 반지름 33dp


def read_logo():
    """logo.svg > (배경색, 모서리 반경, 선 경로, 선 굵기, 점 목록)"""
    root = ET.parse(LOGO_PATH).getroot()
    background = root.find(f"{SVG_NAMESPACE}rect")
    arc = root.find(f"{SVG_NAMESPACE}path")
    dots = [
        tuple(float(circle.get(key)) for key in ("cx", "cy", "r"))
        for circle in root.iter(f"{SVG_NAMESPACE}circle")
    ]
    return background.get("fill"), float(background.get("rx")), arc.get("d"), arc.get("stroke-width"), dots


def render_launch_png(pixels, output_path):
    """logo.svg의 둥근 네모(선과 점 없이)를 원하는 크기의 PNG로"""
    svg = re.sub(r"<path.*</g>", "", LOGO_PATH.read_text(), flags=re.DOTALL)
    svg = svg.replace("<svg ", f'<svg width="{pixels}" height="{pixels}" ', 1)
    with tempfile.TemporaryDirectory() as work_dir:
        source_path = Path(work_dir) / "logo.svg"
        source_path.write_text(svg)
        subprocess.run(
            ["sips", "-s", "format", "png", str(source_path), "--out", str(output_path)],
            check=True, capture_output=True,
        )


def read_art(avatar):
    """캐릭터 그림 > (흰 배경을 잘라 낸 그림, 그림이 있는 자리 마스크)"""
    image = Image.open(AVATAR_DIR / f"{avatar}.png").convert("RGB")
    white = Image.new("RGB", image.size, "white")
    mask = ImageChops.difference(image, white).convert("L").point(lambda value: 255 if value > 6 else 0)
    # 원본 배경은 순백이 아니라서, 여백을 덧대도 경계가 안 보이게 순백으로 맞춘다
    image = Image.composite(image, white, mask)
    box = mask.getbbox()
    return image.crop(box), mask.crop(box)


def center_on_white(art, scale, pixels):
    """그림을 scale배 해서 흰 정사각형 가운데에"""
    size = (round(art.width * scale), round(art.height * scale))
    canvas = Image.new("RGB", (pixels, pixels), "white")
    canvas.paste(art.resize(size, Image.LANCZOS), ((pixels - size[0]) // 2, (pixels - size[1]) // 2))
    return canvas


def square_icon(avatar, pixels):
    art, _ = read_art(avatar)
    return center_on_white(art, pixels * IOS_ART_RATIO / max(art.size), pixels)


def adaptive_foreground(avatar):
    """그림의 가장 먼 점이 안전 원 위에 오게 줄인다"""
    art, mask = read_art(avatar)
    center_x, center_y = mask.width / 2, mask.height / 2
    pixels = mask.load()
    radius = max(
        (x - center_x) ** 2 + (y - center_y) ** 2
        for y in range(mask.height) for x in range(mask.width) if pixels[x, y]
    ) ** 0.5
    return center_on_white(art, SAFE_RADIUS_PIXELS / radius, ADAPTIVE_PIXELS)


def generate_ios_images():
    # 앱 아이콘: 기본은 Contents.json에 적힌 크기 그대로 (모서리는 iOS가 깎음, 투명도 없음)
    icon_dir = IOS_ASSETS_DIR / "AppIcon.appiconset"
    for entry in json.loads((icon_dir / "Contents.json").read_text())["images"]:
        points = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        square_icon(AVATARS[0], round(points * scale)).save(icon_dir / entry["filename"])
    # 대체 아이콘: 1024px 한 장이면 Xcode가 나머지 크기를 만든다
    for avatar in AVATARS[1:]:
        alternate_dir = IOS_ASSETS_DIR / f"AppIcon-{avatar}.appiconset"
        alternate_dir.mkdir(exist_ok=True)
        square_icon(avatar, 1024).save(alternate_dir / "icon.png", optimize=True)
        (alternate_dir / "Contents.json").write_text(json.dumps({
            "images": [{"filename": "icon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
            "info": {"author": "xcode", "version": 1},
        }, indent=2) + "\n")
    # 시작 화면 네모 (@1x, @2x, @3x). 선과 점은 앱이 켜지면서 그린다
    launch_dir = IOS_ASSETS_DIR / "LaunchImage.imageset"
    for scale in (1, 2, 3):
        suffix = "" if scale == 1 else f"@{scale}x"
        render_launch_png(SPLASH_LOGO_POINTS * scale, launch_dir / f"LaunchImage{suffix}.png")


def generate_android_launcher_icons():
    art_dir = ANDROID_RES_DIR / "drawable-nodpi"
    art_dir.mkdir(exist_ok=True)
    for avatar in AVATARS:
        name = "ic_launcher" if avatar == AVATARS[0] else f"ic_launcher_{avatar.lower()}"
        adaptive_foreground(avatar).save(art_dir / f"{name}_art.webp", quality=90, method=6)
        (ANDROID_RES_DIR / "mipmap-anydpi-v26" / f"{name}.xml").write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            "<!-- tool/generate_app_icons.py가 만든 파일 -->\n"
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@android:color/white" />\n'
            f'    <foreground android:drawable="@drawable/{name}_art" />\n'
            "</adaptive-icon>\n")
        # 구형(API 24~25) 런처 아이콘. 대체 아이콘은 큰 것 한 장을 시스템이 줄여 쓴다
        densities = LEGACY_ICON_PIXELS if avatar == AVATARS[0] else {"xxxhdpi": LEGACY_ICON_PIXELS["xxxhdpi"]}
        for density, pixels in densities.items():
            square_icon(avatar, pixels).save(ANDROID_RES_DIR / f"mipmap-{density}" / f"{name}.png", optimize=True)


def circle_path(center_x, center_y, radius):
    diameter = 2 * radius
    return (f"M{center_x - radius:g},{center_y:g}a{radius:g},{radius:g} 0 1,0 {diameter:g},0"
            f"a{radius:g},{radius:g} 0 1,0 {-diameter:g},0z")


def vector_drawable(size_dp, viewport, translate_x, translate_y, background_path=None, has_mark=True):
    """로고를 담은 Android 벡터: viewport 안에서 로고(64 단위)를 옮겨 놓는다"""
    background_color, _, arc_path, arc_width, dots = read_logo()
    lines = [
        '<?xml version="1.0" encoding="utf-8"?>',
        "<!-- tool/generate_app_icons.py가 assets/logo.svg에서 만든 파일 -->",
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
        f'    android:width="{size_dp}dp"',
        f'    android:height="{size_dp}dp"',
        f'    android:viewportWidth="{viewport:g}"',
        f'    android:viewportHeight="{viewport:g}">',
        f'    <group android:translateX="{translate_x:g}" android:translateY="{translate_y:g}">',
    ]
    if background_path:
        lines.append(f'        <path android:fillColor="{background_color}" android:pathData="{background_path}" />')
    if has_mark:
        lines.append(
            f'        <path android:strokeColor="#FFFFFF" android:strokeWidth="{arc_width}"\n'
            f'            android:strokeLineCap="round" android:pathData="{arc_path}" />'
        )
        dot_paths = "".join(circle_path(*dot) for dot in dots)
        lines.append(f'        <path android:fillColor="#FFFFFF" android:pathData="{dot_paths}" />')
    lines += ["    </group>", "</vector>", ""]
    return "\n".join(lines)


def generate_android_images():
    background_color, corner_radius, _, _, dots = read_logo()
    drawable_dir = ANDROID_RES_DIR / "drawable"

    # 알림 아이콘: 흰 도형만, 24dp 안에 도형 중심 맞춤 (여백 약 1dp)
    left = min(x - r for x, _, r in dots)
    right = max(x + r for x, _, r in dots)
    top = min(y - r for _, y, r in dots)
    bottom = max(y + r for _, y, r in dots)
    viewport = round(max(right - left, bottom - top) * 24 / 22)
    (drawable_dir / "ic_stat_notification.xml").write_text(vector_drawable(
        24, viewport, viewport / 2 - (left + right) / 2, viewport / 2 - (top + bottom) / 2))

    # 시작 화면: 둥근 네모만. 선과 점은 앱이 켜지면서 그린다
    edge = LOGO_UNITS - corner_radius
    r = f"{corner_radius:g}"
    rounded_square = (f"M{r},0H{edge:g}A{r},{r} 0 0 1 {LOGO_UNITS},{r}V{edge:g}"
                      f"A{r},{r} 0 0 1 {edge:g},{LOGO_UNITS}H{r}A{r},{r} 0 0 1 0,{edge:g}"
                      f"V{r}A{r},{r} 0 0 1 {r},0Z")
    (drawable_dir / "ic_splash_logo.xml").write_text(
        vector_drawable(SPLASH_LOGO_POINTS, LOGO_UNITS, 0, 0, rounded_square, has_mark=False))
    # Android 12+: 아이콘 캔버스 288dp 가운데에 로고
    splash_viewport = LOGO_UNITS * 288 / SPLASH_LOGO_POINTS
    offset = (splash_viewport - LOGO_UNITS) / 2
    (drawable_dir / "ic_splash_logo_android12.xml").write_text(
        vector_drawable(288, splash_viewport, offset, offset, rounded_square, has_mark=False))

    (ANDROID_RES_DIR / "values" / "ic_launcher_colors.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- tool/generate_app_icons.py가 assets/logo.svg에서 만든 파일 -->\n"
        "<resources>\n"
        f'    <color name="ic_launcher_background">{background_color}</color>\n'
        "</resources>\n")


if __name__ == "__main__":
    generate_ios_images()
    generate_android_launcher_icons()
    generate_android_images()
