"use client";

import { useEffect, useRef } from "react";
import { SOLID, type SolidName } from "./solidScenes";

/** 저절로 되풀이해 움직이는 입체 그림. 누르는 반응은 없고, 동작 줄이기를 켜면 첫 모습에서 멈춘다. */
export function SolidArt({ name, className }: { name: SolidName; className?: string }) {
  const ref = useRef<SVGSVGElement>(null);
  useEffect(() => {
    const svg = ref.current;
    if (!svg) return;
    const scene = SOLID[name](svg);
    scene.draw(0, 0);
    let raf = 0, t = 0, last = performance.now();
    function frame(now: number) {
      // 탭을 벗어났다 오면 간격이 벌어져 그림이 튀므로 잘라 낸다
      t += Math.max(0, Math.min(0.033, (now - last) / 1000));
      last = now;
      scene.draw(t % scene.period, t);
      raf = requestAnimationFrame(frame);
    }
    if (!matchMedia("(prefers-reduced-motion: reduce)").matches) raf = requestAnimationFrame(frame);
    return () => {
      cancelAnimationFrame(raf);
      svg.replaceChildren();
    };
  }, [name]);
  return <svg ref={ref} className={className} viewBox="0 0 240 180" aria-hidden="true" />;
}
