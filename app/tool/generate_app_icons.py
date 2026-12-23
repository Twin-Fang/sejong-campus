#!/usr/bin/env python3
"""앱 아이콘·시작 화면 생성: assets/logo.svg > iOS PNG, Android PNG·벡터

원본은 assets/logo.svg(웹 app/icon.svg와 같은 그림) 하나. 로고가 바뀌면 다시 실행
필요 도구: macOS sips, Pillow (개발 때만)
"""
import json
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image

APP_DIR = Path(__file__).resolve().parent.parent
LOGO_PATH = APP_DIR / "assets" / "logo.svg"
IOS_ASSETS_DIR = APP_DIR / "ios" / "Runner" / "Assets.xcassets"
ANDROID_RES_DIR = APP_DIR / "android" / "app" / "src" / "main" / "res"

SVG_NAMESPACE = "{http://www.w3.org/2000/svg}"
LOGO_UNITS = 64  # logo.svg viewBox 한 변
SPLASH_LOGO_POINTS = 96  # 시작 화면 로고 한 변 (iOS pt, Android dp)
LEGACY_ICON_PIXELS = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}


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


def render_png(pixels, is_rounded, output_path, has_mark=True):
    """logo.svg를 원하는 크기의 PNG로 (모서리를 남기지 않으면 투명도 제거)"""
    svg = LOGO_PATH.read_text()
    if not has_mark:
        svg = re.sub(r"<path.*</g>", "", svg, flags=re.DOTALL)
    if not is_rounded:
        svg = re.sub(r' rx="[^"]*"', "", svg)
    svg = svg.replace("<svg ", f'<svg width="{pixels}" height="{pixels}" ', 1)
    with tempfile.TemporaryDirectory() as work_dir:
        source_path = Path(work_dir) / "logo.svg"
        source_path.write_text(svg)
        subprocess.run(
            ["sips", "-s", "format", "png", str(source_path), "--out", str(output_path)],
            check=True, capture_output=True,
        )
    if not is_rounded:
        Image.open(output_path).convert("RGB").save(output_path)


def generate_ios_images():
    # 앱 아이콘: Contents.json에 적힌 크기 그대로 (모서리는 iOS가 깎음, 투명도 없음)
    icon_dir = IOS_ASSETS_DIR / "AppIcon.appiconset"
    for entry in json.loads((icon_dir / "Contents.json").read_text())["images"]:
        points = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        render_png(round(points * scale), False, icon_dir / entry["filename"])
    # 시작 화면 네모 (@1x, @2x, @3x). 선과 점은 앱이 켜지면서 그린다
    launch_dir = IOS_ASSETS_DIR / "LaunchImage.imageset"
    for scale in (1, 2, 3):
        suffix = "" if scale == 1 else f"@{scale}x"
        render_png(SPLASH_LOGO_POINTS * scale, True, launch_dir / f"LaunchImage{suffix}.png", has_mark=False)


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

    # 구형(API 24~25) 런처 아이콘
    for density, pixels in LEGACY_ICON_PIXELS.items():
        render_png(pixels, True, ANDROID_RES_DIR / f"mipmap-{density}" / "ic_launcher.png")

    # 적응형·단색 아이콘 전경: 108dp 중 보이는 72dp에 로고 64 단위를 맞춤 (안전 영역 66dp 안)
    adaptive_viewport = LOGO_UNITS * 108 / 72
    offset = (adaptive_viewport - LOGO_UNITS) / 2
    (drawable_dir / "ic_launcher_foreground.xml").write_text(
        vector_drawable(108, adaptive_viewport, offset, offset))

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
    generate_android_images()
