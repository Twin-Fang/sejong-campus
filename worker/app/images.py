from io import BytesIO

from PIL import Image, ImageOps, UnidentifiedImageError

PHOTO_SIZE = 512
WEBP_QUALITY = 82
MAX_PIXELS = 50_000_000


class InvalidImageError(Exception):
    """사진으로 열 수 없는 파일"""


def to_profile_photo(data: bytes) -> bytes:
    """정사각형 WebP로 바꾼다. 새로 그려서 저장하므로 촬영 위치 같은 정보는 남지 않는다."""
    try:
        with Image.open(BytesIO(data), formats=["PNG", "JPEG", "WEBP"]) as image:
            # 작은 파일이 풀리면서 메모리를 모두 쓰지 않게, 픽셀을 읽기 전에 크기부터 본다
            if image.width * image.height > MAX_PIXELS:
                raise InvalidImageError
            upright = ImageOps.exif_transpose(image).convert("RGBA")
    except (UnidentifiedImageError, Image.DecompressionBombError, OSError, SyntaxError, ValueError) as error:
        raise InvalidImageError from error
    square = ImageOps.fit(upright, (PHOTO_SIZE, PHOTO_SIZE))
    photo = Image.new("RGB", square.size, "white")
    photo.paste(square, mask=square.getchannel("A"))
    output = BytesIO()
    photo.save(output, "WEBP", quality=WEBP_QUALITY, method=6)
    return output.getvalue()
