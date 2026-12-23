const RAD = Math.PI / 180;
export const CAMPUS_CENTER = { lat: 37.5503, lon: 127.0731 };

/** 그 시각에 캠퍼스에서 보이는 해의 방위(북쪽에서 시계 방향)와 고도. 라디안. 오차 1도 안쪽의 간단한 식. */
export function sunAt(date: Date, lat = CAMPUS_CENTER.lat, lon = CAMPUS_CENTER.lon): { azimuth: number; altitude: number } {
  const d = date.getTime() / 86_400_000 - 10957.5, g = (357.528 + 0.9856003 * d) * RAD;
  const lam = (280.46 + 0.9856474 * d + 1.915 * Math.sin(g) + 0.02 * Math.sin(2 * g)) * RAD, eps = 23.439 * RAD;
  const ra = Math.atan2(Math.cos(eps) * Math.sin(lam), Math.cos(lam)), dec = Math.asin(Math.sin(eps) * Math.sin(lam));
  const ha = ((18.697374558 + 24.06570982441908 * d) * 15 + lon) * RAD - ra, la = lat * RAD;
  return {
    azimuth: Math.atan2(-Math.sin(ha), Math.tan(dec) * Math.cos(la) - Math.sin(la) * Math.cos(ha)),
    altitude: Math.asin(Math.sin(la) * Math.sin(dec) + Math.cos(la) * Math.cos(dec) * Math.cos(ha)),
  };
}

const LOW = 15 * RAD, KST = 9 * 3_600_000, DAY = 86_400_000;
/** 밝게 보기의 해. 높이 떠 있으면 실제 위치이고, 낮거나 졌으면 그날(한국 시각) 오후 1시 위치다. 긴 그림자가 바닥을 덮어 지도가 탁해지지 않게 한다. */
export function daySun(date: Date) {
  const now = sunAt(date);
  if (now.altitude >= LOW) return now;
  return sunAt(new Date(Math.floor((date.getTime() + KST) / DAY) * DAY - KST + 13 * 3_600_000));
}
