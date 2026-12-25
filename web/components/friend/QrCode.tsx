"use client";

import { useMemo } from "react";
import { encode } from "uqr";

const QUIET = 2;

/** 주소를 담은 QR. 바탕이 어두워도 읽히게 늘 흰 바탕에 검은 점으로 그린다 */
export function QrCode({ path, label, className }: { /** 이 웹의 주소 뒤에 붙는 경로 */ path: string; label: string; className?: string }) {
  const { size, dots } = useMemo(() => {
    const { size, data } = encode(location.origin + path, { ecc: "M", border: QUIET });
    return { size, dots: data.flatMap((row, y) => row.flatMap((on, x) => (on ? [`M${x} ${y}h1v1h-1z`] : []))).join("") };
  }, [path]);
  return <svg className={className} viewBox={`0 0 ${size} ${size}`} role="img" aria-label={label} shapeRendering="crispEdges"><path fill="#fff" d={`M0 0h${size}v${size}H0z`} /><path d={dots} /></svg>;
}
