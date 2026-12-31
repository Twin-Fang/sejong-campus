#!/usr/bin/env python3
"""앱 아이콘·알림 아이콘 생성

앱 아이콘, iPhone 잠금화면의 로고: 캐릭터 그림(1024px PNG, <값>.png) > iOS PNG, Android PNG·WebP
알림 아이콘: 아래 NOTIFICATION_PATH. 배경색: 아래 BRAND_COLOR
사용법: generate_app_icons.py [캐릭터 그림 폴더]  (기본: 저장소의 docs/projectops/avatars)
필요 도구: macOS sips, Pillow (개발 때만)
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops

APP_DIR = Path(__file__).resolve().parent.parent
BRAND_COLOR = "#c3002f"
AVATAR_DIR = Path(sys.argv[1]) if len(sys.argv) > 1 else APP_DIR.parent / "docs" / "projectops" / "avatars"
# 첫 값이 기본 아이콘. 바꾸면 AndroidManifest.xml, MainActivity.kt, project.pbxproj도 함께 바꾼다
AVATARS = ("GATE", "S", "E", "J", "O", "N", "G")
IOS_ASSETS_DIR = APP_DIR / "ios" / "Runner" / "Assets.xcassets"
WIDGET_ASSETS_DIR = APP_DIR / "ios" / "StudyTimer" / "Assets.xcassets"
WIDGET_LOGO_PIXELS = 96  # 가장 크게 보이는 30pt의 세 배보다 조금 넉넉하게
ANDROID_RES_DIR = APP_DIR / "android" / "app" / "src" / "main" / "res"

LEGACY_ICON_PIXELS = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
IOS_ART_RATIO = 0.8  # 아이콘 한 변에서 그림이 차지하는 비율 (둥근 모서리에 안 걸림)
ADAPTIVE_PIXELS = 432  # 적응형 아이콘 108dp (xxxhdpi)
SAFE_RADIUS_PIXELS = 33 * 4  # 원형 마스크에서 안 잘리는 반지름 33dp
# 상태 표시줄은 색을 버리고 모양만 칠한다. 캐릭터 그림은 흰 덩어리가 되어 24dp에 맞게 단순하게 그렸다
NOTIFICATION_PATH = (
    "M1.2,16.2a5.8,5.8 0 1,0 11.6,0a5.8,5.8 0 1,0 -11.6,0z"  # 캐릭터
    "M6.35,14.8a0.85,1.5 0 1,0 1.7,0a0.85,1.5 0 1,0 -1.7,0z"  # 왼쪽 눈
    "M9.1,14.6a0.8,1.4 0 1,0 1.6,0a0.8,1.4 0 1,0 -1.6,0z"  # 오른쪽 눈
    "M9.5,2.5H20.5L23.5,7.4H6.5z"  # 정문 지붕
    "M8.2,8.8H21.8V11H13.2A7.4,7.4 0 0 0 8.2,8.9z"  # 정문 들보
    "M15.2,11H17.4V20.5H14.2A7.6,7.6 0 0 0 15.2,17z"  # 왼쪽 기둥
    "M19.4,11H21.6V20.5H19.4z"  # 오른쪽 기둥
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


def generate_widget_logos():
    for avatar in AVATARS:
        name = "Logo" if avatar == AVATARS[0] else f"Logo-{avatar}"
        square_icon(avatar, WIDGET_LOGO_PIXELS).save(WIDGET_ASSETS_DIR / f"{name}.imageset" / "logo.png", optimize=True)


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


def generate_android_images():
    (ANDROID_RES_DIR / "drawable" / "ic_stat_notification.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- tool/generate_app_icons.py가 만든 파일 -->\n"
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:width="24dp"\n'
        '    android:height="24dp"\n'
        '    android:viewportWidth="24"\n'
        '    android:viewportHeight="24">\n'
        '    <path android:fillColor="#FFFFFF" android:fillType="evenOdd"\n'
        f'        android:pathData="{NOTIFICATION_PATH}" />\n'
        "</vector>\n")

    (ANDROID_RES_DIR / "values" / "ic_launcher_colors.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- tool/generate_app_icons.py가 만든 파일 -->\n"
        "<resources>\n"
        f'    <color name="ic_launcher_background">{BRAND_COLOR}</color>\n'
        "</resources>\n")


if __name__ == "__main__":
    generate_ios_images()
    generate_widget_logos()
    generate_android_launcher_icons()
    generate_android_images()
