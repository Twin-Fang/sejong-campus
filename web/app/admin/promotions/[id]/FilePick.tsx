import { Button } from "@mantine/core";
import { useRef } from "react";

/** 이미지를 고르는 버튼. 같은 파일을 다시 골라도 불리게 고른 뒤 비운다 */
export function FilePick({ label, busy, multiple, onPick }: { label: string; busy: boolean; multiple?: boolean; onPick: (files: File[]) => Promise<void> }) {
  const input = useRef<HTMLInputElement>(null);
  return (
    <>
      <Button variant="default" loading={busy} onClick={() => input.current?.click()}>{label}</Button>
      <input ref={input} type="file" hidden aria-label={label} accept="image/jpeg,image/png,image/webp" multiple={multiple} onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; if (files.length) void onPick(files); }} />
    </>
  );
}
