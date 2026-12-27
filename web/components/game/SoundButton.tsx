"use client";

import { Icon } from "@/components/Icon";
import { setSound, useSound } from "./sound";
import s from "./game.module.css";

export function SoundButton() {
  const on = useSound();
  return <button type="button" className={s.icon} aria-label="소리" aria-pressed={on} onClick={() => setSound(!on)}><Icon name={on ? "sound" : "soundOff"} /></button>;
}
