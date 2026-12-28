"use client";

import { useEffect, useRef, useState, type KeyboardEvent, type PointerEvent } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { toastError } from "@/lib/toast";
import s from "./introduction.module.css";

const SIZE = 512, MAX_ZOOM = 4, KEY_STEP = 16;
const ARROWS: Record<string, [number, number]> = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] };
type Crop = { zoom: number; x: number; y: number };

/** 사진을 끌고 확대해서 정사각형으로 자른다. 보이는 캔버스가 곧 올릴 사진이다. x, y는 가운데에서 옮긴 거리다. */
export function PhotoCropDialog({ image, busy, onClose, onDone }: { image: HTMLImageElement; busy: boolean; onClose: () => void; onDone: (photo: Blob) => void }) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const last = useRef({ x: 0, y: 0 });
  const [crop, setCrop] = useState<Crop>({ zoom: 1, x: 0, y: 0 });
  const cover = SIZE / Math.min(image.naturalWidth, image.naturalHeight);

  // 사진이 칸을 항상 가득 채우게 옮길 수 있는 거리를 제한한다
  function clamp({ zoom, x, y }: Crop): Crop {
    const limit = (length: number) => (length * cover * zoom - SIZE) / 2;
    const within = (value: number, max: number) => Math.min(max, Math.max(-max, value));
    return { zoom, x: within(x, limit(image.naturalWidth)), y: within(y, limit(image.naturalHeight)) };
  }
  const move = (dx: number, dy: number) => setCrop((now) => clamp({ ...now, x: now.x + dx, y: now.y + dy }));

  useEffect(() => {
    const context = canvas.current?.getContext("2d");
    if (!context) return;
    const width = image.naturalWidth * cover * crop.zoom, height = image.naturalHeight * cover * crop.zoom;
    context.fillStyle = "#fff"; // 투명한 PNG는 흰 바탕에 놓는다
    context.fillRect(0, 0, SIZE, SIZE);
    context.imageSmoothingQuality = "high";
    context.drawImage(image, (SIZE - width) / 2 + crop.x, (SIZE - height) / 2 + crop.y, width, height);
  }, [image, cover, crop]);

  function grab(e: PointerEvent<HTMLCanvasElement>) {
    e.currentTarget.setPointerCapture(e.pointerId);
    last.current = { x: e.clientX, y: e.clientY };
  }
  function drag(e: PointerEvent<HTMLCanvasElement>) {
    if (!e.currentTarget.hasPointerCapture(e.pointerId)) return;
    const ratio = SIZE / e.currentTarget.clientWidth;
    move((e.clientX - last.current.x) * ratio, (e.clientY - last.current.y) * ratio);
    last.current = { x: e.clientX, y: e.clientY };
  }
  function press(e: KeyboardEvent) {
    const arrow = ARROWS[e.key];
    if (!arrow) return;
    e.preventDefault();
    move(arrow[0] * KEY_STEP, arrow[1] * KEY_STEP);
  }
  function zoomTo(zoom: number) {
    setCrop((now) => clamp({ zoom, x: (now.x * zoom) / now.zoom, y: (now.y * zoom) / now.zoom }));
  }
  function finish() {
    canvas.current?.toBlob((photo) => { if (photo) onDone(photo); else toastError("사진을 자르지 못했어요. 다른 사진을 골라 주세요."); }, "image/jpeg", 0.92);
  }
  return (
    <Dialog open onClose={onClose} title="사진을 맞춰 주세요" actions={<>
      <Button onClick={onClose}>닫기</Button>
      <Button variant="danger" disabled={busy} onClick={finish}>{busy ? "올리고 있어요" : "이 사진 쓰기"}</Button>
    </>}>
      <canvas
        ref={canvas} className={s.crop} width={SIZE} height={SIZE} tabIndex={0} role="img" aria-label="자를 사진. 끌거나 화살표 키로 옮길 수 있어요"
        onPointerDown={grab} onPointerMove={drag} onKeyDown={press}
      />
      <label className={s.zoom}>
        확대
        <input type="range" min={1} max={MAX_ZOOM} step={0.01} value={crop.zoom} onChange={(e) => zoomTo(Number(e.target.value))} />
      </label>
    </Dialog>
  );
}
