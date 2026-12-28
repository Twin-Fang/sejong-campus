const MAX_EDGE = 2048;
export const MAX_ZOOM = 3;
export const PHOTO_TYPES = ["image/jpeg", "image/png", "image/webp"];

/** 고른 사진과 자를 자리. x, y는 사진에서 틀의 가운데가 놓인 곳(0~1)이다 */
export type Picked = { url: string; image: HTMLImageElement; zoom: number; x: number; y: number };

export async function pick(file: File): Promise<Picked> {
  const image = new Image();
  image.src = URL.createObjectURL(file);
  try {
    await image.decode();
  } catch (err) {
    URL.revokeObjectURL(image.src);
    throw err;
  }
  return { url: image.src, image, zoom: 1, x: 0.5, y: 0.5 };
}

const clamp = (value: number, half: number) => Math.min(1 - half, Math.max(half, value));

/** 틀의 비율(폭/높이)이 ratio일 때 사진에서 보이는 자리. 모두 사진 크기에 대한 비율이고, 사진 밖이 보이지 않게 맞춘다 */
export function viewOf({ image, zoom, x, y }: Picked, ratio: number) {
  const shape = image.naturalWidth / image.naturalHeight;
  const width = Math.min(1, ratio / shape) / zoom, height = Math.min(1, shape / ratio) / zoom;
  return { x: clamp(x, width / 2), y: clamp(y, height / 2), width, height };
}

/** 보이는 자리만 잘라 JPG로 만든다. 새로 그린 사진이라 위치 정보가 남지 않는다 */
export async function crop(picked: Picked, ratio: number): Promise<Blob> {
  const { image } = picked, view = viewOf(picked, ratio);
  const width = view.width * image.naturalWidth, height = view.height * image.naturalHeight, scale = Math.min(1, MAX_EDGE / Math.max(width, height));
  const canvas = document.createElement("canvas");
  canvas.width = Math.round(width * scale);
  canvas.height = Math.round(height * scale);
  const context = canvas.getContext("2d")!;
  // JPG는 투명한 곳이 검게 나온다
  context.fillStyle = "white";
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.imageSmoothingQuality = "high";
  context.drawImage(image, (view.x - view.width / 2) * image.naturalWidth, (view.y - view.height / 2) * image.naturalHeight, width, height, 0, 0, canvas.width, canvas.height);
  const blob = await new Promise<Blob | null>((done) => canvas.toBlob(done, "image/jpeg", 0.85));
  if (!blob) throw new Error("사진을 준비하지 못했어요. 다른 사진을 골라 주세요.");
  return blob;
}
